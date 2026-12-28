"""T01. Intake shutters, a stamp press and filing piers. Each opening
is 3.6 m between piers. The bottom of a leaf is the travelling origin."""
from math import pi
from random import Random
from kit import (Casting, X, Y, Z, SIDES, turn, finish, IRON, GUN, BRASS, BRONZE,
                 BLACK, PITCH, LIGHT, WAX, NICKEL, OXIDE, VERDIGRIS, CORD)
from masonry import FIR, DULL, ZINC, frame, LABEL, GLASS

SLAG = finish("292c28", .42, .61)
STEEL = finish("525d55", .58, .36)
STAIN = finish("534432", .21, .71)
STAMP = finish("9f4935", .12, .43)
CARD = finish("b9a788", .03, .76)
FROST = finish("dfdac3", .03, .22, .39)


def pier():
    m = Casting()
    rng = Random(134)
    # Piers are also collision and sight volumes, 2400 x 3350 mm.
    m.box(SLAG, (0, 1.64, 0), (2.31, 3.28, 3.09), .035)
    for end in (0., pi):
        m.frame((0, 0, 0), turn(Y, end))
        for y in (.16, 3.18):
            m.box(GUN, (0, y, 1.57), (2.37, .268, .18), .019)
            m.box(DULL, (0, y+.024, 1.659), (2.36, .029, .028), .005, tier=1)
        for i in range(-2, 3):
            m.box(GUN, (i*.546, 1.694, 1.58), (.049, 2.85, .164), .009)
        for i in range(4):
            x = (i-1.5)*.546
            for j in range(9):
                y = .47+.301*j
                depth = rng.uniform(-.016, .014)
                colour = rng.choice([STAIN, SLAG, STEEL, FIR, FIR])
                m.box(colour, (x, y, 1.56+depth), (.487, .28, .136), tier=1)
                m.box(BRONZE, (x, y+.039, 1.632+depth), (.224, .092, .019), tier=1)
                if rng.random()>.19:
                    m.box(rng.choice([CARD, LABEL, STAIN]), (x, y+.039, 1.642+depth),
                          (.194, .064, .006), axes=turn(Z, rng.uniform(-.04, .04)), tier=1)
                m.box(DULL, (x, y-.054, 1.64+depth), (.169, .046, .044), .006, tier=2)
                for side in SIDES:
                    m.bolt((x+side*.083, y-.054, 1.664+depth), .009, tone=GUN)
        # Washable, ribbed side panels with a twinned cable conduit.
        for side in SIDES:
            x = side*1.155
            m.box(STEEL, (x, 1.67, .78), (.022, 2.88, 1.45))
            for j in range(8):
                m.box(GUN, (x, 1.67, .15+.174*j), (.075, 2.76, .024), tier=1)
            for y in (.14, 1.71, 3.11):
                m.box(GUN, (x, y, .767), (.09, .118, 1.6), .008)
            m.rod(BRONZE, (x, .11, .047), (x, 3.18, .047), .044, 10)
            for y in (.26, 1.63, 2.97):
                m.rod(ZINC, (x, y, .047), (x, y+.06, .047), .057, 10, tier=2)
    m.frame()
    m.box(IRON, (0, 3.292, 0), (2.4, .116, 3.35), .021)
    return m


def port():
    m = Casting()
    # The runner lips are inset at the sides of each 3.6 m lane. A
    # counterweight, drum and guard sit above the lintel.
    for side in SIDES:
        x = side*1.735
        m.box(GUN, (x, 1.643, 0), (.136, 3.284, .506), .021)
        m.box(IRON, (x, 1.638, .247), (.079, 3.21, .064), .011)
        m.box(BRONZE, (x, .201, 0), (.215, .402, .629), .02)
        m.rod(BLACK, (x, .32, .31), (x, 3.27, .31), .044, 10)
        for j in range(10):
            m.bolt((x, .196+j*.312, .308), .032, tone=DULL, tier=1)
        m.box(GUN, (x, 3.5, 0), (.132, .9, .773), .037)
        for y in (3.32, 3.68):
            m.bolt((x, y, .39), .049, tone=BRONZE, tier=1)
        m.lathe(IRON, (side*1.498, 3.76, .157),
                [(.21, -.152), (.314, -.114), (.314, -.066),
                 (.27, -.06), (.27, .062), (.316, .063), (.316, .11), (.17, .157)], X, 16)
        m.rod(CORD, (side*1.49, 3.75, .437), (side*1.49, 4.81, .437), .024, 8)
    m.rod(GUN, (-1.71, 3.76, .153), (1.71, 3.76, .153), .095, 12)
    for sign in SIDES:
        m.frame((0, 0, 0), turn(Y, pi if sign>0 else 0))
        m.box(GUN, (0, 3.202, .281), (3.48, .69, .2), .016)
        frame(m, (0, 3.207, .39), 2.91, .553, BLACK, DULL, .025, .049)
        for x in (-1.534, 1.534):
            m.bolt((x, 3.196, .386), .032, tone=IRON, tier=1)
        for x in (-.716, .716):
            m.box(BLACK, (x, 2.85, .317), (.784, .132, .389), .031)
            m.box(GLASS, (x, 2.816, .337), (.667, .096, .4), .022)
            for n in range(-2,3):
                m.box(GUN, (x+n*.133, 2.815, .531), (.012, .109, .022), tier=1)
    return m


def shutter():
    m = Casting()
    m.box(SLAG, (0, 1.444, 0), (3.32, 2.872, .156), .024)
    for end in (0., pi):
        m.frame((0, 0, 0), turn(Y, end))
        for j in range(10):
            y = .251+j*.265
            m.box(FIR if j%3 else STEEL, (0, y, .079), (3.226, .239, .082), .014)
            m.box(GUN, (0, y-.092, .122), (3.21, .052, .045), .006, tier=1)
        for side in SIDES:
            x = side*1.504
            m.box(GUN, (x, 1.45, .16), (.151, 2.79, .054), .016)
            for j in range(10):
                m.bolt((x, .256+j*.265, .192), .029, tone=IRON, tier=1)
        m.box(GUN, (0, .224, .154), (3.263, .374, .057), .009)
        for i in range(-6,7):
            m.box(DULL if i%4 else BRONZE, (i*.235, .224, .185), (.079, .303, .017),
                  axes=turn(Z, .412))
        frame(m, (0, 1.708, .158), 1.021, .719, PITCH, BRONZE, .035, .064)
        for sign in SIDES:
            m.box(STAMP, (0, 1.707, .202), (.103, .735, .017), axes=turn(Z, sign*.923))
        for i in range(-6,7):
            m.box(IRON, (i*.061, 1.7, .224), (.011, .574, .016), tier=1)
        m.text(LABEL, (0, 1.125, .157), "RESTRICTED", .126, tier=1)
        for x in (-1.245, 1.245):
            m.rod(GUN, (x, .89, .149), (x, .89, .226), .086, 12, 1)
            m.rod(BRONZE, (x, .89, .232), (x, .89, .307), .034, 12, 1)
            m.ring(IRON, (x, .756, .271), .124, .012, Z, 24, 6, 1)
    return m


def stamp():
    m = Casting()
    m.lathe(GUN, (0, 0, 0), [(.42,0), (.43,.071), (.303,.153), (.23,.18),
            (.211,.894), (.30,.91), (.32,.948), (.32,.99)], Y, 20)
    m.box(STEEL, (0, 1.17, 0), (.521, .424, .412), .051)
    for side in SIDES:
        m.box(BRONZE, (side*.227, 1.179, .04), (.057,.402,.435), .017)
        m.rod(IRON, (side*.202,.15,.117), (side*.202,.97,.117), .029, 10)
        for y in (.24,.88):
            m.bolt((side*.209,y,.147), .018, tone=DULL)
    m.lathe(BRONZE, (0, 1.168, .17), [(.176,0), (.18,.042), (.171,.101),
            (.11,.121), (.083,.15)], Z, 24)
    m.rod(GUN, (0, 1.168, .306), (0,1.287,.477), .052, 14)
    m.rod(STAMP, (-.172,1.286,.47), (.172,1.286,.47), .081, 16, bevel=.011)
    m.box(BLACK, (0, 1.535, .017), (.813,.328,.221), .043)
    frame(m, (0, 1.531, .122), .785, .302, BLACK, BRASS, .018, .038)
    m.box(FROST, (0, 1.718, .019), (.407, .07, .177), .02)
    return m


PARTS = {"index_pier":pier, "index_port":port, "index_leaf":shutter, "index_stamp":stamp}
