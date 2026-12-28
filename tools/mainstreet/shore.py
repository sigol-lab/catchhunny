"""Waterfront, rural landmarks and outdoor gear. No downloaded geometry."""
from mesh import *


def woodwheel(m,p,r):
    with m.at(p):
        m.ring(O,r-.047,.049,JET,RUBBER,rx(pi/2),26,wire=7)
        m.ring(O,r-.097,.037,OAK,WOOD,rx(pi/2),22,wire=6)
        m.cyl(O,.117,.19,IRON,STEEL,rx(pi/2),n=12,rim=.022)
        m.cyl(O,.057,.213,GOLD,BRASS,rx(pi/2),n=9,lod=2)
        for j in range(9):
            v = rz(j*tau/9) @ X
            m.rod(v*.082,v*(r-.09),.022,TEAL,WOOD,n=6,lod=1)


def buoy(m,center,r,thick):
    with m.at(center):
        m.ring(O,r,thick,'ee5431',PAINT,rx(pi/2),30,wire=10)
        for j in range(4):
            with m.at(O,rz(pi/4+j*pi*.5),1):
                m.tube([(sin(a)*r,cos(a)*r,0) for a in (-.241,-.12,0,.12,.241)],thick+.004,IVORY,FABRIC,n=10)
                m.rod((0,r+thick*.81,0),(0,r+thick+.039,0),.023,OAK,FABRIC)
        m.tube([rz(j*tau/32)@X*(r+thick+.029-.021*cos(j*pi*.25)) for j in range(32)],.013,'e6bc7e',FABRIC,6,lod=2,closed=True)


def models():
    m = Model('rope_bay','밧줄 난간','shore')
    for s in (-1,1):
        m.cyl((s*.897,.571,0),.101,1.145,'906144',WOOD,n=10,rim=.014)
        m.cyl((s*.897,.113,0),.119,.209,IRON,STEEL,n=10,lod=1)
        m.cyl((s*.897,1.14,0),.117,.065,BRONZE,BRASS,n=12,rim=.013)
        for j in range(3):
            m.ring((s*.897,.894+j*.047,0),.106,.024,CREAM,FABRIC,n=12,lod=2)
    m.tube([(x,.619+.419*x*x,.035) for x in [i*.112 for i in range(-8,9)]],.038,'e8c08b',FABRIC)
    for n in range(2):
        m.tube([(x,.619+.419*x*x+.032*sin(x*29+pi*n),.036+.033*cos(29*x+pi*n))
                for x in [i*.023 for i in range(-36,37)]],.009,'f7deae',FABRIC,4,lod=2)
    yield m

    m = Model('lifering','구명환 보관대','shore')
    m.cyl((0,.097,0),.226,.194,'928779',STONE,rim=.024)
    m.box((0,.94,0),(.147,1.88,.158),TIMBER,.016,WOOD)
    m.box((0,1.37,0),(.943,.098,.165),OAK,.019,WOOD)
    m.box((0,1.97,0),(.618,.215,.179),NAVY,.029)
    for s in (-1,1):
        m.box((s*.226,1.97,.09),(.087,.166,.029),HONEY,.013,angle=rz(-.325),lod=1)
    m.box((0,1.97,.094),(.152,.053,.023),IVORY,.004,lod=2)
    m.box((0,1.97,.096),(.055,.152,.024),IVORY,.004,lod=2)
    buoy(m,(0,1.317,.193),.401,.102)
    yield m

    m = Model('tent','별빛 능선 텐트','shore')
    m.box((0,.061,0),(3.22,.122,3.154),'614a3a',.054,WOOD)
    for side in (-1,1):
        for k in range(3):
            def sidepoint(k,z):
                f=k/3
                return (side*(1.664*f-.072*sin(pi*f)),2.399-2.283*f,z)
            m.sheet([sidepoint(a,b) for a,b in [(k,-1.591),(k,1.624),(k+1,1.624),(k+1,-1.591)]],
                    ['e99044','e48744','d47837'][k],FABRIC)
            # Both sides meet at the same ridge.
            if k or side<0:
                m.rod(sidepoint(k,-1.604),sidepoint(k,1.628),.017,'fabb63',FABRIC,lod=1)
        for z in (-1.627,1.639):
            m.tube([sidepoint(k,z) for k in range(4)],.042,'fff3c7',FABRIC,n=9)
        m.rod((1.651*side,.068,1.657),(1.651*side,.068,-1.671),.066,IRON,STEEL)
        m.sheet([(0,2.363,1.527),(0,.134,1.527),(1.569*side,.134,1.527)],'433632',FABRIC)
        m.sheet([(0,2.359,1.548),(1.47*side,.235,1.551),(.85*side,.163,1.55),
                 (.771*side,.852,1.624)],'edbb6f',FABRIC)
        m.tube([(.018*side,2.337,1.573),(.43*side,1.603,1.621),(.764*side,.87,1.651),
                (.808*side,.584,1.612),(.86*side,.154,1.564)],.024,IVORY,FABRIC,lod=1)
        m.box((1.002*side,.807,1.611),(.46,.128,.134),TEAL,.046,angle=rz(.178*side),lod=1)
        m.box((.432*side,.191,1.321),(.724,.149,.371),TEAL if side==1 else RUST,.07,FABRIC,lod=1)
        m.rod((0,2.148,1.651),(1.561*side,.035,1.785),.012,IVORY,FABRIC,lod=2)
    m.sheet([(0,2.361,-1.541),(-1.57,.137,-1.541),(1.57,.137,-1.541)],HONEY,FABRIC)
    m.cyl((0,1.799,1.698),.126,.193,'ffcf73',LAMP,n=14,rim=.026)
    for y in (1.69,1.925):
        m.cyl((0,y,1.698),.149,.064,JET,STEEL,n=12,lod=1,rim=.018)
    m.rod((0,1.865,1.687),(0,2.388,1.616),.019,WALNUT,WOOD,lod=1)
    yield m

    m = Model('woven_hammock','무지개 해먹','shore')
    for s in (-1,1):
        m.rod((1.642*s,.033,0),(1.887*s,1.881,0),.092,TIMBER,WOOD,n=12)
        m.cyl((1.661*s,.158,0),.151,.306,'978575',STONE,n=10,rim=.028)
        m.rod((s*1.336,1.124,-.536),(s*1.336,1.124,.536),.036,WALNUT,WOOD)
        for j in range(-3,4):
            m.rod((s*1.336,1.115,.17*j),(s*1.836,1.698,0),.012,'f4deba',FABRIC,n=5,lod=1 if j else 0)
        m.ring((s*1.836,1.698,0),.102,.041,CREAM,FABRIC,n=12,lod=2)
    def curve(x,z):
        return (x,.53+.335*x*x+.387*z*z*(1.-x*x*.56),z)
    for j in range(9):
        c=['da6a46',CREAM,HONEY,CREAM,TEAL,CREAM,HONEY,CREAM,'da6a46'][j]
        z=(j-4)*.113
        for k in range(14):
            x=(k-7)*.191
            m.sheet([curve(x,z-.0565),curve(x+.191,z-.0565),curve(x+.191,z+.0565),curve(x,z+.0565)],c,FABRIC)
        if j in (0,8):
            m.tube([curve(k*.191,z*1.127) for k in range(-7,8)],.023,TIMBER,FABRIC,lod=1)
    m.box((.916,.925,0),(.379,.122,.715),CREAM,.055,FABRIC,rz(.549),1)
    yield m

    m = Model('deck_chair','줄무늬 접이 의자','shore')
    for side in (-1,1):
        x=side*.469
        m.rail((x,.038,-.638),(x,.494,.976),.074,.08,TIMBER)
        m.rail((x,.035,.801),(x,1.301,-.889),.074,.08,TIMBER)
        m.rail((x,.44,-.151),(x,1.301,-.889),.067,.085,OAK)
        m.rail((x,.713,.599),(x,.713,-.358),.102,.088,OAK)
        m.rail((x,.692,.533),(x,.283,.534),.059,.065,WALNUT)
        m.cyl((side*.502,.286,.475),.037,.054,IRON,STEEL,rz(pi/2),8,1)
    for j in range(7):
        x=(j-3)*.121
        c=TEAL if j%2 else IVORY
        m.box((x,.461,.402),(.123,.061,1.149),c,.009,FABRIC,rx(-.053))
        m.box((x,.842,-.522),(.123,.059,1.153),c,.011,FABRIC,rx(.701))
    m.box((0,1.115,-.647),(.805,.197,.114),HONEY,.049,FABRIC,rx(.701),1)
    yield m

    m = Model('sunshade','가리비 파라솔','shore')
    m.cyl((0,.087,0),.327,.174,CREAM,STONE,n=18,rim=.057)
    m.cyl((0,1.372,0),.052,2.739,TIMBER,WOOD)
    m.egg((0,2.717,0),(.124,.137,.124),BRONZE,BRASS)
    for j in range(10):
        c='e46a54' if j%2==0 else IVORY
        def canopy(u,v):
            return circle((j+u)*tau/10)*(v*(1.31+.046*sin(u*pi)))+Y*(2.694-.431*v*v-.089*v-.049*v*cos(tau*u))
        for i in range(4):
            u=i/4
            for k in range(3):
                a,b=k/3,(k+1)/3
                strip=[canopy(u,a),canopy(u,b),canopy(u+.25,b)]
                if k: strip.append(canopy(u+.25,a))
                m.sheet(strip,c,FABRIC)
            m.sheet([canopy(u,1),canopy(u+.25,1),canopy(u+.25,1)-Y*(.114+.12*sin((u+.25)*pi)),
                canopy(u,1)-Y*(.114+.12*sin(u*pi))],c,FABRIC)
        m.tube([canopy(0,k/3) for k in range(4)],.018,CREAM,FABRIC,lod=1)
        m.rod((0,1.731,0),canopy(0,.629),.014,OAK,WOOD,n=6,lod=2)
    yield m

    m = Model('straw','짚단 묶음','shore')
    for i,x in enumerate((-.501,.501,0)):
        with m.at((x,.361+(i//2)*.729,.027*sin(i*4)),.037*cos(i*3)):
            m.box(O,(.983,.731,1.332),'e5b45c',.117,FABRIC)
            for z in (-.373,.373):
                m.box((0,0,z),(.994,.745,.047),BARK,.02,FABRIC)
            for j in range(30):
                x=m.rng.uniform(-.43,.43)
                y=m.rng.uniform(-.316,.316)
                z=.661*(-1 if j%2 else 1)
                m.rod((x,y,z*.95),(x+.039,y+.047,z*1.081),.013,
                      m.rng.choice(['ffd585','efc561','c38f4b']),FABRIC,n=4,lod=2)
            for j in range(7):
                x=(j-3)*.128
                m.rod((x,.362,-.61),(x+.042,.365,.6),.009,'ffd585',FABRIC,n=5,lod=1)
    yield m

    m = Model('haycart','참나무 수레','shore')
    m.box((0,.65,0),(2.153,.173,1.173),TIMBER,.032,WOOD)
    m.rod((0,.515,-.839),(0,.515,.839),.054,IRON,STEEL)
    for s in (-1,1):
        woodwheel(m,(0,.512,.719*s),.512)
        for x in (-.962,.962):
            m.box((x,1.106,s*.563),(.089,.91,.084),WALNUT,.012,WOOD)
        for n in range(3):
            y=.866+n*.236
            m.box((0,y,s*.516),(2.175,.197,.071),TEAL,.024,WOOD)
            m.box((s*1.042,y,0),(.079,.195,.962),TIMBER,.013,WOOD)
            for x in (-.966,.966):
                m.cyl((x,y,s*.614),.024,.018,GOLD,BRASS,rx(pi/2),n=7,lod=2)
        m.box((s*.947,.444,0),(.112,.411,.126),WALNUT,.013,WOOD,rz(s*.126),1)
    for j in range(11):
        m.egg((m.rng.uniform(-.912,.912),1.282,m.rng.uniform(-.383,.383)),(.133,.129,.138),RUST if j%2 else HONEY,
              PAINT,n=8,rings=4,lod=1 if j%3 else 2,bumps=.125,gradient=.32)
    yield m

    m = Model('apiary','이층 벌통','shore')
    for x,z in product((-.399,.399),repeat=2):
        m.box((x,.096,z),(.106,.194,.106),WALNUT,.012,WOOD)
    for j in range(3):
        y=.314+j*.274
        m.box((0,y,0),(1.,.27,.963),HONEY if j!=1 else 'f5cf82',.027,WOOD)
        for s in (-1,1):
            m.box((s*.492,y,0),(.068,.084,.414),WALNUT,.021,WOOD,lod=1)
        m.box((0,y-.073,.478),(.425,.066,.04),JET,.014,RUBBER)
        m.box((0,y-.114,.543),(.524,.042,.149),OAK,.011,WOOD,lod=1)
    m.box((0,1.058,0),(1.067,.111,1.047),IVORY,.014,WOOD)
    for s in (-1,1):
        m.box((.308*s,1.185,0),(.661,.099,1.102),TEAL,.021,ROOF,rz(-s*.248))
    m.cyl((0,.647,.505),.067,.053,TEAL,STEEL,rx(pi/2),6,1)
    yield m

    m = Model('grain_silo','곡물 저장탑','shore')
    m.cyl((0,2.583,0),1.718,5.165,'d39878',STEEL,n=32,rim=.079)
    m.lathe(O,[(5.096,1.846),(5.24,1.895),(5.349,1.801),(6.315,.348),(6.348,.274)],'709292',ROOF,n=32)
    m.cyl((0,6.443,0),.248,.387,'7a8c89',STEEL,n=16,top=.285)
    m.cyl((0,6.686,0),.389,.185,TEAL,ROOF,n=16,top=.084)
    for i in range(9):
        m.cyl((0,.142+i*.614,0),1.757,.072,'f5dfba',STEEL,n=32,lod=0 if i%2==0 else 1)
    for i in range(24):
        d=circle(i*tau/24)
        m.rod(d*1.798+5.346*Y,d*.301+6.35*Y,.019,IRON,STEEL,n=5,lod=1)
        m.rod(d*1.719+.238*Y,d*1.719+5.107*Y,.026,'c58860',STEEL,n=5,lod=2)
    for s in (-1,1):
        m.cyl((s*.338,2.736,1.824),.041,5.181,IRON,STEEL,n=8)
        for j in range(3):
            y=.61+j*1.935
            m.rod((s*.336,y,1.63),(s*.336,y,1.827),.045,IRON,STEEL,n=7,lod=1)
    for i in range(15):
        y=.363+i*.343
        m.rod((-.341,y,1.824),(.341,y,1.824),.032,SILVER,STEEL,n=7)
        if i>5 and i%2==1:
            m.tube([(.39*cos(a),y,1.837+.511*sin(a)) for a in [k*pi/8 for k in range(9)]],
                   .021,IRON,STEEL,n=5,lod=2)
    yield m

    m = Model('wind_house','들판 풍차 탑','shore')
    m.lathe(O,[(0,2.251),(.34,2.269),(1.158,2.065),(3.71,1.791),(5.644,1.476)],'faeac6',WALL,n=26)
    for h,r,w in [(.247,2.274,.211),(2.773,1.942,.107),(5.378,1.554,.184),(5.551,1.623,.122)]:
        m.cyl((0,h,0),r,w,'a57151',WOOD,n=26)
    m.lathe(O,[(5.629,1.897),(5.771,1.97),(5.93,1.717),(7.265,.727),(7.652,.256)],'ab4d36',ROOF,n=28)
    for j in range(14):
        d=circle(tau*j/14)
        m.tube([d*1.97+Y*5.786,d*1.739+Y*5.925,d*.738+Y*7.253,d*.256+Y*7.663],.037,'8f4235',ROOF,n=6,lod=1)
    m.egg((0,7.729,0),(.251,.237,.251),HONEY,BRASS)
    # Mortared footing, tapering rain hood, sprung truss blocks.
    m.cyl((0,.384,0),2.283,.512,'9d8271',FLAGSTONE,n=26,lod=1,top=2.215)
    m.ring(Y*.642,2.201,.059,'b79978',STONE,n=26,lod=1)
    for j in range(13):
        with m.at(O,tau*j/13):
            m.rail((0,5.215,1.47),(0,5.66,1.871),.119,.118,'775044',WOOD,1)
            m.box((0,5.579,1.804),(.147,.139,.249),'ae7452',.016,WOOD,lod=1)
            m.cyl((0,5.613,1.935),.022,.027,IRON,STEEL,rx(pi/2),n=6,lod=2)
    m.ring(Y*5.754,1.959,.052,'805043',ZINC,n=28,lod=1)
    m.ring(Y*7.644,.257,.058,BRONZE,BRASS,n=20,lod=1)
    m.ring(Y*2.737,1.943,.023,'705041',BRASS,n=26,lod=1)
    m.box((0,2.397,2.104),(1.771,.146,.569),'a14633',.033,ROOF,rx(.124),1)
    m.box((0,.047,2.341),(1.493,.091,.329),'948981',.019,STONE,lod=1)
    for s in (-1,1):
        m.rail((s*.678,2.035,2.118),(s*.678,2.356,2.348),.097,.089,WALNUT,WOOD,1)
        m.box((s*.685,1.389,2.221),(.116,1.904,.084),CREAM,.018,UPRIGHT,lod=1)
        m.rail((s*.027,.48,2.292),(s*.546,1.734,2.292),.083,.068,'e0bd85',WOOD,1)
        m.cyl((s*.641,1.11,2.291),.044,.193,'80634d',BRASS,n=8,lod=2)
        for h in (.313,1.817):
            m.box((s*.422,h,2.34),(.423,.066,.034),IRON,.009,STEEL,lod=1)
            for j in (.268,.561):
                m.cyl((s*j,h,2.364),.017,.022,BRONZE,BRASS,rx(pi/2),n=6,lod=2)
    m.ring((0,1.454,2.282),.213,.031,'8e5c44',WOOD,rx(pi/2),n=16,lod=1)
    m.cyl((0,1.454,2.295),.197,.027,LAKE,GLASS,rx(pi/2),n=16,lod=1)
    m.ring((0,1.454,2.309),.193,.019,GOLD,BRASS,rx(pi/2),n=16,lod=1,wire=5)
    m.rod((0,5.49,1.291),(0,5.49,2.553),.197,WALNUT,WOOD,n=15)
    m.box((0,1.166,2.013),(1.479,2.329,.407),'715343',.088,WOOD)
    for i in range(9):
        m.box(((i-4)*.139,1.079,2.241),(.135,2.147,.067),TEAL,.009,UPRIGHT,lod=1)
    for h in (.315,1.812):
        m.box((0,h,2.292),(1.273,.132,.076),'e6d0a3',.017,WOOD,lod=1)
    m.bead((.452,1.002,2.341),.063,GOLD,BRASS,lod=1)
    for j in range(4):
        with m.at(O,tau*j/4+pi/4):
            m.box((0,3.631,1.788),(.949,1.258,.242),WALNUT,.048,WOOD)
            m.pane((0,3.631,1.953),.779,1.051,LOUNGE if j%2 else POST,offset=.168 if j>1 else -.168)
            m.box((0,4.26,1.841),(1.116,.126,.374),'934c3a',.024,ROOF,rx(.19),1)
            for s in (-1,1):
                with m.at((s*.631,3.637,1.757),s*.387):
                    m.box((0,0,0),(.36,1.236,.104),'437967',.022,UPRIGHT,lod=1)
                    for i in range(7):
                        m.box((0,(i-3)*.129,.062),(.269,.109,.048),tone('6b9a80',1.+.088*cos(i)),.006,WOOD,rx(.291),2)
                    for h in (-.511,.511):
                        m.box((-s*.061,h,.065),(.216,.05,.043),IRON,.004,STEEL,lod=2)
                m.rail((s*.365,2.788,1.933),(s*.365,3.006,2.097),.066,.072,WALNUT,WOOD,1)
            for w,h in [(.832,.057),(.059,1.127)]:
                m.box((0,3.631,1.978),(w,h,.049),CREAM,.009,WOOD,lod=1)
            m.box((0,3.01,1.981),(1.077,.122,.383),TIMBER,.017,WOOD,lod=1)
    yield m

    m = Model('wind_sails','풍차 격자 날개','shore')
    for j in range(4):
        with m.at(O,rz(j*pi/2)):
            m.box((1.831,0,0),(3.69,.132,.137),WALNUT,.012,WOOD)
            # Six bays of canvas bow between each pair of splines. Rigid
            # hub and unchanged sweep keep the community windmill animation.
            for bay in range(6):
                x=.884+.447*bay
                for u in range(4):
                    a,b=u*.25,(u+1)*.25
                    pa,pb=x+.447*a,x+.447*b
                    za,zb=.024+.062*sin(pi*a),.024+.062*sin(pi*b)
                    m.sheet([(pa,.057,za),(pb,.057,zb),(pb,.667,zb),(pa,.667,za)],
                            tone('f9ecc5',1.-.036*(bay%2)),FABRIC)
                if bay in (0,5):
                    m.box((x+.223,.593,.09),(.437,.042,.014),'bc5738',0,FABRIC,lod=1)
            for x in (.884,3.566):
                m.rod((x,.643,.107),(x-.263,.058,.103),.017,'906b51',FABRIC,n=6,lod=2)
            m.box((2.217,.659,.019),(2.747,.085,.119),OAK,.023,WOOD,lod=1)
            for i in range(7):
                x=.884+i*.447
                m.box((x,.348,.063),(.064,.77,.067),TIMBER,.013,WOOD,lod=1)
                m.cyl((x,0,.108),.041,.034,BRONZE,BRASS,rx(pi/2),7,2)
    m.cyl(O,.379,.318,TEAL,PAINT,rx(pi/2),n=18,rim=.037)
    m.cyl((0,0,.167),.207,.094,GOLD,BRASS,rx(pi/2),n=14,rim=.024)
    m.ring((0,0,.162),.303,.023,BRONZE,BRASS,rx(pi/2),n=18,lod=1)
    for j in range(8):
        m.cyl((.254*cos(j*pi/4),.254*sin(j*pi/4),.169),.025,.046,CREAM,STEEL,rx(pi/2),6,2)
    yield m

    m = Model('basalt','강둑 이끼 바위','shore')
    for i in range(4):
        z=-1.481+i*.959
        h=(.74,.573,.821,.569)[i]
        w=(.582,.511,.646,.523)[i]
        c=['817a71','9b988b','a09484','b7ac91'][i]
        x=.112*sin(i*7)
        m.egg((x,.03,z),(w,h,.859),c,STONE,.314*cos(i*7),8,4,bumps=.263,gradient=.476)
        if i%2==0:
            m.egg((x+.04,h*.784,z-.068),(.427,.178,.539),'8da55c',LEAF,.219,7,4,1,.271,.238)
            for j in range(6):
                a=tau*j/6
                p=Vector((x+.169*cos(a),h*.911,z+.257*sin(a)))
                m.sheet([p+X*.051,p+Y*(.178+.053*cos(j))+circle(a)*.114,p-X*.053],
                        FERN,LEAF,lod=2,normal=Y)
    for j in range(9):
        p=Vector((.382*cos(j*2.91),.085,.399*(j-4)))
        m.egg(p,(.32,.214,.38),['a3988b','bbab91','998f87'][j%3],STONE,j,6,3,1 if j%3 else 2,.257,.462)
    yield m

    m = Model('shoal','자갈 여울','shore')
    for i in range(12):
        size=.149+.207*m.rng.random()
        p=(m.rng.uniform(-.511,.511),-.028,m.rng.uniform(-1.043,1.02))
        m.egg(p,(size,size*.771,size*1.362),m.rng.choice(['8f8777','776f65','b19b89','b6aca3']),
              STONE,i,7,3,lod=i//4,bumps=.278,gradient=.347)
    yield m

    m = Model('snag','물가 유목','shore')
    pts=[(.147,.133,-1.144),(.039,.101,-.633),(.127,.125,.134),(.008,.126,.627),(-.113,.088,1.29)]
    m.tube(pts,[.055,.099,.125,.109,.063],'ae9270',WOOD,n=9)
    for p,q in [(pts[1],(-.298,.616,-.796)),(pts[2],(.671,.254,-.267)),(pts[3],(.437,.384,.396))]:
        m.rod(p,q,.07,'ae9270',WOOD,n=7,end=.021)
        m.rod(Vector(p).lerp(Vector(q),.66),Vector(q)-Z*.419,.022,'d1bd91',WOOD,n=6,end=.009,lod=1)
    for i in range(8):
        m.egg((.215*cos(i*4),.07,i*.295-.921),(.174,.146,.244),'acaaa3',STONE,i,6,3,lod=2,bumps=.163)
    yield m

    m = Model('bollard','계선주와 밧줄','shore')
    m.box((0,.054,0),(.672,.108,.559),IRON,.044,STEEL)
    m.lathe(O,[(.059,.239),(.178,.168),(.413,.155),(.437,.242),(.513,.251),(.546,.223)],'2e5354',STEEL,n=16)
    for i in range(3):
        m.ring((0,.205+i*.069,0),.192,.037,'d9af78',FABRIC,n=15,wire=7,lod=1)
    for x,z in product((-.26,.26),(-.212,.212)):
        m.cyl((x,.121,z),.037,.049,BRONZE,BRASS,n=6,lod=2)
    m.tube([(.181,.277,.027),(.266,.162,.107),(.371,.038,.172),(.56,.033,.154),(.599,.033,-.116)],.034,'ddaa72',FABRIC,lod=1)
    yield m

    m = Model('cool_box','얼음 보냉통','shore')
    m.box((0,.271,0),(.923,.541,.613),'3f969b',.061)
    m.box((0,.573,0),(.951,.119,.628),IVORY,.045)
    m.box((0,.596,0),(.761,.082,.492),'ebd8af',.031,lod=1)
    for s in (-1,1):
        m.tube([(s*.463,.433,-.146),(s*.509,.376,-.146),(s*.509,.314,-.126),
                (s*.509,.314,.126),(s*.509,.433,.146),(s*.463,.433,.146)],.026,IVORY,lod=1)
        m.box((s*.271,.502,.319),(.098,.121,.048),NAVY,.014,STEEL,lod=1)
        m.box((s*.271,.502,.354),(.071,.056,.025),SILVER,.011,STEEL,lod=2)
    m.box((0,.292,.311),(.366,.157,.036),WHITE,.016)
    for j in range(3):
        m.box((0,.292,.342),(.121,.021,.017),TEAL,.003,angle=rz(j*pi/3),lod=2)
    yield m

    m = Model('skiff','오두막 나룻배','shore')
    # Curved strakes, hand rails and three cross benches.
    def hull(side,step,t):
        a=step*pi/16
        return Vector((side*(.432+.452*t)*sin(a)**.691,
                       -.184+.631*t+.191*cos(a)**4,
                       -(2.246+.336*t)*cos(a)))
    for s in (-1,1):
        for i in range(16):
            for j in range(3):
                m.sheet([hull(s,i,j/3),hull(s,i+1,j/3),hull(s,i+1,(j+1)/3),hull(s,i,(j+1)/3)],
                        (NAVY,TEAL,IVORY)[j],WOOD)
        m.tube([hull(s,i,1) for i in range(17)],.059,TIMBER,WOOD)
        m.tube([hull(s,i,.64) for i in range(17)],.031,BRONZE,BRASS,lod=1)
        for i in range(3,15,2):
            m.rod(hull(s,i,.263),hull(s,i,.964),.041,TIMBER,WOOD,lod=2)
        m.rod((s*.657,.42,-.978),(s*.659,.45,1.838),.031,OAK,WOOD,lod=1)
        m.box((s*.66,.453,1.89),(.18,.067,.498),OAK,.032,WOOD,lod=1)
    m.box((0,.013,0),(.984,.099,3.743),WALNUT,.048,WOOD)
    for i in (-1,0,1):
        m.box((0,.372,i*1.223),(1.572-.227*abs(i),.106,.379),OAK,.028,WOOD)
    for s in (-1,1):
        m.cyl((0,.579,s*2.324),.094,.365,WALNUT,WOOD,n=9)
        m.ring((0,.701,s*2.334),.115,.026,CREAM,FABRIC,n=11,lod=2)
    with m.at((0,.518,-1.264),rx(pi/2),1):
        buoy(m,O,.278,.077)
    yield m
