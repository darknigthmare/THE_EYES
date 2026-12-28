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


def verify(role, log, code):
    failed = ERROR.search(log)
    if code != 0 or failed:
        context = log[failed.start():failed.start()+500] if failed else log[-500:]
        raise RuntimeError(f"{role} failed ({code})\n{context}")
    markers = [f"PRIVATE_OK role={role} "]
    if role != "decline":
        markers.append("winner=survivors")
    if role == "host":
        markers.extend(["DIRECT listening", "DIRECT peer connected", "DIRECT peer disconnected"])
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


def check(godot, work, logs, scene):
    logs.mkdir(parents=True, exist_ok=True)
    port = local_port()
    invite = work / "invite"
    peers = {}
    deadline = time.monotonic() + (130 if scene else 80)
    script = "play_room" if scene else "play_direct"

    def start(role, delay=0):
        home = work / role
        home.mkdir()
        env = dict(os.environ, XDG_DATA_HOME=str(home), APPDATA=str(home))
        command = [godot, "--headless", "--audio-driver", "Dummy",
                   "--path", str(ROOT / "game"), "--script", f"res://tests/{script}.gd",
                   "--", role, port, str(invite), str(delay)]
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
                    verify(role, transcript(role), result)
                    pending.remove(role)
            if len(peers) == 1 and invite.exists() and invite.stat().st_size == 16:
                for role, delay in [("decline", 0), ("eye", 100), ("survivor", 200)]:
                    start(role, delay)
                    pending.add(role)
            time.sleep(0.06)
        if len(peers) != 4:
            raise RuntimeError("Not all peers joined the exercise")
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
    parser.add_argument("--scene", action="store_true", help="Exercise menu, live input and results on every peer.")
    args = parser.parse_args()
    with tempfile.TemporaryDirectory(prefix="observance-") as work:
        check(args.godot, Path(work), args.logs or Path(work) / "logs", args.scene)
    print("Private loopback session passed.")


if __name__ == "__main__":
    try:
        main()
    except (OSError, RuntimeError) as error:
        sys.exit(str(error))
