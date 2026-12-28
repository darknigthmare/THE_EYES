"""The west bell foundry. Profiles in metres, all suspended at 3.42 m."""
from math import sin, cos, pi, tau

from kit import (Casting, X, Y, Z, V, turn, finish, SIDES, IRON, OXIDE, BLACK,
                 NICKEL, BRONZE, GUN, BRASS, PITCH, LIGHT, VERDIGRIS)
from masonry import frame, FIR, ZINC, DULL

MOUTH = finish("c19256", .77, .39)
PATINA = finish("676c52", .51, .51)
ENAMEL = finish("eee0b8", .19, .29, .23)
COFFER = finish("25211b", .18, .64)
PULP = finish("4e251c", .14, .84)

# The lip and throat are concentric but the thickness, speed and swept
# outline differ. Return along the inside so the mouth is open from below.
SHELLS = [
    (.535, 1.518, [.93, .76, .66, .64, .62, .60, .49]),
    (.376, 1.634, [.84, .71, .59, .40, .32, .25, .16]),
    (.524, 1.274, [.88, .85, .91, .94, .81, .58, .26]),
    (.591, 1.591, [.96, .77, .72, .82, .88, .73, .41])
]


def bell(i):
    m = Casting()
    r, h, widths = SHELLS[i]
    mantle = [(h-.302)*u-h for u in (.08, .206, .38, .62, .84, .952, 1.)]
    contour = [(w*r, y) for w,y in zip(widths, mantle)]
    profile = [(r-.014,-h),(r,-h+.024),(r,-h+.051)]+contour
    profile += [(.059,-.302),(.059,-.366)]
    profile += [(max(.06,w-.042),y-.014) for w,y in contour[::-1]]
    profile += [(r-.066,-h+.041),(r-.057,-h+.008)]
    m.lathe([MOUTH, BRONZE, PATINA, DULL][i], (0,0,0), profile, Y, 44, closed=True)
    m.ring(BRASS, (0,-h+.069,0), r-.015,.021,Y,44,7)
    for k in (0, 3, 5):
        w,y = contour[k]
        m.ring(BRONZE if k==0 else BRASS,(0,y,0),w,.013,Y,36,6,1)
    # The cast crown and the pin that carries the clapper.
    m.lathe(BRONZE,(0,0,0),[(.089,-.379),(.112,-.336),(.114,-.303),
            (.154,-.292),(.144,-.26),(.084,-.244),(.08,-.088)],Y,23)
    for k in SIDES:
        m.ring(DULL,(k*.104,-.172,0),.104,.031,Z,21,6)
    m.lathe(IRON,(0,0,0),[(.112,-.239),(.115,-.208),(.095,-.182),
            (.095,.182),(.115,.208),(.112,.239)],Z,21)
    # Raised numerals inside circular founder marks. A broken chain of
    # studs on the waist lets players recognise the silhouette side-on.
    n = 8+3*i
    for j in range(n):
        axis = turn(Y,tau*j/n)
        m.frame(axis@(Z*contour[3][0])+Y*mantle[3], axis)
        m.rod(BRASS,-Z*.017,Z*.014,.024,7,2)
    for k in (0,pi):
        m.frame((0,mantle[2],0),turn(Y,k))
        z = contour[2][0]
        m.rod(GUN,(0,0,z-.045),(0,0,z+.045),.146,23,1)
        m.ring(DULL,(0,0,z+.044),.143,.011,Z,21,6,1)
        m.text(ENAMEL,(0,0,z+.049),str(i+1),.164,tier=1)
    return m


def striker():
    m = Casting()
    m.ring(IRON,(0,0,0),.081,.028)
    m.lathe(BRONZE,(0,0,0),[(.027,-1.301),(.032,-1.269),
            (.043,-1.162),(.039,-1.111),(.105,-1.081),(.133,-1.024),
            (.139,-.967),(.118,-.918),(.07,-.875),(.035,-.852),
            (.023,-.113),(.037,-.081)],Y,17)
    m.ring(DULL,(0,-.991,0),.134,.009,Y,16,5,1)
    m.ring(GUN,(0,-1.35,0),.063,.017,Z,16,6)
    return m


def damper():
    # A sprung cheek. The flexible pad faces the centre of the carriage.
    m = Casting()
    m.rod(IRON,-X*.144,X*.14,.065,14)
    for k in SIDES:
        m.rod(GUN,(k*.101,0,0),(k*.125,.61,0),.034)
        m.ring(DULL,(k*.079,0,0),.07,.009,X,15,5,1)
    m.box(DULL,(0,.694,0),(.386,.341,.094),.021)
    for x in (-.123,0,.123):
        m.box(PULP,(x,.694,-.077),(.118,.338,.084),.019,turn(Y,-x*1.6))
    for k in SIDES:
        m.rod(BRONZE,(-.214,.694+k*.094,.049),(.214,.694+k*.094,.049),.016,6,1)
        m.bolt((k*.112,.694,.058),.036,Z,NICKEL,1)
    return m


def rail():
    m = Casting()
    # Two positive stops and a narrow flange sitting below ankle height.
    for k in SIDES:
        z = k*.414
        m.box(GUN,(1.25,.035,z),(4.71,.048,.161),.006)
        m.box(IRON,(1.25,.071,z),(4.69,.052,.066),.005)
        for j in range(10):
            x = -.964+j*.493
            m.box(BRONZE,(x,.031,z),(.125,.041,.272),.008, tier=1)
            m.bolt((x,.056,z+k*.094),.019,Y,GUN)
        x = 1.25+k*2.225
        m.box(FIR,(x,.064,0),(.167,.112,1.173),.012)
        for s in SIDES:
            m.box(GUN,(x,.143,.416*s),(.185,.141,.174),.017)
            m.box(OXIDE,(x-k*.097,.147,.416*s),(.028,.127,.148),.005)
    return m


def truck():
    m = Casting()
    m.box(COFFER,(0,.361,0),(1.796,.148,.783),.022)
    m.box(GUN,(0,.447,0),(1.918,.084,.813),.013)
    m.box(FIR,(0,3.407,0),(2.005,.239,.23),.029)
    m.box(BRONZE,(0,3.581,0),(2.107,.11,.284),.016)
    for k in SIDES:
        x = k*.859
        m.box(FIR,(x,1.96,0),(.137,3.063,.172),.013)
        for z in SIDES:
            m.box(GUN,(k*.901,2.104,z*.09),(.092,2.748,.039),.006)
            m.box(IRON,(x,.672,z*.198),(.105,.591,.093),.009,
                  turn(X,-z*.472))
            m.box(BRONZE,(x,.535,z*.316),(.212,.108,.19),.019)
            m.bolt((x,.586,z*.343),.036,Y,IRON,1)
            m.bolt((x,3.415,z*.122),.066,Z*z,DULL,1)
            m.rod(GUN,(k*.488,3.312,z*.036),(k*.818,2.997,z*.036),.032,8)
            m.rod(NICKEL,(x,2.021,z*.081),(x,2.928,z*.081),.021,8,2)
        for y in (.849,1.404,2.926,3.279):
            m.box(IRON,(x,y,0),(.2,.064,.21),.006, tier=1)
        # Cantilever the bearing forward and back to the crown axle.
        m.box(GUN,(0,3.423,k*.294),(.319,.301,.157),.032)
        m.rod(DULL,(0,3.423,k*.344),(0,3.423,k*.389),.111,16)
        m.bolt((0,3.423,k*.405),.05,Z*k,IRON,1)
        for s in SIDES:
            m.rod(IRON,(k*.669,.223,0),(k*.669,.223,s*.538),.064,10)
            p = V((k*.669,.223,s*.414))
            m.lathe(GUN,p,[(.134,-.047),(.134,-.032),(.123,-.028),(.123,.038),
                    (.135,.042),(.135,.057)],Z,16)
            m.bolt(p+s*Z*.128,.059,s*Z,BRONZE,1)
            m.ring(IRON,p+s*Z*.064,.09,.013,Z,14,5,1)
    # Brass notices sit just under the clapper, readable from both sides.
    m.box(COFFER,(0,.98,0),(1.04,1.075,.562),.038)
    for a in (0,pi):
        m.frame((0,.98,0),turn(Y,a))
        frame(m,(0,.0,.293),1.015,.973,FIR,DULL,.036,.049)
        m.rod(GUN,(-.409,-.149,.341),(.409,-.149,.341),.013,8)
        m.box(PITCH,(0,-.323,.321),(.845,.184,.042),.012)
        for k in SIDES:
            for s in SIDES:
                m.bolt((k*.439,s*.42,.312),.022,Z,BRASS,1)
    return m


def score():
    m = Casting()
    m.box(GUN,(0,.082,0),(1.72,.162,.797),.022)
    m.box(FIR,(0,.599,0),(2.064,1.04,.398),.045)
    m.box(GUN,(0,1.167,0),(2.177,.131,.478),.019)
    for k in SIDES:
        m.box(DULL,(k*.995,.643,0),(.098,1.16,.414),.013)
    for a in (0,pi):
        m.frame((0,.628,0),turn(Y,a))
        frame(m,(0,0,.222),1.914,.947,COFFER,BRONZE,.042,.034)
        frame(m,(0,.309,.242),1.743,.205,BLACK,IRON,.016,.027)
        # Blank register and four little porcelain switch faces.
        for j in range(4):
            x = (j-1.5)*.443
            m.box(GUN,(x,-.039,.248),(.417,.478,.056),.013)
            m.box(FIR,(x,-.039,.282),(.381,.443,.022),.012)
            for k in SIDES:
                m.bolt((x+k*.151,.144,.296),.018,Z,DULL,1)
            m.rod(BRASS,(x,-.338,.251),(x,-.338,.317),.061,15)
        for k in SIDES:
            m.rod(DULL,(k*.781,.503,.202),(k*.781,.503,.417),.041,12)
            m.box(LIGHT,(k*.781,.465,.396),(.197,.051,.056),.009)
            m.box(BRONZE,(k*.781,.507,.396),(.26,.061,.084),.009)
    return m


def key(i):
    # A small relief of the same turned profile on each interchangeable key.
    m = Casting()
    r,h,widths = SHELLS[i]
    m.box(COFFER,(0,0,0),(.351,.409,.032),.016)
    m.text(ENAMEL,(-.088,.041,.018),str(i+1),.167,tier=0)
    mouth = .098*r
    outline = [(mouth,0),(mouth,.014)]+[(r*widths[j]*.098,.023+j*.014*h) for j in range(7)]
    m.lathe(ENAMEL,(.078,-.043,.025),outline,Y,10)
    m.rod(BRASS,(.078,-.058,.031),(.078,-.036,.031),.018,8)
    m.text(BRASS,(0,-.116,.018),["CROWN","SPIRE","HALO","VESSEL"][i],.049,tier=0)
    return m


PARTS = {"truck":truck, "runner":rail, "tongue":striker, "cheek":damper, "score":score,
         **{"bell"+str(i): lambda i=i: bell(i) for i in range(4)},
         **{"key"+str(i): lambda i=i: key(i) for i in range(4)}}
