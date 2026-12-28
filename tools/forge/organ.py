"""Nine. A civil-defence test gallery made of felt, safety glass and iron."""
from math import cos, sin, tau, pi
from random import Random
from kit import (Casting, X, Y, Z, SIDES, turn, finish, IRON, GUN, BRASS, BRONZE,
                 NICKEL, PITCH, BLACK, RED, PEARL)

FELT = finish("50483b",.02,.92)
TRIM = finish("544336",.08,.72)
HEEL = finish("3d3332",.04,.80)
WHITE = finish("bfbeac",.11,.48)
VERDIGRIS = finish("47504a",.31,.69)
OXIDE = finish("483527",.35,.67)
MILK = finish("adc6bc",.28,.21,.08)


def frame():
    m = Casting()
    for k in SIDES:
        x = k*1.35
        m.box(GUN,(x,1.083,0),(.122,2.139,.189),.01)
        m.box(BRONZE,(x,1.088,.097),(.073,2.123,.023),.005)
        m.box(BLACK,(x-k*.071,1.074,.039),(.04,2.072,.075),.003, tier=1)
        for t in (0.,1.):
            y = .123+t*1.91
            m.box(IRON,(x,y,0),(.186,.245,.232),.017)
            m.bolt((x,y,.111),.046,Z,BRASS,1)
            m.rod(GUN,(x,y,.129),(x-k*.274,y-.05+t*.10,.079),.031)
        m.box(GUN,(x,.051,0),(.34,.102,.41),.018)
        for j in range(11):
            m.bolt((x,.328+j*.15,.111),.016,Z,NICKEL,2)
    for y in (.057,2.109):
        m.box(IRON,(0,y,0),(2.667,.105,.148),.013)
        m.box(BRONZE,(0,y,.07),(2.557,.039,.023),.005,tier=1)
    # Recessed strip with removable panel type plate.
    m.box(BRONZE,(0,2.286,0),(2.07,.372,.128),.022)
    m.box(BLACK,(0,2.286,.065),(1.962,.288,.013),.003)
    for k in SIDES:
        m.bolt((.941*k,2.286,.073),.027,Z)
    return m


def batting():
    m = Casting()
    rng = Random(9348)
    m.box(PITCH,(0,.538,0),(2.588,1.063,.114),.022)
    for i in range(-4,5):
        x = i*.275
        m.box(rng.choice((HEEL,FELT,TRIM)),(x,.548,.055),(.266,.943,.129),.058,segments=3)
        m.box(GUN,(x+.137,.546,.082),(.027,.856,.068),.012,tier=1)
        for j in (.326,.744):
            m.lathe(IRON,(x,j,.108),[(.023,.0),(.035,.013),(.021,.027)],Z,14,1)
            m.bolt((x,j,.135),.014,Z,tone=BRONZE,tier=2)
    for i in SIDES:
        m.box(IRON,(i*1.256,.533,.132),(.081,1.04,.067),.007)
        m.box(GUN,(0,.54+i*.446,.137),(2.492,.071,.036),.005)
        for j in range(-5,6):
            m.bolt((j*.226,.54+i*.446,.15),.018,Z,tone=BRASS,tier=1)
    # Two distinct concentric stamp marks on the face denote sound cover.
    m.lathe(GUN,(0,.547,.121),[(.279,0),(.29,.035),(.258,.062)],Z,36)
    m.lathe(BLACK,(0,.547,.18),[(.227,0),(.224,.013)],Z,24)
    for r in (.19,.124):
        m.ring(PEARL,(0,.547,.19),r,.017,steps=28,sides=7)
    m.lathe(BRASS,(0,.547,.193),[(.067,.0),(.063,.028),(.051,.031)],Z,18)
    return m


def cheek():
    m = Casting()
    m.box(GUN,(0,1.08,0),(.092,2.156,1.89),.02)
    for i in range(8):
        m.box(FELT,(0,1.075,(i-3.5)*.216),(.142,1.97,.201),.037)
    for i in SIDES:
        m.box(IRON,(0,1.08,.889*i),(.161,2.146,.09),.01)
        m.box(BRONZE,(0,1.08+i*1.008,0),(.155,.107,1.84),.01)
        for k in range(7):
            m.bolt((0,.166+k*.296,i*.936),.031,Z*i,BRASS,1)
    m.box(WHITE,(0,1.13,.938),(.106,.29,.024),.007)
    for j in SIDES:
        m.box(BLACK,(0,1.13+j*.055,.953),(.085,.061,.012),.002,turn(Z,.47),1)
    return m


def pane():
    m = Casting()
    # Engraved fracture symbol and crossed filaments. The unglazed
    # frame has neither. Keep the centre transparent to the sight ray.
    for k in SIDES:
        for i in range(7):
            x = i*.385-1.153
            m.box(BRONZE,(x,1.088+.967*k,.066),(.068,.139,.065),.012)
            m.bolt((x,1.088+.967*k,.101),.022,Z,BRASS,1)
            m.rod(MILK,(x,.16,-.002),(x,2.016,-.002),.004,6,1)
        m.box(WHITE,(.76*k,1.3,0),(.043,.643,.009),.003,turn(Z,-.462))
        m.box(MILK,(.76*k+.078,1.283,0),(.015,.443,.01),.003,turn(Z,-.462),1)
    m.box(BRONZE,(0,1.12,.025),(.446,.446,.045),.013,turn(Z,pi/4))
    m.box(BLACK,(0,1.12,.052),(.417,.417,.019),.008,turn(Z,pi/4))
    crack = ((.106,.201),(-.052,.005),(.045,.012),(-.091,-.19))
    for a,b in zip(crack,crack[1:]):
        m.rod(WHITE,(a[0],1.12+a[1],.065),(b[0],1.12+b[1],.065),.019,8)
    return m


def bell():
    m = Casting()
    # Axial horn, black cloth dust screen and a cage of brass stays.
    m.box(GUN,(0,-.897,-.408),(.732,1.578,.687),.037)
    m.box(BRONZE,(0,-1.62,-.383),(1.11,.146,1.057),.027)
    m.lathe(BRONZE,(0,0,0),[(.163,-.71),(.324,-.53),(.418,-.37),(.542,-.136),
             (.734,.053),(.876,.104),(.869,.162),(.753,.141),(.51,-.092),(.34,-.275),(.216,-.406)],Z,44,closed=True)
    m.lathe(BLACK,(0,0,0),[(.241,-.431),(.231,-.352)],Z,32)
    m.lathe(PITCH,(0,0,0),[(.403,-.233),(.392,-.188),(.201,-.16)],Z,32)
    m.lathe(IRON,(0,0,0),[(.131,-.152),(.112,-.102),(.071,-.06)],Z,24)
    for r,z in [(.864,.133),(.781,.123),(.672,.08),(.413,-.143),(.196,-.162)]:
        m.ring(BRASS,(0,0,z),r,.013,steps=40,sides=6,tier=1)
    for i in range(16):
        a = i*tau/16
        m.rod(IRON,(.127*sin(a),.127*cos(a),.252),(.841*sin(a),.841*cos(a),.159),.012,7,1)
        m.bolt((.842*sin(a),.842*cos(a),.171),.027,Z,tone=NICKEL)
    m.lathe(VERDIGRIS,(0,0,.224),[(.164,0),(.15,.077),(.082,.106)],Z,20)
    m.ring(BRASS,(0,0,.31),.109,.011)
    for k in SIDES:
        m.box(IRON,(k*.939,-.748,-.098),(.112,1.84,.186),.015)
        m.lathe(GUN,(k*.906,0,-.097),[(.186,-.177),(.191,.193),(.111,.235)],X*k,18)
        m.box(GUN,(k*.933,-1.615,-.137),(.307,.151,.541),.016)
        m.rod(IRON,(k*.936,-1.343,-.116),(k*.153,-.661,-.119),.035)
    return m


def switch():
    m = Casting()
    m.box(VERDIGRIS,(0,.754,0),(1.52,1.503,.728),.037)
    m.box(GUN,(0,.071,0),(1.63,.142,.87),.021)
    for k in SIDES:
        m.box(BRONZE,(0,.849,k*.383),(1.359,1.112,.062),.026)
        m.box(BLACK,(0,.849,k*.402),(1.264,1.034,.058),.018)
    for i in range(9):
        m.box(IRON,(0,.526+i*.052,.443),(1.038,.017,.024),.006,tier=1)
    m.lathe(BRONZE,(0,1.173,.421),[(.159,0),(.176,.039),(.162,.091)],Z,22)
    m.lathe(RED,(0,1.173,.501),[(.144,0),(.129,.092),(.112,.103)],Z,24)
    for k in SIDES:
        for i in (.318,1.331):
            m.bolt((k*.578,i,.434),.023,Z)
        m.box(WHITE,(k*.419,1.156,.431),(.184,.102,.019),.006)
    return m


PARTS = dict(sound_frame=frame, sound_felt=batting, sound_cheek=cheek,
             sound_pane=pane, sound_horn=bell, sound_switch=switch)
