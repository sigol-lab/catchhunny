"""Twenty movable household pieces and three original shipping packages.

Author in metres from the floor. Finish in the centre of the long-standing
physics box. Only cloth, enamel and timber selected here can be dyed. UV.y
holds the tint mask on rigid parts and stays zero on movable leaves.
"""
from mesh import *
from contextlib import contextmanager

PIECES = [
    ('sofa','살구빛 이인 소파',2.38,1.06,1.08),
    ('console','살창 TV 장식장',2.14,.77,.85),
    ('chair','겨자색 안락의자',1.07,1.14,.99),
    ('lamp','주름 갓 장스탠드',.67,1.82,.67),
    ('tea','호두나무 원형 탁자',1.06,.72,1.06),
    ('desk','문구 서랍 책상',2.23,1.03,.98),
    ('books','동화책 책장',1.82,1.96,.79),
    ('rollers','바퀴 서랍장',.86,.96,.83),
    ('monitor','월넛 스피커',.59,1.16,.57),
    ('type','민트 타자기',.77,.46,.67),
    ('dining','줄무늬 식탁',2.22,1.01,1.19),
    ('fridge','둥근 냉장고',1.16,2.07,1.07),
    ('stove','오븐 가스레인지',.97,1.05,.84),
    ('washer','드럼 세탁기',1.11,1.13,1.05),
    ('stool','단추 쿠션 스툴',.70,.82,.70),
    ('closet','아치 옷장',1.91,2.09,.92),
    ('bed','누비이불 침대',2.34,.92,1.17),
    ('nightstand','라탄 협탁',.95,.82,.72),
    ('pot','고무나무 화분',.71,1.28,.71),
    ('case','소풍 여행 가방',.89,1.10,.56),
    ('post','우편 소포',.966,.965,.96),
    ('glass','유리 주의 상자',.97,.965,.966),
    ('chest','띠철 나무 궤짝',.966,.965,.97)]
BOTH = (-1,1)
COTTON, CLAY, CORAL, APRICOT = 'ffedc6','bf623e','eb6751','fe936c'
PECAN, MAPLE, TAR = '845334','f2bb7c','323138'
JADE_GLASS, GREEN, MINT = '2d5259','5d8471','80c5b4'

@contextmanager
def dye(m,seat=False):
    start = len(m.uv)
    yield
    for i in range(start,len(m.uv)):
        mode,_ = m.uv[i]
        assert mode not in (LEAF,FLOWER)
        m.uv[i] = mode,(-.115 if seat else -.094)

def fit(m,size):
    lo = Vector([min(x[j] for x in m.xyz) for j in range(3)])
    hi = Vector([max(x[j] for x in m.xyz) for j in range(3)])
    center = (lo+hi)*.5
    scale = Vector([size[j]/(hi[j]-lo[j]) for j in range(3)])
    assert min(scale)>.79 and max(scale)<1.23,(m.key,tuple(scale))
    for i,x in enumerate(m.xyz):
        m.xyz[i] = (x-center)*scale
        m.norm[i] = Vector([m.norm[i][j]/scale[j] for j in range(3)]).normalized()
    return m

def spow(v,q):
    return 0. if abs(v)<1e-8 else (1 if v>0 else -1)*abs(v)**q

def pillow(m,p,dims,c,angle=0,soft=.455,seam=None):
    """A continuous, convex padded surface with elliptical piping."""
    w,h,d = Vector(dims)*.5
    n,rings = 24,12
    with m.at(p,angle):
        previous = [m.vert((0,-h,0),-Y,c,FABRIC)]
        for j in range(1,rings):
            b = (j/rings-.5)*pi
            row,loop = [],[]
            for k in range(n):
                a = k*tau/n
                x,y,z = cos(a)*cos(b),sin(b),sin(a)*cos(b)
                v = (w*spow(x,soft),h*spow(y,soft),d*spow(z,soft))
                normal = (spow(x,2-soft)/w,spow(y,2-soft)/h,spow(z,2-soft)/d)
                row.append(m.vert(v,normal,c,FABRIC))
                loop.append(v)
            if seam and j==rings//2:
                m.tube(loop,min(h*.094,.0096),seam,FABRIC,n=6,lod=2,closed=True)
            for k in range(n):
                m.face(([previous[0]] if j==1 else [previous[k-1],previous[k]])+[row[k],row[k-1]])
            previous = row
        top = m.vert((0,h,0),Y,c,FABRIC)
        for k in range(n):
            m.face([previous[k-1],top,previous[k]])

def legs(m,w,d,h,rad=.05,c=PECAN,taper=.043):
    for sx in BOTH:
        for sz in BOTH:
            p = Vector((w*.5*sx,.0,d*.5*sz))
            q = p+Vector((-sx*taper,h,-sz*taper))
            m.rod(p+Y*.009,q,rad*.742,c,WOOD,10,end=rad)
            m.cyl(p+Y*.011,rad*.748,.022,TAR,RUBBER,n=10,lod=1)
            m.cyl(p.lerp(q,.18),rad*.797,.019,BRONZE,BRASS,n=10,lod=2)

def blossom(m,p,r,paint):
    for j in range(5):
        t = j*tau/5
        at = Vector(p)+Vector((r*.6*sin(t),r*.6*cos(t),0))
        m.egg(at,(r*.271,r*.482,r*.116),paint,FABRIC,rz(-t),8,4,lod=2)
    m.egg(Vector(p)+Z*r*.116,(r*.35,r*.35,r*.145),GOLD,BRASS,n=10,rings=5,lod=2)

def lounge(m,small):
    width = 1.07 if small else 2.38
    d = .99 if small else 1.08
    c = HONEY if small else CORAL
    trim = 'fbc763' if small else APRICOT
    legs(m,width-.294,d-.252,.235,.069)
    with dye(m):
        m.box((0,.252,0),(width-.084,.245,d-.085),'c38634' if small else 'bb4939',.094,FABRIC)
        pillow(m,(0,.631,-d*.5+.169),(width-.086,.818,.309),c,rx(-.09),.437)
        for s in BOTH:
            pillow(m,(s*(width/2-.128),.55,.031),(.25,.572,d-.066),c,rx(-.065),.428,trim)
    for s in [0] if small else BOTH:
        w = (width-.456)/(1 if small else 2)
        x = w*s*.5
        with dye(m,True):
            pillow(m,(x,.433,.123),(w-.006,.235,d-.243),trim,0,.449,'ffd9a4')
            pillow(m,(x,.789,-.197),(w-.019,.619,.31),'f8bb52' if small else 'f87958',rx(-.164),.472,trim)
        for dx in BOTH:
            m.egg((x+dx*w*.185,.806,-.047),(.036,.035,.015),'d29234' if small else 'd3614a',FABRIC,lod=2)
        if not small:
            with m.at((s*.68,.743,.142),rx(-.163)@rz(-s*.232)):
                pillow(m,O,(.411,.405,.208),COTTON if s<0 else 'ffbf48',0,.511)
                blossom(m,(0,.012,.108),.092,'df8558' if s<0 else IVORY)
    m.box((0,.233,d*.5-.033),(width-.32,.029,.041),PECAN,.009,WOOD,lod=1)
    for s in BOTH:
        m.box((s*(width/2-.344),.273,d*.5-.028),(.083,.033,.018),BRONZE,.007,BRASS,lod=2)

def pull(m,p,w=.171,angle=0):
    with m.at(p,angle,lod=1):
        for side in BOTH:
            m.cyl((side*w*.5,0,.011),.026,.043,BRONZE,BRASS,rx(pi*.5),10)
        m.rod((-w*.5-.017,0,.03),(w*.5+.017,0,.03),.019,GOLD,BRASS,10)

def drawer(m,p,w,h,c,reed=False):
    with m.at(p):
        with dye(m):
            m.box(O,(w,h,.056),c,.021,WOOD)
        if reed:
            m.box((0,0,.028),(w-.075,h-.052,.009),PECAN,.002,WOOD,lod=1)
            with dye(m):
                for i in range(12):
                    m.box(((w-.107)*(i-5.5)/11.,0,.035),(.021,h-.065,.019),c,.006,WOOD,lod=2)
        pull(m,(0,0,.031),min(.192,w*.37))

def cabinetry(m,index,w,h,d):
    wheel = index==7
    foot = .144 if wheel else .184
    body = '44867f' if wheel else '956042'
    light = '87b9b1' if wheel else 'cb9362'
    if wheel:
        for s in BOTH:
            for t in BOTH:
                with m.at((s*.273,.078,t*.262)):
                    m.box((0,.031,0),(.125,.098,.096),IRON,.016,STEEL)
                    m.cyl(O,.078,.119,TAR,RUBBER,rz(pi/2),14,rim=.013)
                    m.cyl(O,.038,.134,SILVER,STEEL,rz(pi/2),12,1)
    else:
        legs(m,w-.225,d-.252,foot+.037,.051)
    with dye(m):
        m.box((0,(foot+h-.052)*.5,-.028),(w-.067,h-foot-.023,d-.092),body,.053,WOOD)
        m.box((0,h-.041,0),(w,.082,d),light,.027,WOOD)
    m.box((0,foot+.035,-.009),(w-.078,.061,d-.042),PECAN,.019,WOOD,lod=1)
    if index==1:
        for s in BOTH:
            drawer(m,(s*.716,.44,.354),.585,.386,light,True)
        m.box((0,.44,.346),(.782,.411,.038),'503d34',.012,WOOD)
        m.box((0,.436,.382),(.777,.033,.067),TIMBER,.006,WOOD,lod=1)
        m.box((0,.513,.398),(.52,.086,.048),NAVY,.011,STEEL,lod=1)
        m.box((-.052,.515,.424),(.358,.011,.008),SILVER,.003,STEEL,lod=2)
        m.cyl((.194,.513,.425),.018,.012,HONEY,LAMP,rx(pi/2),10,2)
        for j in range(6):
            m.box((-.295+j*.107,.345,.392),(.089,.143,.061),[GOLD,CREAM,TEAL][j%3],.007,WOOD,lod=2)
    elif index==7:
        for j in range(3):
            drawer(m,(0,.314+.218*j,.339),.696,.201,light)
            for s in BOTH:
                m.box((s*.244,.331+j*.218,.377),(.094,.054,.011),IVORY,.004,lod=2)
    else:
        drawer(m,(0,.631,.292),.79,.169,light)
        m.box((0,.373,.291),(.791,.302,.055),OAK,.021,WOOD)
        for j in range(7):
            m.box((0,.273+.033*j,.323),(.693,.015,.012),MAPLE,.006,WOOD,lod=1)
        for j in range(14):
            m.box((-.324+.05*j,.37,.327),(.012,.221,.013),TIMBER,.004,WOOD,lod=2)
        pull(m,(0,.371,.337))

def ledge(m):
    with dye(m):
        for s in BOTH:
            m.box((s*.848,.98,0),(.12,1.934,.768),'9c6744',.025,WOOD)
        m.box((0,.98,-.327),(1.727,1.937,.049),WALNUT,.016,WOOD)
        for j in range(5):
            m.box((0,.078+.464*j,.017),(1.82,.087,.748),'b67e53',.017,WOOD)
    colors = [TEAL,CORAL,GOLD,'65455b',GREEN,CREAM,'527592']
    for level in range(4):
        y = .119+level*.464
        for k in range(9):
            x = -.692+k*.139
            if (k==0 and level==1) or (level==2 and k in (2,3,4)):
                continue
            h = m.rng.uniform(.242,.347)
            c = colors[(2*k+level*3)%len(colors)]
            with m.at((x,y+h*.5,.153+m.rng.random()*.048),rz(.199 if k==8 else 0),lod=1):
                m.box(O,(.122,h,.321),c,.012,FABRIC)
                m.box((0,h*.5,.011),(.097,.009,.282),COTTON,.002,lod=2)
                for line in (-1,1):
                    m.box((0,line*h*.309,.161),(.104,.014,.007),MAPLE,.002,BRASS,lod=2)
        for k in range(3):
            m.box((.553,y+.041+.081*k,.132),(.393,.082,.286),colors[k+level],.012,FABRIC,lod=1)
            m.box((.553,y+.041+.081*k,.277),(.363,.053,.009),COTTON,.003,lod=2)
    m.lathe((-.272,1.045,.139),[(0,.073),(.015,.081),(.113,.117),(.176,.065),(.23,.046),(.272,.062)],MINT,PAINT,n=14,lod=1)

def night_lamp(m):
    with dye(m):
        m.lathe(O,[(0,.201),(.017,.263),(.046,.281),(.091,.257),(.124,.088)],CLAY,PAINT,n=24)
    m.cyl((0,.812,0),.032,1.412,BRONZE,BRASS,n=12)
    for y in (.164,1.371):
        m.egg((0,y,0),(.065,.096,.065),GOLD,BRASS,n=14,rings=7,lod=1)
    m.egg((0,1.489,0),(.139,.163,.139),'ffe4a6',LAMP,n=14,rings=7)
    with dye(m):
        for j in range(48):
            def rim(k,top):
                r = (.195 if top else .326)+(.0 if k%2 else .011)
                return circle(k*tau/48)*r + Y*(1.82 if top else 1.363)
            m.sheet([rim(j,False),rim(j+1,False),rim(j+1,True),rim(j,True)],
                    'fd9761' if j%2 else 'e47d59',FABRIC,normal=circle((j+.5)*tau/48)+Y*.25)
    for y,r in [(1.367,.329),(1.811,.202)]:
        m.ring((0,y,0),r,.013,CREAM,FABRIC,n=32,lod=1)
    m.rod((.191,1.545,0),(.191,1.131,0),.009,BRONZE,BRASS,lod=1)
    m.egg((.191,1.13,0),(.025,.051,.025),WALNUT,WOOD,lod=1)

def tables(m,index,w,h,d):
    if index==4:
        with dye(m):
            m.lathe(O,[(0,.302),(.037,.339),(.075,.306),(.102,.182),(.134,.112),
                  (.211,.075),(.312,.068),(.42,.093),(.45,.122),(.48,.101),(.586,.104),(.61,.243)],
                  PECAN,WOOD,n=22)
            m.lathe(O,[(.571,.433),(.606,.47),(.628,.511),(.644,.53),(.694,.53),(.72,.509)],
                    TIMBER,WOOD,n=32)
        for y,r in ((.079,.286),(.184,.09),(.511,.105),(.626,.517),(.719,.428)):
            m.ring((0,y,0),r,.0086,MAPLE,BRASS,n=32,lod=1)
        for j in range(16):
            with m.at(circle(j*tau/16)*.324+Y*.721,-j*tau/16,lod=2):
                m.egg(O,(.039,.002,.011),PECAN,WOOD,n=8,rings=4)
    elif index==14:
        legs(m,.386,.386,.694,.041,taper=.076)
        m.cyl((0,.599,0),.305,.085,PECAN,WOOD,n=24,rim=.024)
        m.ring((0,.269,0),.244,.023,BRONZE,BRASS,n=18,lod=1)
        with dye(m):
            m.lathe(O,[(.618,.262),(.646,.318),(.698,.35),(.764,.338),(.794,.28),(.814,.145),(.807,.034)],
                    'ebb148',FABRIC,n=24)
        m.cyl((0,.811,0),.033,.017,CLAY,FABRIC,n=14,lod=1,rim=.007)
        m.ring((0,.693,0),.346,.009,COTTON,FABRIC,n=24,lod=1)
    else:
        desk = index==5
        legs(m,w-.29,d-.28,h-.098,.072)
        with dye(m):
            m.box((0,h-.066,0),(w,.118,d),TIMBER if desk else 'af7548',.045,WOOD)
            m.box((0,h-.171,0),(w-.279,.122,d-.234),PECAN,.016,WOOD,lod=1)
        for x in BOTH:
            m.box((x*(w*.5-.091),h-.116,0),(.059,.017,d-.108),MAPLE,.006,WOOD,lod=2)
        if desk:
            m.box((.55,.682,0),(.747,.497,.831),WALNUT,.026,WOOD)
            for k in range(2):
                drawer(m,(.548,.557+k*.227,.423),.688,.214,'bf804a')
            m.box((-.414,.814,.377),(1.051,.131,.113),TIMBER,.017,WOOD,lod=1)
            pull(m,(-.42,.811,.436))
            m.rail((-.974,.315,-.364),(.97,.315,-.364),.094,.075,PECAN,WOOD)
            m.cyl((-.816,1.026,-.298),.062,.008,BRONZE,BRASS,n=18,lod=2)
            m.cyl((-.816,1.031,-.298),.041,.008,TAR,RUBBER,n=18,lod=2)
        else:
            m.box((0,h,0),(.594,.019,d+.012),COTTON,.009,FABRIC)
            for side in BOTH:
                with m.at((0,h,d*.5*side),0 if side>0 else pi):
                    m.box((0,-.162,0),(.592,.324,.023),'ffe7c0',.008,FABRIC,lod=1)
                    for i in range(5):
                        m.box(((i-2)*.111,-.155,.011),(.052,.302,.009),CLAY,.003,FABRIC,lod=1)
                    for k in range(13):
                        m.rod(((k-6)*.045,-.31,0),((k-6)*.045,-.389,.011),.009,COTTON,FABRIC,6,lod=2)
            for k in range(5):
                m.box(((k-2)*.111,h+.011,0),(.052,.012,d),CLAY,.003,FABRIC,lod=2)

def speaker(m):
    with dye(m):
        m.box((0,.577,-.034),(.59,1.147,.508),'784832',.053,WOOD)
        m.box((0,.582,.204),(.548,1.084,.073),PECAN,.031,WOOD)
    m.box((0,.579,.224),(.517,1.041,.055),TAR,.021,RUBBER)
    m.box((0,.051,-.012),(.576,.102,.514),JET,.023,RUBBER)
    for y,r in [(.36,.219),(.814,.135)]:
        with m.at((0,y,.259),rx(pi/2)):
            m.cyl(O,r,.039,'53606b',STEEL,n=24,rim=.006)
            m.ring((0,.023,0),r*.885,r*.094,'2d323f',RUBBER,n=24)
            m.lathe(O,[(.019,r*.82),(.022,r*.74),(.024,r*.4),(.043,r*.309),(.049,.011)],
                    '415361',RUBBER,n=22)
            m.ring((0,.023,0),r*.958,.006,BRONZE,BRASS,n=24,lod=1)
            for k in range(6):
                m.cyl(circle(k*tau/6)*r*.91+Y*.033,.007,.007,SILVER,STEEL,n=6,lod=2)
    m.box((0,1.027,.256),(.183,.058,.011),BRONZE,.004,BRASS,lod=1)
    for x in BOTH:
        m.box((x*.066,1.028,.265),(.019,.026,.008),TAR,.003,lod=2)
        m.cyl((x*.123,.638,-.294),.049,.033,CLAY if x<0 else JET,RUBBER,rx(pi/2),12,1)

def writer(m):
    with dye(m):
        m.box((0,.093,.006),(.738,.17,.654),TEAL,.045)
        m.box((0,.194,-.161),(.71,.227,.324),MINT,.047)
        for s in BOTH:
            m.box((s*.337,.161,.142),(.066,.135,.331),MINT,.019,PAINT,rx(.202),1)
    m.box((0,.164,.139),(.632,.043,.367),NAVY,.014,STEEL,rx(.155))
    m.cyl((0,.344,-.207),.067,.679,TAR,RUBBER,rz(pi/2),22)
    m.box((0,.368,-.216),(.422,.164,.012),IVORY,.004,PAINT,rx(-.246),1)
    for j in range(3):
        m.box((-.037,.423+j*.017,-.213-.004*j),(.235-.043*j,.004,.007),IRON,.001,PAINT,rx(-.246),2)
    for s in BOTH:
        m.cyl((s*.359,.351,-.211),.052,.045,JET,RUBBER,rz(pi/2),14,1,rim=.006)
        m.cyl((s*.198,.312,-.13),.085,.021,IRON,STEEL,n=18,lod=1)
        m.cyl((s*.198,.326,-.13),.043,.012,SILVER,STEEL,n=10,lod=2)
    m.box((0,.187,.283),(.333,.036,.047),COTTON,.011)
    for row in range(3):
        with m.at((.012*(row-1),.209+.015*row,.207-.077*row),rx(.193),1):
            for j in range(9):
                x = (j-4)*.066
                m.cyl((x,0,0),.028,.046,IRON,STEEL,n=10)
                m.cyl((x,.026,0),.024,.011,COTTON if j<8 else CORAL,PAINT,n=10)
                m.box((x,.032,0),(.009,.003,.012),IRON,.001,lod=2)
    m.rod((-.313,.35,-.223),(-.348,.371,-.046),.012,BRONZE,BRASS,lod=1)
    m.box((-.335,.371,-.039),(.083,.032,.032),WALNUT,.011,WOOD,lod=1)

def dial(m,p,r=.058,col=IVORY):
    with m.at(p,rx(pi/2)):
        m.cyl(O,r,.036,IRON,STEEL,n=20)
        m.cyl((0,.023,0),r*.864,.042,col,PAINT,n=18,rim=.008)
        m.box((0,.047,-r*.469),(.009,.005,r*.469),TAR,.002,lod=2)
        for j in (-1,1):
            m.cyl((j*r*.668,.018,-r*.52),.006,.008,HONEY,BRASS,n=6,lod=2)

def stand(m,w,d):
    m.box((0,.087,-.026),(w-.058,.101,d-.107),IRON,.021,STEEL)
    for x in BOTH:
        for z in BOTH:
            m.cyl((x*(w*.5-.085),.034,z*(d*.5-.109)),.052,.067,TAR,RUBBER,n=12,lod=1)

def cooler(m):
    stand(m,1.16,1.07)
    with dye(m):
        m.box((0,1.062,-.094),(1.16,1.98,.884),'78ac9f',.083)
        m.box((0,.743,.348),(1.144,1.326,.197),'9acebb',.092)
        m.box((0,1.748,.348),(1.144,.635,.197),'a6d6c7',.092)
    m.box((0,1.084,.323),(1.103,1.904,.086),'446059',.034,RUBBER,lod=1)
    for y,h in [(.974,.576),(1.682,.347)]:
        with m.at((-.385,y,.45),lod=1):
            m.box((0,0,-.009),(.113,h+.064,.024),'679a8a',.011)
            for k in BOTH:
                m.cyl((0,k*h*.5,.017),.041,.061,SILVER,STEEL,rx(pi/2),14)
            m.cyl((0,0,.062),.034,h+.071,IVORY,PAINT,n=16,rim=.018)
            m.cyl((0,-h*.34,.062),.035,.014,BRONZE,BRASS,n=16,lod=2)
    for j in range(3):
        with m.at((.19+j*.068,1.67+j*.094,.454),rz(.127*(j-1)),2):
            if j==0:
                m.box((0,-.105,0),(.218,.254,.019),IVORY,.009)
                m.box((0,-.077,.009),(.176,.152,.011),LAKE,.004)
                m.cyl((-.045,-.049,.014),.023,.009,GOLD,PAINT,rx(pi/2),12)
                m.sheet([(-.081,-.152,.022),(.071,-.152,.022),(.016,-.067,.022)],FERN,normal=Z)
            m.egg((0,0,.024),(.039,.039,.026),[CORAL,HONEY,TEAL][j],STEEL,n=12,rings=6)
    for j in range(4):
        m.box((0,.198+j*.062,-.538),(.774,.029,.018),IRON,.007,STEEL,lod=2)

def oven(m):
    stand(m,.97,.84)
    with dye(m):
        m.box((0,.517,-.052),(.967,.859,.728),'bbcfc4',.053)
        m.box((0,.766,.311),(.952,.163,.1),'ccdbcf',.027)
        m.box((0,.401,.302),(.928,.537,.089),'bfcec5',.029)
    m.box((0,.919,-.032),(.971,.066,.749),IRON,.013,STEEL)
    m.box((0,.369,.348),(.808,.357,.042),JET,.019,RUBBER)
    m.box((0,.376,.367),(.737,.308,.029),JADE_GLASS,.014,DARK_GLASS)
    m.box((0,.336,.383),(.623,.012,.011),IRON,.003,STEEL,lod=2)
    pull(m,(0,.607,.362),.723)
    for j in range(4):
        dial(m,((j-1.5)*.216,.77,.358),.052,IVORY if j<3 else RUST)
        with m.at(((j%2-.5)*.476,.964,(j//2-.5)*.359-.019)):
            m.cyl(O,.139,.028,TAR,STEEL,n=22)
            m.cyl((0,.03,0),.081,.044,BRONZE,BRASS,n=16,lod=1)
            m.ring((0,.048,0),.111,.015,SILVER,STEEL,n=20,lod=1)
            for k in range(4):
                with m.at(O,pi*k*.5,1):
                    m.box((.122,.051,0),(.106,.067,.026),JET,.011,STEEL)

def washing(m):
    stand(m,1.11,1.05)
    with dye(m):
        m.box((0,.58,-.061),(1.11,1.031,.912),'9eb9bf',.062)
        m.box((0,1.093,-.05),(1.109,.075,.907),'d3e3dc',.026)
        m.box((0,.956,.38),(1.036,.177,.087),'c7d9d5',.023)
    m.box((-.302,.951,.43),(.314,.116,.025),CREAM,.011)
    m.box((-.302,.979,.445),(.251,.036,.014),SILVER,.011,STEEL,lod=1)
    dial(m,(-.021,.963,.439),.074)
    m.box((.276,.951,.427),(.347,.123,.019),NAVY,.008,DARK_GLASS,lod=1)
    for k in range(5):
        m.box((.179+.048*k,.94,.441),(.026,.016,.008),GOLD if k==3 else MINT,.003,LAMP,lod=2)
    with m.at((0,.477,.394),rx(pi/2)):
        for j,(r,c,mat) in enumerate([(.359,IRON,STEEL),(.337,COTTON,PAINT),(.288,'495763',RUBBER),(.255,'235974',DARK_GLASS)]):
            m.cyl((0,j*.024,0),r,.051,c,mat,n=32,rim=.014)
        m.ring((0,.086,0),.313,.018,SILVER,STEEL,n=32,lod=1)
        m.egg((0,.086,0),(.239,.048,.239),'2f516c',DARK_GLASS,n=32,rings=9,lod=1)
        m.box((.317,.087,0),(.081,.064,.132),CREAM,.029,lod=1)

def armoire(m):
    legs(m,1.653,.634,.178,.081)
    with dye(m):
        m.box((0,1.082,-.047),(1.831,1.952,.799),'8b573f',.06,WOOD)
        m.box((0,2.039,-.012),(1.91,.102,.917),'b77b4e',.035,WOOD)
        m.box((0,.157,-.022),(1.891,.089,.883),TIMBER,.017,WOOD)
    for s in BOTH:
        with m.at((s*.438,1.095,.368)):
            with dye(m):
                m.box(O,(.854,1.737,.098),'bd8254',.039,WOOD)
                m.box((0,-.106,.041),(.67,1.354,.048),'a86945',.023,WOOD,lod=1)
                m.cyl((0,.489,.042),.334,.053,'a86945',WOOD,rx(pi/2),28,1)
            m.tube([(-.349,-.777,.062),(-.349,.489,.062)]+
                   [(.349*cos(pi*i/12),.489+.349*sin(pi*i/12),.062) for i in range(11,-1,-1)]+
                   [(.349,-.777,.062)],.013,MAPLE,WOOD,n=7,lod=1,closed=True)
            m.cyl((-s*.28,.0,.083),.051,.041,BRONZE,BRASS,rx(pi/2),14,1)
            m.egg((-s*.28,0,.105),(.042,.042,.039),GOLD,BRASS,n=12,rings=6,lod=1)
            for k in range(5):
                m.box(((k-2)*.131,-.098,.066),(.025,1.236,.012),'936144',.005,WOOD,lod=2)
            blossom(m,(0,.584,.069),.119,'e9bd72')

def quilt(m):
    legs(m,2.091,.966,.287,.066)
    with dye(m):
        m.box((0,.268,0),(2.31,.216,1.121),PECAN,.048,WOOD)
        m.box((1.1,.579,0),(.136,.688,1.152),'bf736a',.062,WOOD)
        m.box((-1.104,.345,0),(.113,.412,1.153),'d28872',.046,WOOD)
    pillow(m,(-.009,.461,0),(2.17,.253,1.134),IVORY,0,.36,MAPLE)
    pillow(m,(.736,.716,0),(.565,.263,.935),'ffefc0',rz(.179),.5,COTTON)
    with dye(m):
        pillow(m,(-.279,.607,0),(1.556,.218,1.172),'e6967c',0,.345,'ffd5b6')
        for i in range(4):
            for j in range(3):
                with m.at(((i-1.5)*.349-.284,.698,(j-1)*.342),lod=1):
                    m.egg(O,(.202,.034,.204),'e88678' if (i+j)%2 else 'e79887',FABRIC,n=13,rings=6)
    for i in range(3):
        for j in BOTH:
            m.egg(((i-1)*.349-.284,.721,.176*j),(.027,.009,.027),CREAM,FABRIC,lod=2)
    pillow(m,(.398,.673,0),(.162,.122,1.082),COTTON,rz(.045),.422)

def fig(m):
    with dye(m):
        m.lathe(O,[(.0,.198),(.023,.219),(.082,.228),(.113,.219),(.429,.296),(.451,.321),(.517,.326),(.535,.315)],
                'c76847',PAINT,n=28)
    m.cyl((0,.53,0),.291,.036,'583d2d',STONE,n=24)
    m.ring((0,.484,0),.323,.011,IVORY,PAINT,n=28,lod=1)
    m.ring((0,.22,0),.249,.008,BRONZE,BRASS,n=28,lod=2)
    for j in range(9):
        with m.at(O,j*2.398):
            tip = 1.28-j*.059
            lean = .098+.032*j
            p = Vector((lean,tip,0))
            start = Vector((.009,.534,0))
            m.rod(start,p.lerp(start,.4),.012,MOSS,LEAF,n=7,end=.007)
            mid = p.lerp(start,.4)
            rows = []
            for i in range(9):
                t = i/8
                v = mid.lerp(p,t)+Vector((-.019*sin(t*pi),.08*sin(t*pi),-.023*sin(t*pi)))
                if i: m.rod(base,v,.005,'c0d080',LEAF,n=5,lod=2)
                base = v
                r = .004+.109*sin(pi*t)**.681
                both = []
                for k in (-1,0,1):
                    here = v+Vector((r*.17*abs(k),-.041*abs(k)*sin(pi*t),r*k))
                    both.append(m.vert(here,(-.61,.74,k*.292),[FERN,SPRUCE,MOSS][j%3] if k else '80ac59',LEAF))
                if i:
                    for k in range(2):
                        m.face([rows[-1][k],rows[-1][k+1],both[k+1],both[k]])
                rows.append(both)

def luggage(m):
    with dye(m):
        m.box((0,.525,0),(.887,.886,.547),'c57651',.111,FABRIC)
        for s in BOTH:
            m.box((0,.531,.234*s),(.815,.803,.091),'da8761',.043,FABRIC)
    for s in BOTH:
        m.box((s*.249,.523,0),(.058,.896,.574),COTTON,.024,FABRIC,lod=1)
        m.box((s*.249,.602,.291),(.085,.101,.033),BRONZE,.011,BRASS,lod=1)
        m.box((s*.249,.602,.309),(.049,.06,.012),WALNUT,.004,WOOD,lod=2)
        m.box((s*.263,.972,0),(.092,.078,.094),BRONZE,.013,BRASS,lod=1)
        m.cyl((s*.296,.084,0),.084,.106,JET,RUBBER,rz(pi/2),16,rim=.011)
        m.cyl((s*.296,.084,0),.037,.116,SILVER,STEEL,rz(pi/2),12,lod=2)
        for y in (.175,.882):
            m.egg((s*.368,y,.23),(.074,.078,.058),PECAN,WOOD,n=12,rings=6,lod=1)
            m.cyl((s*.36,y,.288),.016,.016,GOLD,BRASS,rx(pi/2),8,2)
    m.tube([(-.141,.926,0),(-.14,1.031,0),(-.105,1.066,0),(.105,1.066,0),
            (.14,1.031,0),(.141,.926,0)],.033,PECAN,WOOD,n=10)
    m.ring((0,.69,.283),.113,.011,IVORY,PAINT,rx(pi/2),18,1)
    m.cyl((0,.69,.288),.103,.023,TEAL,PAINT,rx(pi/2),18,1)
    blossom(m,(0,.69,.305),.073,IVORY)
    with m.at((-.082,.935,.291),rz(-.116),1):
        m.box(O,(.121,.189,.031),'f9bb64',.011)
        m.box((0,-.021,.019),(.082,.088,.017),IVORY,.004,lod=2)

def parcels(m,kind):
    if kind==22:
        m.box((0,.481,0),(.89,.887,.891),WALNUT,.038,WOOD)
        for s in BOTH:
            for z in BOTH:
                m.box((s*.418,.484,z*.418),(.116,.95,.119),OAK,.018,WOOD)
            m.box((s*.271,.485,0),(.068,.978,.992),IRON,.024,STEEL,lod=1)
            for t in BOTH:
                m.box((s*.268,.449,t*.499),(.106,.136,.026),BRONZE,.009,BRASS,lod=1)
                for y in (.414,.486):
                    m.cyl((s*.269,y,t*.516),.018,.023,GOLD,BRASS,rx(pi/2),10,2)
        for i in range(4):
            with m.at(O,i*pi/2):
                for j in range(5):
                    m.box((0,.146+.169*j,.444),(.847,.162,.047),[TIMBER,'ca915f',OAK][j%3],.012,WOOD,lod=1)
                for y in [.056,.912]:
                    m.box((0,y,.458),(.94,.096,.064),PECAN,.016,WOOD)
                if i%2:
                    pull(m,(0,.643,.479),.252)
        for i in range(5):
            m.box((0,.938,(i-2)*.181),(.842,.048,.176),TIMBER if i%2 else OAK,.009,WOOD,lod=1)
        return
    red = kind==21
    m.box((0,.467,0),(.95,.932,.943),'bc8053' if red else 'd39b62',.042,FABRIC)
    for s in BOTH:
        m.box((s*.234,.932,0),(.462,.031,.938),'daa26e' if red else 'e9b477',.014,FABRIC)
        m.box((s*.469,.671,0),(.018,.083,.256),PECAN,.007,WOOD,lod=1)
        m.box((s*.481,.678,0),(.011,.059,.221),TAR,.004,FABRIC,lod=1)
    m.box((0,.48,0),(.127,.962,.964),COTTON if red else 'e7c18b',.011,FABRIC)
    with m.at((-.242,.608,.48),rz(.049 if red else -.063)):
        m.box(O,(.261,.307,.014),IVORY,.006,FABRIC,lod=1)
        if red:
            m.box((0,0,.011),(.23,.277,.009),BERRY,.004,lod=1)
            m.box((0,-.046,.017),(.018,.116,.005),IVORY,.002,lod=2)
            m.box((0,-.1,.017),(.104,.013,.005),IVORY,.003,lod=2)
            m.sheet([(-.081,.096,.019),(.081,.096,.019),(.044,-.018,.019),(-.044,-.018,.019)],IVORY,normal=Z,lod=1)
        else:
            for k in range(3):
                m.box((-.014,.091-.049*k,.01),(.194 if k==0 else .155,.014,.011),NAVY,.003,lod=2)
            for k in range(12):
                m.box(((k-5.5)*.016,-.081,.01),(.006+.005*(k%2),.073,.009),TAR,.002,lod=2)
    for j in BOTH:
        with m.at((.247+j*.059,.225,.478),lod=1):
            m.box(O,(.028,.142,.011),PECAN,.003)
            m.sheet([(-.057,.039,.009),(.057,.039,.009),(0,.123,.009)],PECAN,normal=Z)
    m.box((.25,.667,.477),(.241,.037,.013),RUST if red else TEAL,.003,lod=2)

def models():
    for idx,(key,name,w,h,d) in enumerate(PIECES):
        m = Model('carry_'+key,name,'moving')
        if idx in (0,2): lounge(m,idx==2)
        if idx in (1,7,17): cabinetry(m,idx,w,h,d)
        if idx==3: night_lamp(m)
        if idx in (4,5,10,14): tables(m,idx,w,h,d)
        if idx==6: ledge(m)
        if idx==8: speaker(m)
        if idx==9: writer(m)
        if idx==11: cooler(m)
        if idx==12: oven(m)
        if idx==13: washing(m)
        if idx==15: armoire(m)
        if idx==16: quilt(m)
        if idx==18: fig(m)
        if idx==19: luggage(m)
        if idx>=20: parcels(m,idx)
        yield fit(m,(w,h,d))
