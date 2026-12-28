"""The departure clock. A seized regulator above the south desk.

Face coordinates are centred on the pin at Y 3.686. Each reader sees the
same six stops in clockwise order. The three concentric hands and the
test cam are independent meshes. All dimensions in metres.
"""
from math import cos, sin, tau, pi

from kit import (Casting, V, X, Y, Z, SIDES, turn, finish, IRON, GUN, BRASS,
                 BRONZE, NICKEL, BLACK, PITCH, WAX, OXIDE, LIGHT, VERDIGRIS)
from masonry import FIR, ZINC, DULL, frame

IVORY = finish("f1ddb0", .14, .38, .36)
SHADOW = finish("25282a", .52, .48)
ASH = finish("64716b", .55, .38)
CLOTH = finish("302c2a", .14, .63)
AMBER = finish("ffd177", .41, .36, .34)
CELADON = finish("89b5af", .36, .47, .28)
CARMINE = finish("882f0e", .23, .42)
TOOTH = finish("93896f", .72, .46)
COLORS = (IVORY, AMBER, CELADON)


def dial():
    m = Casting()
    # The recessed face sits behind the numbered chapter ring.
    m.lathe(BRONZE,(0,0,0),[(1.36,-.038),(1.389,.012),(1.4,.077),
            (1.39,.097),(1.365,.116),(1.307,.125),(1.293,.135),
            (1.244,.14),(1.215,.096),(1.179,.084)],Z,64)
    m.lathe(FIR,(0,0,0),[(1.196,.073),(1.194,.098),(1.175,.105)],Z,56)
    m.ring(BRASS,(0,0,.138),1.277,.026,Z,66,8)
    m.ring(ZINC,(0,0,.085),1.402,.017,Z,66,6,1)
    for r in (.287,.493,.719,.925,1.161):
        m.ring(DULL,(0,0,.111),r,.008,Z,56,5,1)
    for i in range(6):
        axes = turn(Z,-tau*i/6)
        radial = axes @ Y
        for sign in SIDES:
            m.box(TOOTH,radial*.931+Z*.114+(axes@X)*sign*.082,
                  (.021,.124,.021),axes=axes,tier=1)
        p = radial*1.044+Z*.118
        m.rod(SHADOW,p-Z*.015,p+Z*.023,.161,23)
        m.ring(DULL,p+Z*.02,.154,.014,Z,25,5,1)
        m.text(IVORY,p+Z*.027,str(i),.173,tier=0)
        m.box(DULL,radial*.813+Z*.112,(.052,.124,.028),.008,axes)
        # Recessed timing marks with raised pins every fifth sector.
        for j in range(1,10):
            tick = turn(Z,-tau*(10*i+j)/60)
            axis = tick @ Y
            if j==5:
                m.bolt(axis*1.266+Z*.151,.038,Z,IRON,1)
            else:
                m.box(NICKEL,axis*1.283+Z*.146,(.015,.057,.012),
                      axes=tick,tier=2)
    m.rod(GUN,(0,0,.11),(0,0,.48),.106,18)
    m.rod(BRASS,(0,0,.473),(0,0,.52),.137,23)
    m.bolt((0,0,.528),.075,Z,IRON,1)
    return m


def hand(i):
    m = Casting()
    reach = (.813,.595,.406)[i]
    color = COLORS[i]
    m.rod(GUN,(0,0,-.027),(0,0,.022),.137,18)
    # A fork, a bar, then a short solid spade with a counterweight.
    m.box(DULL if i!=2 else ASH,(0,reach*.32,0),(.059,reach*1.32,.035),.009)
    m.box(color,(0,reach*.584,.02),(.032,reach*.87,.009),.004)
    if i==0:
        for sign in SIDES:
            m.rod(color,(0,reach,.014),(sign*.087,reach-.156,.018),.019,8)
            m.rod(BRONZE,(sign*.087,reach-.156,.018),(0,reach-.235,.014),.018,8)
    elif i==1:
        m.box(color,(0,reach,.005),(.119,.119,.039),.013,turn(Z,pi/4))
    else:
        m.ring(color,(0,reach,0),.068,.022,Z,21,6)
    m.rod(IRON,(0,-.215,-.029),(0,-.215,.033),.072,15)
    m.ring(DULL,(0,-.215,.029),.053,.014,Z,16,6,1)
    return m


def housing():
    m = Casting()
    m.lathe(GUN,(0,3.686,0),[(1.37,-.198),(1.413,-.144),(1.452,-.135),
            (1.441,.14),(1.411,.154),(1.369,.198)],Z,57)
    for k in SIDES:
        x = k*1.196
        m.box(GUN,(x,1.669,0),(.184,3.24,.249),.012)
        m.box(FIR,(x,.863,0),(.242,1.29,.34),.018)
        m.box(IRON,(x,.166,0),(.487,.218,.526),.018)
        m.box(DULL,(x,2.164,0),(.273,.128,.369),.013)
        for side in SIDES:
            for j in range(3):
                m.bolt((x,.489+j*.32,side*.174),.041,side*Z,NICKEL,1)
            m.curve(BRONZE,[(x,2.006,side*.108),(k*1.46,2.16,side*.108),
                    (k*1.536,2.634,side*.134),(k*1.377,3.227,side*.084)],
                    .036,10,8)
    m.box(CLOTH,(0,1.895,0),(2.638,.839,.448),.038)
    m.box(BRONZE,(0,1.49,0),(2.806,.108,.517),.014)
    m.box(ZINC,(0,2.289,0),(2.772,.084,.524),.019)
    for a in (0,pi):
        m.frame((0,1.9,0),turn(Y,a))
        frame(m,(0,0,.251),2.531,.726,SHADOW,TOOTH,.036,.048)
        frame(m,(0,-.372,.322),2.402,.169,BLACK,TOOTH,.015,.045)
        # Separate clutch, ratio and dial apertures. The small idlers
        # stay behind each gate even at maximum throw.
        for i in range(3):
            x = (i-1)*.753
            frame(m,(x,.144,.286),.702,.304,FIR,DULL,.026,.043)
            frame(m,(x,-.116,.284),.702,.189,BLACK,GUN,.018,.033)
            m.rod(COLORS[i],(x-.296,.179,.311),(x-.296,.179,.349),.028,10)
        for k in SIDES:
            m.bolt((k*1.194,.229,.291),.028,Z,IRON,1)
            m.bolt((k*1.194,-.209,.291),.028,Z,IRON,1)
    return m


def shutter():
    m = Casting()
    m.box(FIR,(0,0,0),(2.352,.217,.045),.009)
    for k in SIDES:
        m.box(DULL,(0,k*.088,.026),(2.371,.034,.038),.006)
        for j in range(4):
            m.bolt((k*(1.12-.053*j),0,.031),.018,Z,NICKEL,1)
    m.text(IVORY,(0,0,.028),"SEE   REVERSE",.067,tier=0)
    return m


def idler():
    m = Casting()
    m.lathe(TOOTH,(0,0,0),[(.217,-.033),(.223,-.027),(.223,.029),
            (.213,.032),(.164,.032),(.157,.027),(.157,-.025),(.164,-.033)],
            Z,34,closed=True)
    for j in range(24):
        axis = turn(Z,j*tau/24)
        m.box(DULL,(axis@Y)*.23,(.032,.039,.042),.005,axis,1)
        if j%4==0:
            m.box(BRONZE,(axis@Y)*.104,(.032,.154,.031),axes=axis)
            m.bolt((axis@Y)*.189+Z*.034,.017,Z,NICKEL,2)
    m.rod(IRON,(0,0,-.04),(0,0,.05),.064,17)
    m.ring(TOOTH,(0,0,.046),.059,.009,Z,16,5,1)
    return m


def pedestal():
    m = Casting()
    m.lathe(GUN,(0,0,0),[(.471,.012),(.483,.094),(.416,.137),(.282,.172),
            (.26,.592),(.204,.657),(.19,.864)],Y,23)
    m.box(FIR,(0,1.005,0),(.881,.941,.504),.039)
    for k in SIDES:
        m.box(GUN,(k*.448,1.16,0),(.086,.633,.371),.014)
        m.rod(BRONZE,(k*.448,1.342,0),(k*.448,1.601,0),.074,14)
    for a in (0,pi):
        m.frame((0,1.016,0),turn(Y,a))
        frame(m,(0,0,.26),.839,.855,SHADOW,DULL,.029,.028)
        frame(m,(0,.27,.279),.756,.203,FIR,BRONZE,.018,.033)
        m.rod(GUN,(.116,-.126,.285),(.116,-.126,.317),.261,22)
        m.rod(BRASS,(.116,-.126,.303),(.116,-.126,.39),.035,12)
        for y in (.019,-.27):
            m.bolt((-.324,y,.285),.024,Z,NICKEL,1)
        m.rod(DULL,(-.257,-.122,.278),(-.257,-.122,.324),.067,13)
    return m


def lever():
    m = Casting()
    m.rod(IRON,(-.32,0,0),(.32,0,0),.086,16)
    for k in SIDES:
        m.rod(DULL,(k*.284,0,0),(k*.284,.478,0),.035,9)
        m.rod(NICKEL,(k*.312,0,0),(k*.539,0,0),.052,13)
        m.ring(IRON,(k*.302,0,0),.083,.014,X,14,6,1)
        m.bolt((k*.544,0,0),.045,X*k,DULL,1)
        m.rod(GUN,(k*.073,0,0),(k*.071,.206,0),.024,7,1)
    m.rod(IRON,(-.318,.469,0),(.318,.469,0),.046,11)
    m.lathe(CARMINE,(0,.469,0),[(.052,-.261),(.062,-.241),
            (.069,-.229),(.064,-.196),(.06,.196),(.069,.237),(.061,.249),
            (.048,.261)],X,17)
    for k in range(-5,6):
        m.ring(GUN,(k*.035,.469,0),.062,.003,X,14,5,2)
    return m


PARTS = {"regulator":housing, "clock_dial":dial, "ratio_shutter":shutter, "idler":idler,
         "pillar":pedestal, "winder":lever,
         **{"hand"+str(i): lambda i=i: hand(i) for i in range(3)}}


def chapter():
    # The southern footing ends at 2.14 m. Allow a clear black reveal
    # before the new band. North is zero, clockwise when viewed from above.
    m = Casting()
    m.lathe(GUN,(0,0,0),[(3.107,.018),(3.114,.035),(3.094,.056),
            (2.189,.056),(2.176,.04),(2.178,.018)],Y,84,closed=True)
    for r in (2.212,2.351,2.573,2.756,3.019):
        m.ring(BRONZE,(0,.054,0),r,.019,Y,84,6,1)
    for i in range(72):
        axis = turn(Y,-tau*i/72)
        v = axis @ (-Z)
        m.box(DULL,v*3.062+Y*.059,(.038,.017,.068),axes=axis,tier=1)
        if i%12==0:
            m.box(TOOTH,v*2.502+Y*.062,(.022,.019,.604),axes=axis)
            m.rod(BRONZE,v*2.89+Y*.061,v*2.89+Y*.073,.135,17)
            m.text(IVORY,v*2.89+Y*.075,str(i//12),.153,axis@turn(X,-pi/2),1)
        elif i%3==0:
            m.box(ZINC,v*2.892+Y*.06,(.024,.019,.131),axes=axis)
            m.bolt(v*2.262+Y*.058,.043,Y,IRON,1)
    return m


def cursor(i):
    m = Casting()
    radial = -Z
    distance = 2.666-i*.197
    m.box(BLACK,radial*distance+Y*.079,(.334,.029,.17),.01)
    m.box(COLORS[i],radial*distance+Y*.096,(.274,.015,.133),.008)
    m.text(BLACK,radial*distance+Y*.107,"ABC"[i],.091,turn(X,-pi/2),0)
    return m


PARTS.update(chapter=chapter, **{"cursor"+str(i): lambda i=i: cursor(i) for i in range(3)})
