"""Abandoned reception ward. All junctions use the existing cover footprints."""
from math import cos, sin, tau, radians, pi
from random import Random

from kit import (Casting, V, X, Y, Z, SIDES, turn, finish,
                 BLACK, BRASS, BRONZE, GUN, IRON, NICKEL, PAINT, WAX,
                 OXIDE, VERDIGRIS, PEARL, PITCH, LIGHT, INK, CORD)
from masonry import frame, FIR, ZINC, TILE, DRESSED, SLATE, DULL, PORCELAIN, LABEL


def drawers():
    # The origin sits in the middle of the low cover, 80 cm above the floor.
    m = Casting()
    m.frame((0, -.8, 0))
    m.box(GUN, (0, .12, 0), (2.47, .24, 1.28), .032)
    m.box(BLACK, (0, .244, 0), (2.44, .033, 1.25))
    m.box(SLATE, (0, .867, 0), (2.44, 1.26, 1.18), .035)
    m.box(ZINC, (0, 1.53, 0), (2.527, .15, 1.32), .031, segments=2)
    m.box(IRON, (0, 1.601, 0), (2.39, .027, 1.214), .011, tier=1)
    for k in SIDES:
        for i in SIDES:
            m.box(IRON, (k*1.186, .874, i*.564), (.14, 1.24, .148), .019)
            m.box(GUN, (k*1.212, .879, i*.561), (.132, 1.152, .097), .011, tier=1)
        for j in SIDES:
            m.box(GUN, (0, .86+j*.636, k*.607), (2.316, .076, .075), .012)
    for k in SIDES:
        for j in range(2):
            x = k*.555
            y = .566+j*.594
            m.box(PITCH, (x, y, .593), (1.1, .6, .039), .017)
            m.box(PAINT if j == 0 else FIR, (x, y, .624), (1.069, .552, .062), .031, segments=2)
            m.box(IRON, (x, y, .653), (.972, .457, .019), .008, tier=1)
            m.box(FIR if j == 0 else PAINT, (x, y, .664), (.949, .437, .015), .007, tier=1)
            # Swing handle on a pair of flanged eyelets.
            m.box(BLACK, (x, y-.058, .676), (.424, .147, .017), .008, tier=1)
            for i in SIDES:
                p = (x+i*.178, y-.018, .662)
                m.lathe(IRON, p, [(.067, 0), (.061, .031), (.029, .042),
                                  (.021, .091)], steps=10, tier=1)
                m.rod(ZINC, (x+i*.178, y-.018, .748), (x+i*.178, y-.097, .726), .022, 8)
            m.rod(ZINC, (x-.202, y-.096, .726), (x+.202, y-.096, .726), .029, 10, 0, .006)
            # Pressed card slot with a torn index slip.
            m.box(BRONZE, (x, y+.117, .68), (.338, .119, .038), .014, tier=1)
            m.box(LABEL, (x, y+.12, .703), (.27, .078, .013), .006, tier=1)
            serial = 57+j*2+(1 if k==1 else 0)
            m.text(INK, (x, y+.12, .711), "R  /  %d" % serial, .04)
            for i in SIDES:
                for t in SIDES:
                    m.bolt((x+i*.441, y+t*.184, .674), .017)
            for t in SIDES:
                m.rod(GUN, (x+k*.51, y+t*.163-.069, .661), (x+k*.51, y+t*.163+.069, .661), .031, 8, 1)
    m.frame((0, -.8, 0), turn(Y, pi))
    frame(m, (0, .863, .595), 2.19, 1.129, FIR, IRON, .044, .07)
    frame(m, (-.398, .861, .627), 1.224, .856, PITCH, GUN, .059, .048)
    for i in range(-4, 5):
        m.box(IRON, (-.399, .865+i*.081, .667), (1.135, .025, .089),
              axes=turn(X, -.39), tier=1)
    m.box(PAINT, (.649, .86, .645), (.663, .842, .048), .019)
    for i in SIDES:
        for t in SIDES:
            m.bolt((.649+.273*i, .865+.37*t, .671), .027, tone=NICKEL)
        m.lathe(BRONZE, (.652+i*.137, .914, .665), [(.061,0),(.061,.035),(.021,.048)], steps=12)
    m.curve(CORD, [(.515,.914,.702),(.515,.161,.76),(.789,.161,.74),(.789,.914,.702)], .018)
    for side in SIDES:
        m.frame((0, -.8, 0), turn(Y, side*pi/2))
        frame(m, (0, .868, 1.225), .982, 1.089, PAINT, GUN, .043, .048)
        for y in (.525, .615, .705, 1.037, 1.127, 1.217):
            m.box(PITCH, (0,y,1.248), (.643,.066,.021), tier=1)
            m.box(IRON, (0,y+.021,1.268), (.651,.035,.038), axes=turn(X,-.41), tier=1)
        for t in SIDES:
            for i in SIDES:
                m.bolt((.38*t,.87+i*.457,1.249), .02)
    return m


PARTS = {"drawers": drawers}


def screen():
    # A wired-glass observation partition. The two opaque panes are
    # installed at runtime so only the pane under attention needs to change.
    m = Casting()
    m.frame((0, -2.2, 0))
    m.box(SLATE, (0, 2.2, 0), (7.2, 4.4, .44), .028)
    m.box(DRESSED, (0, 4.397, 0), (7.47, .24, .93), .043)
    m.box(GUN, (0, 4.537, 0), (7.63, .087, 1.03), .023)
    for k in SIDES:
        x = k*3.6
        m.box(DRESSED, (x,2.29,0), (.64,4.58,1.195), .047, segments=2)
        m.box(GUN, (x,.217,0), (.694,.415,1.227), .023)
        m.box(IRON, (x,4.581,0), (.753,.202,1.241), .021)
        m.box(SLATE, (x,4.718,0), (.783,.114,1.288), .029)
        m.box(GUN, (x+.288*k,2.5,0), (.096,4.091,.665), .012)
        for t in SIDES:
            m.box(IRON, (x+.333*k,2.505,.294*t), (.041,4.103,.061), .009, tier=1)
            for y in (.63,1.39,2.32,3.24,4.37):
                m.bolt((x+.355*k,y,.289*t), .026, axis=X*k, tone=GUN)
    palettes = [TILE, PORCELAIN, finish("70796d", .07, .32), finish("9c9b8a", .06, .52)]
    rng = Random(873)
    for k in SIDES:
        m.frame((0, -2.2, 0), turn(Y, 0 if k>0 else pi))
        m.box(GUN, (0,.145,.331), (6.6,.284,.162), .029)
        m.box(PITCH, (0,.837,.263), (6.601,1.15,.146))
        m.box(VERDIGRIS, (0,1.406,.349), (6.63,.163,.178), .025)
        m.box(ZINC, (0,1.509,.401), (6.58,.061,.142), .014)
        # Repaired ceramic wainscot. Missing tiles expose the dark ground.
        for row in range(4):
            for i in range(-10, 10):
                x = (i+.5)*.331
                y = .416+.263*row
                if rng.random()<.028:
                    continue
                mat = rng.choices(palettes, (65, 4, 17, 14))[0]
                m.box(mat, (x,y,.357+rng.uniform(-.003,.003)), (.326,.258,.049),
                      .007, axes=turn(Z,rng.uniform(-.008,.008)), tier=1)
        # Five sections. Angle-iron glazing bars stand proud of the pane.
        for i in range(6):
            x = (i-2.5)*1.24
            m.box(GUN, (x,2.5,.329), (.107,2.0,.172), .014)
            m.box(ZINC, (x,2.471,.414), (.04,1.937,.04), tier=1)
            for y in (1.613, 2.965, 3.379):
                m.bolt((x,y,.438), .032, tone=IRON)
        for y in (1.58, 2.943, 3.421):
            m.box(GUN, (0,y,.325), (6.29,.092,.158), .012)
            m.box(IRON, (0,y+.016,.406), (6.23,.024,.024), tier=1)
        for x in (-3.218, 3.218):
            m.box(BLACK, (x,2.444,.307), (.163,1.913,.156), .019)
        for t in SIDES:
            x = t*3.6
            m.box(GUN, (x,2.395,.594), (.38,4.031,.057), .015)
            m.rod(BRONZE, (x, .375, .628), (x, 4.489, .628), .083, 10)
            for y in (.543, 1.55, 3.38, 4.364):
                m.box(IRON, (x,y,.669), (.353,.096,.123), .021, tier=1)
                for sub in SIDES:
                    m.bolt((x+.129*sub,y,.734), .028, tone=BRONZE)
        # A ventilated header and a pair of dim caged inspection lamps.
        m.box(FIR, (0,3.916,.29), (6.61,.969,.178), .046)
        for i in range(-2,3):
            x = 1.238*i
            m.box(PITCH, (x,3.892,.38), (1.134,.568,.055), .026)
            if abs(i)==1:
                m.box(IRON, (x,3.89,.396), (.968,.361,.092), .03)
                m.box(finish("bdc0a9", .07, .29, .41), (x,3.893,.465), (.838,.172,.074), .033)
                for t in range(-3,4):
                    m.box(BLACK, (x+.114*t,3.886,.493), (.035,.244,.045), tier=1)
            else:
                for j in range(-2,3):
                    m.box(IRON, (x,3.896+j*.092,.422), (1.102,.046,.09),
                          axes=turn(X,-.48), tier=1)
        m.curve(CORD, [(-3.23,4.187,.495),(-1.72,3.631,.598),
                       (.18,4.348,.578),(1.294,4.006,.49)], .021, 16, 6)
    return m


PARTS["screen"] = screen
