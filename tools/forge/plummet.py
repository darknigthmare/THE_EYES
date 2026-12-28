"""Six. A mortuary lift with a pendulous proof weight and brass telltales."""
from math import sin, cos, pi, tau
from random import Random
from kit import (Casting, X, Y, Z, SIDES, turn, finish, IRON, GUN, BRASS,
                 BRONZE, NICKEL, PITCH, BLACK, VERDIGRIS, WAX)
from masonry import ZINC, DULL, PORCELAIN, LABEL

HEEL = finish("342d26", .11, .68)
COPPER = finish("986744", .57, .41)
CORK = finish("594634", .18, .66)
IVORY = finish("cfbc8d", .15, .41, .12)
BLOOD = finish("75372d", .24, .58)


def bed():
    m = Casting()
    rng = Random(6214)
    m.box(GUN,(0,-.183,0),(3.86,.321,3.126),.039)
    # Jointed boards under an open iron shoe. Keep clear of the glass.
    for i in range(-7,8):
        x = i*.242
        m.box(rng.choice([HEEL,HEEL,CORK]),(x,-.032,0),(.239,.064,2.966),.007)
        for k in SIDES:
            for d in range(2):
                m.rod(PITCH,(x+.031*k,.001,k*1.41),(x+.062*k,.001,k*rng.uniform(.9,1.31)),.003,5,2)
    for sign in SIDES:
        m.box(IRON,(0,-.069,sign*1.497),(3.858,.163,.135),.018)
        m.box(BRONZE,(0,.012,sign*1.455),(3.774,.016,.028),.004, tier=1)
        m.box(IRON,(sign*1.846,-.079,0),(.137,.208,2.91),.018)
        for n in range(-5,6):
            m.bolt((sign*1.844,.025,n*.251),.023,Y,BRONZE,1)
            m.bolt((n*.327,.015,sign*1.5),.024,Y,ZINC,1)
        # Recess for the underplate lead glass.
        m.box(BRONZE,(sign*1.237,.004,0),(.08,.047,1.98),.009)
        m.box(IRON,(0,.004,sign*.969),(2.43,.047,.067),.009)
        for i in range(8):
            m.box(IRON,(sign*1.53,.014,(i-3.5)*.303),(.411,.047,.11),.009,tier=1)
        for i in range(-5,6):
            m.box(ZINC,(i*.241,.006,sign*1.19),(.113,.029,.245),.009,turn(Y,sign*.5),1)
    m.box(BLACK,(0,.007,0),(2.42,.022,1.897),.006)
    m.lathe(IRON,(0,.008,0),[(.714,.01),(.701,.029),(.669,.038),(.653,.051)],Y,40)
    m.ring(BRASS,(0,.054,0),.626,.016,Y,42,6)
    m.ring(VERDIGRIS,(0,.056,0),.528,.009,Y,40,5,1)
    for i in range(24):
        a = i*tau/24
        m.box(IVORY if i%3==0 else BRONZE,(sin(a)*.568,.061,cos(a)*.568),
              (.019,.019,.073 if i%3==0 else .04),.003,turn(Y,a),1)
    return m


def gantry():
    m = Casting()
    # Forked head, four iron guides and the brass stop at each landing.
    for side in SIDES:
        x = side*2.045
        m.box(IRON,(x,1.598,-.7),(.173,3.226,.202),.015)
        for z in (-.81,-.59):
            m.box(ZINC,(x,1.599,z),(.233,3.16,.045),.009,tier=1)
        for y in (.16,2.98):
            m.box(BRONZE,(x,y,-.7),(.304,.183,.334),.018)
            m.bolt((x,y,-.517),.04,Z,tone=NICKEL)
        m.rod(IRON,(x,2.56,-.63),(x*.69,3.17,-.63),.07,8)
        m.rod(BRASS,(x-.106*side,.33,-.486),(x-.106*side,2.612,-.486),.02,8,1)
        # Two closed-side bars make each opening legible from a low angle.
        m.box(IRON,(x,-.073,0),(.19,.168,3.36),.018)
        for k in SIDES:
            m.box(BRONZE,(x,.031,k*1.41),(.204,.067,.312),.015)
        for i in range(16):
            m.box(PORCELAIN,(x,.592+i*.11,-.564),(.138 if i%4==0 else .062,.017,.024),.002,tier=2)
        m.box(IRON,(x*1.02,-1.36,-.698),(.129,2.71,.14),.009)
    for slot in SIDES:
        m.box(IRON,(0,-.075,slot*1.671),(4.25,.182,.129),.014)
    m.box(GUN,(0,3.229,-.7),(4.325,.226,.312),.023)
    m.box(BRONZE,(0,3.31,-.54),(4.241,.046,.039),.006,tier=1)
    for x in (-1.803,-1.269,-.73,.73,1.269,1.803):
        m.bolt((x,3.224,-.54),.033,Z,BRASS,1)
    m.box(PITCH,(0,2.874,-.6),(1.54,.456,.191),.026)
    m.box(BRONZE,(0,2.874,-.49),(1.502,.424,.032),.014)
    m.box(BLACK,(0,2.874,-.47),(1.4,.352,.018),.007)
    for side in SIDES:
        m.lathe(IRON,(side*1.57,3.166,-.53),[(.161,.0),(.19,.03),(.188,.058),(.136,.071),(.084,.077),(.073,.124)],Z,18)
        m.ring(BRASS,(side*1.57,3.166,-.447),.139,.011,Z,22,6,1)
        m.bolt((side*1.57,3.166,-.4),.038,Z,tone=NICKEL)
    # A pulley over one end of the mirror carries the pendulum chain.
    m.lathe(BRONZE,(.884,2.992,-.70),[(.109,.0),(.113,.104),(.192,.128),(.207,.182),(.206,.22)],Y,20)
    return m


def lead():
    m = Casting()
    m.lathe(ZINC,(0,0,0),[(.042,0),(.134,.107),(.17,.178),(.17,.273),(.103,.397),
             (.091,.426),(.058,.45),(.057,.474)],Y,24)
    for y,r,t in ((.14,.152,.014),(.189,.17,.009),(.25,.169,.011),(.397,.109,.016)):
        m.ring(BRONZE,(0,y,0),r,t,Y,24,7,1)
    for i in range(12):
        a = i*pi/6
        m.rod(BLOOD,(sin(a)*.17,.179,cos(a)*.17),(sin(a)*.165,.281,cos(a)*.165),.009,6,2)
    m.ring(IRON,(0,.516,0),.058,.017,Z,18,6)
    return m


def selector():
    m = Casting()
    m.box(GUN,(0,0,0),(1.36,.975,.246),.027)
    m.lathe(BRONZE,(0,0,.125),[(.408,0),(.427,.026),(.427,.082),(.367,.094)],Z,36)
    m.lathe(BLACK,(0,0,.211),[(.371,0),(.366,.012)],Z,36)
    m.ring(BRASS,(0,0,.22),.34,.009,steps=32,sides=6,tier=1)
    for i in range(3):
        a = i*tau/3.
        m.rod(IVORY,(.254*sin(a),.254*cos(a),.225),(.322*sin(a),.322*cos(a),.225),.018,10)
    for k in SIDES:
        for j in SIDES:
            m.bolt((k*.574,j*.397,.125),.042,Z,tone=IRON,tier=1)
    return m


def handle():
    m = Casting()
    m.lathe(BRONZE,(0,0,0),[(.106,0),(.104,.051),(.063,.089)],Z,18)
    m.box(BRASS,(0,.103,.057),(.046,.263,.046),.011)
    m.rod(BLOOD,(0,.201,.06),(0,.201,.227),.034,12)
    m.bolt((0,0,.087),.03,Z,tone=ZINC,tier=1)
    return m


def token(index):
    m = Casting()
    if index==0:
        m.lathe(COPPER,(0,0,0),[(.208,0),(.202,.012),(.144,.021)],Y,20)
        m.ring(IVORY,(0,.02,0),.186,.026,Y,24,6)
        for i in range(12):
            a = i*tau/12
            m.rod(IVORY,(sin(a)*.267,.012,cos(a)*.267),(sin(a)*.43,.012,cos(a)*.43),.022,7)
    if index==1:
        points = [(sin(i*pi/5)*r,.015,-cos(i*pi/5)*r) for i in range(10) for r in [.206 if i%2 else .461]]
        for i in range(10):
            m.rod(IVORY,points[i],points[(i+1)%10],.035,8)
    if index==2:
        # Inlaid bone with a copper edge and three fixing pins. Both tips
        # taper to a narrow solid section, without crossing the inner arc.
        angles = [(i-20)*.107 for i in range(41)]
        outer = [(-.425*cos(a),.014,.425*sin(a)) for a in angles]
        inner = [(.278-.39*cos(a*.678),.014,.353*sin(a*.678)) for a in angles]
        m.strip(IVORY,inner,outer,(0,.043,0),.004)
        for trace in [inner,outer]:
            for a,b in zip(trace,trace[1:]):
                m.rod(COPPER,a,b,.018,7,1)
        for index in (10,20,30):
            a,b = inner[index],outer[index]
            m.bolt(((a[0]+b[0])*.5,.035,(a[2]+b[2])*.5),.016,Y,BRONZE,2)
    return m


PARTS = dict(span_bed=bed, span_hoist=gantry, plummet=lead,
             span_dial=selector, span_handle=handle, span_sun=lambda:token(0),
             span_star=lambda:token(1), span_moon=lambda:token(2))
