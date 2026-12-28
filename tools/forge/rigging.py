"""Section II. A failed transfer service over the north-east counter."""
from math import cos, sin, tau, pi

from kit import (Casting, V, X, Y, Z, SIDES, turn, finish, BLACK, BRASS,
                 BRONZE, GUN, IRON, NICKEL, PITCH, LIGHT, CORD, RED)
from masonry import frame, FIR, ZINC, DULL

EBONY = finish("211e18", .07, .67)
HIDE = finish("6a4732", .03, .57)
HEEL = finish("7a473e", .15, .41)
STEEL = finish("616962", .83, .31)
MILK = finish("e9cf98", .01, .35, .39)


def pulley(m, p):
    # A two-cheek pilot. The rope centre is 0.146 m from the axle.
    m.lathe(IRON,p,[(.172,-.074),(.172,-.048),(.126,-.03),(.125,.03),
            (.172,.048),(.172,.074)],X,18)
    for k in SIDES:
        m.box(GUN,p+X*(k*.116)+Y*.077,(.062,.291,.153),.015)
        m.bolt(p+X*(k*.141),.056,X*k,BRASS,1)
        m.rod(BRONZE,p+X*(k*.072),p+X*(k*.091),.102,14,1)


def gantry():
    m = Casting()
    for k in SIDES:
        x = 4.158*k
        for z in (-.96,3.368):
            m.box(IRON,(x,.164,z),(.569,.3,.542),.022)
            m.box(FIR,(x,.56,z),(.406,.748,.392),.024)
            m.box(GUN,(x,3.32,z),(.1,6.4,.258),.012)
            for s in SIDES:
                m.box(STEEL,(x,3.614,z+s*.147),(.25,5.872,.05),.012)
                for y in (.22,.881,5.632,6.42):
                    m.bolt((x+s*.083,y,z+.189),.031,Z,IRON,1)
            for y in (.88,3.275,5.61,6.47):
                m.box(BRONZE,(x,y,z),(.341,.14,.395),.011)
            m.rod(IRON,(x,5.481,z),(x-k*1.1,6.576,z),.079,6)
            m.rod(GUN,(x,5.566,z),(x,6.55,z+.961*(1 if z<0 else -1)),.065,6)
        m.box(GUN,(x,6.485,1.203),(.188,.286,4.6),.012)
        for j in range(7):
            m.box(IRON,(x,6.628,j*.66-.78),(.255,.083,.167),tier=1)
    for z in (-.96,3.368):
        m.box(FIR,(0,6.525,z),(8.64,.282,.183),.022)
        for h in (6.368,6.677):
            m.box(IRON,(0,h,z),(8.71,.054,.308),.008)
        for i in range(-10,11):
            m.box(GUN,(i*.402,6.52,z+.087),(.045,.296,.092),tier=1)
            m.bolt((i*.402,6.529,z+.136),.036,Z,BRASS)
    # The four release wires turn back from the controls to the header.
    for x,z in zip((-3.5,-1.2,1.2,3.5),(3.,4.,4.,3.)):
        m.box(GUN,(x,6.442,(z-1.178)*.5),(.392,.157,z+.973),.014)
        pulley(m,V((x,6.154,z-.146)))
        pulley(m,V((x,6.154,-.491)))
        m.rod(CORD,(x,6.30,z-.146),(x,6.30,-.491),.034,8)
        m.rod(CORD,(x,6.154,-.637),(x,5.88,-.637),.034,8)
        m.box(BRONZE,(x,5.892,-.637),(.18,.16,.27),.019)
    m.box(GUN,(0,5.835,-.714),(7.22,.119,.152),.018)
    # Each travelling box has its own block, safety rails and counterweight.
    for x in (-2.53,0.,2.53):
        m.box(BLACK,(x,6.256,-1.053),(1.05,.216,.655),.026)
        m.rod(IRON,(x-.358,6.152,-1.048),(x+.358,6.152,-1.048),.204,16)
        for k in SIDES:
            m.rod(BRONZE,(x+.266*k,6.152,-1.048),(x+.372*k,6.152,-1.048),.231,16,1)
            m.rod(GUN,(x+.955*k,2.4,-1.501),(x+.955*k,6.473,-1.501),.062,8)
            m.box(IRON,(x+.955*k,2.446,-1.501),(.198,.112,.275),.012)
            m.box(FIR,(x+.955*k,6.414,-1.209),(.205,.281,.791),.019)
        for i in range(7):
            m.ring(CORD,(x+.065*(i-3),6.152,-1.048),.213,.03,X,16,5,1)
    return m


def transfer():
    # A restraint chair in a barred carriage large enough for an adult.
    # Roof and sill clear both guides through the entire 1.15 m stroke.
    m = Casting()
    for h in (.071,1.984):
        m.box(GUN,(0,h,0),(1.865,.129,1.341),.033)
        m.box(IRON,(0,h,0),(1.876,.052,1.352),.01,tier=1)
        for i in range(-4,5):
            m.bolt((i*.199,h,.678),.021,Z,BRONZE)
    for k in SIDES:
        for j in SIDES:
            m.box(FIR,(.872*k,1.02,.612*j),(.106,1.895,.11),.014)
            for h in (.225,1.79):
                m.box(BRONZE,(.872*k,h,.612*j),(.123,.14,.128),.009,tier=1)
                m.bolt((.873*k,h,.682*j),.035,Z*j)
        for i in range(-2,3):
            m.rod(IRON,(k*.884,.126,i*.191),(k*.884,1.966,i*.191),.019,7,1)
        for j in range(-3,4):
            m.rod(GUN,(j*.221,.115,k*.616),(j*.221,1.95,k*.616),.021,8)
        m.box(BLACK,(0,.415,k*.621),(1.68,.112,.046),.013)
        m.box(ZINC,(0,1.791,k*.618),(1.679,.061,.041),.009,tier=1)
        m.box(STEEL,(.356*k,2.072,0),(.103,.158,.146),.019)
        m.ring(BRONZE,(.358*k,2.168,0),.087,.024,Z,14,6,1)
        m.rod(IRON,(.344*k,2.119,0),(0,2.22,0),.029,9)
        for h in (.24,1.83):
            m.box(GUN,(k*.921,h,-.486),(.123,.18,.233),.021)
            m.rod(BRONZE,(k*.955,h-.056,-.453),(k*.955,h+.056,-.453),.085,12,1)
    # Feet and arms bolt to the tray. The empty belts sag towards the seat.
    for k in SIDES:
        for j in SIDES:
            m.rod(IRON,(.281*k,.11,-.092+j*.241),(.235*k,.602,-.092+j*.186),.036,8)
        m.rod(BRONZE,(.27*k,.583,.08),(.3*k,.814,.08),.035,9)
        m.box(HIDE,(.299*k,.816,-.086),(.106,.092,.519),.031)
        m.box(GUN,(.254*k,.203,.372),(.222,.036,.296),.021,tier=1)
        m.ring(HEEL,(.294*k,.86,.021),.067,.016,Z,14,5,1)
        m.bolt((.29*k,.929,.035),.016,tone=BRASS)
        m.rod(GUN,(.25*k,.529,-.286),(.25*k,1.619,-.371),.029,9)
        m.curve(HIDE,[(.23*k,1.386,-.251),(.115*k,.937,-.21),(.004*k,.988,.047),
               (.127*k,.626,.144)],.026,9,6,0)
        m.box(BRASS,(.127*k,.652,.146),(.105,.066,.049),.011,tier=1)
        m.rod(IRON,(.172*k,.16,.315),(.172*k,.326,.277),.022,8,1)
    m.box(HEEL,(0,.562,-.084),(.59,.125,.577),.05,segments=2)
    m.box(EBONY,(0,1.051,-.342),(.512,.914,.107),.031,axes=turn(X,-.084))
    m.box(HIDE,(0,1.091,-.288),(.46,.693,.092),.038,axes=turn(X,-.084),segments=2)
    m.box(HIDE,(0,1.557,-.291),(.358,.22,.164),.072,segments=2)
    m.box(GUN,(0,1.892,.1),(.656,.063,.223),.009)
    m.rod(LIGHT,(-.267,1.853,.13),(.267,1.853,.13),.033,9)
    frame(m,(0,.371,.657),.394,.32,PITCH,BRONZE,.025,.028)
    m.box(GUN,(.792,1.017,.665),(.169,.294,.098),.016)
    m.lathe(BRASS,(.794,1.06,.716),[(.046,0),(.048,.019),(.035,.035)],Z,14,1)
    return m


def evidence():
    m = Casting()
    m.box(FIR,(0,.519,0),(2.896,1.023,.323),.039,segments=2)
    for k in SIDES:
        # Feet run to the outside edge so no brace crosses either legend.
        m.box(IRON,(.736*k,.038,0),(.201,.09,.789),.015)
        for z in SIDES:
            m.bolt((.736*k,.082,z*.326),.041,Y,BRASS,1)
        m.box(BRONZE,(1.338*k,.516,0),(.262,1.089,.357),.023)
        m.box(GUN,(1.373*k,.521,0),(.215,1.149,.386),.024)
        m.box(IRON,(0,.538*k+.514,0),(3.038,.079,.423),.019)
    for i in range(2):
        m.frame(axes=turn(Y,i*pi))
        frame(m,(0,.541,.169),2.537,.963,BLACK,BRONZE,.033,.039)
        for h in (.341,.719):
            m.box(DULL,(0,h,.18),(2.443,.008,.007),tier=1)
        m.rod(LIGHT,(-.668,.973,.209),(.668,.973,.209),.014,8,1)
        for k in SIDES:
            for j in range(7):
                m.bolt((k*1.374,.065+j*.153,.193),.026,tone=BRONZE,tier=1)
            m.box(STEEL,(k*1.308,.569,.228),(.073,.999,.054),.013)
    return m


def obscurer():
    m = Casting()
    m.box(IRON,(0,0,0),(2.505,.949,.03),.008)
    for i in range(-4,5):
        h = i*.104
        m.box(FIR,(0,h,.023),(2.472,.099,.031),.005)
        m.rod(BRONZE,(-1.22,h-.046,.033),(1.22,h-.046,.033),.009,6,1)
    frame(m,(0,0,.053),1.964,.328,PITCH,IRON,.018,.019)
    return m


def cutter():
    # Bed for the steel knife and a small socket behind the tag.
    m = Casting()
    m.lathe(IRON,V(),[(.399,.025),(.446,.069),(.446,.146),(.406,.169),(.328,.198),
            (.288,.254),(.289,.31)],Y,24)
    m.lathe(FIR,V(),[(.322,.271),(.322,.329),(.286,.371),(.263,.724),
            (.311,.769),(.311,.841)],Y,16)
    m.lathe(GUN,V(),[(.299,.806),(.323,.844),(.323,.882),
            (.203,.901),(.185,.963),(.072,.985)],Y,24)
    m.rod(CORD,Y*.977,Y*1.115,.037,10)
    for k in SIDES:
        m.box(FIR,(.257*k,1.091,0),(.118,.468,.206),.022)
        m.box(IRON,(.25*k,1.132,0),(.183,.164,.26),.023)
        m.box(BRONZE,(.212*k,1.312,0),(.189,.113,.195),.022)
        m.bolt((.216*k,1.318,.101),.037,Z,IRON,1)
        m.rod(BRONZE,(.273*k,.861,0),(.273*k,.94,0),.076,12,1)
        m.rod(IRON,(.257*k,.521,0),(.422*k,.51,0),.079,12)
        m.rod(HEEL,(.379*k,.511,-.101),(.379*k,.511,.101),.053,9,1)
        m.rod(GUN,(.19*k,1.31,0),(.173*k,1.634,0),.046,9)
        for i in range(5):
            phi = i*pi/5.
            m.bolt((k*cos(phi)*.365,.179,sin(phi)*.365),.025,Y,BRASS)
    m.box(IRON,(0,1.334,0),(.458,.051,.172),.013)
    for h,r,col in ((.167,.413,BRONZE),(.341,.315,GUN),(.754,.305,BRONZE),(.841,.324,BRASS)):
        m.ring(col,Y*h,r,.013,Y,24,6,1)
    for i in range(2):
        m.frame(axes=turn(Y,i*pi))
        m.box(GUN,(0,.531,.265),(.523,.409,.141),.029)
        frame(m,(0,.534,.338),.506,.399,PITCH,BRONZE,.023,.024)
        for k in SIDES:
            m.bolt((k*.228,.363,.359),.013)
            m.bolt((k*.228,.705,.359),.013)
        m.box(BRONZE,(0,.658,.348),(.391,.011,.013),.002, tier=1)
    return m


def jaw():
    # The polished edge lies at local x=0. Paired edges bypass one another
    # by 8 mm at the full stroke.
    m = Casting()
    m.box(BLACK,(.224,0,0),(.194,.126,.069),.009)
    m.box(IRON,(.1,0,0),(.167,.112,.031),.004)
    m.box(NICKEL,(.026,0,0),(.045,.109,.017),.006)
    m.box(RED,(.335,0,0),(.178,.147,.145),.032)
    m.rod(BRONZE,(.374,0,-.077),(.374,0,.077),.043,14,1)
    m.bolt((.374,0,.079),.025,Z,IRON,1)
    m.rod(BRONZE,(.052,0,.009),(.132,0,.009),.008,6,tier=2)
    return m


def plate(shape):
    m = Casting()
    m.box(GUN,(0,0,0),(.589,.612,.125),.042,segments=2)
    for i in range(2):
        m.frame(axes=turn(Y,i*pi))
        frame(m,(0,0,.064),.587,.608,BLACK,BRONZE,.021,.029)
        m.box(DULL,(0,-.14,.074),(.527,.013,.008), tier=1)
        m.rod(FIR,(0,.068,.074),(0,.068,.09),.195,24)
        p = Y*.068+Z*.105
        if shape==0:
            m.ring(MILK,p,.144,.024,Z,32,8)
        elif shape==1:
            # Crescent, open to the right. Two arcs share their terminal
            # points. Triangulate the strip explicitly to keep a real bite.
            def sickle(mesh):
                prev = None
                for j in range(29):
                    theta = (58+j*244/28)*pi/180.
                    a = p+V((.174*cos(theta), .174*sin(theta), .004))
                    b = a+X*(.133*sin(j*pi/28))
                    a = mesh.verts.new(a)
                    b = a if j in (0,28) else mesh.verts.new(b)
                    if prev:
                        outer, inner = prev
                        mesh.faces.new(tuple(dict.fromkeys((outer,a,b,inner))))
                    prev = a,b
            m._add(sickle,MILK,V(),turn(Z,0.),0)
        else:
            n = 3 if shape==2 else 4
            points = [p+V((.165*sin(j*tau/n),.165*cos(j*tau/n),0))
                      for j in range(n)]
            for j,a in enumerate(points):
                m.rod(MILK,points[j-1],a,.022,8)
                m.rod(MILK,a-Z*.01,a+Z*.023,.022,8)
        for k in SIDES:
            for h in (-.248,.248):
                m.bolt((k*.241,h,.078),.016,Z,NICKEL,1)
    return m


PARTS = {"gantry":gantry, "transfer":transfer, "evidence":evidence,
         "obscurer":obscurer, "cutter":cutter, "jaw":jaw,
         **{"badge"+str(i): lambda i=i: plate(i) for i in range(4)}}
