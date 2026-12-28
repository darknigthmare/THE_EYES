"""Twelve. The silver tester's cabinets. Worn gilding, dark carved
timber, a vertical sash and a zinc-lined pocket over every opening."""
from math import cos, sin, pi
from random import Random
from kit import (Casting, X, Y, Z, SIDES, turn, finish, IRON, GUN, BRASS,
                 BRONZE, NICKEL, PITCH, BLACK, VERDIGRIS, WAX)
from masonry import ZINC, DULL, PORCELAIN, LABEL, GLASS

PLUM = finish("372825", .03, .44)
VELVET = finish("47292a", .0, .87)
TAR = finish("221f1c", .14, .38)
REPAIR = finish("62483a", .06, .62)
DUST = finish("76705b", .36, .51)
WHITE = finish("e6d9bb", .09, .27, .33)
OLD = finish("816442", .48, .55)
STAIN = finish("5c4436", .12, .43)


def arch():
    m = Casting()
    # Sleeve, bells and cane moulding sit clear of the travelling glass.
    for sign in SIDES:
        x = sign*1.275
        m.box(PLUM, (x, 1.497, 0), (.366, 2.98, .464), .019)
        for y, h, shade in ((.19,.38,TAR),(.409,.045,OLD),
                            (2.628,.112,BRONZE),(2.723,.096,TAR)):
            m.box(shade, (x,y,0), (.395,h,.53), min(.017,h*.31))
        for end in SIDES:
            z = end*.228
            m.lathe(PLUM, (x,0,z), [(.108,.398),(.123,.44),(.122,.476),
                    (.106,.513),(.087,.534),(.087,2.38),(.1,2.448),
                    (.146,2.5),(.146,2.54),(.127,2.59)], Y, 20)
            for y in (.469,.532,2.392,2.5):
                m.ring(BRONZE, (x,y,z), .115,.012, Y, 16, 6, 1)
            for k in range(-2,3):
                a = k*.49
                base = (x+sin(a)*.087, .58, z+end*cos(a)*.087)
                m.rod(STAIN, base, (base[0],2.362,base[2]), .012, 6, 1)
            m.box(GUN,(x,.209,end*.27),(.263,.182,.04),.012,tier=1)
        for j in SIDES:
            m.bolt((x+.094*j,.21,.293),.022,tone=BRONZE)
        # Button with chipped ceramic surround.
        m.lathe(OLD,(x,1.15,.293),[(.095,.0),(.102,.034),(.099,.057),(.061,.083)])
        m.ring(BRASS,(x,1.15,.358),.082,.008,steps=24,sides=5,tier=1)
        m.lathe(PORCELAIN,(x,1.15,.369),[(.045,0),(.04,.035),(.028,.046)],tier=1)
        m.rod(NICKEL,(x,2.98,0),(x,3.994,0),.044,10)
        m.lathe(BRONZE,(x,3.187,.018),[(.076,0),(.119,.032),(.121,.073),(.101,.107),
                (.086,.148),(.111,.293),(.073,.34),(.017,.416)],Y,20,1)
    # The cap and fascia are split front-to-back, leaving the lift slot.
    for end in SIDES:
        for y,h,shade in ((2.816,.19,PLUM),(2.938,.051,BRONZE),(3.079,.238,TAR),
                          (3.214,.04,DULL),(3.269,.089,PLUM)):
            m.box(shade,(0,y,end*.266),(2.984,h,.189),min(.022,.31*h))
        m.box(PITCH,(0,3.067,end*.365),(1.024,.213,.057),.021)
        for side in SIDES:
            for i in range(10):
                x = (.571+i*.087)*side
                m.box(OLD,(x,3.071,end*.366),(.022,.175,.038),.005,tier=1)
    for s in SIDES:
        a = (s*1.33,3.263,.121)
        b = (s*.264,3.514,.116)
        m.curve(STAIN,[a,(s*.87,3.827,.183),(s*.672,3.117,.18),b],.072,15,8,0)
        m.curve(OLD,[(s*1.33,3.294,.188),(s*.87,3.858,.25),(s*.672,3.148,.246),
                     (s*.264,3.545,.184)],.014,15,6,1)
        m.ring(BRONZE,(s*.731,3.359,.154),.091,.014,steps=20,sides=6,tier=1)
    m.lathe(TAR,(0,3.461,.128),[(.338,-.018),(.334,.058),(.299,.092),(.252,.115)])
    m.ring(DULL,(0,3.461,.233),.282,.021,steps=32,sides=7)
    m.ring(BRONZE,(0,3.461,.244),.251,.009,steps=32,sides=5,tier=1)
    for i in range(24):
        a = pi*i/12
        m.box(OLD,(.219*sin(a),3.461+.219*cos(a),.253),(.01,.033,.01),axes=turn(Z,-a),tier=2)
    return m


def shutter():
    m = Casting()
    # Reflective front inserted by the renderer at z = .088.
    m.box(GUN,(0,1.368,-.027),(2.18,2.714,.146),.019)
    for s in SIDES:
        x = s*1.028
        m.box(TAR,(x,1.365,.04),(.129,2.69,.105),.019)
        m.box(DULL,(s*.968,1.365,.089),(.022,2.521,.037),.005)
        m.box(OLD,(s*1.074,1.364,.086),(.012,2.694,.036),tier=1)
        for j in range(12):
            m.bolt((x,.181+j*.213,.096),.018,tone=IRON,tier=2)
        for y in (.17,1.83,2.541):
            m.box(OLD,(s*.937,y,.099),(.179,.037,.025),.006,tier=1)
            m.bolt((s*.891,y,.114),.011,tone=BRONZE)
    for y in (.066,2.653):
        m.box(TAR,(0,y,.048),(2.174,.103,.106),.013)
        m.box(DULL,(0,y,.097),(2.104,.022,.021),.005)
    for s in SIDES:
        m.box(STAIN,(s*.853,1.381,-.104),(.103,2.547,.052),.016)
        m.box(OLD,(0,1.31+s*.912,-.136),(1.96,.096,.043),.012,tier=1)
        m.box(TAR,(s*.438,1.28,-.109),(.74,1.598,.056),.007)
    # A thin tarnished plaque carries the witness marks.
    m.box(BLACK,(0,.462,.113),(1.026,.317,.057),.011)
    for x in SIDES:
        m.box(BRONZE,(x*.517,.462,.146),(.018,.331,.033),tier=1)
        m.box(BRONZE,(0,.462+x*.158,.146),(1.042,.018,.033),tier=1)
        m.bolt((x*.449,.462,.142),.023,tone=DULL,tier=1)
    return m


def wall():
    m = Casting()
    rng = Random(86519)
    m.box(TAR,(0,1.575,0),(3.069,3.15,.297),.01)
    for side in SIDES:
        m.frame((0,0,0),turn(Y,0 if side>0 else pi))
        m.box(PLUM,(0,.182,.148),(3.078,.364,.099),.013)
        m.box(OLD,(0,.373,.192),(3.071,.026,.072),tier=1)
        for i in range(-2,3):
            x = i*.602
            m.box(VELVET,(x,1.793,.152),(.552,2.651,.055),.012)
            for s in SIDES:
                m.box(STAIN,(x+s*.248,1.771,.187),(.022,2.481,.018),tier=1)
                for j in range(6):
                    y = rng.uniform(.536,2.945)
                    m.box(rng.choice((TAR,PLUM,REPAIR)),(x+s*rng.uniform(.064,.229),y,.179),
                          (rng.uniform(.004,.021),rng.uniform(.08,.26),.005),tier=2)
            cell = (-.168,1.717),(.0,2.227),(.168,1.717),(.0,1.207)
            for a,b in zip(cell,cell[1:]+cell[:1]):
                m.rod(OLD,(x+a[0],a[1],.19),(x+b[0],b[1],.19),.012,6,1)
        for i in range(6):
            x = (i-2.5)*.602
            m.box(PLUM,(x,1.809,.167),(.063,2.81,.112),.012)
        for y in (.437,3.146):
            m.box(PLUM,(0,y,.199),(3.111,.092,.102),.014)
        m.box(DUST,(0,3.195,.19),(3.123,.059,.131),.018)
        # One shaded carriage light with a brass harp.
        m.lathe(OLD,(0,1.935,.208),[(.112,0.),(.165,.033),(.151,.065),(.094,.082)])
        m.rod(BRASS,(0,1.935,.264),(0,1.935,.476),.028,12)
        m.rod(OLD,(0,1.935,.476),(0,2.244,.476),.042,12)
        m.lathe(GLASS,(0,2.102,.473),[(.051,0.),(.074,.05),(.078,.262),(.044,.302)],Y,20)
        m.lathe(BRONZE,(0,2.314,.473),[(.186,0.),(.209,.017),(.204,.033),(.074,.141),(.04,.211)],Y,24)
        m.ring(BRASS,(0,2.115,.473),.086,.011,Y,18,6,1)
        for j in range(6):
            a = pi*j/3
            x, z = .086*cos(a), .473+.086*sin(a)
            m.rod(DULL,(x,2.102,z),(x,2.32,z),.008,6,1)
    return m


def engraving():
    m = Casting()
    m.rod(WHITE,(-.213,0,0),(.189,0,0),.017,10)
    for s in SIDES:
        m.rod(WHITE,(.084,s*.093,0),(.204,0,0),.019,10)
    m.ring(OLD,(-.213,0,0),.035,.009,steps=14,sides=6)
    return m


def scratch():
    m = Casting()
    points = [(-.051,-.111,.0),(-.012,-.026,.0),(-.018,-.003,.0),(.042,.108,0)]
    for a,b in zip(points,points[1:]):
        m.rod(WHITE,a,b,.012,8)
    m.rod(WAX,(-.028,-.101,0),(.003,-.04,0),.006,6,1)
    m.rod(WAX,(.023,.024,0),(.07,.106,0),.004,6,1)
    return m


PARTS = dict(glass_arch=arch, glass_sash=shutter, glass_wall=wall,
             glass_etch=engraving, glass_mark=scratch)
