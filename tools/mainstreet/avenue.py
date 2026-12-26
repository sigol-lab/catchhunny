"""Modular road and parking furniture. The upper surface of every marking
is partitioned into tiles so overlapping paint planes are never required."""
from mesh import *
from trees import leaf

TAR = '5b686e'
STONE_LINE = 'b5ab98'


def item(name, label):
    return Model(name,label,'avenue')


def flat(m,l,r,a,b,y,c,mat=STONE):
    if r-l < .00001 or b-a < .00001:
        return
    m.sheet([(l,y,a),(l,y,b),(r,y,b),(r,y,a)],c,mat,normal=Y)


def runway(m,w,d,y,strips,base=TAR):
    """Clip horizontal and vertical stripes into a single top layer."""
    marks = [(x-.5*dx,x+.5*dx,z-.5*dz,z+.5*dz,c) for x,z,dx,dz,c in strips]
    xs, zs = {-w*.5,w*.5},{-d*.5,d*.5}
    for l,r,a,b,c in marks:
        xs.update((max(l,-w*.5),min(r,w*.5)))
        zs.update((max(a,-d*.5),min(b,d*.5)))
    xs,zs = sorted(xs),sorted(zs)
    for l,r in zip(xs,xs[1:]):
        x = (l+r)*.5
        for a,b in zip(zs,zs[1:]):
            z = (a+b)*.5
            src = next((c for l0,r0,a0,b0,c in reversed(marks) if l0<x<r0 and a0<z<b0),base)
            if src is not None:
                flat(m,l,r,a,b,y,src)
    if base:
        for k in (-1,1):
            for edge,span,angle in [(w*.5,d*.5,0),(d*.5,w*.5,pi/2)]:
                with m.at(O,angle):
                    m.sheet([(k*edge,.001,-span),(k*edge,y,-span),(k*edge,y,span),(k*edge,.001,span)],
                            tone(base,.82),STONE,normal=k*X)


def parking():
    for key,name,w,d,count in [('bay','승용차 단독 주차면',3.5,6.5,1),
                                ('visitor_bays','방문객 연석 주차장',10.5,6.5,3),
                                ('lorry_bay','풀사이즈 화물차 주차면',4.5,9.,1)]:
        m = item(key,name)
        lines = [((w-.194)*j/count-w*.5+.097,0,.114,d-.181,CREAM) for j in range(count+1)]
        lines.append((0,-d*.5+.143,w-.133,.127,CREAM))
        for j in range(count):
            x = (j+.5)*w/count-w*.5
            if key=='lorry_bay':
                for n in range(5):
                    lines.append((x-.928+.464*n,-d*.5+.568,.21,.446,HONEY))
            for s in (-1,1):
                lines += [(x+s*.859,-d*.5+.674,.754,.224,JET),
                          (x+s*.859,-d*.5+.674,.431,.216,HONEY)]
            lines.append((x,d*.293,.151,1.071,CREAM))
            for step in range(7):
                for s in (-1,1):
                    lines.append((x+s*(.051+.051*step),d*.293-.472+.051*step,.119,.058,CREAM))
        runway(m,w,d,.082,lines,'65757b')
        yield m

    m = item('carport','리브 지붕 주차장')
    for s in (-1,1):
        x = s*3.65
        for f in (-1,1):
            z = f*3.12
            m.box((x,2.083,z),(.272,4.131,.298),TEAL,.037,STEEL)
            m.box((x,.447,z),(.389,.895,.413),IRON,.046,STEEL)
            for h in (.544,.771):
                m.box((x,h,z),(.411,.107,.435),HONEY,.019,lod=1)
            m.rail((x,3.286,z),(x-.801*s,4.061,z),.138,.166,CREAM,STEEL)
        m.box((0,4.029,s*3.122),(7.68,.13,.109),CREAM,.014,STEEL)
        m.box((s*1.954,4.068,0),(.233,.097,4.41),'fff1c3',.026,LAMP,lod=1)
    m.box((0,4.203,0),(7.984,.194,6.993),TEAL,.056,STEEL)
    for i in range(14):
        x = (i-6.5)*.553
        m.box((x,4.335,0),(.064,.103,6.97),JADE,.019,ROOF,lod=1)
    for s in (-1,1):
        m.box((s*3.93,4.299,0),(.123,.343,7.013),CREAM,.042)
    yield m

    m = item('pay_sign','주차장 반사 표지판')
    m.cyl(Y*.106,.249,.213,'aaa698',STONE,n=16,rim=.021)
    m.cyl(Y*.947,.077,1.824,IRON,STEEL,n=14)
    m.cyl(Y*.816,.083,.631,CREAM,STEEL,n=14,lod=1)
    m.box(Y*1.972,(1.022,1.096,.115),CREAM,.052)
    m.box(Y*1.972,(.941,1.018,.139),'3b7fb4',.052)
    for s in (-1,1):
        with m.at(Y*1.989,pi if s<0 else 0):
            m.box((-.166,0,.084),(.12,.702,.032),WHITE,.008)
            m.tube([(-.149,.291,.084),(.074,.291,.084),(.174,.238,.084),(.192,.138,.084),
                    (.177,.051,.084),(.086,-.008,.084),(-.149,-.008,.084)],.057,WHITE,n=9)
    yield m

    for i,key in enumerate(('charger','ticket')):
        m = item(key,'주차 무인 정산기' if i else '케이블 전기 충전기')
        c = RUST if i else TEAL
        m.box(Y*.086,(.776,.172,.713),IRON,.039,STEEL)
        m.box(Y*.873,(.728,1.493,.651),c,.086)
        m.box(Y*1.568,(.762,.152,.694),CREAM,.051)
        m.box((0,1.13,.329),(.616,.657,.069),NAVY,.026)
        m.box((0,1.232,.368),(.513,.303,.032),'a8e8dc',.013,LAMP)
        m.box((0,1.214,.391),(.371,.091,.021),TEAL,.007,lod=1)
        for k in range(4):
            m.cyl(((k-1.5)*.123,.949,.378),.039,.031,RUST if k==0 else CREAM,PAINT,rx(pi/2),10,1)
        if not i:
            m.tube([(.35,1.31,0),(.496,1.11,0),(.538,.517,.153),(.471,.273,.281),(.357,.234,.404),
                    (.217,.371,.435),(.237,.667,.341),(.281,1.037,.316)],.033,JET,RUBBER,8)
            m.box((.263,.923,.369),(.117,.262,.142),HONEY,.036,angle=rz(-.122))
            for j in range(3):
                m.box((-.084,.317+j*.091,.329),(.282,.031,.032),CREAM,.008,lod=1)
        else:
            m.box((0,.638,.331),(.481,.127,.093),JET,.025)
            m.box((0,.673,.389),(.243,.063,.092),IVORY,.01,angle=rx(.482))
            m.box((0,.41,.318),(.402,.222,.058),WALNUT,.009,lod=1)
            m.cyl((0,.41,.365),.079,.049,GOLD,BRASS,rx(pi/2),12,1)
        yield m

    m = item('wheel_stop','반사판 바퀴 고임목')
    m.box(Y*.093,(1.828,.186,.233),JET,.051,RUBBER)
    for j in range(4):
        x = (j-1.5)*.452
        m.box((x,.135,0),(.224,.145,.242),HONEY,.05)
        m.cyl((x,.207,0),.025,.022,IRON,STEEL,n=8,lod=1)
    yield m


def paving():
    m = item('terracotta','엇갈린 점토 산책길')
    flat(m,-1,1,-1,1,.026,'a78968')
    for row in range(9):
        x = -1.-(row%2)*.25
        for j in range(5):
            a = max(x+j*.5,-1.)
            b = min(x+j*.5+.5,1.)
            if b<=a: continue
            col = m.rng.choice(['d7ab7f','cd9466','dca275','d99965','ddb589'])
            m.box(((a+b)/2,.032,(row-4)*2/9),(b-a-.009,.012,2/9-.01),col,.004,STONE)
    yield m

    m = item('ford','세 칸 물가 징검돌')
    flat(m,-1,1,-1,1,.028,'6c9d9e',WATER)
    for j in range(3):
        x = .201 if j==1 else -.186
        z = (j-1)*.647
        m.egg((x,.033,z),(.658,.024,.298),('c9bea1','bba891','cdbfa1')[j],STONE,n=18,bumps=.079)
        for i in range(3):
            m.egg((-x*3.067+i*.102,.039,z+(i-1)*.081),(.071,.013,.069),MOSS if i%2 else 'bcc399',STONE,lod=1)
    yield m

    m = item('cedar_deck','삼나무 못박이 데크')
    flat(m,-1.5,1.5,-1.5,1.5,.027,WALNUT)
    for j in range(10):
        x = (j-4.5)*.3
        m.box((x,.028,0),(.291,.026,2.995),lerp(TIMBER,OAK,m.rng.random()*.816),.008,WOOD)
        for s in (-1,1):
            m.cyl((x,.041,s*1.358),.014,.006,IRON,STEEL,n=7,lod=1)
    yield m

    m = item('inlay','테두리 모자이크 타일')
    flat(m,-1,1,-1,1,.019,'ad7756')
    for j in range(4):
        for i in range(4):
            x,z = (i-1.5)*.5,(j-1.5)*.5
            c = 'c87957' if (i+j)%2 else 'f2daaf'
            m.box((x,.024,z),(.491,.031,.491),c,.008,STONE)
            if (j+i)%2==0:
                m.box((x,.041,z),(.103,.005,.103),TEAL,.002,STONE,pi/4,1)
    yield m

    for i,k in enumerate(('lane','centerline')):
        m = item(k,'황색 중앙선 차도' if i else '가장자리 흰 선 차도')
        marks = []
        for side in (-1,1):
            marks.extend([(side*2.724,0,.112,6.,CREAM),(side*2.937,0,.126,6.,STONE_LINE)])
            if i: marks.append((0,side*1.5,.146,1.87,HONEY))
        runway(m,6.,6.,.038,marks)
        yield m

    m = item('crossing','아홉 줄 횡단보도')
    for j in range(9):
        x = (j-4)*.659
        m.box((x,.066,0),(.437,.015,1.916),CREAM,.006,STONE)
        for f in (-1,1):
            m.box((x,.075,f*.806),(.309,.006,.054),'f1ebd6',.002,STONE,lod=1)
    yield m

    m = item('clover','토끼풀 잔디 정원')
    for j in range(4):
        flat(m,j-2,j-1,-2.,2.,.038,('88b264','94bf65')[j%2],LEAF)
    for i in range(23):
        p = Vector((m.rng.uniform(-1.81,1.81),.039,m.rng.uniform(-1.82,1.82)))
        for j in range(3):
            a = circle(j*tau/3+i)
            leaf(m,p,p+a*.104+Y*.047,.053,FERN if i%4 else MOSS,Y,1)
        if i%4==0:
            m.egg(p+Y*.059,(.035,.029,.035),IVORY,FLOWER,n=7,rings=4,lod=2)
    yield m


def models():
    yield from parking()
    yield from paving()
