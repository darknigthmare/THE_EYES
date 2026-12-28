"""Pressure gauges, cast housings and working parts of the three bays."""
from math import cos, sin, tau, radians

from kit import (Casting, V, X, Y, Z, SIDES, turn, finish, Matrix,
                 BLACK, BRASS, BRONZE, GUN, IRON, NICKEL, PAINT, WAX, RED,
                 OXIDE, VERDIGRIS, PEARL, PITCH, LIGHT, INK, CORD)


def wheel():
    # The origin sits on the bearing in front of the Relay. Heavy, flattened
    # hand grip running into six flared bosses. The eccentric handle shows
    # the operator how far the spindle has actually turned.
    m = Casting()
    m.lathe(RED, V(), [(.641, -.058), (.672, -.04), (.682, .022), (.654, .057),
                       (.602, .067), (.579, .035), (.58, -.036), (.599, -.056)],
            steps=64, closed=True)
    m.ring(BRONZE, V((0, 0, .058)), .637, .009, steps=56, sides=6, tier=1)
    for i in range(6):
        axes = turn(Z, i*tau/6)
        radial = axes @ Y
        m.lathe(GUN, V(), [(.074, .131), (.078, .179), (.049, .211), (.036, .535),
                           (.069, .582), (.068, .625)], radial, steps=12)
        m.rod(BRASS, radial*.20, radial*.231, .056, steps=12, tier=1, bevel=.006)
        m.rod(BRONZE, radial*.52, radial*.552, .05, steps=12, tier=1)
        m.bolt(radial*.629 + Z*.054, .023, tone=BRASS)
    m.lathe(IRON, V(), [(.15, -.123), (.183, -.091), (.182, .073),
                        (.167, .096), (.124, .096), (.12, .128)])
    m.ring(BRONZE, Z*.095, .147, .015, tier=1)
    m.lathe(BRASS, V(), [(.087, .122), (.091, .164), (.077, .183)], steps=6)
    m.rod(GUN, Z*.181, Z*.188, .047, steps=16, tier=1)
    m.box(BLACK, Z*.188, (.082, .012, .008), axes=turn(Z, -.65), tier=2)
    grip = V((0, -.62, 0))
    m.lathe(NICKEL, grip, [(.075, .049), (.077, .084), (.04, .11), (.04, .287)], steps=20)
    m.lathe(CORD, grip, [(.05, .109), (.055, .128), (.045, .184), (.063, .277),
                         (.06, .298), (.045, .317)], steps=20)
    m.ring(BRASS, grip+Z*.299, .054, .011, steps=20, tier=1)
    for i in range(6):
        m.ring(BLACK, grip+Z*(.181+i*.016), .045+i*.0028, .0028, steps=16, sides=5, tier=2)
    return m


def gauge(m, p):
    # The moving pointer is fitted at run time, on the same axis.
    m.lathe(GUN, p, [(.386, -.16), (.413, -.14), (.414, .005), (.392, .031),
                     (.353, .033), (.352, -.08)], steps=56, closed=True)
    m.rod(finish("ecdcb5", .03, .57, .238), p-Z*.089, p, .36, steps=56)
    m.ring(BRASS, p+Z*.02, .38, .021, steps=56, tier=1)
    m.ring(BRONZE, p, .355, .01, steps=56)
    for i in range(49):
        angle = radians(126 - i*252/48)
        axis = turn(Z, angle)
        major = i % 16 == 0
        length = .062 if major else .037 if i%4 == 0 else .024
        m.box(RED if i>=44 else INK, p + axis @ Y*(.327-length*.5) + Z*.004,
              (.016 if major else .008, length, .004), axes=axis, tier=0 if major else 1 if i%4==0 else 2)
        if major:
            point = p+axis @ Y*.223+Z*.007
            m.text(PITCH, point, str(i//16), .069, tier=0)
    m.text(INK, p-Y*.183+Z*.006, "RELAY", .044)
    m.text(RED, p-Y*.244+Z*.006, "No. 018", .026)
    for sign in SIDES:
        m.bolt(p+X*sign*.125+Z*.005, .012, tone=BRONZE)


def relay():
    m = Casting()
    # Split casting, spindle and pressure return. The three coloured caps
    # on the bottom remain visible from a crouch.
    m.box(PAINT, (0, 1.842, -.084), (1.162, .98, .83), .097, segments=3)
    m.box(GUN, (0, 1.87, .319), (1.09, .886, .065), .022)
    m.lathe(IRON, (0, 1.85, 0), [(.36, .34), (.36, .39), (.26, .422),
                                 (.212, .483), (.167, .56), (.163, .609)])
    m.lathe(BRASS, (0, 1.85, 0), [(.178, .56), (.181, .61), (.126, .625), (.122, .753)])
    for i in range(10):
        p = V((.311*sin(i*tau/10), 1.85+.311*cos(i*tau/10), .398))
        m.bolt(p, .028, tone=BRONZE)
    for s in SIDES:
        # Pipes are bent away from the handle.
        m.box(GUN, (s*.423, 1.515, -.06), (.455, .21, 1.08), .036)
        for z in (-.478, .359):
            m.bolt(V((s*.594, 1.622, z)), .052, Y, tone=BRONZE, tier=1)
        m.rod(IRON, (s*.5, 1.88, 0), (s*.686, 1.88, 0), .216, steps=20, bevel=.026)
        m.ring(BRONZE, (s*.681, 1.88, 0), .151, .023, axis=X, steps=20, tier=1)
        m.rod(BRONZE, (s*.389, 2.26, -.203), (s*.389, 2.53, -.203), .082)
        m.rod(NICKEL, (s*.389, 2.42, -.203), (s*.389, 2.483, -.203), .098, steps=6, tier=1)
        m.curve(BRASS, [(s*.389, 2.52, -.203), (s*.392, 2.95, -.203),
                        (s*.771, 2.919, .07), (s*.771, 2.319, .07)], .052)
        m.rod(BRASS, (s*.771, 2.32, .07), (s*.771, 1.426, .07), .052, tier=1)
        for y in (1.54, 2.19, 2.25):
            m.ring(GUN, (s*.771, y, .07), .055, .013, axis=Y, steps=12, sides=6, tier=2)
        m.rod(IRON, (s*.52, 1.91, .073), (s*.808, 1.91, .073), .096, steps=8, tier=1)
        for i in range(8):
            m.box(IRON, (s*.46, 1.652+i*.076, -.51), (.083, .026, .191), .008, tier=1)
        m.curve(CORD, [(s*.24, 2.31, -.451), (s*.48, 2.91, -.695),
                       (s*.82, 2.38, -.612), (s*.42, 1.41, -.628)], .025, 12)
    m.lathe(BRONZE, (0, 2.24, 0), [(.21, 0), (.208, .179), (.195, .216),
                                   (.149, .228), (.133, .49)], Y, 20)
    m.rod(GUN, (0, 2.507, 0), (0, 2.993, 0), .137, steps=20)
    m.rod(IRON, (0, 3.015, -.125), (0, 3.015, .27), .233, steps=20)
    m.frame((0, 3.015, .364), turn(X, .207))
    gauge(m, V())
    m.rod(GUN, (0, 0, -.10), (0, 0, -.196), .326, steps=28)
    m.frame()
    m.box(PAINT, (0, 1.893, -.501), (.76, .64, .101), .032)
    for i in range(7):
        m.box(BLACK, (0, 1.674+.068*i, -.554), (.563, .031, .028), .01, tier=1)
    return m


PARTS = {"relay": relay, "handwheel": wheel}


def plinth():
    m = Casting()
    m.box(GUN, (0, .14, 0), (1.51, .21, 1.31), .044, segments=2)
    m.box(PAINT, (0, .698, 0), (1.3, 1.176, 1.108), .05, segments=2)
    m.box(GUN, (0, 1.224, 0), (1.442, .13, 1.24), .028)
    m.box(IRON, (0, 1.343, 0), (1.703, .164, 1.401), .039, segments=2)
    m.box(BRONZE, (0, 1.307, 0), (1.72, .038, 1.413), .012, tier=1)
    m.box(BRONZE, (0, .236, 0), (1.403, .068, 1.224), .012, tier=1)
    for s in SIDES:
        for t in SIDES:
            point = V((s*.578, .208, t*.49))
            m.lathe(IRON, point, [(.124, .006), (.124, .091), (.091, .124),
                                   (.074, .823), (.116, .848), (.118, .97)], Y, 12)
            for y in (.145, .818):
                m.ring(BRONZE, point+Y*y, .092, .01, Y, 16, 5, tier=1)
            m.bolt((s*.716, 1.425, t*.571), .037, Y, BRASS, 1)
        # Sand-cast ventilation slots and external guards.
        m.box(BLACK, (s*.655, .725, 0), (.02, .826, .72))
        for i in range(10):
            m.box(IRON, (s*.663, .372+i*.077, 0), (.063, .036, .7),
                  axes=turn(Z, -.46*s), tier=1)
        for t in SIDES:
            m.box(BRONZE, (s*.705, .726, t*.255), (.033, .826, .031), tier=1)
        m.box(GUN, (0, .712, s*.55), (1.016, .887, .038), .012)
        for y in (.372, 1.072):
            for t in SIDES:
                m.bolt((t*.442, y, s*.578), .027, Z*s, BRASS)
    m.box(INK, (0, .519, .578), (.944, .271, .032), .01)
    m.box(BLACK, (0, .519, .594), (.916, .244, .014), .006)
    p = V((0, .901, .574))
    m.lathe(BRONZE, p, [(.156, 0), (.156, .038), (.131, .064), (.098, .069),
                         (.075, .053), (.081, 0)], steps=28, closed=True)
    m.ring(NICKEL, p+Z*.057, .104, .009, steps=20, sides=6, tier=1)
    for i in (-1, 0, 1):
        m.rod(GUN, p+Y*i*.045+Z*.094-X*.096, p+Y*i*.045+Z*.094+X*.096, .006, steps=6, tier=1)
    for s in SIDES:
        m.box(BLACK, (s*.331, .898, .575), (.232, .243, .029), .011, tier=1)
        for j in range(3):
            m.box(IRON, (s*.331, .835+.065*j, .595), (.196, .023, .017), tier=1)
    m.box(PAINT, (0, .745, -.572), (.821, .642, .033), .014)
    m.text(WAX, (0, .851, -.59), "CAUTION", .092, turn(Y, radians(180)))
    m.text(WAX, (0, .666, -.59), "CLOSE BEFORE USE", .043, turn(Y, radians(180)))
    return m


def footing():
    m = Casting()
    m.lathe(GUN, V(), [(2.14, .022), (2.14, .049), (2.106, .063)], Y, 72)
    m.lathe(BRONZE, V(), [(2.11, .049), (2.111, .067), (2.093, .074), (2.032, .074),
                          (2.024, .061), (2.024, .041)], Y, 72, closed=True)
    for r in (.971, 1.782):
        m.ring(BLACK, Y*.058, r, .016, Y, 56, 6, 1)
    for i in range(24):
        axis = turn(Y, tau*i/24)
        radial = axis @ X
        m.bolt(radial*2.065+Y*.067, .026, Y, GUN, 2)
        m.box(PITCH, radial*1.52+Y*.059, (1.02, .015, .018), axes=axis, tier=1)
        for j in range(3):
            along = turn(Y, tau*(i*3+j+.5)/72)
            m.box(BLACK, along @ X*1.913+Y*.062, (.147, .018, .059), .006,
                  axes=along, tier=1)
        if i%6 == 0:
            m.box(BRASS, radial*1.744+Y*.068, (.192, .02, .072), .006, axes=axis)
            for s in SIDES:
                m.box(BRASS, radial*1.605+Y*.068+axis @ Z*(s*.064), (.16, .02, .044),
                      axes=axis @ turn(Y, s*.97), tier=1)
    return m


def pendant():
    m = Casting()
    # Opaque milk glass behind the wire cage. Suspension is mounted
    # vertically and the offset task lens aims back towards the casting.
    m.lathe(PAINT, V(), [(.47, .049), (.468, .115), (.186, .305), (.176, .414),
                          (.115, .45), (.065, .492), (.061, .557)], Y, 30)
    m.ring(IRON, Y*.065, .465, .023, Y, 32, tier=1)
    m.lathe(LIGHT, V(), [(.096, -.152), (.19, -.117), (.247, -.023), (.246, .06)], Y, 28)
    for i in range(10):
        unit = turn(Y, tau*i/10) @ Z
        m.curve(GUN, [Y*(-.176), unit*.25-Y*.18, unit*.26, unit*.271+Y*.068],
                .009, 5, sides=5, tier=1)
    m.ring(GUN, Y*(-.058), .238, .014, Y, 20, sides=6)
    m.rod(BLACK, Y*.547, Y*7.7, .026, 8)
    m.curve(CORD, [Z*.063+Y*.37, Z*.433+Y*.842, X*.217+Y*1.12, Y*1.3], .014, tier=1)
    m.rod(BRONZE, Y*1.26, Y*1.347, .051, tier=1)
    return m


PARTS.update(plinth=plinth, footing=footing, pendant=pendant)


def register():
    m = Casting()
    # These are indexed signal pipes, not a score. The four human-scale
    # paddles and their pilot lenses follow the game's I through IV order.
    m.box(GUN, (0, 1.86, -.17), (1.576, .89, .81), .037, segments=2)
    m.box(BLACK, (0, 1.651, .343), (1.464, .38, .416), .034)
    m.box(PAINT, (0, 2.162, .236), (1.493, .558, .086), .03, segments=2)
    m.box(BRONZE, (0, 2.435, -.147), (1.642, .072, .928), .028)
    m.box(BRASS, (0, 1.881, .271), (1.468, .02, .036), .006, tier=1)
    for s in SIDES:
        m.box(BRONZE, (s*.751, 1.817, .268), (.111, .792, .808), .031, tier=1)
        m.box(PAINT, (s*.757, 1.698, .431), (.129, .554, .477), .023)
        m.box(GUN, (s*.74, 2.02, -.548), (.15, 1.184, .14), .029)
        m.bolt((s*.745, 2.614, -.543), .058, Y, BRASS)
        for i in range(5):
            m.bolt((s*.68, 1.962+.104*i, .287), .016, Z, NICKEL)
        m.curve(BLACK, [(s*.751, 2.354, -.18), (s*1.12, 2.068, -.275),
                        (s*.932, 1.286, -.574), (s*.643, 1.643, -.537)], .039, tier=1)
    m.rod(BRASS, (-.762, 2.682, -.024), (.762, 2.682, -.024), .039, tier=1)
    for i, roman in enumerate(("I", "II", "III", "IV")):
        x = (i-1.5)*.341
        depth = -.15
        h = (1.282, 1.01, .878, .72)[i]
        m.frame((x, 2.467, depth))
        m.lathe(IRON, V(), [(.154, -.026), (.154, .063), (.113, .076), (.096, .101),
                             (.107, .29), (.128, .319)], Y, 20)
        m.lathe(BRASS if i%2 else BRONZE, V(),
                [(.118, .294), (.132, .353), (.126, h-.074), (.144, h+.006),
                 (.132, h+.028), (.113, h+.018), (.11, h-.081), (.099, .31)], Y, 20, closed=True)
        m.ring(NICKEL, Y*h, .133, .012, Y, 24, 6, 1)
        m.ring(IRON, Y*(h-.109), .127, .011, Y, 20, 6, 1)
        m.rod(PITCH, Y*(h-.144), Y*(h-.128), .114, 20, tier=1)
        m.box(PITCH, (0, .371, .124), (.151, .099, .022), .007)
        m.box(IRON, (0, .426, .132), (.164, .031, .025), .005, turn(X, .275), tier=1)
        m.box(GUN, (0, .311, .142), (.165, .023, .054), .007, tier=1)
        for s in SIDES:
            m.bolt((s*.053, .311, .171), .013, Z, BRASS)
        m.rod(GUN, Y*.058, Y*.118, .117, 12, 1)
        m.curve(VERDIGRIS, [(0, .15, -.075), (0, .42, -.648),
                            (0, -.223, -.624), (0, -.236, -.396)], .039, 10)
        m.frame((x, 2.249, .284))
        m.lathe(BRONZE, V(), [(.146, -.006), (.143, .061), (.122, .078),
                              (.087, .079), (.087, 0)], steps=24, closed=True)
        m.ring(BRASS, Z*.065, .104, .012, steps=20, sides=6, tier=1)
        for side in SIDES:
            m.rod(GUN, (-.116, side*.036, .107), (.116, side*.036, .107), .006, 6, 1)
            m.bolt((side*.119, 0, .076), .016, Z, NICKEL)
        m.box(BLACK, (0, -.253, .009), (.274, .134, .039), .014)
        m.text(PEARL, (0, -.255, .031), roman, .089, tier=0)
        m.rod(GUN, (0, -.387, .089), (0, -.387, -.083), .083, steps=14)
        m.box(IRON, (0, -.792, .304), (.264, .053, .103), .012, tier=1)
    return m


def key():
    m = Casting()
    # Pivot directly behind the ivory paddle, pressed towards the machine.
    m.rod(BRONZE, (-.154, 0, 0), (.154, 0, 0), .044, 12)
    m.rod(GUN, (0, 0, 0), (0, -.117, .262), .043, 10)
    m.box(GUN, (0, -.19, .261), (.269, .297, .131), .038, turn(X, -.22), segments=2)
    m.box(WAX, (0, -.191, .324), (.245, .271, .061), .019, turn(X, -.22), segments=2)
    for i in (-1, 0, 1):
        m.box(BRONZE, (0, -.251+i*.042, .369-i*.009), (.186, .009, .008),
              axes=turn(X, -.22), tier=2)
    return m


PARTS.update(register=register, key=key)


def basin():
    m = Casting()
    # Chilled condenser, three individual traps and an enamel collecting
    # basin. The open cages leave space for the actual rising floats.
    m.box(GUN, (0, 1.525, -.29), (1.493, .216, .522), .053, segments=2)
    m.box(PAINT, (0, 2.209, -.484), (1.414, 1.349, .241), .054)
    m.box(BRONZE, (0, 2.819, -.309), (1.493, .123, .559), .037)
    for i, roman in enumerate(("I", "II", "III")):
        x = (i-1)*.462
        m.frame((x, 1.625, -.223))
        m.box(VERDIGRIS, (0, .557, -.155), (.398, 1.136, .047), .021)
        m.box(PITCH, (0, .547, -.116), (.301, .94, .037), .015)
        for level in (.0, 1.108):
            m.lathe(IRON, Y*level, [(.159, -.045), (.207, -.026), (.211, .053),
                                     (.203, .068), (.162, .068)], Y, 20)
            m.ring(BRASS, Y*(level+.028), .211, .012, Y, 20, 6, 1)
        for s in SIDES:
            m.rod(BRASS, (s*.137, .061, .113), (s*.137, 1.1, .113), .017, tier=0)
            m.rod(NICKEL, (s*.138, .084, -.093), (s*.138, 1.079, -.093), .012, tier=1)
            for step in range(10):
                length = .059 if step%5==0 else .03
                m.box(PEARL, (s*(.14-length/2), .155+step*.093, -.092), (length, .013, .008), tier=2)
        m.rod(GUN, (0, .082, -.064), (0, 1.092, -.064), .018, tier=1)
        m.lathe(BRONZE, V(), [(.125, 1.224), (.126, 1.299), (.075, 1.341),
                                (.052, 1.411)], Y, 16)
        m.rod(NICKEL, Y*1.374, Y*1.432, .081, steps=6, tier=1)
        m.rod(BRONZE, (0, .128, .008), (0, .128, .412), .036)
        m.curve(BRASS, [(0, .13, .333), (0, .13, .533), (0, .234, .592),
                        (0, .064, .607)], .04)
        m.rod(IRON, (0, .034, .607), (0, .084, .607), .058, steps=12, tier=1)
        m.box(BLACK, (0, 1.197, .208), (.31, .123, .027), .007)
        m.text(WAX, (0, 1.201, .226), roman, .076, tier=1)
    m.frame()
    m.rod(BRONZE, (-.523, 3.039, -.223), (.523, 3.039, -.223), .048)
    for s in SIDES:
        m.curve(BRONZE, [(s*.518, 3.039, -.223), (s*.982, 3.039, -.223),
                         (s*.833, 2.841, -.31), (s*.833, 2.403, -.31)], .048)
        m.rod(BRONZE, (s*.833, 2.414, -.31), (s*.833, 1.716, -.31), .048)
        m.curve(BRONZE, [(s*.833, 1.722, -.31), (s*.833, 1.607, -.31),
                         (s*.882, 1.544, -.33), (s*.637, 1.535, -.33)], .048)
        for y in (1.818, 2.731):
            m.rod(IRON, (s*.833, y, -.31), (s*.833, y+.075, -.31), .068, steps=6, tier=1)
        m.curve(BLACK, [(s*.28, 2.81, -.531), (s*.375, 3.435, -.677),
                        (s*.862, 2.896, -.787), (s*.566, 1.465, -.549)], .028, 13)
    # The rim is elongated to fit the common body. The separate fluid
    # surface is one centimetre below the lip.
    m.frame((0, 1.427, .341), Matrix.Diagonal((1., 1., .462)))
    m.lathe(WAX, V(), [(.45, .001), (.609, .032), (.676, .078), (.729, .17),
                        (.741, .202), (.69, .202), (.596, .061), (.459, .031)], Y, 48, closed=True)
    m.ring(BRONZE, Y*.192, .722, .027, Y, 48)
    return m


PARTS.update(basin=basin)
