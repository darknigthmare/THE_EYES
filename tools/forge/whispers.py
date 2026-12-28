"""Whisper intake and trap hardware."""
from math import cos, sin, tau

from kit import (Casting, V, X, Y, Z, SIDES, turn, BLACK, BRASS, BRONZE,
                 GUN, IRON, PAINT, PITCH)
from masonry import frame, ZINC, SLATE, DULL


def cradle():
    # A Whisper sits inside the bobbin, between two curved copper arms. The
    # stand stays in its socket when somebody takes or drops the glass.
    m = Casting()
    m.lathe(GUN, V(), [(.537,.026),(.586,.051),(.586,.122),(.55,.146),
            (.464,.146),(.441,.21),(.432,.223)],axis=Y,steps=32)
    m.lathe(PAINT, V(), [(.426,.209),(.411,.273),(.325,.348),(.319,.805),
            (.352,.853),(.35,.948)],axis=Y,steps=24)
    m.lathe(BRONZE, V(), [(.395,.87),(.409,.886),(.404,.947),(.333,.982),
            (.292,1.061),(.334,1.084),(.331,1.122),(.254,1.148),
            (.218,1.127),(.202,1.082)],axis=Y,steps=28)
    for y,r,tone in ((.153,.485,IRON),(.294,.378,BRONZE),(.738,.33,IRON),
                     (.802,.327,BLACK),(.966,.373,DULL),(1.116,.287,ZINC)):
        m.ring(tone,Y*y,r,.019,Y,steps=22,sides=5,tier=1)
    for i in range(10):
        turntable = turn(Y,(i+.5)*tau/10)
        m.bolt(turntable@Z*.492+Y*.151,.034,Y)
        if i not in (0,9):
            m.box(GUN, turntable@Z*.307+Y*.523,(.056,.415,.059),.011,axes=turntable,tier=1)
    frame(m,(0,.534,.334),.494,.312,BLACK,BRONZE,.027,.049)
    m.box(GUN,(0,.546,.309),(.474,.255,.091),.024)
    m.box(PITCH,(0,.546,.36),(.44,.232,.023),.011)
    for k in SIDES:
        m.box(BLACK,(k*.35,.876,0),(.125,.221,.245),.022)
        m.curve(BRONZE,[(k*.341,.878,0),(k*.636,1.228,0),
                        (k*.565,1.685,0),(k*.395,1.823,0)],.043,11,8,0)
        m.curve(IRON,[(k*.32,.834,-.065),(k*.626,1.274,-.11),
                      (k*.554,1.705,-.11),(k*.395,1.796,-.05)],.021,12,6)
        for t in SIDES:
            m.bolt((k*.339,.869,.124*t),.04,Z*t,BRASS)
        m.lathe(GUN,(k*.452,1.493,0),[(.144,-.097),(.151,-.061),(.129,.05),
                (.103,.087)],axis=X*-k,steps=16)
        m.rod(ZINC, (.396*k,1.494,0),(.345*k,1.494,0),.104,14,1,.009)
        m.bolt((k*.408,1.806,.003),.061,tone=DULL,tier=1)
    for i in range(3):
        m.ring(DULL, Y*(1.056+i*.034), .203-i*.01,.019,Y,steps=18,sides=5,tier=2)
    return m


def trap_dial():
    # Metalwork sits on the existing emissive plate, below the warning
    # ticks. Uncovered gaps preserve the two live colours at every distance.
    m = Casting()
    for r, w, mat in ((1.446,.035,GUN),(1.272,.062,IRON),(.397,.043,BRONZE)):
        m.lathe(mat,V(),[(r+w,.036),(r+w,.058),(r+w*.7,.079),
                (r-w*.7,.079),(r-w,.063),(r-w,.036)],axis=Y,steps=40,closed=True)
    for i in range(5):
        a = i*tau/5
        d = V((cos(a),0,sin(a)))
        axle = d*.75
        m.lathe(GUN,axle,[(.248,.04),(.249,.072),(.219,.09),
                (.162,.09),(.15,.077),(.152,.042)],axis=Y,steps=17,closed=True)
        m.rod(PITCH,axle+Y*.037,axle+Y*.064,.161,steps=16)
        m.ring(DULL,axle+Y*.086,.181,.009,Y,steps=15,sides=4,tier=2)
        for k in SIDES:
            unit = turn(Y,-a+k*.337)
            m.box(GUN,unit@X*.862+Y*.062,(.76,.033,.081),
                  .006,axes=unit,tier=1)
            for radius in (.552,1.124):
                m.bolt(unit@X*radius+Y*.078,.025,Y)
        for j in range(4):
            unit = turn(Y,-a-.447-.12*j)
            m.box(SLATE,unit@X*.876+Y*.063,(.569,.031,.053),axes=unit,tier=1)
    m.lathe(BLACK, V(), [(.292,.033),(.298,.065),(.26,.092)], axis=Y,steps=15)
    m.lathe(IRON,V(),[(.159,.088),(.16,.103),(.126,.128)],axis=Y,steps=6)
    for j in range(20):
        axis = turn(Y,j*tau/20)
        m.bolt(axis@Z*1.277+Y*.08,.031,Y,BRONZE,tier=1)
    return m


PARTS = {"cradle": cradle, "dial": trap_dial}
