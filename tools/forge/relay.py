"""Paired spring levers, a roof cassette and the articulated overhead blind."""
from math import radians

from kit import (Casting, V, X, Y, Z, SIDES, turn, finish, IRON, GUN,
                 BRASS, BRONZE, NICKEL, WAX, RED, BLACK, PAINT, INK,
                 PEARL, PITCH, CORD)


def auxiliaries():
    """The hinge axis on each shoulder meets the matching free lever."""
    m = Casting()
    for s, mark in zip(SIDES, ("CLUTCH", "SHADE")):
        p = V((s*1.055, 1.692, .214))
        m.box(GUN, (s*.79, 1.77, -.028), (.704, .382, .286), .044)
        m.box(PAINT, p-Z*.155, (.437, .728, .321), .045, segments=2)
        m.box(GUN, p+Y*.05+Z*.013, (.416, .693, .071), .028)
        m.lathe(IRON, p, [(.186, .029), (.198, .057), (.194, .071),
                          (.148, .084), (.147, .125), (.122, .138)], steps=28)
        m.ring(BRONZE, p+Z*.109, .147, .014, steps=28, tier=1)
        m.rod(BRASS, p+Z*.113, p+Z*.192, .094, steps=20, bevel=.006)
        for t in SIDES:
            m.bolt(p+X*t*.17+Y*.228+Z*.046, .022, tone=BRONZE)
            m.bolt(p+X*t*.166-Y*.237+Z*.046, .024, tone=BRASS)
        for i in range(13):
            r = turn(Z, radians(-57+9.5*i))
            m.box(PEARL if i in (0, 6, 12) else INK,
                  p+r @ Y*.168+Z*.08, (.013, .04 if i%6==0 else .024, .012),
                  axes=r, tier=1)
        # Stack the engraved legend above the full sweep of each arm.
        face = V((s*1.055, 2.385, .214))
        m.box(BLACK, face-Z*.027, (.586, .307, .082), .025)
        m.box(BRASS, face+Z*.015, (.559, .28, .031), .012)
        m.box(PITCH, face+Z*.034, (.54, .258, .011), .005)
        m.text(PEARL, face+Z*.041+Y*.051, mark, .075, tier=0)
        m.text(WAX, face+Z*.042-Y*.055, "I" if s<0 else "II", .047, tier=1)
        for t in SIDES:
            m.bolt(face+Z*.04+X*t*.236-Y*.086, .014, tone=NICKEL)
        m.rod(BRONZE, p-Y*.235-Z*.191, face-Z*.123, .055, steps=12)
        m.curve(BRASS, [(s*1.125, 1.427, .04), (s*1.116, 1.13, .012),
                        (s*.747, 1.059, -.031), (s*.51, 1.224, -.124)], .035)
        m.rod(IRON, (s*1.055, 1.732, -.13), (s*1.055, 3.56, -.27), .042, steps=10)
        m.rod(BRONZE, (s*.43, 2.171, -.311), (s*1.055, 3.49, -.27), .028, tier=1)
    # The roller and ratchet are fed from the pipe above the gauge.
    m.box(PAINT, (0, 3.72, -.176), (3.424, .316, .483), .06, segments=2)
    m.box(PITCH, (0, 3.702, .067), (3.202, .135, .035), .014)
    m.rod(IRON, (-1.68, 3.65, .05), (1.68, 3.65, .05), .055, steps=12)
    m.text(PEARL, V((0, 3.815, .069)), "KEEP CLEAR", .06, tier=1)
    for s in SIDES:
        m.box(GUN, (s*1.678, 3.739, -.138), (.144, .406, .588), .035)
        m.rod(BRONZE, (s*1.735, 3.742, -.166), (s*1.765, 3.742, -.166),
              .144, steps=20, tier=1, bevel=.01)
        m.rod(IRON, (s*1.606, 3.68, -.196), (s*1.606, 3.68, 4.614), .036, steps=10)
        m.box(BRASS, (s*1.606, 3.684, 4.631), (.132, .15, .108), .012, tier=1)
        m.rod(GUN, (s*1.606, 3.725, 4.634), (s*1.62, 9.24, 4.56), .019, steps=6)
        for i in range(7):
            m.bolt(V((s*(.452+i*.182), 3.815, .065)), .017, tone=BRONZE)
    # Hooded task light below the runner. A spring contact closes as
    # the blind moves, so it remains legible while the ceiling is cut off.
    for sign in SIDES:
        m.rod(GUN, (1.606*sign, 3.64, .89), (.276*sign, 3.509, 1.143),
              .018, steps=8)
        m.rod(BRASS, (.23*sign, 3.52, 1.128), (.23*sign, 3.438, 1.128),
              .035, steps=12, tier=1)
    m.box(GUN, (0, 3.484, 1.137), (.603, .063, .183), .013)
    m.rod(PEARL, (-.212, 3.438, 1.119), (.212, 3.438, 1.119),
          .031, steps=12)
    m.box(BRONZE, (0, 3.436, 1.19), (.562, .072, .023), .006)
    for i in range(-4, 5):
        m.ring(BRONZE, V((i*.045, 3.44, 1.119)), .045, .003,
               axis=X, steps=12, sides=5, tier=2)
    return m


def lever():
    m = Casting()
    m.lathe(GUN, V(), [(.111, -.063), (.129, -.031), (.127, .011),
                       (.088, .027), (.086, .045)], steps=24)
    m.rod(BRASS, Z*.044, Z*.078, .052, steps=6, bevel=.004)
    m.box(PITCH, Z*.079, (.067, .009, .004), axes=turn(Z, -.67), tier=2)
    m.lathe(NICKEL, V(), [(.061, .041), (.039, .124), (.023, .204),
                          (.024, .332), (.041, .364)], Y, 14)
    m.rod(BRASS, Y*.29, Y*.324, .038, steps=12, bevel=.007)
    centre = Y*.374
    m.lathe(RED, centre, [(.053, -.068), (.061, -.036), (.053, .021),
                          (.069, .084), (.068, .105), (.049, .121)], steps=18)
    m.ring(BRASS, centre+Z*.104, .065, .007, steps=16, sides=6, tier=1)
    m.rod(WAX, centre+Z*.119, centre+Z*.125, .04, steps=16)
    for i in range(5):
        m.ring(CORD, centre+Z*(.017+.012*i), .054+.003*i, .004,
               steps=16, sides=5, tier=2)
    return m


def slat():
    # Nominal pitch 0.225 m. The lips overlap the adjacent blade.
    m = Casting()
    shade = finish("504d41", .46, .74)
    m.box(shade, (0, 0, 0), (3.162, .033, .235), .007)
    m.box(GUN, (0, -.018, .096), (3.17, .032, .036), .005)
    m.box(BRONZE, (0, .018, -.105), (3.167, .023, .024), tier=1)
    for s in SIDES:
        m.rod(BRASS, (s*1.511, 0, .061), (s*1.632, 0, .061), .04, steps=8)
        m.box(GUN, (s*1.365, -.017, .021), (.175, .025, .175), tier=1)
        for x in (1.321, 1.393):
            m.bolt(V((x*s, -.031, .002)), .019, axis=-Y, tone=NICKEL, tier=2)
        for x in (.47, 1.1):
            m.box(IRON, (s*x, -.019, -.01), (.04, .011, .154), tier=1)
    return m


PARTS = {"auxiliaries": auxiliaries, "lever": lever, "slat": slat}
