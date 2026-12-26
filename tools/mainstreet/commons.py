"""Objects for walks, green spaces, plazas and garden entrances, in metres."""
from mesh import *
from fair import roof, booth
from trees import leaf


def item(name,label):
    return Model(name,label,'commons')


def glow(m,x,y,z,r=.082,tint='ffdc91'):
    m.egg((x,y,z),(r,r*1.237,r),tint,LAMP,n=9,rings=6)


def lamps():
    m = item('crescent','초승달과 별 가로등')
    m.lathe(O,[(0,.244),(.11,.247),(.188,.169),(.494,.127),(.671,.168),(.747,.119),(2.296,.076),(2.417,.132)],'664d75',STEEL,n=16)
    for h,r in [(.173,.194),(.638,.152),(2.366,.107)]:
        m.ring(Y*h,r,.029,GOLD,BRASS,n=14,lod=1)
    path,radii = [],[]
    for i in range(23):
        a = (i/22-.5)*4.136
        path.append((-.541*cos(a)+.303,2.945+.516*sin(a),0))
        radii.append(.018+.149*sin(i*pi/22)**1.191)
    m.tube(path,radii,'ffcf6b',LAMP,12)
    m.rod((.297,3.418,0),(.297,3.021,0),.016,BRONZE,BRASS)
    for j in range(5):
        with m.at((.297,2.948,0),rz(tau*j/5)):
            m.rod(O,(0,.186,0),.096,CREAM,LAMP,n=8,end=.013)
    for j in range(7):
        m.bead((.087*cos(j*2.7),.846+j*.204,.087*sin(j*2.7)),.046,PINK,LAMP,1)
    yield m

    m = item('garden_light','정원 길목 등')
    m.lathe(O,[(0,.199),(.093,.198),(.121,.155),(.178,.144),(.222,.114),(.509,.103),(.531,.179)],TEAL,STEEL,n=18)
    m.cyl(Y*.659,.16,.26,'ffdc91',LAMP,n=16,rim=.025)
    for j in range(5):
        a = circle(j*tau/5)*.165
        m.rod(a+Y*.531,a+Y*.806,.014,IRON,STEEL,6,1)
    m.lathe(O,[(.78,.206),(.816,.216),(.847,.157),(.909,.085)],TEAL,STEEL,n=18)
    m.bead(Y*.913,.046,BRONZE,BRASS,0)
    yield m

    m = item('bulb_festoons','아치형 꼬마 전구줄')
    for s in (-1,1):
        booth(m,(s*2.78,0,0),TIMBER,3.772)
    cord = [(i*.278,3.071+.069*(i*.278)**2,0) for i in range(-10,11)]
    m.tube(cord,.022,NAVY,RUBBER,7)
    for i in range(1,20,2):
        p = Vector(cord[i])
        m.rod(p,p-Y*.137,.026,JET,RUBBER,6)
        m.cyl(p-Y*.152,.069,.11,BRONZE,BRASS,n=10,lod=1)
        glow(m,p.x,p.y-.288,0,.099,['f7ab6d','fff1b6','90e3cf','fe979c','ffd38d'][i%5])
    yield m

    m = item('pink_light','겹선 네온 하트')
    m.box((0,.168,0),(2.225,.326,.528),TEAL,.076)
    m.box((0,.364,0),(2.347,.118,.579),GOLD,.035,BRASS)
    for i in (-1,1):
        m.rod((i*.708,.397,0),(i*.708,1.654,0),.035,IRON,STEEL)
    for k,c in [(1.,'ff6385'),(.818,'ffe6bc')]:
        pts=[]
        for j in range(56):
            a = tau*j/56
            pts.append((sin(a)**3*1.186*k,1.555+.062*k*(13*cos(a)-5*cos(2*a)-2*cos(3*a)-cos(4*a)),0))
        m.tube(pts,.057,c,LAMP,8,closed=True)
    yield m


def posts(m,width,height,color):
    for s in (-1,1):
        x = s*(width*.5-.22)
        m.box((x,height*.5,0),(.268,height,.284),color,.027,WOOD)
        for h,r,c in [(.164,.354,IRON),(.383,.325,OAK),(height-.312,.304,GOLD),(height-.168,.36,OAK)]:
            m.box((x,h,0),(r,.103 if h>.2 else .321,r),c,.021,BRASS if c in (IRON,GOLD) else WOOD,lod=1)
        for z in (-1,1):
            m.cyl((x,height-.192,.162*z),.035,.073,IRON,STEEL,rx(pi/2),8,2)


def boundaries():
    m = item('rose_arch','장미 덩굴 아치')
    posts(m,3.8,2.83,TIMBER)
    for face in (-1,1):
        m.tube([(.21*j,3.123-.0059*j*j,.144*face) for j in range(-8,9)],.056,OAK,WOOD)
    for i in range(13):
        x = (i-6)*.263
        y = 3.142-.142*x*x
        m.box((x,y,0),(.072,.083,.571),OAK,.012,WOOD,lod=1)
        m.egg((x,y+.019,0),(.232,.241,.234),MOSS,LEAF,n=7,rings=5,bumps=.12)
    for s in (-1,1):
        m.tube([(s*1.686+.185*cos(k*.653),.193+.111*k,.188*sin(k*.653)) for k in range(25)],.024,MOSS,LEAF,n=6,lod=1)
    for j in range(28):
        p = Vector((1.67*(1 if j%2 else -1),.684+(j//2)*.343,.165)) if j<14 else Vector(((j-20.5)*.242,3.122-.00542*(j-20.5)**2,.225))
        c = [BERRY,PINK,CREAM][j%3]
        m.egg(p,(.118,.113,.092),c,FLOWER,n=7,rings=4,lod=1)
        for i in range(5):
            a = tau*i/5
            d = X*cos(a)+Y*sin(a)
            leaf(m,p,p+d*.159,.082,tone(c,1.19),Z,2,True)
            if i%2==0: leaf(m,p-Z*.048,p+d*.244-Z*.084,.075,FERN,Z,2)
        m.bead(p+Z*.095,.035,GOLD,FLOWER,2)
    yield m

    m = item('drystone','이끼 낀 자연석 담장')
    for j in range(4):
        widths = [[.589,.821,.59],[.319,.647,.733,.301]][j%2]
        x = -1.
        for w in widths:
            col = m.rng.choice(('928778','9b9286','998b7c','b0a69a','847d72'))
            m.box((x+w/2,.108+.214*j,0),(w-.011,.214,.39-m.rng.random()*.04),col,.051,STONE)
            if j==3:
                m.egg((x+w*.5,.859,.037),(w*.39,.039,.113),'82904a',LEAF,lod=1,bumps=.176)
            x += w
    yield m

    m = item('laurel','월계수 높은 울타리')
    m.box((0,.107,0),(1.99,.212,.822),TIMBER,.054,WOOD)
    m.box((0,.849,0),(1.934,1.409,.77),MOSS,.251,LEAF)
    for x in range(5):
        m.egg(((x-2)*.37,1.453,0),(.322,.376,.413),lerp(MOSS,FERN,m.rng.random()),LEAF,n=10,bumps=.114)
    for i in range(114):
        a = Vector((m.rng.uniform(-.903,.907),m.rng.uniform(.306,1.622),.365 if i%2 else -.365))
        b = a+Vector((m.rng.uniform(-.15,.15),.107,.141*a.z))
        leaf(m,a,b,.068,lerp(MOSS,LIME,m.rng.random()*.744),Z*(1 if i%2 else -1),1+i%3//2)
        if i%11==0: m.bead(a+Y*.052+Z*a.z*.122,.038,RUST,FLOWER,2)
    yield m

    m = item('town_gate','기와 지붕 마을 대문')
    posts(m,7.5,4.13,RUST)
    m.box(Y*4.07,(7.49,.419,.517),TEAL,.031,WOOD)
    for z in (-1,1):
        m.box((0,4.413,.249*z),(7.89,.113,.635),NAVY,.027,ROOF,rx(.327*z))
        for i in range(26):
            x = (i-12.5)*.298
            m.rod((x,4.519,0),(x,4.314,.552*z),.059,IRON,ROOF,8,1)
        for i in range(11):
            m.bead(((i-5)*.613,4.028,.29*z),.083,HONEY,BRASS,1)
    m.rod((-3.978,4.558,0),(3.978,4.558,0),.108,TEAL,ROOF,14)
    for s in (-1,1):
        m.rail((3.52*s,3.212,0),(2.89*s,3.918,0),.168,.184,TIMBER,WOOD)
        glow(m,2.694*s,3.684,0,.168,'ed8561')
    yield m

    m = item('garden_gate','오두막 정원문')
    posts(m,2.74,2.53,TEAL)
    m.box(Y*2.435,(2.738,.319,.404),TIMBER,.044,WOOD)
    for i in range(9):
        m.box(((i-4)*.329,2.671,0),(.134,.177,.647),OAK,.023,WOOD,lod=1)
    for s in (-1,1):
        m.tube([(s*1.15,1.923,0),(s*1.11,2.014,0),(s*.867,2.215,0),(s*.524,2.352,0)],.071,TEAL,WOOD)
    m.cyl((0,2.446,.215),.188,.066,GOLD,BRASS,rx(pi/2),14)
    m.bead((0,2.446,.259),.107,TEAL,PAINT,0)
    yield m

    m = item('crossroads','솔방울 이정표')
    booth(m,O,TIMBER,2.176)
    for i in range(3):
        with m.at((0,1.983-i*.353,0),i*2.294):
            c = (RUST,TEAL,'618baf')[i]
            m.box((.354,0,.129),(1.136,.252,.108),c,.026,WOOD)
            m.box((.914,0,.129),(.184,.184,.094),c,.016,WOOD,rz(pi/4))
            m.box((.478,0,.193),(.494,.047,.021),IVORY,.007,WOOD,lod=1)
            for s in (-1,1):
                m.box((.717,s*.038,.193),(.139,.044,.021),IVORY,.006,angle=rz(-s*.684),lod=1)
            m.bead((.035,0,.199),.039,GOLD,BRASS,1)
    yield m


def table(m, height, d, width, slats, color):
    for k in range(slats):
        m.box((0,height-.047,(k-(slats-1)*.5)*d/slats),(width,.095,d/slats-.012),tone(color,1.+.045*sin(k*4.4)),.014,WOOD)
        for s in (-1,1):
            m.cyl((s*width*.375,height,(k-(slats-1)*.5)*d/slats),.013,.006,IRON,STEEL,n=6,lod=2)


def picnic():
    m = item('stool','단풍나무 스툴')
    m.cyl(Y*.604,.367,.129,HONEY,WOOD,n=22,rim=.037)
    m.cyl(Y*.522,.312,.048,TEAL,n=18,rim=.011)
    for i in range(4):
        a = circle(i*tau/4)
        m.rod(a*.307+Y*.017,a*.194+Y*.533,.041,TIMBER,WOOD,10,end=.064)
        m.cyl(a*.307+Y*.017,.061,.034,NAVY,RUBBER,n=10)
    m.ring(Y*.218,.272,.026,BRONZE,BRASS,n=16,lod=1)
    yield m

    m = item('picnic_set','교차 다리 소풍 탁자')
    table(m,1.031,1.114,2.633,6,OAK)
    for s in (-1,1):
        with m.at((0,0,s*.961)): table(m,.544,.462,2.586,3,TIMBER)
        m.box((s*.973,.414,0),(.131,.136,2.246),TEAL,.017,WOOD)
        m.box((s*.973,.879,0),(.14,.119,1.07),TEAL,.018,WOOD)
        for end in (-1,1):
            m.rail((s*.973,.054,end*.945),(s*.973,.906,-end*.335),.134,.14,TEAL,WOOD)
            m.cyl((s*1.053,.414,end*.451),.037,.028,BRONZE,BRASS,rz(pi/2),9,1)
        m.rail((s*.973,.39,0),(s*.375,.923,0),.107,.09,TIMBER,WOOD,1)
    yield m

    m = item('parasol_set','해변 파라솔과 원형 식탁')
    roof(m,1.42,2.506,.696,TEAL,12)
    m.cyl(Y*1.515,.052,3.023,CREAM,n=12)
    m.cyl(Y*.958,.734,.114,TIMBER,WOOD,n=24,rim=.026)
    m.cyl(Y*.479,.12,.874,TEAL,n=15)
    m.cyl(Y*.075,.484,.15,IRON,STEEL,n=18,rim=.035)
    m.ring(Y*1.015,.633,.018,GOLD,BRASS,n=22,lod=1)
    for i in range(4):
        with m.at(O,tau*i/4):
            m.cyl((0,.478,1.03),.296,.108,HONEY,WOOD,n=15,rim=.033)
            m.cyl((0,.242,1.03),.073,.475,TEAL,n=10)
            m.cyl((0,.049,1.03),.221,.097,IRON,STEEL,n=12,rim=.021)
            m.rod((0,1.752,0),(0,2.512,1.366),.031,WALNUT,WOOD,7,1)
    yield m

    m = item('gazebo','팔작지붕 쉼터')
    for s in (-1,1):
        for f in (-1,1):
            x,z = s*1.975,f*1.945
            m.box((x,1.297,z),(.241,2.642,.24),WALNUT,.026,WOOD)
            for y in [.177,2.445]:
                m.box((x,y,z),(.347,.31,.358),OAK,.027,WOOD)
            m.rail((x,1.888,z),(x-.71*s,2.551,z),.116,.126,TIMBER,WOOD)
            m.rail((x,1.899,z),(x,2.559,z-.74*f),.116,.13,TIMBER,WOOD)
        m.box((s*1.968,2.63,0),(.19,.212,4.396),TIMBER,.018,WOOD)
        m.box((0,2.63,s*1.95),(4.433,.212,.19),TIMBER,.018,WOOD)
    for k in range(4):
        with m.at(O,k*pi/2):
            m.sheet([(-2.334,2.675,2.334),(2.334,2.675,2.334),(0,3.489,0)],'ae6644',ROOF)
            for j in range(-7,8):
                m.rod((j*.302,2.698,2.326),(0,3.499,0),.033,'de945a',ROOF,6,1)
            m.box((0,2.676,2.328),(4.748,.129,.138),'7f4933',.019,WOOD)
    m.bead(Y*3.528,.124,GOLD,BRASS,0,12)
    m.rod(Y*3.43,Y*2.822,.032,NAVY,STEEL,7,1)
    glow(m,0,2.59,0,.176)
    yield m

    m = item('lily_pool','수련 연못')
    m.lathe(O,[(.016,2.421),(.152,2.474),(.188,2.393)],'91937f',STONE,n=38,depth=.594)
    m.lathe(O,[(.17,2.247),(.204,2.229)],'67bbaa',WATER,n=42,depth=.59)
    for k in range(26):
        a = tau*k/26
        stone = m.rng.choice(['909382','a89984','c7b698','b4b3a0'])
        m.egg((2.274*cos(a),.176,1.317*sin(a)),(.207,.166,.242+.102*abs(sin(a))),stone,STONE,-a,10,6,bumps=.094)
    for k in range(9):
        a = k*2.217
        x,z = 1.56*sin(a),.852*cos(2.14*a)
        m.cyl((x,.219+k*.0011,z),.224+.083*sin(a),.018,'579652',LEAF,n=12)
        if k%2: continue
        for h in range(8):
            d = circle(tau*h/8)
            m.egg(d*.088+Vector((x,.281,z)),(.092,.055,.047),PINK if h%2 else 'ffced4',FLOWER,-tau*h/8,7,5,1)
        m.bead((x,.328,z),.064,HONEY,FLOWER,1)
    yield m

def services():
    m = item("portrait_booth","복고 사진 부스")
    m.box((0,.169,0),(1.934,.338,1.718),NAVY,.061)
    m.box((0,1.319,-.779),(1.907,2.126,.136),PINK,.044)
    m.box((0,2.322,0),(1.969,.347,1.743),BERRY,.092)
    m.box((0,2.336,.869),(1.722,.23,.071),GOLD,.029,BRASS,lod=1)
    for i in range(9):
        m.bead(((i-4)*.184,2.337,.91),.052,IVORY,LAMP)
    for s in (-1,1):
        m.box((s*.88,1.313,0),(.178,2.051,1.681),PINK,.056)
        for j in range(3):
            m.cyl((s*(.734-j*.118),1.296,.744+.042*cos(j*pi)),.096,1.77,BERRY,FABRIC,n=10,top=.128)
    m.box((0,1.368,-.55),(1.219,1.308,.185),TEAL,.092)
    m.cyl((0,1.541,-.361),.31,.223,IRON,STEEL,rx(pi/2),20,rim=.031)
    m.cyl((0,1.541,-.235),.194,.059,'335967',DARK_GLASS,rx(pi/2),20)
    m.box((0,.967,-.429),(.413,.064,.061),JET,.017)
    m.cyl((0,.602,.288),.268,.533,RUST,n=14)
    m.cyl((0,.858,.288),.328,.116,CREAM,FABRIC,n=16,rim=.041)
    yield m

    m = item('cycle_rack','자전거 파이프 거치대')
    for x in range(6):
        with m.at(((x-2.5)*.471,0,0)):
            m.tube([(0,.056,-.422),(0,.856,-.422),(0,1.038,-.347),(0,1.077,-.246),(0,1.077,.246),
                    (0,1.038,.347),(0,.856,.422),(0,.056,.422)],.059,SILVER,STEEL,9)
            for s in (-1,1):
                m.cyl((0,.16,s*.422),.075,.108,HONEY,BRASS,n=10,lod=1)
    for s in (-1,1):
        m.box((0,.061,s*.422),(2.601,.119,.142),TEAL,.034,STEEL)
        for x in (-1,1):
            m.cyl((x*1.042,.122,s*.426),.024,.035,IRON,STEEL,n=6,lod=1)
    yield m

    m = item('compact_pump','마을용 소형 주유소')
    for s in (-1,1):
        for f in (-1,1):
            x,z = s*3.65,f*2.12
            m.box((x,2.121,z),(.326,4.244,.328),CREAM,.031)
            m.box((x,.698,z),(.461,1.31,.459),RUST,.082)
            for y in (1.075,3.962):
                m.box((x,y,z),(.468,.142,.47),GOLD,.024,BRASS,lod=1)
        m.box((0,4.621,s*2.463),(7.97,.114,.097),CREAM,.033,lod=1)
        m.box((2.08*s,4.098,0),(.293,.093,4.001),IVORY,.031,LAMP)
        m.box((0,1.094,.505*s),(.687,1.826,.882),RUST,.062)
        for f in (-1,1):
            m.box((.351*f,1.43,.505*s),(.046,.506,.702),NAVY,.017)
            m.box((.383*f,1.507,.505*s),(.023,.234,.511),'b9ecd6',.009,LAMP)
            m.tube([(.359*f,1.612,.916*s),(.446*f,1.12,1.087*s),(.514*f,.521,1.022*s),
                    (.487*f,.379,.93*s),(.422*f,.569,.804*s),(.424*f,.997,.806*s)],.033,JET,RUBBER,n=7,lod=1)
            m.box((.418*f,1.049,s*.794),(.116,.297,.084),TEAL,.029,lod=1)
    m.box((0,4.372,0),(8.01,.446,4.97),IVORY,.095)
    m.box((0,4.789,0),(8.036,.478,5.004),RUST,.075)
    m.box((0,.11,0),(.756,.219,2.16),'adada2',.048,STONE)
    yield m

    m = item('repair_bay','공구 벽면 정비 차고')
    m.box((0,2.,0),(6.388,4.,5.036),TEAL,.095,WALL)
    m.box((0,4.089,0),(6.524,.264,5.186),CREAM,.067)
    m.box((0,4.226,0),(6.61,.17,5.243),NAVY,.039,ROOF)
    for s in (-1,1):
        m.box((s*2.795,1.837,2.526),(.613,3.673,.161),IVORY,.037)
        m.box((s*2.79,.463,2.577),(.622,.914,.177),RUST,.021)
        m.box((s*2.795,2.671,2.634),(.283,.538,.091),'fff1b7',.019,LAMP,lod=1)
        for j in range(4):
            z = (j-1.5)*1.145
            m.box((s*3.211,2.151,z),(.118,1.347,1.076),CREAM,.025,WOOD)
            m.box((s*3.278,2.151,z),(.039,1.22,.945),'507d89',.017,GLASS)
            m.box((s*3.311,2.319,z),(.052,.061,.98),CREAM,.009,WOOD,lod=1)
    m.box((0,1.653,2.529),(4.847,3.297,.152),NAVY,.051)
    for j in range(13):
        m.box((0,.167+j*.238,2.609),(4.697,.219,.069),'aabebb',.016,STEEL,lod=1)
    for i in range(5):
        m.box(((i-2)*.906,2.186,2.654),(.811,.371,.069),'30495c',.028,DARK_GLASS)
    m.box((0,3.644,2.603),(2.478,.582,.134),TEAL,.038)
    for s in (-1,1):
        m.box((s*.639,3.672,2.682),(.639,.073,.045),CREAM,.012)
        m.rod((-.218,3.452,2.727+.047*s),(.218,3.835,2.727+.047*s),.034,IVORY,n=8,lod=1)
    m.ring((0,3.647,2.705),.27,.048,IVORY,PAINT,rx(pi/2),24)
    yield m

    m = item('campfire','쪼갠 장작과 강돌 화덕')
    m.cyl(Y*.043,.707,.081,'4e3b37',STONE,n=24)
    for i in range(13):
        a = i*tau/13
        stone = m.rng.choice(['9b8675','827671','646973','a6907e','70655d'])
        m.egg(circle(a)*.618+Y*.117,(.153,.125+.045*sin(i*3.51),.163),stone,STONE,-a,11,7,bumps=.196,gradient=.23)
    for j in range(7):
        with m.at(O,j*tau/7):
            a,b = Vector((.462,.143,.03)),Vector((-.083,.561,.029))
            m.rod(a,b,.082,BARK,WOOD,11,end=.093)
            m.rod(a.lerp(b,.964),b+(b-a)*.021,.071,OAK,WOOD,10,1)
            for k in range(5):
                d = -Z*.071+Y*(.022*(k-2))
                m.rod(a.lerp(b,.137)+d,a.lerp(b,.889)+d,.014,WALNUT if k%2 else TIMBER,WOOD,5,2)
            m.egg((.288,.107,.05),(.131,.043,.093),'ec6b23',LAMP,n=8,rings=4,lod=1)
    yield m

    m = item('grill','바퀴 달린 바비큐 그릴')
    for s in (-1,1):
        for f in (-1,1):
            m.rod((s*.512,.037,f*.317),(s*.394,.856,f*.246),.034,IRON,STEEL,n=9)
            if s<0:
                m.cyl((s*.501,.128,f*.321),.123,.091,NAVY,RUBBER,rx(pi/2),14,rim=.027)
                m.cyl((s*.501,.128,f*.376),.053,.039,SILVER,STEEL,rx(pi/2),10,lod=1)
        m.rod((s*.51,.904,0),(s*.743,.904,0),.044,SILVER,STEEL,n=10)
        m.rod((s*.701,.909,-.211),(s*.701,.909,.211),.044,OAK,WOOD,n=12)
    m.box((0,.366,0),(.946,.066,.513),OAK,.013,WOOD,lod=1)
    m.box((0,.883,0),(1.21,.261,.796),BERRY,.088)
    m.box((0,1.013,0),(1.111,.053,.729),JET,.024,RUBBER)
    for j in range(15):
        m.rod(((j-7)*.074,1.052,-.389),((j-7)*.074,1.052,.389),.013,SILVER,STEEL,6,1)
    for i in range(3):
        m.cyl(((i-1)*.234,.889,.423),.054,.069,NAVY,STEEL,rx(pi/2),10,lod=1)
    yield m


def models():
    yield from lamps()
    yield from boundaries()
    yield from picnic()
    yield from services()
