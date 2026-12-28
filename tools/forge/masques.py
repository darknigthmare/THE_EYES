"""T22. Three masks from a common fitting block. All dimensions in metres.
The shell is open at the sockets. Only the Lantern has a second optical rim.
Use the same object on a cradle, a skull and the suspended demonstrator.
"""
from math import sin, cos, sqrt, exp, pi, tau
from kit import (Casting, X, Y, Z, V, ID, SIDES, turn, finish, IRON, GUN,
                 BRASS, BRONZE, NICKEL, BLACK, PITCH, LIGHT, WAX, OXIDE, CORD)
from masonry import FIR, DULL, ZINC, frame, LABEL, GLASS

ENAMEL = finish("d5c7ac", .04, .36)
CLAY = finish("ae9473", .09, .7)
ONYX = finish("454647", .55, .28)
CUIR = finish("4e251c", .07, .78)
BLOOM = finish("ffb55f", .01, .16, 1.8)
SCRATCH = finish("6a533d", .24, .67)
CARBON = finish("242123", .38, .56)


def fit(y, model):
    # Narrow taper at the mandible. Leave the top edge clear of the hairline.
    return (.093 if model!=1 else .099)*sqrt(max(.16, 1-.64*(y/.125)**2))*(1-.18*min(1, max(0, -13*y)))


def porcelain(x, y, model):
    def hill(a,b,w,h):
        return exp(-((abs(x)-a)/w)**2-((y-b)/h)**2)
    span = sqrt(max(0, 1-(x/fit(y,model))**2))
    dome = .034+.091*span*sqrt(max(.24,1-.42*(y/.118)**2))
    nose = hill(0,-.013,.011,.036)*.017+hill(0,-.028,.012,.014)*.014
    nose += hill(.013,-.03,.007,.008)*.008
    socket = hill(.035,.008,.023,.014)*.017
    cheek = hill(.044,-.023,.022,.019)*.007
    brow = hill(.032,.026,.023,.010)*.008+hill(0,.044,.024,.021)*.003
    lips = hill(.004,-.055,.019,.004)*.006+hill(0,-.064,.018,.006)*.005
    jaw = hill(0,-.088,.026,.012)*.008 - hill(.047,-.060,.013,.024)*.009
    return dome+nose+cheek+lip_shape(model,lips)+jaw+brow-socket


def lip_shape(model,lips):
    return lips*(1.0,.62,.22)[model]


def face(model):
    m = Casting()
    base = (ENAMEL,ONYX,CLAY)[model]
    edge = (CUIR,NICKEL,BRONZE)[model]
    rx,ry = ((.022,.008),(.023,.021),(.022,.019))[model]
    def flush(x,y,z=0.):
        return x, y, porcelain(x,y,model)+z

    def eye(x,y):
        return ((abs(x)-.037)/rx)**2+((y-.008)/ry)**2<1.
    def block(mesh):
        # Paired skins and returned edges. Avoid coplanar black discs.
        layers = []
        nx,ny = 58,54
        for offset in (0,-.0048):
            grid = []
            for j in range(ny+1):
                v = j/ny
                line = []
                for i in range(nx+1):
                    t = 2*i/nx-1
                    y = -.113+.2*v+(.033*(1-v)**3-.026*v**3)*t*t
                    if model==1:
                        y += (.013*t*t-.01)*(1-v)**3+.009*cos(t*pi*2)*v**4
                    if model==2:
                        y += .012*(1-v)**5-.032*max(0,abs(t)-.38)*v**3
                    x = t*fit(y,model)
                    line.append(mesh.verts.new(flush(x,y,offset)))
                grid.append(line)
            layers.append(grid)
            for j in range(ny):
                for i in range(nx):
                    p = (grid[j][i],grid[j][i+1],grid[j+1][i+1],grid[j+1][i])
                    c = (p[0].co+p[2].co)*.5
                    if not eye(c.x,c.y):
                        mesh.faces.new(p if offset==0 else p[::-1])
        back = {v:w for a,b in zip(*layers) for v,w in zip(a,b)}
        for e in list(mesh.edges):
            if not e.is_boundary or e.verts[0] not in back:
                continue
            loop = e.link_loops[0]
            a,b = loop.vert,loop.link_loop_next.vert
            mesh.faces.new((b,a,back[a],back[b]))
    m._add(block,base,V(),ID,0)
    for sign in SIDES:
        # A stitched leather strap disappears behind the temple.
        m.box(edge, (sign*.087,.007,.041), (.012,.026,.043), .003)
        m.box(CORD, (sign*.089,.007,-.016), (.008,.021,.093), .002)
        m.rod(DULL, (sign*.086,.007,.041), (sign*.099,.007,.041), .0052, 12, 1)
        for t in (0,1):
            m.bolt(flush(sign*(.065-.006*t),-.015-t*.031),.0032,tone=edge,tier=1)
        for u in (-1,1):
            m.curve(edge,[flush(sign*x,y) for x,y in
                           ((.013,.008),(.02,.008+u*ry*1.41),(.049,.008+u*ry*1.31),(.061,.008))],
                    .002,9,6)
        for j in range(13):
            angle = tau*j/13.
            p = flush(sign*(.037+rx*1.14*cos(angle)),.008+ry*1.19*sin(angle))
            m.bolt(p,.0017,tone=BRONZE,tier=2)
        for n in range(3):
            m.rod(PITCH, flush(sign*(.006+n*.003),-.034,-.001),
                  flush(sign*(.006+n*.003),-.034,.001), .00163,8,2)
        if model==0:
            # Fine iron wires across the lips and a pad of wax at either ear.
            m.rod(CUIR,(sign*.081,-.009,.033),(sign*.103,-.009,.033),.025,20)
            m.ring(BRONZE,(sign*.102,-.009,.033),.019,.003,X,24,6,1)
            for i in range(5):
                x = sign*(.003+i*.0057)
                y = -.059+.002*cos(i)
                for k in SIDES:
                    point = flush(x,y+k*.008)
                    m.bolt(point,.0021,tone=PITCH,tier=1)
                m.curve(BRONZE,[flush(x,y+.008),flush(x+.003,y+.005,.008),
                                flush(x-.002,y-.005,.009),flush(x,y-.008)],.0011,6,6,1)
        if model==1:
            # The long polished channels catch the light when the wearer turns.
            for j in range(3):
                x = sign*(.031+j*.007)
                m.curve(BRONZE if j==1 else NICKEL,
                        [flush(x,-.018),flush(x,-.03,.001),flush(x,-.046,.003),
                         flush(x*.73,-.074+j*.007,.001)],.0019-j*.00023,9,6)
            for j in range(7):
                x = sign*(.0028+.0044*j)
                y = -.055-.0022*j
                m.rod(PITCH,flush(x,y,-.002),flush(x,y,.002),.0025,10,1)
        if model==2:
            x,y = sign*.037,.008
            m.lathe(BRONZE,(x,y,.086),[(.023,.002),(.029,.002),(.031,.01),
                    (.031,.043),(.033,.043),(.033,.052),(.024,.052),(.02,.047)],
                    Z,32,closed=True)
            m.ring(BLOOM,(x,y,.138),.024,.0025,Z,36,6)
            m.ring(BRASS,(x,y,.134),.032,.002,Z,32,6,1)
            for n in range(10):
                a=tau*n/10
                m.bolt((x+.029*cos(a),y+.029*sin(a),.139),.0014,tone=NICKEL)
            m.rod(GUN,(x,-.043,.114),(x,-.043,.128),.014,20)
            m.rod(BLOOM,(x,-.043,.128),(x,-.043,.131),.011,18)
            for j in (-1,0,1):
                m.rod(BLACK,(x-.011,-.043+j*.005,.131),
                      (x+.011,-.043+j*.005,.131),.0013,6,1)
    if model==0:
        m.curve(PITCH,[flush(-.032,-.061),flush(-.007,-.054,.003),
                       flush(.01,-.064,.003),flush(.031,-.059)],.0015,14,7)
    if model==2:
        for i in range(-2,3):
            x = i*.008
            m.rod(PITCH,flush(x,-.061,-.001),flush(x,-.061,.002),.003,10,1)
    # A variable welt and individual fasteners survive a monochrome grade.
    for i in range(model+1):
        x = (i-model*.5)*.009
        m.rod(edge,flush(x,-.08),flush(x,-.08,.003),.0033,10,1)
    return m


def cradle():
    m = Casting()
    m.lathe(GUN,(0,0,0),[(.356,0),(.38,.063),(.364,.121),(.236,.14),
        (.22,.209),(.19,.674),(.27,.747),(.27,.812),(.235,.834)],Y,32)
    for y,r in ((.164,.227),(.585,.202),(.673,.204),(.781,.279)):
        m.ring(BRONZE,(0,y,0),r,.013,Y,36,6)
    for i in range(10):
        a=tau*i/10
        m.frame((0,0,0),turn(Y,a))
        m.box(IRON,(0,.398,.209),(.038,.366,.023),.006,turn(X,-.063),1)
    m.frame()
    m.box(SLAG,(0,.96,0),(1.05,.242,.679),.034)
    frame(m,(0,.946,.339),.96,.205,BLACK,BRONZE,.018,.041)
    m.box(CARBON,(0,1.128,0),(.97,.108,.604),.023)
    m.box(BLACK,(0,1.677,-.245),(.94,1.038,.087),.019)
    m.box(CUIR,(0,1.67,-.172),(.809,.918,.075),.03)
    for sign in SIDES:
        m.rod(BRONZE,(sign*.44,1.167,.184),(sign*.44,2.185,.184),.024,14)
        m.rod(GUN,(sign*.451,1.127,-.23),(sign*.451,2.188,-.23),.048,14)
        for y in (1.202,1.792,2.142):
            m.rod(NICKEL,(sign*.44,y-.023,.184),(sign*.44,y+.023,.184),.029,12,tier=1)
        for j in range(8):
            m.bolt((sign*.368,1.273+.108*j,-.134),.009,tone=DULL,tier=1)
        m.curve(BRASS,[(sign*.18,1.13,.03),(sign*.31,1.27,.011),
                       (sign*.21,1.56,0),(sign*.111,1.57,.013)],.013,10,8)
    m.box(GUN,(0,2.22,0),(1.09,.152,.695),.023)
    m.box(LIGHT,(0,2.147,.123),(.538,.071,.313),.019)
    for i in range(-3,4):
        m.box(GUN,(i*.079,2.132,.128),(.011,.086,.328),.004,tier=1)
    return m


SLAG = finish("413c33",.49,.47)
PARTS = {"still":lambda:face(0),"hollow":lambda:face(1),"lantern_face":lambda:face(2),
         "mask_cradle":cradle}


def stand():
    """Angled pay-in counter with three spring loaded seal trays."""
    m = Casting()
    m.lathe(GUN,(0,0,0),[(.46,0),(.484,.045),(.471,.134),(.327,.182),
        (.22,.23),(.201,.736),(.28,.807),(.34,.837)],Y,40)
    for t,r in ((.126,.47),(.346,.22),(.651,.219)):
        m.ring(BRONZE,(0,t,0),r,.019,Y,36,6)
    for s in SIDES:
        m.curve(BRONZE,[(s*.181,.21,.128),(s*.514,.347,.248),
                (s*.223,.632,.248),(s*.567,.834,.203)],.037,9,10,tier=0)
        m.box(DULL,(s*.715,1.108,-.127),(.083,.59,.731),.023)
        m.rod(BRASS,(s*.701,.827,.301),(s*.701,1.154,.301),.021,12)
        m.ring(BRASS,(s*.702,1.153,.301),.044,.009,X,19,6,1)
    m.box(SLAG,(0,.936,0),(1.54,.257,.967),.036)
    frame(m,(0,.945,.483),1.4,.202,BLACK,BRONZE,.018,.041)
    m.box(CARBON,(0,1.161,-.193),(1.446,.19,.484),.022)
    frame(m,(0,1.552,-.321),1.463,.68,CUIR,ZINC,.036,.046)
    for i in range(-1,2):
        x=i*.434
        m.rod(GUN,(x,1.578,-.293),(x,1.578,-.19),.196,32)
        m.ring(BRASS,(x,1.578,-.214),.194,.009,Z,30,7)
        m.rod(PITCH,(x,1.578,-.19),(x,1.578,-.182),.156,32)
        m.box(GUN,(x,1.12,.241),(.392,.095,.34),.015)
        m.box(PITCH,(x,1.168,.199),(.313,.014,.078),.007)
        for side in SIDES:
            m.rod(BRONZE,(x-.163,1.195,.191+side*.058),(x+.163,1.195,.191+side*.058),.029,14)
            for outside in SIDES:
                m.bolt((x+outside*.14,1.499+side*.237,-.258),.009,tone=DULL,tier=2)
    m.box(BLACK,(0,1.935,-.265),(1.566,.124,.41),.02)
    for j in range(19):
        m.box(BRONZE,((j-9)*.077,1.941,-.052),(.018,.079,.023),.004,tier=1)
    return m


def shroud():
    """A ribbed sack of rough black fabric on an iron hanger, tied at the throat.
    Its local origin coincides with the puppet's face, at 1:6 scale."""
    m = Casting()
    def cloth(mesh):
        layers = []
        for j in range(49):
            t = j/48
            radius = .416+.106*sin(t*3)-.19*exp(-((t-.496)/.119)**2)
            loop = []
            for i in range(96):
                a = tau*i/96
                angle = a-.23*sin(t*4.8)
                fold = .052*sin(angle*14)+.022*sin(angle*23+t*3.1)
                r = radius+fold*(.4+max(0,t-.48))
                tail = max(0,(t-.53)/.47)**2
                x = sin(a)*(r+.969*tail+.491*exp(-((t-.736)/.106)**2))
                y = .692-2.37*t+tail*(.217*cos(3*a)+.129*sin(17*a)+.148*cos(31*a))
                z = (.782*r+.067*t)*cos(a)-.022+.16*tail
                loop.append(mesh.verts.new((x,y,z)))
            if layers:
                for i in range(96):
                    p = (layers[-1][i-1],loop[i-1],loop[i],layers[-1][i])
                    mesh.faces.new(p)
            layers.append(loop)
    m._add(cloth,finish("343231",.01,.92),V(),ID,0)
    m.rod(GUN,(0,.63,0),(0,.887,0),.179,26)
    m.ring(BRONZE,(0,.988,0),.151,.053,Z,28,8)
    for i in range(5):
        h = -.514+.04*i
        m.ring(CORD,(0,h,-.024),.335+.013*sin(i),.028,Y,38,7)
    for side in SIDES:
        m.ring(BRASS,(side*.385,-.493,-.026),.089,.018,X,21,6)
        for j in range(18):
            y = -.579-.069*j
            z = .17+.04*sin(j*.8)
            m.ring(IRON if j%3 else BRONZE,(side*(.425+.043*j),y-z*.7,z+.364),
                    .054,.013,Z if j%2 else X,11,5,tier=1)
        m.curve(CORD,[(side*.317,-.473,.081),(side*.341,-.528,.29),
                (side*.426,-.676,.454),(side*.554,-.76,.606)],.034,9,7)
    return m


PARTS.update(mask_stand=stand, mask_cowl=shroud)
