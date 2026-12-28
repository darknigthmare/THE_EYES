"""Walls, service lift and hardware for the receiving chamber."""
from math import cos, sin, tau, radians, pi
from random import Random

from kit import (Casting, V, X, Y, Z, SIDES, turn, finish,
                 BLACK, BRASS, BRONZE, GUN, IRON, NICKEL, PAINT, WAX,
                 OXIDE, VERDIGRIS, PEARL, PITCH, LIGHT, INK, CORD)


PUTTY = finish("817b6a", .08, .73)
FIR = finish("354238", .22, .42)
ZINC = finish("8a9995", .63, .42)
TILE = finish("868c7b", .08, .36)
DRESSED = finish("70716a", .035, .89)
SLATE = finish("3a4242", .06, .72)
DULL = finish("a68c55", .58, .48)
PORCELAIN = finish("a79f88", .015, .40)
LABEL = finish("c1ac89", .06, .69)
GLASS = finish("c5ceae", .09, .32, .48)


def frame(m, center, width, height, face, rim, bar, depth):
    """Raised steel lip. The back is flush with center.z."""
    x, y, z = center
    m.box(face, (x, y, z), (width-bar, height-bar, depth*.28), bar*.15)
    for k in SIDES:
        m.box(rim, (x+k*(width-bar)/2, y, z+depth*.5),
              (bar, height, depth), bar*.12)
        m.box(rim, (x, y+k*(height-bar)/2, z+depth*.5),
              (width-2*bar, bar, depth), bar*.12)


def cage():
    # Coordinates are relative to the centre of the north wall collision.
    # This grille always catches the player. There is a real shaft behind
    # the bars so a moving camera can see around them when the seal lifts.
    m = Casting()
    m.frame((0, -3.4, 0))
    m.box(PITCH, (0, 3.02, -5.23), (5.16, 6.05, .18))
    m.box(SLATE, (0, -.05, -2.44), (4.72, .12, 5.3))
    m.box(BLACK, (0, 3.45, -2.5), (4.86, .21, 5.24))
    for k in SIDES:
        m.box(FIR, (2.37*k, 1.94, -2.4), (.17, 3.94, 5.53))
        for z in (-.71, -2.36, -4.01):
            m.box(IRON, (2.21*k, 1.83, z), (.16, 3.77, .23), .015)
            m.box(DULL, (2.12*k, 1.83, z), (.035, 3.77, .082), tier=1)
        m.rod(ZINC, (k*2.02, 1.13, -.15), (k*2.02, 1.13, -5.04), .044)
        for z in (-.76, -2.22, -3.68):
            m.box(SLATE, (1.45*k, .026, z), (1.68, .07, 1.43))
        m.box(PAINT, (k*.83, 1.54, -5.03), (1.63, 3.08, .16), .036)
        for x in (.12, 1.52):
            m.box(ZINC, (k*x, 1.54, -4.91), (.03, 3.04, .044), .006)
        m.box(GLASS, (k*.79, 2.08, -4.9), (.61, .86, .045), .015)
        for i in range(-2, 3):
            m.box(GUN, (k*.79+i*.103, 2.08, -4.86), (.023, .88, .04), tier=1)
    for z in (-.75, -2.7, -4.59):
        m.box(GUN, (0, 3.32, z), (2.27, .16, .37), .032)
        m.box(GLASS, (0, 3.21, z), (1.86, .08, .27), .024)
        for i in range(-3, 4):
            m.box(BLACK, (i*.26, 3.20, z), (.031, .11, .38), tier=1)
    # Folding gate with alternating cross-braces on two rails.
    for i in range(-9, 10):
        x = i*.246
        m.box(GUN, (x, 1.77, .052), (.047, 3.5, .067), .008)
        if i == 9:
            continue
        for j in range(3):
            y = .17+j*1.04
            slope = 1 if (i+j)%2 else -1
            m.box(IRON, (x+.123, y+.52, .103), (.044, 1.07, .023),
                  axes=turn(Z, slope*.232))
        for y in (.16, 1.2, 2.24, 3.28):
            m.bolt((x, y, .125), .032, tone=BRONZE)
    for y in (.13, 1.2, 3.32):
        m.box(BRONZE, (0, y, .11), (4.56, .092, .058), .014)
    return m


def shutter():
    m = Casting()
    m.box(GUN, (0, 1.73, .207), (4.6, 3.44, .092), .027)
    m.box(PAINT, (0, 1.74, .255), (4.36, 3.23, .017))
    for i in range(-3, 4):
        m.box(BLACK, (i*.548, 1.72, .266), (.014, 3.18, .012), tier=1)
    for y in (.17, 1.07, 2.73, 3.32):
        m.box(GUN, (0, y, .296), (4.54, .173, .074), .012)
        m.box(IRON, (0, y+.065, .332), (4.49, .022, .021), .005, tier=1)
        for i in range(-5, 6):
            m.bolt((i*.43, y-.016, .334), .029, tone=IRON)
    for k in SIDES:
        m.box(BLACK, (2.18*k, 1.72, .326), (.14, 3.4, .041), .012)
        m.box(DULL, (2.17*k, 1.72, .35), (.037, 3.34, .018), tier=1)
        for y in (.64, 1.94, 3.01):
            m.box(GUN, (1.96*k, y, .291), (.3, .24, .056), .018)
            m.rod(IRON, (1.814*k, y, .32), (2.11*k, y, .32), .064, 12, 1)
        # Shallow observation slits. All three are barred and black.
        frame(m, (1.37*k, 1.91, .27), .65, .98, PITCH, BRONZE, .047, .076)
        for i in range(-3, 4):
            m.box(GUN, (1.37*k, 1.91+i*.113, .315), (.59, .054, .071),
                  axes=turn(X, -.39), tier=1)
        for i in range(6):
            m.box(BLACK, ((.35+i*.26)*k, .61, .278), (.16, .44, .023),
                  axes=turn(Z, k*.37), tier=1)
    # Heavy female socket for the locking spindle. The inscribed lips are
    # clearly darker than the three moveable indicator lights in the header.
    m.lathe(BRONZE, (0, 1.91, .24), [(.829, 0), (.829, .064), (.775, .109),
              (.681, .118), (.65, .087), (.65, .014)], steps=48, closed=True)
    m.lathe(PITCH, (0, 1.91, .26), [(.674, 0), (.674, .035)], steps=44)
    for i in range(12):
        axis = turn(Z, i*tau/12)
        m.bolt(V((0, 1.91, .352))+axis @ Y*.746, .037, tone=BRASS, tier=1)
        m.box(IRON, V((0, 1.91, .305))+axis @ Y*.548,
              (.085, .162, .027), .008, axes=axis, tier=1)
    return m


def spindle():
    m = Casting()
    m.lathe(DULL, V(), [(.177, -.043), (.222, -.021), (.218, .013),
            (.189, .036), (.12, .036), (.112, .046)], steps=24)
    m.lathe(GUN, V(), [(.094, .037), (.097, .063), (.088, .078)], steps=8)
    for i in range(3):
        axis = turn(Z, tau*i/3)
        m.box(BRONZE, axis @ Y*.375, (.128, .474, .079), .012, axes=axis)
        m.box(IRON, axis @ Y*.524, (.203, .179, .092), .021, axes=axis)
        m.bolt(axis @ Y*.52+Z*.048, .052, tone=BRASS, tier=1)
        m.box(NICKEL, axis @ Y*.302+Z*.041, (.029, .171, .013), axes=axis, tier=1)
    return m


def lintel():
    # Mount at (0, 0, -23.48). The shutter rises in the cavity behind
    # the arch. The columns have a deep return up to both solid piers.
    m = Casting()
    m.box(SLATE, (0, 5.84, .39), (6.59, 4.77, .31), .044)
    m.box(PAINT, (0, 4.14, .93), (4.72, 1.38, .78), .047)
    m.box(GUN, (0, 5.76, .64), (4.82, 2.26, .29), .028)
    m.box(PITCH, (0, 5.68, .84), (4.72, 1.66, .067))
    for i in range(10):
        m.box(IRON, (0, 4.97+i*.167, .937), (4.69, .075, .14),
              axes=turn(X, -.55), tier=1)
    for y, h, z in ((3.48,.13,1.35),(4.83,.14,1.37),(6.73,.19,1.31),(7.7,.26,1.46)):
        m.box(GUN, (0, y, z-.29), (6.79, h, .79), .028)
        m.box(BRONZE, (0, y+.01, z+.116), (6.85, h*.37, .064), .017)
    for x in (-.88, 0, .88):
        m.lathe(BRONZE, (x, 4.10, 1.30), [(.356, 0), (.36,.084), (.33,.12),
                (.29,.146), (.234,.15), (.209,.123), (.211,.044)], steps=28, closed=True)
        m.lathe(BLACK, (x, 4.1, 1.32), [(.25,0),(.237,.084)], steps=24)
        for i in range(4):
            a = (i+.5)*tau/4
            m.bolt((x+.313*cos(a), 4.1+.313*sin(a), 1.438), .032, tone=IRON)
    for k in SIDES:
        m.box(GUN, (1.822*k, 4.08, 1.36), (.92, .46, .14), .021)
        m.box(DULL, (1.826*k, 4.08, 1.442), (.88, .31, .035), .014)
        m.text(INK, (1.826*k, 4.08, 1.462), "UP" if k<0 else "DN", .16)
        m.box(GUN, (2.79*k, 3.63, 1.435), (1.06, 7.24, .12), .034)
        m.box(PAINT, (2.79*k, 3.54, 1.488), (.945, 6.76, .088), .022)
        m.box(IRON, (2.316*k, 2.18, .79), (.108, 4.33, 1.51), .018)
        m.box(BLACK, (2.344*k, 2.42, 1.56), (.156, 4.84, .131), .022)
        for x in (2.57, 3.02):
            m.rod(BRONZE, (x*k, .29, 1.55), (x*k, 6.83, 1.55), .105, 12)
            for y in (.49, 1.85, 3.41, 4.91, 6.63):
                m.rod(IRON, (x*k, y-.053, 1.55), (x*k, y+.053, 1.55), .146, 12, 1, .014)
                m.bolt((x*k, y, 1.69), .034, tone=BRONZE)
        for y in (.18, 6.9):
            m.box(IRON, (2.79*k, y, 1.51), (1.16, .32, .41), .046)
        # Recessed strip behind the front trim, 2.8 m from the centre.
        m.box(PITCH, (2.797*k,3.54,1.546), (.205,5.92,.057), .017)
        for i in range(6):
            m.box(GUN, (2.8*k,1.043+i,1.628), (.267,.039,.041), tier=1)
    m.box(GUN, (0, .032, .686), (4.59, .079, 1.167), .007)
    for i in range(-14, 15):
        m.box(IRON, (i*.144, .078, .71), (.049, .019, 1.063), tier=1)
    return m


PARTS = {"cage": cage, "shutter": shutter, "spindle": spindle, "lintel": lintel}
