"""T03. A travelling bobbin, four inlaid beds and the loom it belongs to.
The hitch faces positive Z and the roller axle is local X at y=.483m.
"""
from math import sin, cos, pi, tau
from kit import (Casting, X, Y, Z, V, ID, SIDES, turn, finish, IRON, GUN,
                 BRASS, BRONZE, NICKEL, BLACK, PITCH, LIGHT, WAX, OXIDE, CORD)
from masonry import FIR, DULL, ZINC, frame

PATENT = finish("293531",.49,.33)
PINE = finish("604134",.01,.71)
WINE = finish("683a2d",.09,.77)
TARNISH = finish("a88756",.71,.41)
TWINE = finish("ac7c54",.02,.92)
FIBRE = finish("c79872",.03,.86)
CLAMP = finish("44433e",.6,.6)
TEETH = finish("847766",.78,.41)


def undercarriage():
    m = Casting()
    m.box(PATENT,(0,.184,-.027),(.827,.153,1.098),.035,segments=2)
    for i in range(-2,3):
        m.box(PINE if i%2 else FIR,(i*.168,.252,-.027),(.164,.054,1.078),.008)
    for s in SIDES:
        x = s*.34
        m.box(CLAMP,(x,.078,-.027),(.116,.097,1.134),.023)
        m.box(BRONZE,(x,.021,-.025),(.132,.033,1.146),.01)
        m.box(BRONZE,(x,.14,.561),(.134,.32,.034),.013,turn(X,.49))
        m.box(BRONZE,(x,.14,-.611),(.133,.32,.034),.013,turn(X,-.49))
        m.box(IRON,(0,.29,s*.427),(.884,.046,.09),.008)
        for j in range(7):
            m.bolt((s*.412,.191,-.46+j*.146),.018,X,DULL,1)
        m.box(PATENT,(s*.309,.418,-.014),(.07,.357,.156),.023)
        for k in SIDES:
            m.box(PATENT,(s*.309,.385,-.014+k*.162),
                  (.068,.353,.054),.013,turn(X,-k*.895))
        m.rod(BRASS,(s*.262,.483,-.014),(s*.389,.483,-.014),.095,24)
        m.rod(BLACK,(s*.377,.483,-.014),(s*.398,.483,-.014),.071,19)
        m.bolt((s*.398,.483,-.014),.048,X,ZINC,0)
        m.rod(BRONZE,(x,.181,.516),(x,.559,.467),.021,12)
        m.rod(BRONZE,(x,.535,.468),(s*.087,.604,.467),.021,12)
        m.ring(BRASS,(s*.132,.606,.467),.038,.017,X,19,7,1)
        for k in SIDES:
            for j in (-1,0,1):
                m.bolt((j*.136,.317,k*.43),.014,Y,BRONZE,1)
    m.rod(PATENT,(0,.21,.484),(0,.625,.469),.075,20)
    m.rod(IRON,(-.367,.601,.467),(.367,.601,.467),.029,14)
    m.ring(BRASS,(0,.65,.473),.08,.019,Z,28,8)
    m.ring(BRONZE,(0,.644,.519),.055,.019,Y,28,8)
    frame(m,(0,.353,-.387),.48,.152,BLACK,BRONZE,.012,.02)
    return m


def bobbin():
    m = Casting()
    m.lathe(ZINC,(0,0,0),[(.064,-.302),(.089,-.283),(.089,.283),(.064,.302)],X,24)
    m.rod(WINE,(-.195,0,0),(.195,0,0),.166,36)
    for i in range(24):
        x = -.177+i*.01547
        tone = (TWINE,FIBRE,TWINE,WINE,TWINE)[i%5]
        m.ring(tone,(x,0,0),.164+.006*sin(i*.27),.01,X,32,5,1)
    for i in range(3):
        # Garnet yarn catches across the lay at three different angles.
        m.ring(FIBRE,(i*.019,0,0),.181,.0044,turn(Z,.47-i*.38)@X,36,5,2)
    for s in SIDES:
        m.rod(FIR,(s*.182,0,0),(s*.228,0,0),.202,32)
        m.ring(BRONZE,(s*.216,0,0),.204,.012,X,32,7)
        m.rod(BLACK,(s*.225,0,0),(s*.242,0,0),.178,32)
        m.rod(BRASS,(s*.235,0,0),(s*.25,0,0),.117,23)
        for j in range(16):
            a = tau*j/16
            m.box(TEETH,(s*.243,.174*cos(a),.174*sin(a)),(.032,.036,.034),.006,turn(X,a),1)
            if j%2==0:
                m.bolt((s*.251,.119*cos(a),.119*sin(a)),.012,X,NICKEL,2)
    return m


def foot():
    m = Casting()
    m.lathe(PATENT,(0,0,0),[(1.104,.001),(1.095,.019),(.964,.043),(.95,.055)],Y,56)
    m.ring(BRASS,(0,.03,0),1.032,.014,Y,64,6)
    m.ring(BRASS,(0,.064,0),.75,.019,Y,56,6)
    m.rod(CLAMP,(0,.057,0),(0,.071,0),.563,48)
    m.ring(TARNISH,(0,.069,0),.343,.02,Y,36,6)
    for i in range(32):
        m.frame((0,0,0),turn(Y,i*tau/32))
        m.box(DULL,(0,.054,.862),(.071,.028,.106),.005,tier=1)
        if i%2==0:
            m.bolt((0,.067,.864),.02,Y,BRONZE,2)
        m.box(IRON,(0,.061,.67),(.013,.029,.064 if i%4 else .099),.004,tier=1)
    m.frame()
    for j in range(-2,3):
        m.box(BRONZE,(j*.093,.079,0),(.042,.027,.293),.008)
    for s in SIDES:
        m.box(PITCH,(s*.444,.07,0),(.088,.019,.423),.01)
        m.box(TEETH,(s*.444,.082,0),(.068,.023,.217),.008)
        m.rod(IRON,(s*.39,.109,0),(s*.497,.109,0),.025,12)
    return m


PARTS = {"tow_carriage":undercarriage,"tow_bobbin":bobbin,"tow_bed":foot}


def shuttle():
    """The sewing machine on either edge. Gear axle and outlet face +Z."""
    m = Casting()
    m.lathe(PATENT,(0,0,0),[(.804,0),(.816,.083),(.739,.139),(.42,.255),
                            (.356,.938),(.478,.997)],Y,34)
    for h,r in ((.119,.773),(.27,.413),(.941,.367)):
        m.ring(BRONZE,(0,h,0),r,.027,Y,38,7)
    for s in SIDES:
        m.box(CLAMP,(s*.58,.541,-.135),(.174,.942,.199),.046,turn(Z,s*.181))
        m.curve(BRASS,[(s*.617,.174,.074),(s*.88,.473,.163),
                (s*.332,.94,.18),(s*.75,1.116,.28)],.043,9,7)
    m.box(FIR,(0,1.108,.12),(2.14,.232,1.16),.043)
    m.box(PATENT,(0,1.238,.119),(2.06,.091,1.043),.038)
    frame(m,(0,1.092,.711),1.87,.191,PITCH,BRONZE,.018,.034)
    # Cast arch, polished toe and end wheel.
    m.lathe(PATENT,(.625,1.26,-.033),[(.411,0),(.434,.071),(.367,.151),
              (.315,.211),(.218,.993),(.268,1.181),(.225,1.488)],Y,31)
    m.box(PATENT,(-.042,2.533,-.067),(1.786,.549,.582),.155,segments=3)
    m.rod(PATENT,(-.728,2.131,-.057),(-.728,2.764,-.057),.278,24)
    m.ring(BRASS,(-.728,2.187,-.057),.276,.019,Y,28,6)
    m.ring(BRONZE,(.625,1.442,-.033),.34,.023,Y,31,7)
    m.ring(BRONZE,(.625,1.548,-.033),.309,.018,Y,31,7)
    m.rod(IRON,(-.728,1.407,.032),(-.728,2.268,.032),.048,15)
    m.rod(NICKEL,(-.728,1.306,.112),(-.728,1.563,.112),.012,8)
    m.box(IRON,(-.701,1.325,.185),(.238,.063,.361),.021)
    for j in range(7):
        m.box(IRON,(-.601+.108*j,1.284,.182),(.062,.025,.383),.01,tier=1)
    m.rod(BRASS,(.073,1.285,.203),(.073,1.673,.203),.064,16)
    m.ring(BRONZE,(.073,1.58,.193),.168,.034,Z,22,6)
    m.ring(NICKEL,(.073,1.58,.21),.132,.012,Z,22,6)
    m.rod(GUN,(.887,2.53,-.075),(1.167,2.53,-.075),.137,24)
    m.ring(WINE,(1.085,2.53,-.075),.493,.061,X,44,8)
    m.ring(BRASS,(1.111,2.53,-.075),.441,.012,X,44,7)
    for j in range(8):
        a = tau*j/8
        m.rod(BRONZE,(1.085,2.53,-.075),(1.085,2.53+.466*cos(a),-.075+.466*sin(a)),.034,12)
    m.rod(BRASS,(.25,2.705,-.059),(.25,3.54,-.059),.04,14)
    m.rod(WINE,(.25,2.923,-.059),(.25,3.428,-.059),.207,27)
    for k in range(15):
        m.ring(TWINE if k%4 else FIBRE,(.25,2.946+k*.032,-.059),.207,.016,Y,28,5,1)
    for y in (2.907,3.458):
        m.rod(PINE,(.25,y-.022,-.059),(.25,y+.022,-.059),.267,27)
    m.curve(FIBRE,[(.06,3.204,.02),(-.63,3.345,.35),
            (-.692,2.888,.18),(-.732,1.46,.17)],.009,11,6,tier=0)
    frame(m,(-.047,2.551,.231),1.36,.277,BLACK,BRONZE,.023,.032)
    m.rod(IRON,(.577,1.944,.115),(.577,1.944,.259),.239,23)
    m.rod(WAX,(.577,1.944,.257),(.577,1.944,.291),.221,30)
    for j in range(-6,7):
        a=.3*j
        m.box(BLACK,(.577+.169*sin(a),1.944+.169*cos(a),.294),
              (.014,.044 if j%3==0 else .024,.008),0,turn(Z,-a),1)
    m.bolt((.577,1.944,.307),.024,Z,BRASS,0)
    return m


def reed():
    """A slotted guide, emerging from one side only."""
    m = Casting()
    m.box(PATENT,(0,0,0),(.83,.232,.273),.055,segments=2)
    for s in SIDES:
        m.box(BRONZE,(0,s*.139,0),(.949,.048,.29),.014)
        m.ring(BRASS,(s*.347,0,0),.159,.019,X,18,6)
        for t in SIDES:
            m.rod(IRON,(s*.4,.116,t*.116),(s*.39,.251,t*.109),.016,8,tier=1)
    for j in range(-4,5):
        tone = BRASS if j%2 else WINE
        m.box(tone,(j*.068,.0,.141),(.04,.185,.021),.003,turn(Z,-.288))
        m.box(tone,(j*.068,.0,-.141),(.04,.185,.021),.003,turn(Z,-.288))
    return m


PARTS.update(tow_loom=shuttle,tow_reed=reed)
