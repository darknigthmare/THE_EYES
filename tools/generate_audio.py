#!/usr/bin/env python3
"""Generate the original, nonverbal prototype sound palette using stdlib only.

No external recordings, voices, copyrighted samples, or runtime network calls.
"""
import argparse
import math
from pathlib import Path
import random
import struct
from tempfile import TemporaryDirectory
import wave

RATE = 44100
WRITTEN = set()
DEST = Path(__file__).resolve().parents[1] / "game/assets/audio"


def write(name, seconds, sample):
    if name in WRITTEN:
        raise ValueError(f"Duplicate sound identifier {name}")
    WRITTEN.add(name)
    rng = random.Random(271126)
    frames = bytearray()
    for i in range(int(seconds * RATE)):
        t = i / RATE
        value = max(-0.96, min(0.96, sample(t, seconds, rng)))
        frames.extend(struct.pack("<h", round(value * 32767)))
    with wave.open(str(DEST / f"{name}.wav"), "wb") as output:
        output.setnchannels(1)
        output.setsampwidth(2)
        output.setframerate(RATE)
        output.writeframes(frames)


def generate_effects():
    """Original one-shots, mono like the existing palette for in-world panning."""
    def effect(name, seconds, synth):
        # A low-pass noise layer gives each mechanism friction without harsh hiss.
        noise = 0.0
        def frame(t, d, rng):
            nonlocal noise
            noise += .12 * (rng.uniform(-1, 1) - noise)
            fade = min(1, t * 600, (d - t) * 55)
            return fade * synth(t, noise)
        write(name, seconds, frame)

    def strike(t, hz, decay):
        if t < 0:
            return 0
        phase = math.tau * t * hz
        return (math.sin(phase) + .32 * math.sin(phase * 2.71)) * math.exp(-decay * t)

    def sweep(t, hz, change):
        return math.sin(math.tau * (hz * t + .5 * change * t * t))

    def swell(t, seconds):
        return math.sin(math.pi * t / seconds) ** 2

    # Spring loading, blade impact and the return pawl are three separate events.
    effect("tension", 1.5, lambda t, n:
        (.13 + .15*t) * sweep(t, 170, 265) + (.12 + .25*t) * n
        + .10 * sweep(t, 610, 190) * sweep(t, 6, 9))
    effect("trap", .65, lambda t, n:
        .42 * strike(t, 99, 14) + .25 * strike(t-.018, 1137, 9)
        + .16 * strike(t-.055, 762, 14) + .64 * n * math.exp(-11*t))
    effect("retract", .54, lambda t, n:
        .19 * sweep(t, 309, -470) * swell(t, .54)
        + .31 * strike(t-.36, 152, 28) + .48 * n * swell(t, .54))
    effect("mark", .54, lambda t, n: .31 * strike(t, 506, 14) + .36 * strike(t-.18, 739, 11))
    effect("shadow", 1.65, lambda t, n:
        (.8*n + .19*sweep(t, 68, 34) + .11*sweep(t, 658, -231)) * (t/1.65)**2
        + .25 * strike(t-1.42, 91, 13))

    effect("checkpoint", .24, lambda t, n:
        .41 * strike(t, 204, 39) + .27 * strike(t-.04, 486, 28) + n * math.exp(-35*t))
    effect("deposit", .64, lambda t, n:
        .36 * strike(t, 181, 24) + .19 * strike(t-.058, 880, 7) + .16 * strike(t-.06, 1441, 10))
    effect("drop", .43, lambda t, n:
        .31 * strike(t, 131, 18) + .16 * strike(t-.12, 294, 21) + .48*n * math.exp(-11*t))
    effect("cut", .38, lambda t, n:
        (.83*n + .27*sweep(t, 620, -1780)) * math.exp(-14*t) + .19 * strike(t-.025, 159, 16))
    effect("exit", 1.92, lambda t, n:
        .30 * strike(t, 124, 9) + .22 * strike(t-.15, 263, 16) + .25 * strike(t-.38, 89, 11)
        + (.19 * sweep(t, 66, 14) + .79*n) * swell(t, 1.92) + .31 * strike(t-1.52, 141, 13))

    # Breath, impact and result cues use distinct envelopes even in mono.
    effect("sight", .85, lambda t, n:
        (.81*n + .22*sweep(t, 79, 41) + .12*sweep(t, 98, 36)) * (t/.85)**1.5)
    effect("hidden", .59, lambda t, n: (.65*n + .20*sweep(t, 125, -118)) * math.exp(-5*t))
    effect("hurt", .35, lambda t, n:
        (.44*sweep(t, 154, -395) + .61*n) * math.exp(-11*t) + .18 * strike(t-.048, 78, 16))
    effect("recover", .84, lambda t, n:
        (.35*n + .24*sweep(t, 186, 215) + .11*sweep(t, 385, 417)) * swell(t, .84))
    effect("victory", 1.63, lambda t, n:
        .27 * strike(t, 313, 2.6) + .21 * strike(t-.12, 939, 2.2)
        + .13 * strike(t-.21, 1563, 3) + .50*n * swell(t, 1.63))
    effect("defeat", 1.56, lambda t, n:
        (.27*sweep(t, 143, -62) + .52*n) * math.exp(-1.9*t)
        + .34 * strike(t-.32, 73, 4) + .23 * strike(t-.65, 58, 6))


def band(hz, width):
    # A damped resonator driven by turbulence. Normalize the excitation
    # so a narrow pipe resonance doesn't swamp the other frequency bands.
    decay = math.exp(-math.tau * width / RATE)
    c = decay * math.cos(math.tau * hz / RATE)
    s = decay * math.sin(math.tau * hz / RATE)
    gain = math.sqrt(1 - decay**2)
    x = y = 0.0

    def resonate(noise):
        nonlocal x, y
        x, y = x*c - y*s + gain*noise, x*s + y*c
        return x
    return resonate


def pulse(t, start, duration):
    if not start < t < start + duration:
        return 0.0
    return math.sin(math.pi * (t - start) / duration)**2


def generate_environment():
    """Finite gusts, resonating masonry, joint friction and an exertion cycle."""
    stone, cavity, grit = band(51, 5), band(83, 9), band(155, 41)
    def rumble(t, d, rng):
        pressure = .68*pulse(t, 0, d) + .58*pulse(t, 1, 2.3) + .52*pulse(t, 4.2, 2.6)
        noise = rng.uniform(-1, 1)
        return pressure * (.32*stone(noise) + .21*cavity(noise) + .085*grit(noise))
    write("rumble", 8.4, rumble)

    pipe, vent, wind = band(188, 21), band(395, 36), band(1450, 675)
    def duct(t, d, rng):
        draft = .67*pulse(t, 0, d) + .44*pulse(t, .55, 2.1) + .53*pulse(t, 3.2, 2.4)
        noise = rng.uniform(-1, 1)
        return draft * (.23*pipe(noise) + .16*vent(noise) + .19*draft*wind(noise))
    write("duct", 6.7, duct)

    timber, iron, joint = band(142, 12), band(562, 17), band(1209, 85)
    def creak(t, d, rng):
        # The joint sticks and slips more quickly as the load builds up.
        slip = (14*t + 30*t*t + .035*math.sin(109*t)) % 1
        pressure = pulse(t, 0, .74) + .8*pulse(t, .72, .46) + .6*pulse(t, 1.24, .12)
        noise = pressure * rng.uniform(-1, 1) * (.14 + 1.9*math.exp(-8*slip))
        return (.36*timber(noise) + .22*iron(noise) + .11*joint(noise)) * min(1, (d-t)*30)
    write("creak", 1.52, creak)

    throat, mouth, air = band(295, 101), band(875, 180), band(2540, 935)
    def breath(t, d, rng):
        inhale = pulse(t, 0, .43)
        exhale = pulse(t, .46, d-.46)
        noise = rng.uniform(-1, 1)
        return (.36*exhale*throat(noise) + (.16*exhale + .22*inhale)*mouth(noise)
                + (.20*inhale + .09*exhale)*air(noise))
    write("breath", 1.22, breath)

    # A collapsing air pocket rises in pitch just after the water strikes.
    # A much smaller satellite drop follows it, then the room takes over.
    splash = band(2540, 1150)
    def drip(t, d, rng):
        noise = splash(rng.uniform(-1, 1))
        value = 0.0
        for start, weight, hz in [(0, .68, 720), (.089, .23, 1280), (.143, .095, 1820)]:
            age = t - start
            if age > 0:
                bubble = math.sin(math.tau * hz * age * (1 + 3.7*age))
                value += weight * min(1, age*680) * (bubble*math.exp(-40*age)
                                                     + noise*.62*math.exp(-147*age))
        return value
    write("drip", .42, drip)

    # Air is drawn slowly through a wet slit, then expelled through a
    # porous surface. A low scraping flutter follows the retreating veil.
    hollow, rasp, hiss = band(134, 16), band(634, 31), band(2960, 880)
    def apparition(t, d, rng):
        noise = rng.uniform(-1, 1)
        pressure = pulse(t, 0, 2.45)
        release = pulse(t, 1.31, .75) + .58*pulse(t, 2, d-2)
        flutter = .48 + .52*math.sin(13*t + 39*t*t)**4
        return (.36*pressure*hollow(noise) + .20*(pressure + release)*flutter*rasp(noise)
                + .19*release*hiss(noise))
    write("apparition", 3.15, apparition)

    # Five fingertips drag at slightly different rates. Stick-slip friction
    # excites the plaster and a layer of grit as the weight shifts.
    plaster, grit, drag = band(213, 58), band(2985, 665), band(932, 127)
    def scrape(t, d, rng):
        noise = rng.uniform(-1, 1)
        touch = pulse(t, 0, 1.46) + .80*pulse(t, 1.37, 1.45)
        friction = sum(math.exp(-8*((t*(7.4 + finger*2.7 + 7*t)) % 1))
                       for finger in range(5))
        return touch * (.25*plaster(noise) + friction*(.15*grit(noise)+.24*drag(noise)))
    write("scrape", 2.85, scrape)

    # Hollow cavities open in succession under pressure. No speech or notes.
    jaw, tissue, palate, hiss = band(104, 13), band(322, 64), band(758, 178), band(1914, 516)
    def hollow(t, d, rng):
        noise = rng.uniform(-1, 1)
        weight = pulse(t, 0, 2.81)
        throat = pulse(t, .55, 1.89) * (.44 + .56*math.sin(21*t + 39*t*t)**6)
        air = pulse(t, 1.84, d-1.84)
        return (.34*weight*jaw(noise) + throat*(.24*tissue(noise) + .19*palate(noise))
                + .19*air*hiss(noise))
    write("hollow", 3.21, hollow)

    # A passing cloud of dry wings. The independent flutter rates diverge
    # as the cloud disperses. Avoid the sharp attacks of warning effects.
    paper, dust = band(474, 184), band(3170, 1076)
    def wings(t, d, rng):
        noise = rng.uniform(-1, 1)
        cluster = pulse(t, 0, d) + .42*pulse(t, .13, 1.06)
        flutter = sum(math.sin(phase*t + speed*t*t)**8 for phase, speed in
                      [(22, 7.8), (34, 3.7), (47, -3.1)])
        return .76 * cluster * (.14 + .86*flutter) * (.27*paper(noise) + .15*dust(noise))
    write("wings", 2.47, wings)


def generate_hunt():
    """Short physical events. No attack, foot, board or splash shares a sample."""
    def impact(t, start, duration):
        x = (t-start)/duration
        return 0.0 if x < 0 else min(1., x*65.)*math.exp(-x*4.8)

    # A bent beam, a first short fibre snap and a fan of falling debris.
    beam, bark, fibre = band(116, 22), band(586, 114), band(3060, 1120)
    def splinter(t, d, rng):
        n = rng.uniform(-1, 1)
        flex = pulse(t, 0, .138)*(.18+.05*math.sin(380*t))
        crack = sum(impact(t, at, .135) for at in [.086, .104, .211, .225, .27, .323])
        chips = sum(impact(t, at, .12) for at in [.44, .481, .492, .595, .627, .82])
        knock = impact(t, .105, .52)+.87*impact(t, .293, .62)+.62*impact(t, .548, .38)
        return (.36*knock*beam(n) + (flex+.21*crack+.067*chips)*bark(n)
                + (.19*crack+.092*chips)*fibre(n))*min(1.,(d-t)*70)
    write("splinter", 1.03, splinter)

    # A displaced film of water, then collapsing bubbles of different radii.
    pool, surface, mist = band(172, 92), band(1040, 460), band(3980, 1380)
    def splash(t, d, rng):
        n = rng.uniform(-1, 1)
        spray = pulse(t, 0, .116)+.59*pulse(t, .06, .166)+.26*pulse(t, .127, .217)
        bubbles = 0.
        for at, pitch in [(.041, 490), (.09, 735), (.132, 1030), (.207, 1260), (.286, 968), (.34, 1480)]:
            x = t-at
            bubbles += impact(t, at, .083)*math.sin(math.tau*pitch*(x+3.1*x*x))
        return .39*pulse(t, 0, .131)*pool(n)+spray*(.24*surface(n)+.16*mist(n))+.11*bubbles
    write("splash", .46, splash)

    # Hollow drags a heavy heel. The Listener samples the room with two
    # asymmetric clicks. Their attack cues remain identifiable in mono.
    heel, chain = band(87, 16), band(1427, 143)
    def drag(t, d, rng):
        n = rng.uniform(-1, 1)
        shiver = .53+.47*math.sin(164*t+7*math.sin(45*t))
        return .53*impact(t, .006, .45)*heel(n)+.19*chain(n)*pulse(t, .06, .54)*shiver
    write("drag", .62, drag)

    shell, claw = band(826, 52), band(2486, 105)
    def locate(t, d, rng):
        n = rng.uniform(-1, 1)
        clicks = impact(t, .008, .151)+.74*impact(t, .128, .18)
        return clicks*(.48*shell(n)+.34*claw(n))
    write("locate", .39, locate)

    wind, throat, saliva = band(162, 46), band(459, 127), band(1837, 396)
    def inhale(t, d, rng):
        n = rng.uniform(-1, 1)
        rasp = .68+.32*math.sin(166*t+80*t*t+2*math.sin(t*35))
        envelope = pulse(t, .004, .63)+.76*pulse(t, .28, .46)
        return envelope*rasp*(.29*wind(n)+.22*throat(n)+.104*saliva(n))
    write("inhale", .79, inhale)

    snap, joint = band(232, 41), band(2157, 493)
    def rattle(t, d, rng):
        n = rng.uniform(-1, 1)
        teeth = sum(impact(t, at, .108) for at in [.01, .146, .261, .359, .446, .514, .568])
        return teeth*(.35*snap(n)+.33*joint(n))+.075*n*pulse(t, .15, .41)
    write("rattle", .71, rattle)

    pressure, cloth, bone = band(100, 25), band(573, 287), band(2823, 812)
    def lunge(t, d, rng):
        n = rng.uniform(-1, 1)
        cut = pulse(t, .01, .205)
        strike = impact(t, .098, .41)
        return (.31*cut*cloth(n)+strike*(.57*pressure(n)+.19*bone(n)))*min(1.,(d-t)*54)
    write("lunge", .59, lunge)

    neon, arc = band(112, 11), band(3300, 716)
    def short(t, d, rng):
        n = rng.uniform(-1, 1)
        spark = impact(t, .015, .18)+.6*impact(t, .099, .12)+.38*impact(t, .27, .19)
        return .36*spark*arc(n)+.34*pulse(t, .02, .38)*neon(n)
    write("short", .52, short)


def generate_steps():
    """Heel, forefoot, sole drag and the short resonances of four surfaces."""
    # The upper and lower areas share the finish of the main floor.
    for key, depth, width, click, grit, drag, toe in [
        ("board", 96, 7, 597, .060, .11, .073),
        ("tile", 181, 24, 2460, .125, .04, .055),
        ("parquet", 143, 13, 930, .085, .08, .066),
        ("flagstone", 82, 31, 1740, .10, .23, .089)
    ]:
        weight = band(depth, width)
        top = band(click, click*.085)
        scuff = band(click*.62, 365)
        def step(t, d, rng):
            n = rng.uniform(-1, 1)
            heel = math.exp(-t*82.)*min(1.,t*660.)
            roll = max(0., t-toe)
            contact = heel + .61*math.exp(-roll*64.)*min(1.,roll*280.)
            rub = pulse(t, toe-.018, .112)*(.7+.3*math.sin(246.*t))
            resonance = weight(n*contact)*.83 + top(n*contact)*.52
            sound = resonance + contact*grit*n + drag*rub*scuff(n)
            return sound*min(1.,(d-t)*12.)
        write(key, .35, step)


def generate_return_plates():
    """Unamplified mechanisms, close enough to hear springs and grit."""
    def impact(t, start, decay):
        age = max(t - start, 0)
        return min(1., age * 1200.) * math.exp(-age * decay)

    # A heavy flywheel slows. The pawl drops into the last tooth.
    bearing, pawl, rim = band(97, 7), band(800, 105), band(444, 5)
    def ratchet(t, d, rng):
        n = rng.uniform(-1, 1)
        teeth = sum(impact(t, at, 91) for at in (.02, .057, .104, .168, .254, .366))
        lock = impact(t, .509, 36)
        rub = .7*pulse(t, 0, .51)
        return (.36*bearing(n*(rub+lock)) + .3*pawl(n*teeth) + .36*rim(n*lock)
                + n*(.11*teeth+.22*lock))*min(1., (d-t)*12.)
    write("ratchet", .95, ratchet)

    # A sticking clock escapement followed by its spring clicking back.
    case, lever, pin = band(217, 14), band(1316, 9), band(3840, 84)
    def escapement(t, d, rng):
        n = rng.uniform(-1, 1)
        tick = impact(t, .023, 82) + .48*impact(t, .071, 132) + .7*impact(t, .304, 90)
        release = impact(t, .218, 48)
        return (.43*case(n*(tick+release)) + .39*lever(n*release) + .37*pin(n*tick)
                + n*(.29*tick+.088*pulse(t, .058, .151)))*min(1., (d-t)*18.)
    write("escapement", .76, escapement)

    # A cracked porcelain button rocks against two pins in a wooden box.
    box, china, crack = band(324, 15), band(1784, 3.8), band(3351, 12)
    def porcelain(t, d, rng):
        n = rng.uniform(-1, 1)
        rock = sum(level*impact(t, at, 103) for level, at in (
            (1., .012), (.74, .22), (.63, .338), (.49, .405), (.28, .45)))
        hinge = n*(pulse(t, 0, .25)+.27*pulse(t, .28, .31))
        return (.32*box(hinge) + .46*china(n*rock) + .43*crack(n*rock)
                + .25*n*rock)*min(1., (d-t)*8.)
    write("porcelain", 1.08, porcelain)

    # A slate slab yields under weight and dislodges smaller fragments.
    mass, edge, grit = band(63, 5), band(245, 24), band(1480, 614)
    def slate(t, d, rng):
        n = rng.uniform(-1, 1)
        land = impact(t, .032, 18)
        slip = pulse(t, .011, .54)*(.62+.16*math.sin(185*t)+.18*math.sin(42*t))
        chips = sum(impact(t, at, 62) for at in (.245, .39, .475, .59, .79))
        return (.52*mass(n*land) + .28*edge(n*(land+slip)) + .165*grit(n*(slip+chips))
                + .135*n*(land+chips))*min(1., (d-t)*7.)
    write("slate", 1.21, slate)


def generate_institution():
    """Resonating steel fittings, worn mechanisms, paper, air and fabric."""
    # Name, seconds, two structural modes, contact bandwidth, tap times and
    # force. The striker excites both modes; its attack carries the material.
    fittings = [
        ("typewheel", .47, 438, 1293, 3800, [(0, .76), (.046, .42), (.122, .94)]),
        ("clamp", .83, 167, 744, 2420, [(0, .55), (.14, .28), (.213, .92), (.238, .47)]),
        ("bridge", 1.53, 61, 336, 1880, [(.014, .5), (.102, .66), (.226, .37), (.37, .82),
                                        (.449, .44), (.537, .67), (.618, .51), (.674, .53), (.82, 1.)]),
        ("shutter", .36, 835, 2300, 4900, [(0, .49), (.027, .88), (.155, .27)]),
        ("stamp", .71, 122, 371, 1460, [(.048, 1.), (.236, .34), (.293, .49)]),
        ("pebble", .92, 616, 1871, 3594, [(.009, .94), (.262, .77), (.425, .55),
                                          (.526, .39), (.592, .3), (.643, .17)]),
        ("probe", .82, 290, 2765, 3287, [(.026, .6), (.106, .9), (.326, .58), (.375, .25)]),
        ("press", .94, 58, 178, 1150, [(.013, .76), (.142, .25), (.197, .98), (.241, .47), (.613, .47)]),
        ("chain", 1.26, 241, 1341, 3298, [(.011, .52), (.081, .68), (.171, .53),
                                            (.244, .54), (.295, .62), (.376, .41), (.408, .92), (.848, .44)]),
        ("reversal", .97, 147, 1040, 3570, [(.012+i**1.45*.029, .93-i*.06) for i in range(10)]),
        ("switchgear", .98, 119, 654, 2811, [(0, .87), (.083, .46), (.136, .72), (.527, .29)]),
    ]
    for name, duration, body_hz, rim_hz, friction_hz, contacts in fittings:
        body = band(body_hz, max(4.0, .034*body_hz))
        rim = band(rim_hz, 6.7 if name in ("chain", "pebble", "probe", "typewheel") else 17.0)
        friction = band(friction_hz, .48*friction_hz)

        def fitting(t, d, rng):
            age = [((t-at), force) for at, force in contacts if 0 <= t-at < .21]
            envelope = sum(g*math.exp(-x*72.)*min(1., x*2240) for x, g in age)
            n = rng.uniform(-1, 1)*envelope
            wear = .18*sum(g*pulse(x, .004, .11) for x, g in age)
            sample = .55*body(n)+.51*rim(n)+.19*friction(n+rng.uniform(-1, 1)*wear)+.146*n
            return math.tanh(sample*1.21)*min(1., (d-t)*24)
        write(name, duration, fitting)

    # Irregular torn edges, air jets and loose clothing. Each action has its
    # own pressure envelope and flutter rate, even at the same playback speed.
    materials = [
        ("paper", .97, 737, 3782, 33, [(0, .238, .53), (.09, .531, .78), (.59, .21, .71)]),
        ("gauze", 1.12, 513, 2556, 62, [(.04, .36, .86), (.29, .137, .4), (.48, .54, .77)]),
        ("witness", 1.95, 243, 2115, 5, [(.002, .84, .71), (.5, .82, .48), (.71, 1.03, .76)]),
        ("iris", .81, 316, 1612, 29, [(.01, .49, .63), (.29, .16, .86), (.44, .31, .54)]),
        ("cinder", 1.21, 95, 1844, 17, [(.0, .137, .95), (.014, .49, .82), (.19, .97, .68)]),
        ("arm", .98, 163, 692, 9, [(.02, .66, .96), (.68, .196, .56)]),
        ("siphon", 1.23, 202, 1802, 41, [(.01, 1.07, .79), (.78, .35, .93)]),
        ("thread", .62, 642, 3730, 74, [(.01, .36, .84), (.225, .063, 1.), (.27, .164, .49)]),
    ]
    for name, duration, hz, hiss, speed, swishes in materials:
        drag = band(hz, hz*.19)
        air = band(hiss, hiss*.38)
        cloth = band(hiss*.47, hiss*.092)

        def rub(t, d, rng):
            env = sum(pulse(t, a, length)*v for a, length, v in swishes)
            rasp = .79+.16*math.cos(math.tau*speed*t*(1+.1*math.sin(11*t)))+.08*math.sin(377*t)
            n = rng.uniform(-1, 1)*env*rasp
            return math.tanh(.39*drag(n)+.19*air(n)+.25*cloth(n))*min(1., (d-t)*18)
        write(name, duration, rub)

    # Steel shutters dragged over a worn wheel, two metres of chain winding
    # into the box. Latch and release have separate, finite transients.
    rail, drum, cage = band(671, 45), band(84, 14), band(1427, 11)
    def hoist(t, d, rng):
        n = rng.uniform(-1, 1)
        lock = pulse(t, 0, .064)+pulse(t, 1.49, .104)
        load = pulse(t, .027, 1.535)**.46
        motion = load*(.67+.27*math.sin(76*t+19*math.sin(3*t))+.15*math.sin(285*t))
        return math.tanh(.286*rail(n*motion)+.52*drum(n*(.68*load+lock))+.32*cage(n*lock)+.16*n*lock)
    write("hoist", 1.66, hoist)

    winding, glass, click = band(171, 13), band(1827, 6), band(3260, 167)
    def capacitor(t, d, rng):
        noise = rng.uniform(-1, 1)
        rack = pulse(t, 0, .41)*(.5+.5*math.sin(75*t+420*t*t))
        snap = pulse(t, .336, .037)+.63*pulse(t, .369, .027)
        return (.36*winding(noise*rack) + .27*glass(noise*snap)
                + .42*click(noise*snap))*min(1., (d-t)*21.)
    write("capacitor", .84, capacitor)

    bearing, stop, friction = band(126, 16), band(626, 13), band(2843, 311)
    def gimbal(t, d, rng):
        n = rng.uniform(-1, 1)
        force = pulse(t, .003, .63)*(.74+.26*math.sin(221*t+9*math.sin(7*t)))
        click = pulse(t, .564, .069)
        return (.32*bearing(n*force)+.35*stop(n*click)+.17*friction(n*(.59*force+click)))*min(1., (d-t)*21.)
    write("gimbal", .85, gimbal)

    chest, glass, mineral = band(73, 4), band(341, 8), band(1527, 170)
    def resonance(t, d, rng):
        air = rng.uniform(-1, 1)
        pressure = pulse(t, 0, .19)+.34*pulse(t, .143, .39)
        return math.tanh(.58*chest(air*pressure)+.34*glass(air*pressure)
                         + .24*mineral(air*pulse(t, 0, .064)))*min(1., (d-t)*6)
    write("resonance", 1.36, resonance)


def generate_ward():
    """Foley synchronized to the visible travel of the receiving machinery."""
    # The palm approaches, contacts wired glass, then drags down the film.
    # An unpitched movement of air precedes the contact at 1.4 seconds.
    duct, pane, wire = band(187, 39), band(386, 8), band(1806, 12)
    hand, smear, skin = band(87, 12), band(796, 98), band(2564, 540)
    def visitor(t, d, rng):
        n = rng.uniform(-1, 1)
        haze = pulse(t, 0, 1.71)+.5*pulse(t, 2.26, 1.23)
        hit = 0.
        for at, force in ((1.317,.24),(1.382,.37),(1.425,.93),(1.463,.16),(1.499,.31)):
            a = t-at
            if a>0:
                hit += force*min(1., a*660)*math.exp(-76*a)
        drag = pulse(t, 1.932, .79)*(.41+.59*math.sin(111*t+18*math.sin(17*t))**4)
        wet = .18*duct(n*haze)+.18*smear(n*drag)+.098*skin(n*(drag+.28*haze))
        glass = .58*pane(n*hit)+.33*wire(n*hit)+.65*hand(n*(hit+.21*drag))
        return math.tanh((wet+glass)*1.41)*min(1., (d-t)*12)
    write("pane", 3.51, visitor)

    # Release the three dogs, retract the plate and hit the upper stop.
    lift, rail = band(57, 8), band(329, 15)
    pins, grit = band(692, 20), band(3579, 421)
    def tumbler(t, d, rng):
        n = rng.uniform(-1, 1)
        impacts = sum(k*pulse(t, at, .057) for at, k in
                      ((.035,.66),(.186,.47),(.247,.34),(.362,.84),(1.606,1.),(1.686,.39)))
        speed = pulse(t, .39, 1.24)**.59
        grind = speed*(.42+.58*math.sin(84*t+14*math.sin(t*5))**4)
        force = impacts+.24*grind
        return math.tanh(.51*lift(n*(force+.47*speed))+.39*rail(n*force)
                         +.29*pins(n*impacts)+.13*grit(n*(.38*impacts+grind)))*min(1.,(d-t)*9)
    write("tumbler",2.01,tumbler)

    # A charged chamber displaces air. Small bubbles become shorter as the
    # brass float rises. A final ring comes from the stem hitting its stop.
    air, siphon = band(5202, 1730), band(483, 211)
    stop, stem = band(192, 21), band(2108, 11)
    bubbles = [(.027+i*.041+math.sin(4*i)*.011, 510+43*i+310*math.sin(i*1.35)) for i in range(14)]
    def float_stop(t, d, rng):
        n = rng.uniform(-1, 1)
        pressure = pulse(t, .012, .621)
        bubble = 0.
        for start, freq in bubbles:
            a = t-start
            if 0.<a<.091:
                bubble += math.sin(math.tau*a*freq*(1.+a*2.9))*min(a*460.,1.)*math.exp(-56*a)
        impact = pulse(t,.6,.046)+.37*pulse(t,.672,.027)
        return (.096*air(n*pressure)+.105*pressure*bubble+.24*siphon(n*pressure)
                +.42*stop(n*impact)+.31*stem(n*impact))*min(1.,(d-t)*19)
    write("float", .982, float_stop)

    wood, leather, valve = band(333,32), band(1308,286), band(3153,793)
    def treadle(t, d, rng):
        n = rng.uniform(-1,1)
        attack = pulse(t,0,.043)+.21*pulse(t,.047,.021)
        exhaust = pulse(t,.027,.175)
        return (.41*wood(n*attack)+.27*leather(n*attack)+.12*valve(n*exhaust))*min(1.,(d-t)*41)
    write("treadle", .25, treadle)

    pin, axle, stop = band(2863,68), band(158,14), band(596,17)
    def pawl(t, d, rng):
        n = rng.uniform(-1,1)
        click = pulse(t,.002,.023)+.33*pulse(t,.045,.02)
        load = pulse(t,.087,.07)+.57*pulse(t,.174,.031)
        return (.34*pin(n*click)+.49*axle(n*load)+.35*stop(n*(load+.32*click)))*min(1.,(d-t)*21)
    write("pawl", .461, pawl)


def generate_whispers():
    """The carrier alone hears stress cracks. The room hears the strike."""
    # Dry irregular impacts, small glass fragments and a low scrape. The
    # last tick ends within the carrier's 1.2 second grace period.
    jar, grit, rim = band(651, 19), band(2384, 420), band(3265, 65)
    def crazing(t, d, rng):
        n = rng.uniform(-1, 1)
        hits = 0.
        for at, force in ((0., .72), (.058, .4), (.089, .25), (.272, .83),
                          (.377, .47), (.401, .21), (.512, .16)):
            x = t - at
            if x > 0.:
                hits += force * min(1., x*1340)*math.exp(-87*x)
        rub = .25*pulse(t, .062, .218) + .18*pulse(t, .34, .29)
        return (.58*jar(n*(rub+hits)) + .29*rim(n*hits)
                + .19*grit(n*(.43*hits+rub)))*min(1., (d-t)*32)
    write("crazing", .755, crazing)

    # A sprung hammer strikes a hollow steel receiver. Inharmonic noise
    # resonators ring out over a displaced rush of air and the return catch.
    iron, hoop, slag = band(176, 6), band(419, 3.2), band(1289, 8)
    air, hammer, bolt = band(93, 18), band(687, 112), band(3046, 490)
    def clapper(t, d, rng):
        n = rng.uniform(-1., 1.)
        impact = pulse(t, .013, .056) + .34*pulse(t, .086, .061)
        flip = pulse(t, .391, .037) + .41*pulse(t, .466, .06)
        surge = pulse(t, .031, 1.18)*(.84+.16*math.cos(38*t))
        ring = .81*iron(n*impact) + .61*hoop(n*impact) + .35*slag(n*impact)
        thud = .36*hammer(n*(impact+.27*flip)) + .18*bolt(n*flip)
        return .78*math.tanh(ring + thud + .31*air(n*surge))*min(1., (d-t)*9)
    write("clapper", 2.317, clapper)


def generate_register():
    """A reverse intake through a reed, cut short by an off-centre stamp."""
    mouth, body, lint = band(619, 138), band(254, 17), band(2371, 718)
    nick, foot = band(1326, 12), band(132, 21)
    def counterfeit(t, d, rng):
        n = rng.uniform(-1., 1.)
        reverse = pulse(d-t, .206, .475)**.64
        contact = pulse(t, .476, .036) + .36*pulse(t, .532, .041)
        rattle = .79 + .18*math.sin(163*t) + .03*math.sin(881*t)
        rasp = .33*mouth(n*reverse*rattle) + .22*lint(n*reverse**2)
        hit = .43*body(n*contact) + .29*nick(n*contact) + .49*foot(n*(contact+.3*reverse))
        return .88*math.tanh(rasp+hit)*min(1., (d-t)*29)
    write("counterfeit", .689, counterfeit)


def generate_relay():
    """Friction at a brass dog and the twenty overlapping steel strips."""
    dog, tooth, chain = band(191, 8), band(634, 31), band(2216, 197)
    glove, axle = band(1418, 553), band(93, 18)
    def clutch(t, d, rng):
        n = rng.uniform(-1., 1.)
        impact = (pulse(t, .003, .043)+.39*pulse(t, .049, .029)
                  +.88*pulse(t, .312, .044)+.21*pulse(t, .431, .039))
        slip = pulse(t, .026, .287)
        grind = .64 + .36*math.sin(606*t-518*t*t)
        rattle = .47*dog(n*impact) + .36*tooth(n*impact)
        friction = .22*glove(n*slip) + .23*chain(n*(impact+.54*slip*grind))
        return .84*math.tanh(friction+rattle+.36*axle(n*(impact+.34*slip)))*min(1., (d-t)*24)
    write("clutch", .726, clutch)

    # Blade timings follow the inverse of the controller's smoothstep.
    # Narrow double strikes drift together at mid-travel and fan out at rest.
    blades = []
    for i in range(20):
        u = (i+.51)/20
        blades.append(.55*(.5-math.sin(math.asin(1-2*u)/3)))
    rod, sheet, motor = band(239, 31), band(918, 103), band(112, 16)
    metal, slide, knock = band(2796, 452), band(550, 185), band(153, 10)
    def blind(t, d, rng):
        n = rng.uniform(-1., 1.)
        touches = 0.
        for at in blades:
            if at<t<at+.032:
                x = t-at
                touches += pulse(x, 0., .011) + .44*pulse(x, .014, .018)
        running = pulse(t, .001, .551)**.38
        halt = .33*pulse(t, .004, .031) + pulse(t,.548,.045)+.21*pulse(t,.607,.029)
        ribs = .29*sheet(n*touches)+.128*metal(n*touches)+.22*rod(n*touches)
        roll = .26*motor(n*running)+.14*slide(n*running)
        return .88*math.tanh(roll+ribs+.61*knock(n*halt))*min(1., (d-t)*21)
    write("blind", .892, blind)


def generate_lamps():
    """Dry steel, hot vapour, and a single involuntary breath in the cold."""
    collar, china, link = band(472, 27), band(2117, 42), band(1047, 63)
    scrape, iron = band(1842, 770), band(167, 14)
    def uncouple(t, d, rng):
        n = rng.uniform(-1., 1.)
        knocks = pulse(t, .002, .046)+.46*pulse(t, .071, .032)+.19*pulse(t, .204, .028)
        bail = pulse(t, .194, .02)+.52*pulse(t, .222, .024)+.34*pulse(t, .272, .015)
        pull = pulse(t, .035, .191)*(.48+.52*math.sin(113*t+67*t*t)**2)
        return (.36*iron(n*knocks)+.42*collar(n*(knocks+.18*pull))+.16*scrape(n*pull)
                +.23*link(n*bail)+.13*china(n*(bail+.53*knocks)))*min(1., (d-t)*12.)
    write("uncouple", .591, uncouple)

    release, bolt, flame = band(1190, 248), band(233, 26), band(127, 92)
    hiss, latch, rush = band(3923, 966), band(2612, 138), band(334, 262)
    def kindle(t, d, rng):
        noise = rng.uniform(-1., 1.)
        click = pulse(t, .011, .032)+.63*pulse(t, .09, .022)+.41*pulse(t, .147, .021)
        gas = pulse(t, .1, .34)+.18*pulse(t, .442, d-.46)
        ignition = pulse(t, .233, .249)
        draw = pulse(t, .22, d-.26)
        flicker = .66+.09*math.sin(72*t)+.18*math.sin(43*t)+.11*math.sin(99*t)
        clank = .36*bolt(noise*click)+.1*latch(noise*click)
        burn = .43*flame(noise*(ignition+.39*draw))+.27*rush(noise*draw*flicker)
        return (clank+.126*hiss(noise*gas)+.21*release(noise*gas)+burn)*min(1., (d-t)*15.)
    write("kindle", 1.76, kindle)

    body, nose, lips = band(361, 132), band(750, 189), band(1938, 513)
    teeth, rasp = band(2601, 295), band(3894, 1741)
    def shiver(t, d, rng):
        n = rng.uniform(-1., 1.)
        chatter = pulse(t, .169, .014)+.77*pulse(t, .237, .017)+.63*pulse(t, .323, .021)
        pull = pulse(t, .003, .186)+.75*pulse(t, .195, .061)+.51*pulse(t, .265, .081)
        tremor = .57+.43*math.sin(69*t-13*t*t+.4)**2
        breath = pulse(t, .352, d-.357)*tremor
        air = (.24*body(n*breath)+.26*nose(n*(breath+.43*pull))
               +.19*lips(n*(pull+.31*breath))+.087*rasp(n*(pull+.2*breath)))
        return 1.36*(air+.16*teeth(n*chatter))*min(1., (d-t)*22.)
    write("shiver", 1.273, shiver)


def generate_rigging():
    """Short chalk drag, hemp giving way and a heavy load in two guides."""
    nip, drag, powder = band(1876, 212), band(872, 466), band(4940, 1520)
    def chalk(t, d, rng):
        contact = pulse(t, 0, .043)+.43*pulse(t, .14, .033)
        strokes = pulse(t, .029, .116)+.85*pulse(t, .157, .212)
        n = rng.uniform(-1., 1.)
        rasp = n*strokes*(.71+.28*math.sin(161*t+778*t*t))
        return .21*nip(n*contact+.2*rasp)+.29*drag(rasp)+.24*powder(rasp)
    write("chalk", .412, chalk)

    blade, pivot, fibres = band(2123, 73), band(331, 41), band(3224, 1026)
    arm, hemp = band(692, 38), band(913, 490)
    def shears(t, d, rng):
        n = rng.uniform(-1., 1.)
        bunch = pulse(t, .012, .064)+.63*pulse(t, .069, .05)
        snap = pulse(t, .078, .019)+.44*pulse(t, .129, .028)
        stroking = pulse(t, .095, .235)*(.77+.21*math.sin(583*t*t))
        rattle = .38*pivot(n*snap)+.27*arm(n*(snap+.49*bunch))
        return (.36*hemp(n*bunch)+.26*fibres(n*stroking)+.24*blade(n*(snap+.29*stroking))
                +rattle)*min(1., (d-t)*24)
    write("shears", .547, shears)

    # The trip runs from 4 to 94 percent of the 710 ms travel. Ring down
    # after contact. A slack loop taps the rail twice after the hard stop.
    rail, shoe, floor = band(642, 22), band(148, 14), band(76, 8)
    pulley, strain, bell = band(1388, 217), band(433, 148), band(948, 37)
    teeth = [.71*(.04+.9*(.5-math.sin(math.asin(1-2*(i+.5)/12)/3))) for i in range(12)]
    def carriage(t, d, rng):
        n = rng.uniform(-1., 1.)
        chain = sum(pulse(t, event, .022) for event in teeth)
        tension = pulse(t, .022, .65)
        land = pulse(t, .637, .064)+.39*pulse(t, .696, .047)
        play = .44*pulse(t, .784, .031)+.27*pulse(t, .928, .025)
        wheel = .18*rail(n*chain)+.26*strain(n*tension)+.11*pulley(n*(chain+tension))
        bang = .56*floor(n*land)+.36*shoe(n*(play+land))+.18*bell(n*(play+land))
        return .87*math.tanh(wheel+bang)*min(1., (d-t)*16.)
    write("carriage", 1.27, carriage)

    tube, brass, latch = band(286, 6), band(1938, 83), band(548, 41)
    spring, seat = band(3611, 362), band(126, 53)
    def jolt(t, d, rng):
        n = rng.uniform(-1., 1.)
        strike = pulse(t, .007, .063)+.87*pulse(t, .138, .076)+.54*pulse(t, .289, .049)
        rebound = pulse(t, .049, .086)+.76*pulse(t, .189, .051)+.45*pulse(t, .397, .082)
        ring = .42*tube(n*strike)+.22*brass(n*rebound)+.33*latch(n*strike)
        return (.33*seat(n*strike)+.135*spring(n*rebound)+ring)*min(1., (d-t)*11.)
    write("jolt", .914, jolt)


def generate_bells():
    """Four struck castings. Excite split non-harmonic modes, then damp the
    metal at the rim for the felt versions. Each file contains one impact."""
    for name, fundamental, lip, split, weight in (
            ("crown", 213.8, 2.67, 1.18, 1.05), ("spire", 384.1, 3.28, 4.77, .77),
            ("halo", 299.0, 2.85, 2.94, .94), ("vessel", 165.3, 2.43, .95, 1.23)):
        modes = ((.518, .072, 1.3), (1, .196, 1.88), (1.194, .118, 2.67),
                 (1.972, .109, 2.8), (lip, .093, 3.77), (4.356, .053, 6.35),
                 (5.723, .048, 8.82), (7.945, .036, 11.6), (11.325, .028, 17.9))
        for felt in (False, True):
            def hit(t, d, rng):
                phase = math.tau*t
                wood = .188*math.sin(phase*111/weight)*math.exp(-72*t)
                grain = rng.uniform(-.135, .135)*math.exp(-153*t)
                metal = 0.
                for ratio, gain, rate in modes:
                    ring = phase*ratio*fundamental
                    beating = .69*math.sin(ring)+.31*math.sin(ring+phase*split*ratio)
                    decay = rate/weight + (10+ratio*2.7 if felt else 0)
                    metal += gain*math.exp(-decay*t)*beating
                return min(1., t*1150, (d-t)*12)*(wood+grain+metal)
            write(name+("_felt" if felt else ""), .47 if felt else 2.48*weight, hit)

    def buckle(t, d, rng):
        v = 0.
        for start, freq, gain in ((0., 481, .17), (.056, 372, .18), (.142, 106, .36)):
            x = t-start
            if x>0:
                v += gain*math.exp(-37*x)*(math.sin(math.tau*freq*x)+rng.uniform(-.77, .77))
        return v*min(1., t*892, (d-t)*47)
    write("buckle", .363, buckle)

    def runner(t, d, rng):
        u = t/d
        lift = math.sin(math.pi*u)
        skid = .052*math.sin(731*t+177*u*lift)+.082*math.sin(1297*t+494*lift)
        rail = .077*math.sin(math.tau*37*t)+rng.uniform(-.126, .126)
        rumble = (.69+.31*math.sin(67*t-21*lift))*rail
        clank = 0.
        for start in (.013, .127, .411, .735, .988, 1.176, 1.31):
            x = t-start
            if x>0:
                clank += .29*math.exp(-37*x)*(math.sin(319*x)+.43*math.sin(1657*x))
        return ((skid+rumble)*lift+clank)*min(1., (d-t)*29)
    write("runner", 1.526, runner)


def generate_clock():
    """Clock Room. Dry lever, differential teeth, locking dog and a backset."""
    def ratchet(name, duration, contacts, strike, slide):
        contact = list(contacts)
        metal = band(strike*7.32, 127.)
        rasp = band(472., 172.)
        def frame(t, d, rng):
            energy = 0.
            value = 0.
            for start, weight in contact:
                dt = t-start
                if dt<0. or dt>.38:
                    continue
                excitation = weight*math.exp(-44*dt)
                energy += excitation
                phase = math.tau*strike*dt
                value += excitation*(.26*math.sin(phase)+.121*math.sin(phase*3.23))
                value += .053*weight*math.exp(-14*dt)*math.sin(phase*1.76)
            noise = rng.uniform(-1.,1.)
            grit = .21*energy*metal(noise)+slide*math.sin(math.pi*t/d)**2*rasp(noise)
            return min(1.,t*900,(d-t)*92)*(grit+value)
        write(name,duration,frame)

    ratchet("winder",.53,[(0.,.55),(.072,.26),(.14,.37),(.23,.52),(.27,.96)],123.,.114)
    ratchet("meshing",.753,[(.079+j*.077,.69-.05*j) for j in range(6)],263.,.145)
    ratchet("dog",.382,[(0.,.37),(.094,1.12),(.119,.69)],91.5,.076)
    ratchet("backset",1.24,[(.021,.76)]+[(.141+.031*j+.00074*j*j,.29+.012*j)
                                       for j in range(17)]+[(1.017,1.04)],163.,.143)


def generate_vigil():
    """Pitch pot, smothered wick, cracked porcelain, drapes and approaching feet."""
    def fire(name, d, dying):
        spit = band(3911.,1192.)
        wind = band(494.,236.)
        throat = band(102.,26.)
        def frame(t, total, rng):
            env = min(1.,t*55.) * math.exp(-t*(5. if dying else 2.8))
            noise = rng.uniform(-1.,1.)
            lift = pulse(t,0.,.66) if dying else pulse(t,0.,.21)
            air = .45*wind(noise)+.32*throat(noise)
            grains = spit(noise)
            crack = (rng.uniform(.01,1.)**12)*(.47 if not dying else .06)
            return min(1.,(total-t)*16)*(env*(air+grains*crack)+.38*lift*air)
        write(name,d,frame)
    fire("flint",.96,False)
    fire("snuff",1.14,True)

    scrape = band(2330.,632.)
    def pottery(t,d,rng):
        body = 0.
        for start, weight in ((0.,.46),(.074,.86),(.093,.31)):
            dt = t-start
            if dt>=0.:
                for hz,gain,decay in ((392.,.18,13.),(983.,.224,17.),(2171.,.112,29.),(4066.,.071,46.)):
                    body += weight*gain*math.exp(-dt*decay)*math.sin(dt*math.tau*hz)
        return min(1.,t*600.,(d-t)*30.)*(body+.14*scrape(rng.uniform(-1.,1.))*pulse(t,0.,.12))
    write("potsherd",.58,pottery)

    cloth, ring, grit = band(347.,217.), band(1713.,201.), band(2892.,991.)
    def clothrail(t,d,rng):
        force = pulse(t,.02,1.813)
        noise = rng.uniform(-1.,1.)
        fold = .34+.21*math.cos(47*t+math.sin(13*t))
        clink = max(0.,math.cos(29.*t-1.42*t*t))**12
        return force*(fold*cloth(noise)+.089*grit(noise)+.28*clink*ring(noise))
    write("drape",1.96,clothrail)

    palm, shoe, breath = band(84.,23.), band(261.,92.), band(846.,194.)
    def tread(t,d,rng):
        noise = rng.uniform(-1.,1.)
        sole = .53*palm(noise)+.24*shoe(noise)
        wind = .36*breath(noise)
        taps = sum(pulse(t,x,.142) for x in (.035,.613,1.19))
        return .72*sole*taps+wind*sum(pulse(t,x,.423) for x in (.019,.69,1.25))
    write("shuffle",1.75,tread)


def generate_property():
    """Slats folding into a case, a loose ticket, fired clay and a sprung catch."""
    def drawer(name, contacts, duration, weight, steel):
        frame = band(191.*weight,63.)
        plate = band(611.*weight,71.)
        teeth = band(1643.*weight,122.)
        drag = band(964.,203.)

        def knock(t,d,rng):
            noise = rng.uniform(-1.,1.)
            drive = 0.
            for start,strength in contacts:
                if start<=t<start+.141:
                    dt = t-start
                    drive += strength*math.exp(-57.*dt)*min(1.,dt*918.)
            charge = drive*noise
            scrape = pulse(t,.015,d*.715)*drag(noise)
            low = .54*frame(charge)+.31*plate(charge)
            high = .28*teeth(charge)+.128*scrape
            return min(1.,(d-t)*119.)*(low+steel*high)
        write(name,duration,knock)

    drawer("filecase",[(.01,1.),(.061,.34),(.127,.46),(.176,.71),
                       (.238,.6),(.297,.92),(.332,.37)],.62,.819,1.3)
    drawer("vice",[(.01,.36),(.056,.41),(.162,1.17),(.189,.71)],.46,.63,1.03)
    drawer("return_spring",[(.001,.82),(.036,.58),(.114,.94),(.231,.52),
                            (.31,.33),(.378,.28)],.594,1.31,1.6)
    drawer("exchange",[(.012,.91)]+[(.141+i*.085,.44) for i in range(9)]
           +[(.974,.97),(1.026,.62)],1.32,.835,1.22)
    fiber, snap = band(2451.,785.), band(486.,173.)
    def note(t,d,rng):
        x = rng.uniform(-1.,1.)
        return .39*snap(x)*pulse(t,.137,.064)+.29*fiber(x)*(pulse(t,.009,.103)+pulse(t,.126,.112))
    write("slip",.269,note)


def generate_intake():
    """Warn with a cracked iron striker. Follow with a cable run and settling leaf."""
    rim, soundbox = band(1573.,319.), band(370.,49.)
    def alarm(t,d,rng):
        x = rng.uniform(-1.,1.)
        total = 0.
        for at,amp in ((.01,1.),(.57,.78)):
            u = t-at
            if u<0.:
                continue
            body = sum(math.sin(u*math.tau*f)*k*math.exp(-u*r) for f,k,r in
                       ((305.,.25,4.8),(311.,.187,4.7),(762.,.13,7.1),(1620.,.08,14.)))
            total += amp*min(1.,u*792.)*(body+(.52*rim(x)+.4*soundbox(x))*math.exp(-u*53.))
        return min(1.,(d-t)*29.)*total
    write("intake",1.58,alarm)

    floor, frame, axle, shave = band(92.,31.), band(237.,81.), band(650.,153.), band(3030.,776.)
    def descend(t,d,rng):
        x = rng.uniform(-1.,1.)
        pull = pulse(t,.01,.867)
        strike = sum(k*pulse(t,s,w) for s,w,k in
                     ((.001,.054,.64),(.07,.1,.38),(.803,.09,1.),(.919,.072,.44),(.995,.029,.21)))
        wheel = (.7+.28*math.sin(57.*t+38.*t*t))*pull
        drive = x*(.6*wheel+strike)
        bass = .68*floor(drive)+.51*frame(drive)
        tail = math.sin(math.tau*66.*t)*math.exp(-max(0.,t-.86)*12.) if t>.86 else 0.
        return .5*bass+.24*axle(drive)+.1*shave(x*wheel)+.28*tail
    write("portcullis",1.45,descend)


def generate_masks():
    """Leather strap, a hairline fracture, and air through a porcelain throat."""
    pad, cotton, clasp = band(213.,81.), band(1335.,713.), band(1932.,154.)
    def fit(t,d,rng):
        x = rng.uniform(-1.,1.)
        rasp = pulse(t,.02,.319)*(.7+.24*math.sin(11.*t+.46*math.sin(t*56)))
        tap = pulse(t,.293,.04)+.42*pulse(t,.36,.034)
        return .43*pad(x*(tap+.54*rasp))+.19*cotton(x*rasp)+.38*clasp(x*tap)
    write("strap",.62,fit)

    chip, flesh, ring = band(4477.,295.), band(371.,97.), band(1434.,51.)
    def fracture(t,d,rng):
        x = rng.uniform(-1.,1.)
        taps = sum(k*pulse(t,s,w) for s,w,k in
                   ((.012,.03,.7),(.079,.026,.56),(.236,.028,.79),(.305,.033,1.),(.337,.023,.34),(.51,.016,.3)))
        creak = pulse(t,.028,.5)*(.5+.34*math.sin(69.*t))
        return .18*chip(x*taps)+.45*ring(x*taps)+.27*flesh(x*(taps+creak))
    write("craquelure",.826,fracture)

    low, air, teeth = band(171.,39.), band(798.,173.), band(2125.,389.)
    def throat(t,d,rng):
        x = rng.uniform(-1.,1.)
        pressure = pulse(t,.02,1.076)+.28*pulse(t,.89,.49)
        flutter = .7+.083*math.sin(119.*t)+.19*math.sin(13.*t+7.*t*t)
        damp = .6*low(x)+.31*air(x)+.08*teeth(x)
        return pressure*flutter*damp
    write("throat",1.446,throat)


def generate_towing():
    """The loom's pawl, line under load, a fast recovery and a lateral reed."""
    thumb, pine, lug = band(213.,61.), band(427.,138.), band(1788.,209.)
    def dog(t,d,rng):
        x = rng.uniform(-1.,1.)
        force = sum(k*pulse(t,s,w) for s,w,k in
                    ((.003,.064,.53),(.076,.043,.4),(.126,.018,.27),(.183,.092,1.)))
        return .63*thumb(x*force)+.32*pine(x*force)+.22*lug(x*(force+.29*pulse(t,.05,.13)))
    write("towpin",.462,dog)

    cord, throat, squeak = band(284.,71.), band(877.,84.), band(2968.,508.)
    def stretch(t,d,rng):
        x = rng.uniform(-1.,1.)
        strain = pulse(t,.003,.813)*(.63+.27*math.sin(111.*t+38.*t*t))
        # Splintering strand, easing at the release.
        scrape = .07*math.sin(math.tau*(268.*t+67.*t*t+2.*math.sin(13.*t)))
        return strain*(.52*cord(x)+.37*throat(x)+.09*squeak(x)+scrape)
    write("twist",.885,stretch)

    drum, rim, chain = band(123.,29.), band(496.,105.), band(2030.,514.)
    def ratchet(t,d,rng):
        x = rng.uniform(-1.,1.)
        moving = pulse(t,.0,1.36)
        tick = (1.-((t*12.+.57*t*t)%1.))**5
        drive = x*(.25+.75*tick)*moving
        return .53*drum(drive)+.21*rim(drive)+.17*chain(drive)
    write("haulback",1.48,ratchet)

    lower, carriage, steel = band(89.,32.), band(261.,46.), band(1891.,939.)
    def rush(t,d,rng):
        x = rng.uniform(-1.,1.)
        hiss = pulse(t,.078,d-.121)
        rasp = 1.-.26*math.sin(math.tau*t*27.4)
        weight = x*(hiss+.55*pulse(t,.004,.15))
        return .65*lower(weight)+.44*carriage(weight)+.12*steel(x*hiss*rasp)
    write("shuttle",1.36,rush)


def generate_silvering():
    '''Fingernail on glass, lead sash, a warning knock and an impossible breath.'''
    nail, joint, grit = band(1877.,163.), band(319.,81.), band(4022.,595.)
    def groove(t,d,rng):
        x = rng.uniform(-1.,1.)
        effort = pulse(t,.032,.258)*(.89+.19*math.sin(306.*t))
        return .39*nail(x*effort)+.53*joint(x*(pulse(t,.0,.036)+.32*pulse(t,.31,.043)))+.11*grit(x*effort)
    write("groove",.398,groove)

    weight, rope, slot = band(83.,21.), band(585.,87.), band(1049.,551.)
    def lift(t,d,rng):
        x = rng.uniform(-1.,1.)
        slide = x*pulse(t,.05,1.)*(.75+.21*math.cos(139.*t-38.*t*t))
        clunk = x*(.8*pulse(t,.0,.101)+pulse(t,1.016,.134))
        return .88*weight(clunk+.38*slide)+.31*rope(slide)+.12*slot(slide+clunk)
    write("sash",1.341,lift)

    glass, tinkle, wood = band(746.,27.), band(1344.,13.), band(187.,42.)
    def knuckle(t,d,rng):
        x = rng.uniform(-1.,1.)
        hit = x*(pulse(t,.0,.041)+.56*pulse(t,.18,.062)+.93*pulse(t,.296,.071))
        return .53*glass(hit)+.12*tinkle(hit)+.81*wood(hit)
    write("knuckle",.682,knuckle)

    cavity, sibilant, air = band(236.,42.), band(2142.,686.), band(845.,195.)
    def hollowness(t,d,rng):
        x = rng.uniform(-1.,1.)
        drag = pulse(t,.0,1.173)*(1.-.26*math.sin(57.*t-22.*t*t))
        return .55*cavity(x*drag)+.16*sibilant(x*pulse(t,.27,.68))+.34*air(x*drag)
    write("double",1.363,hollowness)

def generate_precipitation():
    '''Seamless open-air wash plus a resonant impact inside a metal scupper.'''
    wind, hiss, sheet = band(187.,165.), band(3701.,2116.), band(1335.,841.)
    rng = random.Random(43912)
    total, join = 6*RATE, RATE//2
    bed = []
    for frame in range(total+join):
        x = rng.uniform(-1.,1.)
        force = .69+.109*math.sin(3.*frame/RATE)+.076*math.cos(7.5*frame/RATE)
        bed.append(force*(.17*wind(x)+.29*sheet(x)+.17*hiss(x)))
    for i in range(923):
        start = rng.randrange(0,len(bed)-780)
        tone = rng.uniform(736.,5639.)*math.tau/RATE
        drop = rng.uniform(.018,.138)
        for j in range(771):
            bed[start+j] += drop*math.sin(tone*j)*math.exp(-j*.0098)*min(1.,j*.27)
    for i in range(join):
        phase = .5*math.pi*i/join
        bed[total+i] = math.cos(phase)*bed[total+i]+math.sin(phase)*bed[i]
    write("squall",6.,lambda t,d,r: bed[join+round(t*RATE)])

    pipe, knee, spray = band(338.,35.), band(873.,71.), band(2279.,1184.)
    def release(t,d,rng):
        x = rng.uniform(-1.,1.)
        burst = sum(g*pulse(t,s,w) for s,w,g in (
            (.01,.117,.24),(.22,.072,.46),(.293,.063,.39),(.49,.374,1.),(.86,.119,.75),(1.33,.174,.47)))
        pressure = pulse(t,.011,1.52)
        return .39*pipe(x*burst)+.21*knee(x*burst)+.17*spray(x*pressure)
    write("gutter",1.723,release)

def generate_weighbridge():
    '''Lead on timber or a cracked resonator. A chain drive below.'''
    def sounding(hollow):
        floor, skirt = band(157. if hollow else 376.,39.), band(1335.,142.)
        air, iron = band(331.,9.), band(854.,23.)
        def impact(t,d,rng):
            weight = rng.uniform(-1.,1.)
            hit = weight*(pulse(t,.0,.057)+.42*pulse(t,.111,.032))
            late = weight*(pulse(t,.245,.097)+.45*pulse(t,.38,.06)) if hollow else 0.
            return .81*floor(hit+late)+.29*skirt(hit)+.72*air(late)+.21*iron(hit)
        return impact
    write("plumb",.39,sounding(False))
    write("void_knock",.785,sounding(True))

    stress, skin, grit = band(119.,42.), band(761.,46.), band(3121.,356.)
    def bending(t,d,rng):
        x = rng.uniform(-1.,1.)
        splits = x*(pulse(t,.004,.046)+.44*pulse(t,.23,.055)+.8*pulse(t,.48,.068)+pulse(t,.68,.054))
        strain = x*pulse(t,.09,.63)*(.76+.21*math.cos(257.*t-39.*t*t))
        return .95*stress(splits+strain)+.32*skin(splits+.41*strain)+.33*grit(splits)
    write("buckling",.798,bending)

    boot, hit, shower = band(82.,21.), band(337.,55.), band(2195.,598.)
    def shear(t,d,rng):
        x = rng.uniform(-1.,1.)
        plates = x*(pulse(t,.0,.123)+.63*pulse(t,.242,.11)+pulse(t,.578,.163))
        scatter = x*(pulse(t,.014,.243)+.53*pulse(t,.405,.664))
        return .92*boot(plates)+.43*hit(plates+.41*scatter)+.16*shower(scatter)
    write("span_fall",1.17,shear)

    pin, catch = band(296.,41.), band(1929.,129.)
    def tooth(t,d,rng):
        x = rng.uniform(-1.,1.)
        click = x*(pulse(t,.0,.036)+.81*pulse(t,.08,.048))
        return .68*pin(click)+.29*catch(click)
    write("detent",.27,tooth)

    wheel, rope, teeth = band(88.,25.), band(251.,63.), band(1543.,321.)
    def chain(t,d,rng):
        x = rng.uniform(-1.,1.)
        pull = x*pulse(t,.005,d-.16)
        beat = (t*8.+1.31*math.sin(3.21*t))%1.
        cogs = pulse(beat,.0,.36)*pulse(t,.0,d-.1)*x
        return wheel(.8*pull+.56*cogs)+.57*rope(cogs)+.18*teeth(pull+cogs)
    write("reel",1.49,chain)

    rim, bar, blow = band(1090.,6.), band(783.,14.), band(472.,55.)
    def gong(t,d,rng):
        tap = rng.uniform(-1.,1.)*(pulse(t,.0,.089)+.8*pulse(t,.3,.091)+pulse(t,.61,.087))
        return .81*rim(tap)+.77*bar(tap)+.54*blow(tap)
    write("span_call",1.15,gong)

def generate_gallery():
    '''Pressure, moving felt, wired glass and two different acoustic edges.'''
    cone, edge, air = band(73.,16.), band(367.,48.), band(911.,456.)
    def pressure(t,d,rng):
        x = rng.uniform(-1.,1.)
        blast = x*(pulse(t,.0,.235)+.88*pulse(t,.297,.222))
        swell = x*pulse(t,.213,.746)*(.67-.36*math.cos(47.*t*t))
        return cone(.93*blast+.42*swell)+.38*edge(blast)+.19*air(swell)
    write("pressure",1.073,pressure)

    body, wire = band(134.,23.), band(647.,97.)
    def wake(t,d,rng):
        x = rng.uniform(-1.,1.)
        pull = x*pulse(t,.0,d-.06)*(.59+.34*math.sin(129.*t))
        return .7*body(pull)+.32*wire(pull)
    write("resonator",.713,wake)

    double, mist = band(211.,24.), band(1459.,308.)
    def hollow(t,d,rng):
        x = rng.uniform(-1.,1.)*pulse(t,.0,.738)
        return double(.76*x)+.13*mist(x*(.74+.23*math.cos(261.*t)))
    write("undertow",.87,hollow)

    slide, wind, catch = band(151.,51.), band(629.,159.), band(1166.,74.)
    def cloth(t,d,rng):
        x = rng.uniform(-1.,1.)
        pull = x*pulse(t,.006,.48)
        stop = x*(pulse(t,.01,.063)+pulse(t,.418,.058))
        return .65*slide(pull)+.17*wind(pull)+.39*catch(stop)
    write("baffle",.587,cloth)

    tick, moan, edge = band(3141.,256.), band(769.,29.), band(1246.,36.)
    def rack(t,d,rng):
        x = rng.uniform(-1.,1.)
        crack = x*(pulse(t,.0,.049)+pulse(t,.214,.026)+.64*pulse(t,.256,.031)+.58*pulse(t,.649,.054))
        hum = x*pulse(t,.09,.897)*(.81+.19*math.cos(168.*t))
        return .41*tick(crack)+.38*moan(hum)+.41*edge(crack+.21*hum)
    write("strain_glass",1.094,rack)

    pop, bits, litter, chink = band(258.,58.), band(2321.,756.), band(4187.,1160.), band(3351.,36.)
    def scatter(t,d,rng):
        x = rng.uniform(-1.,1.)
        hit = x*pulse(t,.0,.097)
        shower = x*(pulse(t,.019,.296)+.4*pulse(t,.262,.567))
        spray = x*(pulse(t,.146,.043)+pulse(t,.49,.032)+pulse(t,.753,.061))
        return .96*pop(hit)+.43*bits(shower+.74*hit)+.29*litter(shower)+.36*chink(spray)
    write("scatter_glass",.95,scatter)

    pin, rail, motor = band(621.,59.), band(121.,29.), band(382.,86.)
    def stop(t,d,rng):
        x = rng.uniform(-1.,1.)
        thud = x*(pulse(t,.0,.054)+pulse(t,.133,.079))
        coast = x*pulse(t,.041,.938)*(.71+.23*math.sin(260.*t-112.*t*t))
        return .47*pin(thud)+.9*rail(thud+.3*coast)+.24*motor(coast)
    write("silencer",1.076,stop)

def main():
    WRITTEN.clear()
    DEST.mkdir(parents=True, exist_ok=True)
    sine = lambda f, t: math.sin(math.tau * f * t)
    write("ambience", 12, lambda t, d, r: .22*sine(55,t)+.09*sine(82.5,t)+.06*sine(110,t)*(0.7+0.3*sine(0.25,t))+.025*sine(164.75,t))
    write("step", .16, lambda t, d, r: (r.uniform(-1,1)*.5+sine(95,t)*.4)*math.exp(-t*38)*min(1,t*300))
    write("warning", 1.2, lambda t, d, r: (.3*sine(330,t)+.12*sine(495,t))*math.sin(math.pi*t/d)**2)
    write("seal", 2.3, lambda t, d, r: sum(.15*sine(f,t) for f in [220,330,440,554.37])*math.exp(-t*1.8)*min(1,t*25))
    write("fail", .5, lambda t, d, r: (.3*sine(83,t)+.22*sine(91,t)+.05*r.uniform(-1,1))*math.exp(-t*7)*min(1,t*100))
    write("echo", .55, lambda t, d, r: (.4*sine(440,t)+.13*sine(880,t))*math.exp(-t*8)*min(1,t*90))
    write("pickup", .75, lambda t, d, r: (.26*sine(660,t)+.2*sine(990,t))*math.exp(-t*6)*min(1,t*70))
    write("blink", .85, lambda t, d, r: (.3*math.sin(math.tau*(240*t-80*t*t))+.1*sine(60,t))*math.sin(math.pi*t/d)**2)
    write("heartbeat", .45, lambda t, d, r: .6*sine(65,t)*math.exp(-t*16)*min(1,t*120))
    generate_effects()
    generate_environment()
    generate_hunt()
    generate_steps()
    generate_return_plates()
    generate_institution()
    generate_ward()
    generate_whispers()
    generate_register()
    generate_relay()
    generate_lamps()
    generate_rigging()
    generate_bells()
    generate_clock()
    generate_vigil()
    generate_property()
    generate_intake()
    generate_masks()
    generate_towing()
    generate_silvering()
    generate_precipitation()
    generate_weighbridge()
    generate_gallery()
    print(f"Generated {len(list(DEST.glob('*.wav')))} PCM WAV files in {DEST}")


def check_palette(reference: Path, generated: Path) -> None:
    known = {p.name for p in reference.glob("*.wav")}
    names = {p.name for p in generated.glob("*.wav")}
    changed = [name for name in sorted(known & names)
               if (reference / name).read_bytes() != (generated / name).read_bytes()]
    if known != names or changed:
        raise SystemExit(f"Audio mismatch. Missing {sorted(names - known)}, "
                         f"extra {sorted(known - names)}, changed {changed}")
    print(f"Verified {len(names)} byte-identical WAV files.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Regenerate in a temporary directory and compare against the bank")
    if parser.parse_args().check:
        reference = DEST
        with TemporaryDirectory(prefix="eyes-audio-") as work:
            DEST = Path(work)
            main()
            check_palette(reference, DEST)
    else:
        main()

