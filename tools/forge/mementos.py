"""Property Office. Six sealed mementos, a two-way reader and four vises.
Each object stands on the zero plane. Retain the silhouette, stamp and
name as separate cues even when texture filtering or detail is reduced.
"""
from math import sin, cos, pi, tau
from kit import (Casting, V, X, Y, Z, SIDES, turn, finish, IRON, GUN, BRASS,
                 BRONZE, NICKEL, BLACK, PITCH, WAX, OXIDE, LIGHT, VERDIGRIS)
from masonry import FIR, ZINC, DULL, frame, PORCELAIN, LABEL, TILE, SLATE

IVORY = finish("d9bc89",.08,.38,.06)
CHINA = finish("bfd2c1",.05,.26,.09)
BACK = finish("1b2425",.15,.42)
EDGE = finish("d2a641",.62,.39,.09)
SHAGREEN = finish("4e604a",.09,.53)
GARNET = finish("953727",.31,.24)
NACRE = finish("a4bbc2",.25,.25,.05)
LINE = finish("d4c393",.04,.74,.07)


def orb():
    m = Casting()
    m.lathe(IRON,(0,0,0),[(.176,.002),(.183,.021),(.167,.052),(.103,.078)],Y,20)
    m.lathe(CHINA,(0,.307,0),[(.269*cos(a*pi/24),.269*sin(a*pi/24))
            for a in range(-11,12)],Y,34)
    for k in range(3):
        m.ring(BRONZE,(0,.307,0),.269,.012,turn(Y,k*pi/3)@X,37,7,1)
    m.ring(BRASS,(0,.307,0),.27,.022,Y,42,7)
    for i in range(14):
        axis = turn(Y,tau*i/14)@Z
        m.bolt(axis*.288+Y*.307,.012,axis,IRON,1)
    m.rod(BRASS,(0,.593,0),(0,.569,0),.066,16)
    m.ring(DULL,(0,.626,0),.043,.012,Z,16,6)
    return m


def spire():
    m = Casting()
    m.lathe(VERDIGRIS,(0,0,0),[(.27,.0),(.277,.055),(.229,.072),(.222,.198),
            (.246,.231),(.22,.259),(.173,.366),(.157,.377)],Y,8)
    m.lathe(IVORY,(0,0,0),[(.184,.357),(.19,.412),(.143,.427),(.024,.724)],Y,8)
    for i in range(8):
        m.frame(axes=turn(Y,(i+.5)*pi/4))
        m.box(DULL,(0,.135,.211),(.081,.114,.019),.009)
        m.box(BLACK,(0,.135,.225),(.061,.091,.012),.009,tier=1)
        m.rod(BRONZE,(0,.417,.14),(0,.713,.022),.009,7,1)
    m.frame()
    m.ring(EDGE,(0,.391,0),.182,.016,Y,8,7)
    m.rod(BRASS,(0,.7,0),(0,.749,0),.03,9)
    return m


def cube():
    m = Casting()
    m.box(SHAGREEN,(0,.268,0),(.506,.526,.506),.038,segments=2)
    for k in range(4):
        m.frame(axes=turn(Y,k*pi*.5))
        frame(m,(0,.27,.25),.405,.394,GUN,BRASS,.029,.028)
        m.rod(BACK,(0,.27,.259),(0,.27,.285),.131,22)
        m.ring(DULL,(0,.27,.281),.12,.012,Z,24,7)
        for j in range(12):
            axis = turn(Z,tau*j/12)
            m.box(IVORY,axis@(Y*.089)+V((0,.27,.289)),(.012,.029,.012),axes=axis,tier=1)
        m.box(DULL,(0,.27,.297),(.035,.118,.053),.008,turn(Z,.82))
        for y in (.057,.485):
            for x in (-.211,.211):
                m.bolt((x,y,.258),.018,Z,NICKEL,1)
        m.box(IRON,(.238,.268,.238),(.043,.534,.043),.009)
    m.frame()
    for k in SIDES:
        m.box(BRONZE,(k*.19,.527,0),(.044,.018,.438))
        m.box(BRONZE,(0,.527,k*.19),(.438,.018,.044))
    m.ring(EDGE,(0,.53,0),.126,.013,Y,19,6,1)
    return m


def ring():
    m = Casting()
    m.rod(GUN,(0,0,0),(0,.033,0),.172,18)
    m.box(BRONZE,(0,.046,0),(.213,.065,.132),.012)
    m.ring(EDGE,(0,.323,0),.258,.043,Z,39,12)
    for k in SIDES:
        m.ring(IRON,(0,.323,k*.032),.252,.014,Z,36,7,1)
        m.rod(DULL,(.245*k,.246,0),(.28*k,.27,0),.041,8,1)
    m.lathe(BRONZE,(0,.534,0),[(.084,0),(.106,.021),(.121,.062),(.105,.103)],Y,12)
    m.lathe(GARNET,(0,.632,0),[(.101,0),(.081,.032),(.043,.058)],Y,8)
    return m


def crown():
    m = Casting()
    m.lathe(IRON,(0,0,0),[(.256,0),(.284,.035),(.269,.134),(.286,.22),
            (.264,.235),(.228,.216),(.219,.045),(.228,0)],Y,30,closed=True)
    for y in (.052,.196):
        m.ring(DULL,(0,y,0),.278,.018,Y,34,8)
    for i in range(7):
        m.frame(axes=turn(Y,tau*i/7))
        m.box(BRASS,(0,.119,.273),(.089,.089,.028),.009,turn(Z,pi/4))
        m.rod(GARNET,(0,.119,.293),(0,.119,.308),.036,8,1)
        m.lathe(EDGE,(0,.193,.261),[(.088,.0),(.068,.063),(.029,.192),
                (.041,.219),(.012,.271)],Y,5)
        m.curve(BRONZE,[(0,.39,.262),(.044,.251,.272),
               (.088,.263,.245),(.174,.236,.168)],.016,6,7,1)
    return m


def diamond():
    m = Casting()
    m.lathe(IRON,(0,0,0),[(.165,.002),(.178,.019),(.169,.048),(.088,.064)],Y,22)
    m.lathe(NACRE,(0,0,0),[(.069,.048),(.328,.443),(.325,.462),
            (.195,.602),(.13,.617)],Y,8)
    m.ring(DULL,(0,.453,0),.327,.016,Y,8,7)
    for i in range(8):
        m.frame(axes=turn(Y,i*pi/4))
        m.rod(BRASS,(0,.041,.067),(0,.452,.329),.011,7)
        m.rod(DULL,(0,.452,.327),(0,.614,.161),.011,7,1)
    m.frame()
    m.ring(EDGE,(0,.618,0),.122,.013,Y,8,6,1)
    return m


def stamp(i):
    m = Casting()
    m.rod(PITCH,(0,0,-.013),(0,0,0),.126,21)
    m.ring(DULL,(0,0,0),.119,.01,Z,22,6)
    if i==0:
        m.rod(IVORY,(0,0,0),(0,0,.013),.083,21)
        m.rod(PITCH,(.038,.017,.011),(.038,.017,.015),.069,21)
    elif i==1:
        m.rod(IVORY,(-.066,-.066,.008),(.067,.067,.008),.012,8)
        m.box(IVORY,(.036,.036,.006),(.06,.06,.021),.008)
    elif i==2:
        for x in (-.06,0,.06):
            m.box(IVORY,(x,0,.008),(.014,.146,.016))
            m.box(IVORY,(0,x,.008),(.146,.014,.016))
    elif i==3:
        m.ring(IVORY,(0,0,.01),.064,.013,Z,22,7)
    elif i==4:
        for k in (-1,0,1):
            m.lathe(IVORY,(k*.052,-.067,.006),[(.004,0),(.022,.106-abs(k)*.025)],Y,7)
        m.box(IVORY,(0,.053,.008),(.125,.027,.017))
    else:
        for k in SIDES:
            for j in SIDES:
                m.rod(IVORY,(0,k*.093,.012),(.065*j,0,.012),.011,7)
    return m


def shelf():
    m = Casting()
    m.box(GUN,(0,.101,0),(1.044,.151,.848),.032)
    m.box(FIR,(0,.51,0),(.926,.764,.695),.043)
    m.box(IRON,(0,.907,0),(1.098,.088,.899),.016)
    m.rod(BACK,(0,.95,0),(0,.973,0),.409,26)
    m.ring(DULL,(0,.97,0),.396,.013,Y,36,7)
    for k in SIDES:
        m.box(BRONZE,(k*.456,.554,0),(.067,.788,.754),.011)
        m.box(GUN,(k*.494,1.346,0),(.031,.847,.088),.006)
        m.rod(ZINC,(k*.488,1.671,0),(k*.488,1.826,0),.043,9)
        for z in SIDES:
            for y in (.22,.777):
                m.bolt((k*.459,y,z*.376),.027,Z*z,BRASS,1)
    m.box(BRONZE,(0,1.806,0),(1.066,.089,.51),.019)
    m.box(LIGHT,(0,1.764,0),(.684,.034,.183),.011, tier=1)
    for a in (0,pi):
        m.frame(axes=turn(Y,a))
        frame(m,(0,.528,.356),.836,.548,BACK,DULL,.026,.032)
        frame(m,(.114,.637,.386),.54,.195,BLACK,IRON,.016,.018)
        m.box(PITCH,(0,.351,.377),(.746,.101,.027),.008)
        m.rod(IRON,(-.158,.755,.427),(.384,.755,.427),.014,9)
        for k in SIDES:
            m.bolt((k*.345,.491,.393),.019,Z,NICKEL,2)
    return m


def blind():
    m = Casting()
    m.box(BRONZE,(0,-.118,0),(.556,.228,.029),.008)
    for i in range(7):
        m.box(GUN,(0,-.03-i*.031,.017),(.52,.018,.018),.005,tier=1)
    return m


def tray():
    m = Casting()
    m.lathe(SLATE,(0,0,0),[(.412,.005),(.475,.097),(.473,.191),
            (.396,.242),(.316,.659),(.374,.689)],Y,12)
    m.lathe(BRONZE,(0,0,0),[(.357,.668),(.463,.692),(.488,.746),
            (.481,.811),(.433,.824),(.372,.781),(.296,.773)],Y,32)
    m.ring(EDGE,(0,.799,0),.474,.018,Y,34,8)
    m.rod(SHAGREEN,(0,.771,0),(0,.795,0),.354,27)
    for a in (0,pi):
        m.frame(axes=turn(Y,a))
        frame(m,(0,.454,.381),.619,.386,BACK,DULL,.023,.032)
        m.box(PITCH,(0,.335,.415),(.541,.092,.028),.008)
        for k in SIDES:
            m.bolt((k*.265,.562,.416),.018,Z,NICKEL,1)
    return m


def dog():
    m = Casting()
    m.box(IRON,(0,.011,0),(.091,.221,.172),.019)
    m.box(BRONZE,(-.012,.133,0),(.158,.068,.176),.013)
    m.rod(DULL,(0,0,-.104),(0,0,.104),.063,14)
    for k in SIDES:
        m.bolt((0,0,k*.103),.029,Z*k,NICKEL,1)
    return m


def bureau():
    m = Casting()
    m.box(FIR,(0,2.52,0),(2.929,2.214,.172),.046)
    m.box(GUN,(0,3.636,0),(3.026,.167,.512),.024)
    m.box(IRON,(0,1.389,0),(2.957,.142,.468),.023)
    for k in SIDES:
        m.box(GUN,(k*1.418,1.925,0),(.142,3.241,.332),.016)
        m.box(SLATE,(k*1.418,.245,0),(.336,.451,.571),.024)
        m.box(BRONZE,(k*1.418,.984,0),(.191,.126,.398),.017)
        for side in SIDES:
            m.rod(DULL,(k*1.303,1.542,side*.223),(k*1.303,3.589,side*.223),.021,8)
            m.ring(BRONZE,(k*1.42,3.769,side*.133),.087,.026,Z,17,7,1)
    for a in (0,pi):
        m.frame(axes=turn(Y,a))
        frame(m,(0,2.514,.122),2.638,2.043,BACK,DULL,.047,.061)
        frame(m,(0,3.347,.178),2.41,.226,GUN,IRON,.016,.029)
        m.box(PITCH,(0,1.675,.169),(2.362,.162,.054),.016)
        for i in range(4):
            y = 3.018-.349*i
            frame(m,(0,y,.181),2.381,.332,BLACK,BRONZE,.027,.039)
            m.rod(GUN,(-1.,y+.131,.243),(1.107,y+.131,.243),.016,9,1)
            for x in (-.88,-.541,.159,.776):
                m.box(ZINC,(x,y,.218),(.012,.296,.028),tier=1)
            for k in SIDES:
                m.bolt((k*1.412,y,.187),.041,Z,IRON,1)
    return m


def cover():
    m = Casting()
    m.box(GUN,(0,-.144,0),(2.06,.273,.041),.011)
    for i in range(4):
        m.box(FIR,(0,-.044-.065*i,.022),(2.029,.056,.028),.009,tier=1)
    for k in SIDES:
        m.box(DULL,(k*.941,-.138,.037),(.054,.243,.04),.004,tier=1)
        m.bolt((k*.935,-.144,.062),.025,Z,IRON,1)
    return m


RELICS = [orb, spire, cube, ring, crown, diamond]
PARTS = {"bureau":bureau, "property":shelf, "catch":dog, "name_cover":blind,
         "chart_flap":cover, "reliquary":tray,
         **{f"stamp{i}":lambda i=i:stamp(i) for i in range(6)},
         **{f"relic{i}":model for i,model in enumerate(RELICS)}}
