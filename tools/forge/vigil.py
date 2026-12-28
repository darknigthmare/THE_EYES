"""Vigil over the foundlings. Cast tallow bowls, mortuary tokens and shroud.

The body of each light is reusable. The signs beside the wick are actual
raised reliefs, retained at all distances. Two readable faces per vessel.
"""
from math import sin, pi, tau
from random import Random

from kit import (Casting, V, X, Y, Z, SIDES, turn, finish, IRON, GUN, BRASS,
                 BRONZE, NICKEL, BLACK, PITCH, WAX, OXIDE, LIGHT, VERDIGRIS)
from masonry import FIR, ZINC, DULL, frame, PORCELAIN, LABEL, TILE, SLATE

TALLOW = finish("c3a577",.04,.42,.04)
BONE = finish("dec497",.08,.46,.18)
ASH = finish("484542",.15,.88)
CLOTH = finish("463a36",.01,.92)
VELVET = finish("332929",.02,.92)
TWINE = finish("ad8762",.18,.66)
ENAMEL = finish("293331",.16,.41)
HONEY = finish("e9ab52",.35,.35,.17)
INK = finish("161616",.03,.83)


def font():
    m = Casting()
    m.lathe(SLATE,(0,0,0),[(.386,0),(.408,.041),(.406,.118),
            (.361,.145),(.323,.163),(.307,.228),(.268,.269)],Y,23)
    m.lathe(VERDIGRIS,(0,0,0),[(.223,.249),(.246,.293),(.241,.332),
            (.187,.349),(.101,.558),(.11,1.022),(.182,1.153),
            (.211,1.228),(.268,1.308)],Y,20)
    m.ring(DULL,(0,.342,0),.212,.017,Y,26,6,1)
    m.lathe(BRONZE,(0,0,0),[(.18,1.167),(.209,1.219),(.296,1.247),
            (.36,1.313),(.38,1.411),(.395,1.418),(.385,1.462),
            (.353,1.461),(.296,1.338),(.192,1.318)],Y,29)
    m.lathe(TALLOW,(0,0,0),[(.291,1.332),(.358,1.426),(.367,1.457),
            (.331,1.47),(.243,1.446),(.13,1.434)],Y,38)
    m.ring(BRASS,(0,1.417,0),.386,.017,Y,32,7)
    m.rod(ASH,(0,1.434,0),(0,1.442,0),.13,18)
    m.rod(INK,(0,1.44,0),(-.012,1.506,.015),.013,8)
    rng = Random(727)
    for i in range(12):
        m.frame(axes=turn(Y,tau*(i+rng.random()*.55)/12))
        drop = rng.uniform(.027,.134)
        p = (0,1.45-drop,.4)
        m.curve(TALLOW,[(0,1.46,.344),(.019,1.49,.409),p,p],.008+rng.random()*.01,5,6,1)
        m.rod(TALLOW,p,(-.004,1.439-drop,.397),.014,8,2,.005)
    for k in SIDES:
        m.frame(axes=turn(Y,pi*.5*k))
        m.curve(GUN,[(0,.219,.243),(0,.66,.361),
                     (0,.975,.128),(0,1.294,.345)],.028,10,7,0)
        m.ring(BRONZE,(0,.47,.304),.069,.018,X,16,6,1)
        m.bolt((0,1.308,.355),.043,Z,IRON,1)
    for side in (0,pi):
        m.frame(axes=turn(Y,side))
        m.box(FIR,(0,.821,.161),(.654,.695,.112),.031)
        frame(m,(0,.892,.223),.653,.491,ENAMEL,BRONZE,.023,.023)
        frame(m,(0,.557,.218),.631,.149,BLACK,DULL,.018,.024)
        m.rod(PITCH,(0,.97,.222),(0,.97,.257),.134,21)
        m.ring(DULL,(0,.97,.259),.127,.011,Z,21,5,1)
        for k in SIDES:
            m.bolt((k*.28,1.082,.236),.019,Z,BRASS,1)
            m.bolt((k*.28,.814,.236),.017,Z,IRON,1)
    return m


def seal(i):
    m = Casting()
    if i==0:  # enamel crown, two roots
        m.box(BONE,(0,.032,0),(.148,.107,.041),.029,segments=3)
        for k in SIDES:
            m.curve(BONE,[(.033*k,.029,0),(.061*k,-.045,0),(.04*k,-.058,0),
                          (.028*k,-.086,0)],.017,7,7,0)
        m.rod(TALLOW,(0,.008,.021),(0,.076,.022),.005,7,2)
    elif i==1:
        for k in SIDES:
            m.ring(BONE,(k*.043,0,k*.014),.049,.011,Z,19,7)
            m.rod(TWINE,(k*.009,-.038,0),(k*.039,-.094,0),.011,7)
        m.rod(WAX,(0,.023,-.01),(0,-.013,.018),.02,9)
    elif i==2:
        m.ring(BONE,(0,.052,0),.034,.013,Z,17,7)
        m.rod(BRASS,(0,.017,0),(0,-.099,0),.014,8)
        for y in (-.039,-.074):
            m.box(BONE,(.018,y,0),(.048,.019,.022),.004)
    elif i==3:
        m.rod(BONE,(0,-.092,0),(0,.092,0),.011,7)
        for k in SIDES:
            m.rod(BONE,(0,-.045*k,0),(k*.063,.024-.045*k,0),.012,7)
            m.rod(BONE,(k*.063,.024-.045*k,0),(k*.057,.039-.045*k,0),.009,7)
    else:
        m.lathe(BONE,(0,0,0),[(.003,-.101),(.017,-.052),(.017,.068),(.051,.077),
                 (.051,.093)],Y,11)
        m.rod(BRONZE,(-.027,.001,.02),(.027,.025,.02),.008,7,1)
    return m


def tablet():
    m = Casting()
    m.box(FIR,(0,2.284,0),(2.12,1.698,.188),.044)
    for k in SIDES:
        m.box(GUN,(k*.941,1.612,0),(.137,3.124,.334),.028)
        m.box(SLATE,(k*.941,.235,0),(.234,.383,.481),.022)
        m.curve(BRONZE,[(k*1.011,1.1,0),(k*1.292,1.4,0),
                        (k*1.268,1.69,0),(k*.977,1.864,0)],.046,9,7)
        m.lathe(DULL,(k*.941,3.148,0),[(.125,0),(.133,.058),
                (.086,.078),(.053,.133),(.031,.21)],Y,14)
    m.box(IRON,(0,3.136,0),(2.188,.084,.307),.016)
    m.box(IRON,(0,1.443,0),(2.182,.096,.335),.013)
    for side in (0,pi):
        m.frame(axes=turn(Y,side))
        frame(m,(0,2.28,.116),1.81,1.596,ENAMEL,BRONZE,.049,.043)
        m.box(DULL,(0,2.817,.139),(1.649,.013,.018))
        m.box(DULL,(0,1.789,.139),(1.649,.013,.018))
        for i in range(5):
            y = 2.71-.204*i
            m.box(PITCH,(0,y,.138),(1.599,.18,.019),.008)
            m.box(BRONZE,(-.528,y,.154),(.012,.148,.014),tier=1)
            m.box(BRONZE,(.398,y,.154),(.012,.148,.014),tier=1)
            for k in SIDES:
                m.bolt((k*.947,y,.17),.025,Z,NICKEL,1)
        for k in SIDES:
            m.bolt((k*.939,2.929,.164),.045,Z,BRASS,1)
            m.bolt((k*.939,1.636,.164),.049,Z,BRASS,1)
    return m


def socket():
    m = Casting()
    m.lathe(SLATE,(0,0,0),[(.34,0),(.387,.063),(.381,.182),(.277,.21),
            (.231,.363),(.187,.62),(.239,.884),(.297,.899)],Y,26)
    m.lathe(BRONZE,(0,0,0),[(.273,.842),(.32,.865),(.333,.937),(.361,.971),
            (.351,1.016),(.318,1.015),(.268,.972),(.123,.967)],Y,22)
    m.ring(BRASS,(0,.959,0),.34,.017,Y,24,7)
    for i in range(4):
        m.frame(axes=turn(Y,i*pi/2))
        frame(m,(0,.612,.212),.466,.224,BLACK,DULL,.021,.027)
    return m


def ember():
    # A small hand brazier, modelled about the palm at the origin.
    m = Casting()
    m.lathe(GUN,(0,0,0),[(.147,0),(.151,.049),(.169,.107),
            (.208,.161),(.215,.192),(.229,.213),(.234,.269),
            (.249,.275),(.252,.31),(.212,.314),(.133,.125)],Y,24)
    m.ring(BRASS,(0,.309,0),.233,.014,Y,29,7)
    m.ring(DULL,(0,.06,0),.161,.015,Y,24,7)
    for i in range(12):
        m.frame(axes=turn(Y,tau*i/12))
        m.bolt((0,.24,.231),.023,Z,OXIDE,1)
        m.rod(BRASS,(0,.071,.158),(0,.224,.233),.009,7,1)
    m.frame()
    m.rod(OXIDE,(0,.26,0),(0,.277,0),.199,18)
    rng = Random(31)
    for i in range(26):
        radial = turn(Y,tau*i/26)
        at = radial@V((0,.294,rng.uniform(.028,.158)))
        m.box((LIGHT,OXIDE,ASH)[i%3],at,(.075,.07,.092),.016,
              radial@turn(X,rng.random()),tier=1)
    return m


def shroud():
    # The creases have real depth. The rail itself is suspended above
    # head height. Its hem has the same 60 mm opening as the sight test.
    m = Casting()
    m.rod(BRONZE,(-1.264,3.11,0),(1.264,3.11,0),.037,13)
    for k in SIDES:
        m.rod(BRASS,(k*1.196,3.11,0),(k*1.237,3.11,0),.068,11)
        m.rod(TWINE,(k*1.108,3.116,0),(k*1.108,3.566,0),.013,7,1)
    for i in range(24):
        x = i*.1-1.15
        tilt = .36 if i%2 else -.36
        m.box(CLOTH if i%3 else VELVET,(x,1.58,0),(.111,3.04,.018),axes=turn(Y,tilt))
        if i%2==1:
            m.ring(DULL,(x,3.061,0),.064,.012,X,13,6,1)
            for k in SIDES:
                m.box(TWINE,(x+.043*k,1.58,-k*.028),(.004,3,.004),tier=1)
        for y in (.157,2.941):
            m.box(TWINE,(x,y,0),(.112,.019,.027),axes=turn(Y,tilt),tier=1)
    return m


def rail():
    m = Casting()
    m.lathe(BRONZE,(0,0,0),[(3.059,3.519),(3.183,3.519),(3.183,3.624),
            (3.143,3.662),(3.059,3.617)],Y,84,closed=True)
    m.ring(IRON,(0,3.651,0),3.12,.025,Y,84,6,1)
    for i in range(6):
        m.frame(axes=turn(Y,tau*i/6))
        m.rod(GUN,(0,3.617,3.1),(0,6.968,3.1),.019,8)
        m.box(BRASS,(0,3.618,3.12),(.153,.119,.196),.012)
    for r in (2.667,2.796):
        m.ring(DULL,(0,.092,0),r,.022,Y,93,6)
    for i in range(60):
        m.frame(axes=turn(Y,tau*i/60))
        m.box(HONEY if i%5==0 else DULL,(0,.091,2.734),
              (.066 if i%5==0 else .017,.026,.13),tier=1)
    return m


PARTS = {"tallow":font, "missal":tablet, "brazier":ember, "ember_cup":socket,
         "shroud":shroud, "canopy":rail,
         **{f"token{i}":lambda i=i:seal(i) for i in range(5)}}
