"""Market booths and tabletop models use a local worktop at y = 1.04."""
from math import tan
from mesh import *
from trees import leaf
from garden import pot, stalk
from houses import shade, shade_plane

def panels(m,w,d,h,c):
    m.box((0,h*.5-.035,0),(w-.082,h-.07,d-.084),c,.038,WOOD)
    for s in (-1,1):
        m.box((0,h*.5+s*h*.371,d*.5), (w,.094,.087),IVORY,.014,WOOD,lod=1)
        for t in (-1,1):
            m.box(((w/2-.07)*s,h*.5,t*(d/2-.046)),(.108,h-.066,.11),CREAM,.014,WOOD)
    for i in range(14):
        m.box(((i-6.5)*w/14,h*.5,d*.5-.035),(w/14-.021,h*.704,.064),tone(c,.94+.107*sin(i)),.014,WOOD,lod=1)
    m.box((0,h-.062,0),(w+.079,.124,d+.125),OAK,.028,WOOD)

def counter(m,w,d,h,c):
    panels(m,w-.164,d-.18,1.04,c)
    # Shorten the front posts and pitch the plywood backing to stay
    # underneath the striped fabric, including at the lower front edge.
    ridge,slope,hem = shade_plane(h-.346,d)
    for s in (-1,1):
        for sign in (-1,1):
            x = (w*.5-.177)*s
            z = (d*.5-.239)*sign
            top = ridge-z*tan(slope)-.117
            m.box((x,(top+.931)*.5,z),(.083,top-.931,.086),TIMBER,.017,WOOD)
            m.rail((x,top-.325,z),(x-s*.341,top-.01,z),.071,.091,TIMBER,lod=1)
    m.box((0,ridge-.094,0),(w-.154,.107,(d-.184)/cos(slope)),WALNUT,.024,WOOD,rx(slope))
    with m.at((0,0,-d/2)):
        shade(m,w,h-.346,c,True,d,wall_braces=False)
    # Pendant lamps sit below the valance and touch the supporting beam.
    m.box((0,hem-.162,d*.5-.153),(w-.213,.086,.072),OAK,.012,WOOD,lod=1)
    for j in range(8):
        x = (j-3.5)*(w-.283)/8
        m.cyl((x,hem-.214,d*.5-.153),.039,.065,BRONZE,BRASS,lod=2)
        m.bead((x,hem-.274,d*.5-.153),.061,'ffe7a2',LAMP,1)

def bread(m,p,angle=0):
    with m.at(p,angle):
        m.egg(O,(.24,.103,.116),'d58c37',PAINT,n=11,rings=6,gradient=.184)
        for i in (-1,0,1):
            m.egg((i*.111,.089-.01*abs(i),0),(.019,.017,.07),'ffe3aa',PAINT,rot(.327),8,4,2)

def wagonwheel(m,p,r):
    with m.at(p,rz(pi/2)):
        m.ring(O,r*.894,r*.103,IRON,RUBBER,n=22)
        m.ring(O,r*.794,r*.061,OAK,WOOD,n=22,lod=1)
        m.cyl(O,r*.181,r*.48,BRONZE,BRASS,n=12)
        # Each opposite pair runs through the hub with no interior caps.
        for j in range(4):
            end = circle(j*pi/4)*r*.796
            m.rod(-end,end,.023,OAK,WOOD,lod=1)

def kiosk_models():
    m = Model('toast_stall','토스트 노점','merchants')
    counter(m,3.,2.097,2.71,'c35339')
    for i in range(3):
        m.box((i*.616-.618,1.079,.414),(.571,.074,.686),CREAM,.024,PAINT,lod=1)
        for j in range(2):
            with m.at(((i-1)*.605,1.136,.236+j*.353),.148*(i-1)):
                for k,c in enumerate([OAK,FERN,'ea6847','fabb3a','efb863']):
                    m.box((0,.028*k,0),(.264+.028*sin(k),.035,.232),c,.014,lod=1)
    yield m
    m = Model('petal_cart','장미꽃 수레','merchants')
    with m.at((0,.418,0)):
        panels(m,2.08,1.287,.623,'d98778')
    m.rod((-1.141,.442,0),(1.141,.442,0),.052,IRON,STEEL)
    center,slope,hem = shade_plane(2.337,1.396)
    back = center+(.506-.009)*tan(slope)-.071
    front = center-(.628+.009)*tan(slope)-.071
    for s in (-1,1):
        wagonwheel(m,(s*1.167,.442,0),.448)
        x = s*.906
        m.rod((x,.937,-.506),(x,back+.038,-.506),.055,BRONZE,BRASS)
        m.rod((x,back,-.506),(x,front,.628),.052,OAK,WOOD)
        m.rod((x,back-.473,-.506),(x,front,.576),.033,BRONZE,BRASS,lod=1)
    m.rod((-.97,front,.628),(.97,front,.628),.041,BRONZE,BRASS,lod=1)
    with m.at((0,0,-.707)):
        shade(m,2.414,2.337,PINK,True,1.396,wall_braces=False)
    for i in (-1,0,1):
        with m.at((i*.579,1.049,.0)):
            pot(m,.261,.282,IVORY)
            for j in range(5):
                stalk(m,circle(j*2.4)*.183+Y*.27,.401+.088*cos(j),[BERRY,'ffc262',PINK][i+1],'rose')
    yield m
    m = Model('cafe_bar','초록 지붕 야외 카페','merchants')
    panels(m,4.723,3.034,1.04,'398373')
    m.box((0,1.987,-1.401),(4.684,2.38,.157),TIMBER,.024,WOOD)
    for s in (-1,1):
        for side in (-1,1):
            m.box((2.238*s,1.626,1.35*side),(.174,3.157,.174),TEAL,.022,WOOD)
        m.box((0,3.486,.849*s),(5.019,.17,1.861),TEAL,.047,ROOF,rx(.364*s))
        m.box((0,3.152,s*1.666),(5.077,.126,.133),IVORY,.019,WOOD)
        for i in range(12):
            m.box(((i-5.5)*.401,3.551,s*.86),(.058,.072,1.83),tone(TEAL,1.24),.014,ROOF,rx(.364*s),1)
        with m.at((s*1.095,2.042,-1.25)):
            m.box(O,(1.842,1.432,.113),OAK,.031,WOOD)
            m.box((0,0,.06),(1.712,1.306,.044),'254c41',.013)
            for j in (-1,1):
                m.box((0,j*.549,.093),(1.495,.019,.012),HONEY,.004,lod=1)
                for side in (-1,1):
                    m.cyl((.746*side,.549*j,.093),.033,.02,IVORY,PAINT,rx(pi/2),n=8,lod=2)
        m.rod((s*1.34,2.534,.32),(s*1.34,3.236,.32),.018,IRON,STEEL,lod=1)
        m.cyl((s*1.34,2.437,.32),.201,.233,BRONZE,BRASS,top=.086)
        m.bead((s*1.34,2.33,.32),.112,'ffe190',LAMP,1,10)
    yield m
    m = Model('milk_ice','아이스크림 가게','merchants')
    counter(m,2.635,2.138,2.772,'cf7c87')
    m.cyl((0,2.831,0),.096,.626,OAK,WOOD,n=14,top=.283)
    for i in range(3):
        m.egg(((i-1)*.206,3.178+.216*(i%2),0),(.256,.234,.217),[CREAM,PINK,JADE][i],n=11,rings=6)
    for i in range(4):
        m.cyl(((i-1.5)*.411,1.186,.529),.176,.276,SILVER,STEEL,n=12,lod=1,rim=.044)
        m.egg(((i-1.5)*.411,1.307,.529),(.156,.147,.156),[PINK,CREAM,JADE,TIMBER][i],n=8,rings=4,lod=1)
    yield m
    m = Model('arcade','별밤 오락실','merchants')
    counter(m,2.99,2.074,2.831,'82527d')
    for j in (-1,0,1):
        with m.at((j*.711,1.041,.237)):
            m.box((0,.453,0),(.612,.904,.544),[BERRY,'4b85ad','e69e3c'][j+1],.066,STEEL)
            m.box((0,.521,.284),(.561,.51,.067),NAVY,.031,RUBBER)
            m.box((0,.521,.326),(.489,.412,.019),'394671',.008,DARK_GLASS,lod=1)
            for k in range(5):
                m.bead(((k-2)*.078,.441+abs(sin(k))*.167,.349),.029,[PINK,HONEY,LAKE,FERN,WHITE][k],LAMP,1)
            m.box((0,.172,.329),(.583,.149,.36),TEAL,.029,STEEL,lod=1)
            m.rod((-.174,.243,.42),(-.174,.323,.42),.021,IRON,STEEL,lod=1)
            m.bead((-.174,.333,.42),.049,BERRY,lod=1)
            for k in range(2): m.bead((.079+k*.116,.253,.426),.044,HONEY,lod=1)
    yield m

def models():
    yield from kiosk_models()
    m = Model('bread_bin','갓 구운 빵 바구니','merchants')
    m.lathe(O,[(0,.245),(.04,.31),(.215,.389)],OAK,WOOD,n=18,depth=.644)
    for j in range(5):
        y=.035*j+.055
        r=.313+(y-.04)*.451
        m.tube([(r*cos(i*pi/14),y,r*.644*sin(i*pi/14)) for i in range(28)],.009,TIMBER,WOOD,5,1,True)
    for i in range(11):
        a=tau*i/11
        m.tube([(.254*cos(a),.017,.165*sin(a)),(.317*cos(a),.042,.206*sin(a)),
                (.4*cos(a),.218,.259*sin(a))],.008,'e4b578',WOOD,5,2)
    m.tube([(.392*cos(i*pi/14),.216,.253*sin(i*pi/14)) for i in range(28)],.016,'b57543',WOOD,6,1,True)
    for i in (-1,0,1):
        bread(m, (.219*i,.264,.013*cos(i)),pi*.5)
    for j in (-1,1):
        bread(m,(.113*j,.398,0),pi*.516)
    yield m
    m = Model('honey_crate','꿀단지 세트','merchants')
    m.box((0,.035,0),(.734,.07,.477),OAK,.014,WOOD)
    for s in (-1,1):
        m.box((s*.344,.111,0),(.041,.185,.468),TIMBER,.009,WOOD)
        for i in range(3):
            p = Vector(((i-1)*.199,.064,s*.114))
            m.lathe(p,[(0,.061),(.022,.086),(.172,.091),(.205,.075),(.227,.062)],'e68227',PAINT,n=10)
            m.cyl(p+Y*.24,.079,.051,BRONZE,BRASS,n=9,lod=1,rim=.009)
            m.cyl(p+Y*.107,.093,.087,CREAM,FABRIC,n=10,lod=1)
            m.bead(p+Y*.11+Z*s*.094,.029,'c96520',PAINT,2)
    yield m
    m = Model('chalkboard','메뉴 입간판','merchants')
    for s in (-1,1):
        with m.at((0,.618,s*.158),rx(-s*.231)):
            m.box(O,(.683,1.017,.079),'305549',.014,PAINT)
            for side in (-1,1):
                m.box((.346*side,-.049,0),(.064,1.235,.088),TIMBER,.013,WOOD)
                m.box((0,.479*side,0),(.72,.077,.101),OAK,.013,WOOD)
            m.ring((0,.226,.043*s),.115,.014,HONEY,PAINT,rx(pi/2),18,1)
            for j in range(4):
                m.box((-.059,.006-.093*j,s*.043),(.337-.075*cos(j),.021,.011),IVORY,.003,lod=1)
                m.box((.215,.006-.093*j,s*.043),(.069,.021,.011),HONEY,.003,lod=1)
    yield m
    m = Model('fruit_crate','사과 궤짝','merchants')
    m.box((0,.045,0),(.79,.083,.528),TIMBER,.018,WOOD)
    for s in (-1,1):
        for j in range(2):
            m.box((0,.145+j*.102,.25*s),(.795,.083,.043),OAK,.008,WOOD)
            m.box((.379*s,.145+j*.102,0),(.045,.083,.468),OAK,.008,WOOD)
        for i in range(4):
            p = Vector(((i-1.5)*.172,.229,s*.107))
            m.egg(p,(.091,.095,.096),tone(BERRY,1.+.171*cos(i+s)),FLOWER,n=9,rings=5,gradient=.284)
            leaf(m,p+Y*.086,p+Y*.137+X*.081,.035,MOSS,Y,1)
    yield m
    m = Model('coffee_press','에스프레소 머신','merchants')
    m.box((0,.24,-.101),(.657,.46,.237),TEAL,.043,STEEL)
    m.box((0,.086,0),(.703,.143,.516),SILVER,.031,STEEL)
    m.box((0,.468,0),(.729,.215,.461),BERRY,.057,STEEL)
    for s in (-1,1):
        p = Vector((s*.158,.345,.093))
        m.cyl(p,.084,.102,IRON,STEEL,lod=1)
        m.rod(p,p+Vector((.066,.0,.252)),.027,JET,RUBBER,lod=1)
        m.cyl(p+Y*.119+Z*.139,.064,.021,CREAM,PAINT,rx(pi/2),14,1)
        m.rod(p+Y*.122+Z*.159,p+Y*.157+Z*.159+X*s*.024,.007,JET,lod=2)
        m.cyl(p-Y*.124,.068,.118,IVORY,n=10,lod=1)
        m.ring(p-Y*.124+X*s*.081,.034,.009,IVORY,PAINT,rx(pi/2),10,2)
    yield m
    m = Model('cake_stand','딸기 케이크 받침','merchants')
    m.lathe(O,[(0,.151),(.023,.156),(.074,.052),(.135,.056),(.171,.226),(.193,.254)],IVORY,n=18)
    m.cyl(Y*.273,.211,.166,'dc9948',n=18,rim=.014)
    m.cyl(Y*.356,.221,.072,IVORY,n=18,rim=.014)
    m.cyl(Y*.272,.213,.031,'ffbbbf',n=18,lod=1)
    for j in range(8):
        p = circle(j*pi/4)*.151+Y*.425
        m.egg(p,(.043,.055,.044),BERRY,FLOWER,n=7,rings=4,lod=1)
        m.bead(p+Y*.043,.019,FERN,LEAF,2)
    yield m
    m = Model('milk_can','법랑 우유통','merchants')
    m.lathe(O,[(0,.243),(.055,.258),(.119,.239),(.647,.237),(.762,.149),(.827,.147),
               (.852,.174),(.891,.17)],SILVER,STEEL,n=18)
    for y in (.083,.129,.62,.849):
        m.ring(Y*y,.24 if y<.8 else .166,.015,IRON,STEEL,n=18,lod=1)
    m.tube([(-.154,.739,0),(-.177,.821,.111),(-.151,.902,.216),(.151,.902,.216),(.177,.821,.111),(.154,.739,0)],.016,BRONZE,BRASS,lod=1)
    yield m
    m = Model('flower_pail','안개꽃 양철통','merchants')
    m.cyl((0,.16,0),.143,.319,LAKE,STEEL,top=.197)
    m.ring(Y*.308,.194,.017,SILVER,STEEL,n=16)
    for j in range(9):
        stalk(m,circle(j*2.4)*.121+Y*.251,.347+.113*sin(j),'f9f2e8','aster')
    yield m
    m = Model('cash_box','황동 금전등록기','merchants')
    m.box((0,.081,0),(.502,.162,.413),WALNUT,.026,WOOD)
    m.box((0,.199,0),(.481,.169,.386),BRONZE,.055,BRASS,rx(.279))
    m.box((0,.329,-.126),(.394,.201,.164),BRONZE,.042,BRASS)
    m.box((0,.367,-.037),(.292,.087,.027),JET,.008)
    for k in range(5):
        for j in range(3):
            m.cyl(((k-2)*.071,.232+.021*j,.147-.075*j),.023,.072,IVORY,PAINT,n=7,lod=1)
    m.bead((0,.107,.223),.042,GOLD,BRASS)
    yield m
    m = Model('hanging_board','철제 돌출 간판','merchants')
    m.box((0,.046,.356),(.082,.073,.712),NAVY,.016,STEEL)
    m.ring((0,-.11,.19),.148,.022,IRON,STEEL,rz(pi/2),20,1)
    for k in [.19,.589]:
        m.rod((0,0,k),(0,-.237,k),.018,GOLD,BRASS,lod=1)
    m.box((0,-.391,.394),(.083,.476,.674),WALNUT,.039,WOOD)
    for s in (-1,1):
        m.box((s*.049,-.39,.394),(.047,.412,.608),TEAL,.021,WOOD)
        for j in range(3):
            m.egg((s*.081,-.392,.211+j*.184),(.026,.124,.043),CREAM,PAINT,rx(.341),8,4,1)
    yield m
