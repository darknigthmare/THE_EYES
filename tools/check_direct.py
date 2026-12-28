#!/usr/bin/env python3
"""Exercise a real private match in independent Godot processes over loopback."""
import argparse
import os
from pathlib import Path
import re
import socket
import subprocess
import sys
import tempfile
import time

ROOT = Path(__file__).resolve().parents[1]
ERROR = re.compile(r"SCRIPT ERROR:|ERROR:|FAIL:|WARNING:.*(?:leak|MTU)", re.I)


def local_port():
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as peer:
        peer.bind(("127.0.0.1", 0))
        return str(peer.getsockname()[1])


def verify(role, log, code, full):
    failed = ERROR.search(log)
    if code != 0 or failed:
        context = log[failed.start():failed.start()+500] if failed else log[-500:]
        raise RuntimeError(f"{role} failed ({code})\n{context}")
    markers = [f"PRIVATE_OK role={role} "]
    if role != "decline":
        markers.append("winner=eye" if full else "winner=survivors")
    if role == "host":
        markers.extend(["DIRECT listening", "DIRECT peer connected", "DIRECT peer disconnected"])
        if full and log.count("DIRECT peer connected") != 7:
            raise RuntimeError("The host did not record seven guest connections")
    elif role == "decline":
        markers.append("DIRECT disconnected")
        if "DIRECT connected to host" in log:
            raise RuntimeError("The invalid invitation was accepted")
    else:
        markers.append("DIRECT connected to host")
        if role == "survivor" and log.count("DIRECT connected to host") < 2:
            raise RuntimeError("The survivor did not reconnect")
    for marker in markers:
        if marker not in log:
            raise RuntimeError(f"{role} missing {marker!r}\n{log[-500:]}")
    print(next(line for line in log.splitlines() if line.startswith("PRIVATE_OK ")))


def check(godot, work, logs, scene, full, cold=False, contract="first"):
    logs.mkdir(parents=True, exist_ok=True)
    port = local_port()
    invite = work / "invite"
    peers = {}
    deadline = time.monotonic() + (180 if full or contract != "first" else 130 if scene else 80)
    script = "play_full" if full else "play_room" if scene else "play_direct"
    guests = [("decline", 0), ("eye", 100), ("survivor", 200)]
    if scene:
        guests = [("decline", 0), ("eye", 18000 if cold else 0), ("survivor", 0)]
    if full:
        guests = [("eye", 0)] + [(f"guest{number}", 0) for number in range(1, 7)]

    def start(role, delay=0):
        home = work / role
        home.mkdir()
        env = dict(os.environ, XDG_DATA_HOME=str(home), APPDATA=str(home))
        command = [godot, "--headless", "--audio-driver", "Dummy",
                   "--path", str(ROOT / "game"), "--script", f"res://tests/{script}.gd",
                   "--", role, port, str(invite), str(delay)]
        if scene:
            command.append(contract)
        with (logs / f"{role}.log").open("wb") as stream:
            peers[role] = subprocess.Popen(command, stdout=stream, stderr=subprocess.STDOUT, env=env)

    def transcript(role):
        return (logs / f"{role}.log").read_text(encoding="utf-8", errors="replace")

    try:
        start("host")
        pending = set(peers)
        while pending:
            if time.monotonic() > deadline:
                raise RuntimeError("Timeout waiting for " + ", ".join(sorted(pending)))
            for role in sorted(pending):
                result = peers[role].poll()
                if result is not None:
                    verify(role, transcript(role), result, full)
                    pending.remove(role)
            if len(peers) == 1 and invite.exists() and invite.stat().st_size == 16:
                for role, delay in guests:
                    start(role, delay)
                    pending.add(role)
            time.sleep(0.06)
        if len(peers) != 1 + len(guests):
            raise RuntimeError("Not all peers joined the exercise")
        if full:
            roster = [line for role in peers for line in transcript(role).splitlines()
                      if line.startswith("PRIVATE_OK ")]
            seats = sorted(int(re.search(r"slot=(-?\d+)", line)[1]) for line in roster)
            owners = sum("grant=1" in line for line in roster)
            carers = sum("care=1" in line for line in roster)
            if seats != list(range(-1, 7)) or owners != 1 or carers != 1:
                raise RuntimeError("Full-room seats, cargo ownership or rescue grants did not agree")
    except RuntimeError as error:
        # Keep the host's phase even if another instance reports the first
        # nonzero exit. Never put the temporary invitation in job annotations.
        lines = [str(error)]
        for role in peers:
            trail = [line for line in transcript(role).splitlines()
                     if line.startswith(("SCENE ", "FULL ", "AID ", "INPUT ", "FAIL:", "DIRECT "))]
            lines.append(role + "  " + " / ".join(trail[-5:]))
        detail = "\n".join(lines)
        if os.environ.get("GITHUB_ACTIONS") == "true":
            annotation = detail.replace("%", "%25").replace("\n", "%0A").replace("\r", "%0D")
            print(f"::error title={script}::{annotation[:3400]}", flush=True)
        raise RuntimeError(detail) from error
    finally:
        for peer in peers.values():
            if peer.poll() is None:
                peer.terminate()
        for peer in peers.values():
            try:
                peer.wait(timeout=4)
            except subprocess.TimeoutExpired:
                peer.kill()
                peer.wait()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default=os.environ.get("GODOT_BIN", "godot"))
    parser.add_argument("--logs", type=Path, help="Keep logs without the invite or return tickets.")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--full", action="store_true", help="Run eight scenes with competing pickups and rescue.")
    mode.add_argument("--scene", action="store_true", help="Exercise menu, live input and results on every peer.")
    parser.add_argument("--cold", action="store_true", help="Block one scene build for 18 seconds to test a cold join.")
    parser.add_argument("--contract", choices=["first", "second", "third", "mix"], default="first", help="Private room to play from the scene menu.")
    args = parser.parse_args()
    if args.contract != "first" and not args.scene:
        parser.error("--contract requires --scene")
    if args.cold and not args.scene:
        parser.error("--cold requires --scene")
    with tempfile.TemporaryDirectory(prefix="observance-") as work:
        check(args.godot, Path(work), args.logs or Path(work) / "logs", args.scene, args.full, args.cold, args.contract)
    print("Private loopback session passed.")


if __name__ == "__main__":
    try:
        main()
    except (OSError, RuntimeError) as error:
        sys.exit(str(error))
