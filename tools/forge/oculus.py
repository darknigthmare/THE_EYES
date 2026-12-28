"""Two-axis ocular suspension. Local +Z points out, toward the observer."""
from math import sin, cos, pi, tau

from kit import (
    Casting, V, X, Y, Z, SIDES, turn, finish, IRON, NICKEL, GUN, BRASS,
    BRONZE, BLACK, PITCH, PAINT, RED, CORD, VERDIGRIS,
)

LINER = finish("55332c", .06, .48)
HEMATITE = finish("592f22", .52, .43)
ENAMEL = finish("202c2b", .18, .34)


def socket():
    """Pitch stage including the deep cup, waterline and retaining clips."""
    m = Casting()
    # The rear is closed. Viewed along a wall, the organ sits deep in the
    # bell of the machine. The inner return keeps light out of its edges.
    m.lathe(ENAMEL, V(), [
        (.58, -1.87), (1.22, -1.73), (2., -1.39), (2.49, -.94),
        (2.72, -.51), (2.77, -.02), (2.66, .16), (2.47, .12),
        (2.25, -.44), (1.92, -.96), (1., -1.38)], steps=64)
    m.lathe(IRON, V(), [(2.71, -.37), (2.98, -.28), (3.034, -.12), (3.034, .16),
                         (2.96, .24), (2.64, .24), (2.525, .16), (2.57, -.31)], steps=72, closed=True)
    m.lathe(GUN, V(), [(2.93, .229), (2.925, .3), (2.71, .31), (2.69, .224)], steps=72, closed=True)
    m.ring(BRONZE, V((0, 0, .241)), 2.98, .059, steps=72, tier=0)
    m.ring(NICKEL, V((0, 0, .25)), 2.653, .049, steps=72, sides=6, tier=1)
    # Padded return flange. A narrower vertical opening follows the
    # living surface, with a round outer bezel behind it.
    m.lathe(LINER, V(), [(2.7, .07), (2.595, .292), (2.5, .325), (2.389, .27),
                         (2.381, .155), (2.52, -.29)], steps=72, closed=True)
    m.ring(HEMATITE, V((0, 0, -.62)), 2.694, .081, steps=64, tier=1)
    m.ring(BLACK, V((0, 0, -1.055)), 2.38, .083, steps=56, tier=1)
    # Operable clips are between the twenty-four observation marks.
    for i in range(24):
        m.frame(axes=turn(Z, (i+.5)*tau/24))
        if i % 3 == 1:
            m.box(PAINT, (0, 2.862, .292), (.235, .602, .124), .037, tier=1)
            m.box(BRONZE, (0, 2.58, .367), (.26, .234, .116), .032, tier=1)
            m.bolt((0, 2.904, .357), .081, Z, NICKEL, 1)
            m.box(IRON, (0, 2.48, .394), (.174, .225, .123), .022, tier=2)
            m.curve(CORD, [(.065, 2.742, .348), (.24, 2.85, .7),
                           (.33, 3.17, .624), (.27, 3.01, -.07)], .027, steps=8, sides=6, tier=2)
            # Fine steel ligatures across the compression shoe.
            for x in (-.064, .06):
                m.rod(NICKEL, (x, 2.398, .465), (x, 2.643, .442), .012, steps=5, tier=2)
        else:
            m.bolt((0, 2.842, .312), .039, Z, BRONZE, 2)
        if i%2 == 0:
            m.rod(GUN, (0, 1.33, -1.71), (0, 2.82, -.33), .074, steps=7, tier=1)
            m.box(BRONZE, (0, 3.019, -.07), (.29, .15, .252), .018, tier=1)
    m.frame()
    # A blank, unlit enamel number plate takes dynamic type at runtime.
    m.box(BRASS, (0, -2.874, .332), (.64, .34, .082), .032)
    m.box(BLACK, (0, -2.874, .372), (.602, .296, .042), .016)
    for side in SIDES:
        m.bolt((side*.236, -2.874, .39), .03, Z, NICKEL, 1)
        m.lathe(BRONZE, (side*3.1, 0, 0), [(.42,-.22),(.392,-.05),(.26,.018),(.25,.36)],
                axis=X*side, steps=18)
    return m


def yoke():
    """Yaw stage, suspended at the centre of the swing above the globe."""
    m = Casting()
    m.lathe(GUN, (0, 3.46, 0), [(.29,-.32),(.47,-.27),(.51,-.14),(.52,.3),
                                (.41,.41),(.31,.49),(.31,1.55),(.41,1.69),(.46,2.1)], axis=Y)
    m.lathe(BRONZE, (0, 3.75, 0), [(.53,-.075),(.58,-.026),(.582,.067),(.546,.102)], axis=Y, tier=1)
    for i in range(6):
        m.ring(IRON if i%3 else BRONZE, Y*(4.019+i*.163), .33, .053, axis=Y, steps=20, sides=6, tier=2)
    for sign in SIDES:
        line = [(3.38*sign, 0., 0.), (3.49*sign, 2.305, 0.), (2.254*sign, 3.45, 0.), (0., 3.478, 0.)]
        m.curve(ENAMEL, line, .184, steps=18, sides=9, tier=0)
        m.curve(GUN, [V(point)-Z*.38 for point in line], .149, steps=18, sides=7, tier=1)
        m.curve(BRONZE, [V(point)+Z*.17 for point in line], .032, steps=20, sides=6, tier=1)
        m.curve(IRON, [(3.541*sign,.14,.12),(3.799*sign,2.95,.13),
                      (1.79*sign,3.682,.125),(.28*sign,3.62,.12)], .044, steps=18, sides=6, tier=2)
        m.lathe(IRON, (3.4*sign,0,0), [(.4,-.23),(.47,-.16),(.47,.1),(.41,.19),(.285,.209),
                (.29,.33),(.21,.36)], axis=X*sign, steps=20)
        m.ring(BRASS, (3.5*sign,0,0), .44, .048, axis=X, steps=20, sides=6, tier=1)
        m.box(VERDIGRIS,(3.41*sign, .36, 0),(.46,.19,.61),.043,tier=1)
        # Hydraulic lines return to the head rather than ending in air.
        for j in range(3):
            off = .115*j
            m.curve(BLACK if j!=1 else CORD,
                    [(3.32*sign,-.1,-.068),((3.91+off)*sign,-1.45,-1.39),
                     ((3.91+off)*sign,3.65,-1.51),(.15*sign,3.473+off,-.27)],
                    .076 if not j else .038, steps=23, sides=7, tier=0 if not j else 2)
        for i in range(5):
            phi = (i+.5)*pi*.1
            r = 3.473-.047*sin(phi*2)
            m.frame((sign*cos(phi)*r,sin(phi)*r,-.14),turn(Z,sign*phi))
            m.box(BRONZE if i%2==0 else RED,(0,0,0),(.431,.112,.786),.032,tier=1)
            m.bolt((.024,0,.389),.048,Z,NICKEL,2)
    return m


PARTS = {"socket": socket, "yoke": yoke}
