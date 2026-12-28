"""Street furniture and landmarks share dimensions with village/catalog.gd."""
from mesh import *
from trees import leaf

def faceted_lantern(m,p,r):
    with m.at(p):
        m.lathe(O,[(-r*1.57,r*.256),(-r*1.37,r*.621),(-r*1.28,r*.713),
                    (-r*1.17,r*.686)],NAVY,STEEL,n=12)
        m.cyl(O,r*.515,r*2.34,'ffe09b',LAMP,n=8,top=r*.867)
        m.lathe(O,[(r*1.117,r*.94),(r*1.316,r*1.13),(r*1.421,r*1.1),
            (r*1.89,r*.415),(r*2.064,r*.19)],TEAL,STEEL,n=12)
        m.ring(Y*(r*1.362),r*1.064,r*.058,GOLD,BRASS,n=16,lod=1)
        for i in range(8):
            d = circle(i*tau/8)
            m.rod(d*r*.54-Y*r*1.241,d*r*.917+Y*r*1.202,r*.061,NAVY,STEEL,n=5,lod=1)
        m.bead(Y*r*2.178,r*.198,GOLD,BRASS,0,9)
        m.ring(-Y*(r*1.168),r*.599,r*.069,GOLD,BRASS,n=16,lod=1,wire=5)
        m.ring(Y*(r*.731),r*.859,r*.037,'32585e',STEEL,n=16,lod=2,wire=4)
        for i in range(6):
            d=circle(i*pi/3)
            m.rod(Y*r*1.412+d*r*1.091,Y*r*1.882+d*r*.416,.009,'6b9574',ZINC,n=5,lod=2)

def lamp(key,label,h,count):
    m = Model(key,label,'public')
    pole = h-.845
    m.lathe(O,[(0,.199),(.114,.193),(.143,.14),(.424,.108),(.55,.122),(.651,.076),
                (pole-.248,.054),(pole-.172,.116),(pole-.106,.088),(pole,.066)],'255559',STEEL,n=14)
    for y,r in ((.112,.161),(.548,.102),(pole-.247,.081),(pole-.113,.091)):
        m.ring(Y*y,r,.019,BRONZE,BRASS,0,15,1)
    # Fluted iron base with through-bolts and a brass service door.
    for j in range(6):
        d=circle(j*tau/6)
        m.rod(Y*.137+d*.128,Y*.469+d*.109,.011,'497273',STEEL,n=5,lod=2)
        m.cyl(d*.169+Y*.116,.017,.027,'89755b',BRASS,n=6,lod=2)
    m.box((0,.337,.113),(.132,.244,.036),'203e46',.018,STEEL,lod=2)
    m.box((0,.335,.135),(.091,.194,.021),'386869',.01,STEEL,lod=2)
    m.cyl((0,.379,.149),.015,.011,GOLD,BRASS,rx(pi/2),6,lod=2)
    m.cyl(Y*.657,.096,.131,'387677',STEEL,n=12,lod=1,top=.072)
    for y0 in (.707,pole-.386):
        m.ring(Y*y0,.073,.013,GOLD,BRASS,n=12,lod=1,wire=4)
    if count==1:
        faceted_lantern(m,Y*(h-.534),.224)
        m.tube([(0,h-.991,0),(.065,h-.849,0),(.17,h-.778,0),(.174,h-.633,0)],.019,GOLD,BRASS,lod=1)
    else:
        m.bead(Y*pole,.139,GOLD,BRASS,0,10)
        for s in (-1,1):
            m.tube([(0,pole-.404,0),(.188*s,pole-.165,0),(.492*s,pole-.087,0),
                    (.601*s,pole+.07,0),(.601*s,pole+.21,0)],.044,TEAL,STEEL)
            m.ring((.324*s,pole-.286,0),.154,.029,BRONZE,BRASS,rx(pi/2),18,1)
            faceted_lantern(m,(.602*s,pole+.442,0),.177)
    return m

def bench(m,w=2.264,arms=True):
    for s in (-1,1):
        x = s*(w*.392)
        m.tube([(x,.032,.342),(x,.336,.285),(x,.412,.211),
                (x,.412,-.254),(x,.358,-.31),(x,.03,-.342)],.056,IRON,STEEL)
        m.rail((x,.363,-.216),(x,1.013,-.389),.09,.086,IRON,STEEL)
        for z in (-.342,.342):
            m.box((x,.04,z),(.163,.08,.16),NAVY,.017,STEEL)
            for k in (-1,1):
                m.bead((x+k*.056,.082,z),.019,SILVER,STEEL,2,5)
        if arms:
            m.tube([(x,.408,.26),(x,.621,.277),(x,.691,.203),
                    (x,.697,-.184),(x,.652,-.253)],.033,NAVY,STEEL,8,lod=1)
            m.box((x,.719,0),(.103,.073,.452),TIMBER,.027,WOOD,lod=1)
    for k in range(5):
        z = .258-.128*k
        m.box((0,.464,z),(w,.081,.119),tone(OAK,.938+k*.018),.016,WOOD)
        for s in (-1,1):
            m.bead((s*w*.392,.503,z),.019,BRONZE,BRASS,2,5)
    for k in range(3):
        y,z = .617+.151*k,-.261-k*.041
        m.box((0,y,z),(w,.132,.074),tone(TIMBER,1.+.064*k),.019,WOOD,rx(-.222))
        for s in (-1,1):
            m.bead((s*w*.392,y,z+.038),.022,GOLD,BRASS,2,5)

def rim(m,y,r,c):
    m.lathe(O,[(y,r*.744),(y+.142,r*.871),(y+.204,r*.969),
               (y+.311,r),(y+.357,r*.968),(y+.38,r*.883)],c,STONE,n=36)
    m.ring((0,y+.183,0),r*.926,.036,BRONZE,BRASS,n=36,lod=1)
    m.cyl((0,y+.391,0),r*.887,.02,'42bac6',14,n=40)
    for i in range(3):
        m.ring((0,y+.404,0),r*(.367+.227*i),.008,'9be2e0',14,n=30,lod=1,wire=4)

def fountain():
    m = Model('honey_fountain','세 겹 벌꿀 분수','public')
    m.lathe(O,[(0,1.88),(.073,1.949),(.132,1.915),(.204,1.759),(.351,1.735)],'d5b092',STONE,n=40)
    m.lathe(O,[(.219,.681),(.672,.606),(.758,.459),(.809,.504),(1.309,.344),
               (1.56,.272),(1.989,.269),(2.467,.144),(2.74,.135)],'98d6ca',STONE,n=20)
    for i,(y,r) in enumerate([(.271,1.996),(1.15,1.173),(1.972,.661)]):
        rim(m,y,r,IVORY)
        for j in range(12-i*3):
            direction = circle(tau*j/(12-i*3))
            pos = direction*r*.898+Y*(y+.387)
            if i:
                path = [pos+direction*(.546*t)+Y*(.344*t-1.147*t*t) for t in [0,.15,.3,.45,.64,.807,1.]]
                m.tube(path,[.059,.062,.053,.043,.044,.036,.025],'7bdedd',14,7,1)
                m.egg(path[-1],(.121,.054,.119),IVORY,14,n=8,rings=4,lod=1)
            else:
                m.egg(pos-Y*.183+direction*.098,(.086,.068,.079),GOLD,BRASS,n=9,rings=5,lod=1)
    # Stacked carved lip, metal rosettes and dancing splash beads.
    for h,r,k in [(.409,1.686,18),(1.294,.978,12),(2.107,.548,9)]:
        m.ring(Y*h,r,.036,'8b7161',BRASS,n=36,lod=1,wire=5)
        for j in range(k):
            d=circle(tau*(j+.5)/k)
            m.egg(d*(r+.036)+Y*h,(.049,.084,.049),HONEY,BRASS,n=6,rings=4,lod=2)
    for level,rad,n in [(1.53,1.14,6),(.693,1.597,9)]:
        for i in range(n):
            d=circle(tau*i/n)
            for j in range(3):
                delta=d*m.rng.uniform(-.086,.091)+d.cross(Y)*m.rng.uniform(-.116,.116)
                root=d*rad+Y*(level+.008)+delta
                size=m.rng.uniform(.012,.031)
                start=len(m.uv)
                m.egg(root,(size,size*1.26,size),'cfefef',WATER,n=6,rings=4,lod=2)
                # A single phase on the entire droplet keeps the mesh rigid.
                value=(WATER,m.rng.uniform(.008,.117))
                m.uv[start:]=[value]*(len(m.uv)-start)
    # Honeybee finial with paired wings.
    m.egg((0,2.792,0),(.277,.237,.29),HONEY,BRASS,n=16,rings=9)
    for x in (-.14,.015):
        m.ring((x,2.792,0),.259 if x>=0 else .232,.044,BARK,BRASS,rz(pi/2),22)
    for s in (-1,1):
        m.egg((-.055,3.022,s*.164),(.077,.183,.09),IVORY,PAINT,rx(.776*s),11,6,1)
        m.bead((.228,2.84,s*.171),.033,JET,lod=1)
    return m

def clock(m,r,h):
    for s in (-1,1):
        m.cyl((0,h,s*.083),r,.158,TEAL,STEEL,rx(pi/2),28,rim=.022)
        m.cyl((0,h,s*.177),r*.84,.041,IVORY,PAINT,rx(pi/2),28)
        m.ring((0,h,s*.198),r*.896,r*.056,GOLD,BRASS,rx(pi/2),28,1)
        with m.at((0,h,s*.228)):
            for i in range(12):
                m.box((sin(i*pi/6)*r*.695,cos(i*pi/6)*r*.695,0),(r*.073,r*(.234 if i%3==0 else .138),.019),IRON,.004,STEEL,rz(-i*pi/6),1)
            for a,t in [(-1.05,.47),(.976,.68)]:
                m.rail(O,(s*sin(a)*t*r,cos(a)*t*r,0),.033,.021,NAVY,STEEL,1)
            m.bead(O,.043,BRONZE,BRASS)

def lighthouse():
    m = Model('beacon','해안 벽돌 등대','public')
    for i in range(5):
        m.cyl((0,i*.932+.466,0),1.297-i*.096,.935,IVORY if i%2==0 else 'ba4f36',BRICK,n=28,top=1.201-i*.096)
        m.ring(Y*(i*.932+.037),1.296-i*.096,.041,CREAM,STONE,n=28,lod=1)
        if i>0:
            for k in (0,pi):
                with m.at(O,k):
                    if i==1 and k==0: continue
                    p = (0,i*.932+.441,1.264-i*.096)
                    m.cyl(p,.205,.074,IRON,STEEL,rx(pi/2),14,lod=1)
                    m.cyl(Vector(p)+Z*.047,.155,.032,LAKE,GLASS,rx(pi/2),14,lod=1)
                    m.ring(Vector(p)+Z*.061,.174,.017,BRONZE,BRASS,rx(pi/2),18,lod=1,wire=5)
                    for a in range(6):
                        mid=Vector(p)+Z*.08+(rz(a*pi/3)@X)*.176
                        m.cyl(mid,.013,.013,IVORY,STEEL,rx(pi/2),6,2)
    # Stone footing, drip moulding, hatch straps and a caged porch light.
    m.cyl(Y*.097,1.329,.198,'747576',FLAGSTONE,n=28,lod=1,rim=.027)
    m.ring(Y*.222,1.29,.041,'a99277',STONE,n=28,lod=1)
    m.box((0,.76,1.213),(.771,1.483,.179),NAVY,.049,WOOD)
    m.box((0,1.527,1.225),(.967,.116,.41),CREAM,.032,STONE,lod=1)
    m.box((0,1.612,1.256),(1.022,.081,.483),'347572',.022,ZINC,rx(.163),1)
    m.box((0,.059,1.283),(.979,.116,.422),'9d9081',.023,STONE,lod=1)
    for h in (.312,1.195):
        m.box((-.193,h,1.337),(.313,.054,.039),IRON,.01,STEEL,lod=1)
        m.cyl((-.349,h,1.349),.027,.143,'997451',BRASS,n=8,lod=2)
        for x in (-.291,-.077):
            m.cyl((x,h,1.358),.013,.012,BRONZE,BRASS,rx(pi/2),6,lod=2)
    for j in range(-2,3):
        m.box((j*.109,.763,1.329),(.109-.008,1.23,.014),tone(TEAL,.957+.059*cos(j*7)),0,UPRIGHT,lod=2)
    for h in (4.322,4.488):
        m.ring(Y*h,.877,.052,'83564a',ZINC,n=28,lod=1)
    m.ring(Y*5.021,1.127,.019,CREAM,STEEL,n=28,lod=1)
    m.ring(Y*5.466,.751,.037,IRON,STEEL,n=24,lod=1)
    for h in (4.842,5.109,5.426):
        m.ring(Y*h,.598,.024,BRONZE,BRASS,n=24,lod=1)
    for i in range(12):
        d=circle(tau*i/12)
        m.rod(d*.934+Y*5.494,d*.195+Y*6.092,.019,'864236',ZINC,n=6,lod=1)
        m.rail(d*.791+Y*4.318,d*1.095+Y*4.628,.084,.069,IRON,STEEL,1)
    with m.at(O,-.581):
        m.box((0,1.119,1.196),(.242,.315,.108),IRON,.023,STEEL,lod=1)
        m.cyl((0,1.125,1.296),.103,.203,'ffdf95',LAMP,n=9,lod=1)
        m.cyl((0,1.262,1.296),.148,.097,'715448',BRASS,n=10,top=.071,lod=1)
        m.cyl((0,.995,1.296),.121,.062,IRON,STEEL,n=9,lod=1)
        for j in range(5):
            m.cyl(Vector((0,1.125,1.296))+circle(j*tau/5)*.104,.011,.211,IRON,STEEL,n=5,lod=2)
    m.box((0,.726,1.285),(.599,1.397,.083),TEAL,.041,UPRIGHT,lod=1)
    m.bead((.178,.75,1.36),.048,GOLD,BRASS)
    m.cyl(Y*4.683,1.189,.231,IRON,STEEL,n=24,rim=.044)
    m.cyl(Y*5.21,.597,1.03,'ffdd8a',LAMP,n=16)
    for i in range(16):
        v = circle(tau*i/16)
        m.rod(v*1.127+Y*4.746,v*1.127+Y*5.335,.027,IVORY,STEEL,lod=1)
        if not i%2:
            m.rod(v*.617+Y*4.738,v*.617+Y*5.738,.047,NAVY,STEEL)
    m.ring(Y*5.331,1.127,.039,IVORY,STEEL,n=28)
    m.cyl(Y*5.784,.944,.612,RUST,STEEL,n=24,top=.184)
    m.bead(Y*6.123,.161,GOLD,BRASS,0,10)
    return m

def living():
    m = Model('parcel_post','빨간 우편함','public')
    m.box((0,.541,0),(.178,1.081,.178),TIMBER,.019,WOOD)
    m.box((0,.113,0),(.269,.226,.255),IRON,.02,STEEL)
    m.box((0,.94,0),(.677,.097,.834),TIMBER,.027,WOOD)
    m.box((0,1.188,0),(.593,.416,.776),BERRY,.044,STEEL)
    m.cyl((0,1.289,0),.291,.774,BERRY,STEEL,rx(pi/2),24,rim=.018)
    m.box((0,1.27,.396),(.49,.09,.037),JET,.009,RUBBER,lod=1)
    m.box((0,1.341,.426),(.542,.043,.089),IVORY,.013,STEEL,rx(.2),1)
    m.box((0,1.113,.398),(.189,.116,.018),IVORY,.006,lod=1)
    m.rod((-.312,1.107,-.083),(-.313,1.566,-.083),.027,GOLD,BRASS)
    m.box((-.313,1.498,.021),(.06,.126,.225),GOLD,.014,BRASS)
    m.bead((-.326,1.117,-.083),.057,IVORY)
    yield m
    m = Model('platform_clock','여객 시계','public')
    m.lathe(O,[(0,.295),(.196,.241),(.308,.13),(.831,.118),(.968,.083),(2.635,.067),(2.85,.149)],TEAL,STEEL,n=14)
    for y,r in [(.24,.174),(.76,.13),(2.561,.077)]:
        m.ring(Y*y,r,.037,BRONZE,BRASS,n=14,lod=1)
    clock(m,.447,3.08)
    m.bead(Y*3.564,.091,GOLD,BRASS)
    yield m
    m = Model('little_library','나눔 책방','public')
    for s in (-1,1):
        m.box((s*.409,.516,0),(.147,1.032,.181),OAK,.019,WOOD)
        m.box((s*.548,1.273,0),(.072,.859,.66),TEAL,.013,WOOD)
        m.box((s*.303,1.777,0),(.694,.105,.797),TEAL,.016,WOOD,rz(-s*.337))
    m.box((0,1.28,-.297),(1.162,.895,.061),BARK,.014,WOOD)
    for k in range(3):
        m.box((0,.851+k*.41,0),(1.174,.077,.687),TIMBER,.009,WOOD)
        if k==2: continue
        for i in range(9):
            h = .227+.11*m.rng.random()
            x = (i-4)*.105
            m.box((x,.892+k*.41+h/2,.063),(.095,h,.39),[BERRY,HONEY,LAKE,JADE,IVORY][(i+2*k)%5],.008,FABRIC,lod=1)
            m.box((x,.967+k*.41,.261),(.068,.023,.012),IVORY,.004,lod=2)
    yield m
    m = Model('bin_sort','분리수거 정거장','public')
    for i,t in enumerate([TEAL,'5987a7',HONEY]):
        with m.at(((i-1)*.837,0,0)):
            m.box((0,.498,0),(.776,.978,.781),t,.057,STEEL)
            m.box((0,1.039,0),(.813,.197,.846),IVORY,.057,STEEL,rx(.114))
            m.box((0,.94,.397),(.506,.159,.041),JET,.018,RUBBER,lod=1)
            m.ring((0,.648,.394),.162,.026,CREAM,PAINT,rx(pi/2),18,1)
            m.box((0,.053,0),(.821,.103,.811),IRON,.017,RUBBER)
    yield m
    m = Model('soda','탄산수 자판기','public')
    m.box((0,1.072,0),(1.518,2.115,.834),RUST,.073,STEEL)
    m.box((0,1.397,.422),(1.308,1.117,.051),CREAM,.027,STEEL)
    m.box((0,1.396,.439),(1.19,.979,.037),'a7e3df',LAMP)
    for j in range(3):
        for i in range(7):
            p = Vector(((i-3)*.159,1.123+j*.309,.474))
            m.cyl(p,.057,.19,[TEAL,IVORY,HONEY,'e37952',JADE][(i+j*2)%5],STEEL,n=9,lod=1)
            m.cyl(p+Y*.098,.048,.013,SILVER,STEEL,n=8,lod=2)
            m.ring(p,.053,.011,IVORY,STEEL,n=8,lod=2,wire=4)
        m.box((0,.999+j*.309,.48),(1.179,.061,.137),IRON,.011,STEEL,lod=1)
    m.box((-.133,.439,.399),(.857,.297,.101),JET,.024,RUBBER)
    m.box((.447,.493,.428),(.238,.452,.046),NAVY,.013,STEEL)
    m.bead((.447,.428,.456),.068,GOLD,BRASS)
    yield m
    m = Model('bus_stop','시내버스 쉼터','public')
    with m.at((-.445,0,0)):
        bench(m,2.419,False)
    for s in (-1,1):
        m.box((s*1.961,1.281,-.607),(.14,2.562,.137),TEAL,.022,STEEL)
        m.box((s*1.961,2.315,.05),(.121,.117,1.57),TEAL,.014,STEEL,rx(-.182))
    m.box((0,2.516,0),(4.24,.213,1.836),TEAL,.098,STEEL,rx(-.126))
    m.box((0,2.49,.921),(4.2,.098,.064),CREAM,.019,STEEL)
    m.box((0,1.289,-.664),(3.761,1.922,.064),LAKE,.017,GLASS)
    m.box((1.298,1.338,-.558),(.857,1.178,.073),IVORY,.029)
    for i in range(6):
        m.box((1.282,1.015+i*.124,-.508),(.612,.051,.024),[BERRY,JADE,IRON][i%3],.008,lod=1)
    yield m

def models():
    yield lamp('post_light','팔각 가로등',3.79,1)
    yield lamp('twin_light','쌍등 가로등',4.192,2)
    m = Model('lantern','청동 정원등','public')
    m.lathe(O,[(0,.219),(.139,.197),(.238,.084),(.765,.063),(.945,.152)],BRONZE,BRASS,n=12)
    faceted_lantern(m,Y*1.244,.198)
    yield m
    m = Model('park_bench','단풍나무 벤치','public')
    bench(m)
    yield m
    yield fountain()
    yield lighthouse()
    m = Model('picket','크림색 나무 울타리','public')
    for y in (.274,.791):
        m.box((0,y,-.042),(1.976,.139,.09),OAK,.015,WOOD)
    for j in range(8):
        with m.at(((j-3.5)*.244,0,.046)):
            m.box((0,.51,0),(.196,1.02,.107),CREAM,.018,WOOD)
            for s in (-1,1):
                m.sheet([(-.098,1.003,s*.049),(.098,1.003,s*.049),(0,1.183,s*.049)],CREAM,WOOD,normal=Z*s)
                m.rail((.098*s,1.002,0),(0,1.174,0),.023,.103,IVORY,WOOD,lod=1)
            for y in (.274,.791):
                m.bead((0,y,.057),.022,BRONZE,BRASS,lod=2,n=5)
    yield m
    m = Model('farm_rail','목장 가로 울타리','public')
    for s in (-1,1):
        x = s*.831
        m.box((x,.561,0),(.188,1.122,.186),TIMBER,.029,WOOD)
        m.box((0,.591+s*.256,.064),(1.967,.166,.093),CREAM,.013,WOOD)
        m.box((x,1.067,0),(.205,.106,.22),IRON,.017,STEEL,lod=1)
        for y in (.334,.844):
            m.bead((x,y,.113),.031,BRONZE,BRASS,1)
    yield m
    m = Model('wishing_well','기와 지붕 우물','public')
    for j in range(4):
        for i in range(14):
            with m.at(O,(i+j*.5)*tau/14):
                m.box((0,.124+j*.224,.736),(.349,.218,.181),['9c8b74','b29a87','988579'][(i+j)%3],.024,STONE)
    m.cyl((0,.686,0),.65,.027,'47899b',14,n=18)
    for s in (-1,1):
        m.box((s*.686,1.392,0),(.129,1.791,.181),OAK,.013,WOOD)
        m.box((0,2.372,s*.354),(1.764,.173,.922),RUST,.035,ROOF,rx(s*.57))
    m.rod((-.912,1.668,0),(.831,1.668,0),.097,TIMBER,WOOD,n=14)
    m.rod(O,Y*1.653,.023,OAK,WOOD,n=6)
    m.cyl((0,1.033,0),.135,.296,IRON,STEEL,top=.184)
    yield m
    yield from living()
