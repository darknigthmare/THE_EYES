"""The west circuit. All pilots use the same screwed glass and feed valve."""
from math import tau

from kit import (Casting, V, X, Y, Z, SIDES, turn, finish, BLACK, BRASS,
                 BRONZE, GUN, IRON, NICKEL, PITCH)

SHELL = finish("384744", .27, .54)
BLOOD = finish("773722", .14, .43)
OIL = finish("191a17", .04, .31)


def sides(count=4, offset=0):
    for i in range(count):
        yield turn(Y, (i+offset)*tau/count)


def hurricane():
    # The yoke, vent and wick travel with the fuel. The glass itself is
    # fitted at runtime so the liquid meniscus can follow the carrier.
    m = Casting()
    m.lathe(BRONZE, V(), [(.175,-.317),(.219,-.302),(.22,-.258),
            (.204,-.249),(.204,-.202),(.212,-.198),(.212,-.178),(.144,-.166)], Y, 32)
    m.lathe(BLOOD,V(),[(.196,.177),(.214,.19),(.214,.207),
            (.193,.238),(.164,.244),(.136,.281),(.101,.282)],Y,32)
    m.lathe(BLACK,V(),[(.092,.257),(.101,.326),(.089,.342)],Y,20)
    m.lathe(BRASS,V(),[(.092,.322),(.117,.332),(.117,.35),(.095,.363),(.044,.371)],Y,24)
    m.ring(NICKEL,Y*.429,.077,.013,Z,28,7)
    m.rod(GUN,Y*.338,Y*.392,.038,12)
    m.ring(GUN,Y*.074,.198,.008,Y,32,5,1)
    m.ring(GUN,Y*-.082,.198,.008,Y,32,5,1)
    for h, r, tone in ((-.287,.22,GUN),(-.19,.212,NICKEL),(.19,.213,BRASS),(.232,.198,IRON)):
        m.ring(tone,Y*h,r,.007,Y,32,6,1)
    for axis in sides(8,.5):
        d = axis@Z
        m.rod(IRON,d*.197-Y*.18,d*.197+Y*.194,.011,7)
        m.bolt(d*.19+Y*.235,.012,Y,BRASS)
        m.rod(BRASS,d*.092+Y*.265,d*.098+Y*.339,.008,6,tier=2)
    for k in SIDES:
        m.lathe(GUN,X*k*.195,[(.05,-.036),(.051,.021),(.036,.039)],X*k,12,1)
        m.bolt((.234*k,0,0),.021,X*k,BRASS)
        m.curve(BRONZE,[(.208*k,.003,0),(.295*k,.02,0),
                         (.245*k,.213,0),(.204*k,.216,0)],.014,7,6,0)
    # A black enamel number at the foot, between two binding screws.
    m.box(BRASS,(0,-.224,.21),(.141,.138,.038),.017)
    m.box(PITCH,(0,-.223,.232),(.123,.117,.013),.009)
    for k in SIDES:
        m.bolt((.053*k,-.223,.236),.008)
    for axis in sides(16):
        d = axis@Z
        m.box(BLACK,d*.205-Y*.224,(.016,.031,.003),axes=axis,tier=2)
    return m


def dock():
    m = Casting()
    m.lathe(GUN,V(),[(.481,.018),(.504,.054),(.504,.112),(.472,.136),
            (.421,.141),(.413,.186),(.326,.227),(.304,.282)],Y,24)
    m.lathe(SHELL,V(),[(.343,.246),(.336,.281),(.314,.309),(.291,.749),
            (.336,.774),(.336,.817)],Y,24)
    m.lathe(BRONZE,V(),[(.324,.791),(.366,.806),(.364,.854),(.324,.873),
            (.281,.942),(.241,.939),(.233,.837)],Y,28)
    m.rod(OIL,Y*.829,Y*.935,.203,24)
    for i,axis in enumerate(sides(8,.5)):
        d = axis@Z
        m.bolt(d*.445+Y*.134,.033,Y,BRASS)
        m.rod(IRON,d*.336+Y*.242,d*.329+Y*.789,.025,8,1)
        if i%2==0:
            m.rod(GUN,d*.271+Y*.841,d*.227+Y*1.014,.033,10)
            m.bolt(d*.227+Y*1.014,.024,Y,BRASS,1)
    for axis in sides():
        m.frame(axes=axis)
        m.box(BRONZE,(0,.516,.306),(.398,.37,.11),.017)
        m.box(OIL,(0,.516,.365),(.35,.326,.018),.009)
        for k in SIDES:
            m.bolt((.174*k,.672,.359),.013)
            m.bolt((.174*k,.36,.359),.013)
    m.frame()
    for height,radius in ((.172,.424),(.255,.346),(.813,.363),(.924,.294)):
        m.ring(IRON,Y*height,radius,.012,Y,24,6,1)
    return m


def lamp_post():
    m = Casting()
    m.lathe(GUN,V(),[(.546,.014),(.572,.064),(.572,.152),(.544,.171),
            (.461,.182),(.441,.227),(.35,.256),(.322,.329)],Y,28)
    m.lathe(SHELL,V(),[(.334,.293),(.334,.414),(.27,.535),(.204,.579),
            (.185,1.091),(.268,1.18),(.269,1.331)],Y,24)
    for axis in sides(12):
        d = axis@Z
        m.bolt(d*.496+Y*.173,.038,Y,IRON,1)
        m.rod(BRONZE,d*.208+Y*.497,d*.19+Y*1.15,.016,7,1)
    for axis in sides():
        m.frame(axes=axis)
        m.curve(GUN,[(0,.251,.31),(0,.278,.533),
                      (0,.734,.396),(0,.802,.196)],.036,10,7,0)
        m.curve(BRONZE,[(0,.931,.18),(0,1.2,.43),
                          (0,1.408,.469),(0,1.476,.382)],.022,10,7,1)
    m.frame()
    for h,r,col in ((.164,.544,BRONZE),(.311,.34,BRONZE),(.574,.209,IRON),
                    (.987,.216,GUN),(1.2,.272,BRONZE)):
        m.ring(col,Y*h,r,.022,Y,24,6,1)
    m.lathe(GUN,V(),[(.267,1.229),(.388,1.289),(.421,1.329),
            (.423,1.385),(.401,1.426)],Y,28)
    return m


def lantern():
    # The same lantern fits the existing 1.425 m station plinth or a post.
    m = Casting()
    m.lathe(IRON,V(),[(.425,-.018),(.489,.016),(.489,.092),(.436,.118),
            (.419,.242),(.443,.436),(.462,.46),(.462,.524),(.41,.563)],Y,28)
    for axis in sides():
        m.frame(axes=axis)
        m.box(BLACK,(0,.273,.427),(.582,.372,.128),.022)
        m.box(BRASS,(0,.273,.495),(.572,.357,.026),.011)
        m.box(PITCH,(0,.273,.509),(.527,.315,.019),.012)
        for k in SIDES:
            for j in SIDES:
                m.bolt((.266*k,.273+.155*j,.509),.013)
    m.frame()
    m.lathe(SHELL,V(),[(.426,.484),(.536,.514),(.555,.577),(.527,.617),
            (.413,.65),(.41,.731),(.357,.783),(.243,.791)],Y,32)
    m.lathe(GUN,V(),[(.281,1.43),(.456,1.46),(.493,1.504),(.563,1.53),
            (.577,1.574),(.546,1.611),(.421,1.642),(.407,1.711),
            (.365,1.746),(.231,1.86),(.168,1.894),(.131,1.996)],Y,32)
    m.lathe(BRONZE,V(),[(.161,1.878),(.174,1.9),(.171,1.941),
            (.12,1.961),(.089,2.045),(.032,2.192)],Y,24)
    for axis in sides(8,.5):
        d = axis@Z
        m.rod(BRASS,d*.39+Y*.648,d*.39+Y*1.521,.023,7)
        m.rod(IRON,d*.386+Y*.662,d*.386+Y*.826,.036,10,1)
        m.rod(IRON,d*.386+Y*1.369,d*.386+Y*1.51,.036,10,1)
        m.bolt(d*.489+Y*.621,.029,Y)
        m.rod(BRONZE,d*.391+Y*1.692,d*.153+Y*1.941,.019,7,1)
        m.box(BLACK,d*.408+Y*1.683,(.16,.057,.014),axes=axis,tier=2)
    for h,r,tone in ((.09,.482,BRONZE),(.613,.541,BRONZE),(.73,.41,BRASS),
                     (.856,.362,IRON),(1.386,.362,IRON),(1.526,.535,BRONZE),
                     (1.614,.527,BRASS),(1.712,.398,IRON)):
        m.ring(tone,Y*h,r,.014,Y,32,6,1)
    return m


def boundary():
    # The outer edge lines up with ThirdWorld.REFUGE_RADIUS. Keep the
    # stone in the gaps, so crossed circles never hide trap markings.
    m = Casting()
    m.lathe(BRONZE,V(),[(2.933,.016),(2.994,.016),(3,.029),(2.988,.038),
            (2.954,.039),(2.926,.032)],Y,80,closed=True)
    for i,axis in enumerate(sides(48)):
        major = i%4==0
        m.box(GUN if major else IRON, axis@Z*(2.89 if major else 2.946)+Y*.037,
              (.097 if major else .04,.017,.19 if major else .077),.004,axis,0 if major else 1)
        if major:
            m.bolt(axis@Z*2.965+Y*.045,.026,Y,BRASS,1)
    return m


PARTS = {"hurricane": hurricane, "cell_dock": dock, "lamp_post": lamp_post,
         "lantern": lantern, "boundary": boundary}
