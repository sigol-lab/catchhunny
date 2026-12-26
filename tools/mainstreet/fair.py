"""Hand-built fairground rides. Each moving mesh uses its physical hinge as origin."""
from mesh import *

PALETTE = [BERRY, '169494', 'fac33b', '697cb4', 'ec7655', '4eab86']


def item(name, label):
    return Model(name, label, 'fair')


def booth(m, p, tint, height):
    with m.at(p):
        m.cyl((0,height*.5,0),.092,height,tint,WOOD,n=12)
        for y,r,d,c in [(.171,.168,.324,IRON),(.367,.124,.076,GOLD),(height-.132,.122,.099,GOLD)]:
            m.cyl((0,y,0),r,d,c,BRASS,n=12,rim=.012)
        m.bead((0,height+.058,0),.123,GOLD,BRASS,0)


def spoked_wheel():
    m = item("pier_frame","대관람차 받침과 승강장")
    m.box((0,.24,0),(3.49,.48,3.1),TEAL,.111)
    for i in range(13):
        m.box(((i-6)*.262,.507,0),(.255,.087,3.08),OAK,.011,WOOD,lod=1)
    for side in (-1,1):
        for j in (-1,1):
            x = side*1.466
            a = Vector((x,.47,j*1.308))
            b = Vector((0,7.71,.27+j*.986))
            m.rod(a,b,.19,CREAM,n=14,end=.145)
            m.rod(a,a.lerp(b,.318),.207,TEAL,n=14,end=.194)
            m.rod(a.lerp(b,.318),a.lerp(b,.371),.198,GOLD,BRASS,n=14)
            m.box((x,.608,j*1.308),(.483,.238,.43),IRON,.045,STEEL)
        m.rail((side*1.28,1.237,-1.33),(side*1.28,1.237,1.28),.126,.151,RUST,STEEL,1)
    m.rod((0,7.71,-.87),(0,7.71,1.44),.385,IRON,STEEL,n=20)
    for j in (-1,1):
        m.cyl((0,7.71,.27+j*1.187),.512,.125,TEAL,PAINT,rx(pi/2),24,rim=.04)
        m.cyl((0,7.71,.27+j*1.258),.289,.07,HONEY,BRASS,rx(pi/2),24,rim=.028)
    yield m

    m = item("sun_wheel","대관람차 이중 림과 조명")
    for side in (-1,1):
        z = side*.686
        for r,w,c in [(5.76,.084,RUST),(5.433,.062,CREAM),(1.217,.061,HONEY)]:
            m.ring((0,0,z),r,w,c,PAINT,rx(pi/2),72,0,8)
        for k in range(12):
            with m.at((0,0,z),rz(tau*k/12)):
                m.rod((0,.33,0),(0,5.76,0),.066,CREAM,n=8)
                for s in (-1,1):
                    m.rod((.54*s,1.093,0),(0,5.43,0),.036,HONEY,n=6,lod=1)
                    m.rod((0,5.4,0),(.741*s,5.707,0),.052,TEAL,n=6,lod=1)
                for j in range(5):
                    a = tau*j/60
                    m.bead((5.751*sin(a),5.751*cos(a),side*.086),.079,'ffda8a' if j else 'fa9e5d',LAMP,1)
    for k in range(12):
        with m.at(O,rz(tau*k/12)):
            m.rod((0,5.76,-.754),(0,5.76,.754),.089,BRONZE,STEEL,n=10)
            m.cyl((0,5.76,.756),.133,.07,GOLD,BRASS,rx(pi/2),10,1)
    yield m

    m = item("gondola","대관람차 수평 곤돌라")
    m.cyl((0,-.016,0),.129,.35,NAVY,STEEL,rx(pi/2),12)
    m.rod(O,(0,-.338,0),.051,BRONZE,BRASS,n=10)
    m.lathe(O,[(-.445,.7),(-.377,.726),(-.284,.605),(-.202,.27),(-.188,.063)],BERRY,PAINT,n=18,depth=.714)
    m.lathe(O,[(-1.367,.361),(-1.308,.548),(-1.139,.67),(-.898,.705),(-.868,.687)],BERRY,PAINT,n=18,depth=.727)
    m.cyl((0,-.869,0),.48,.066,'6f5841',WOOD,n=14,lod=1)
    for j in (-1,1):
        with m.at((0,0,.291*j)):
            m.box((0,-.926,0),(.79,.235,.158),TEAL,.03,FABRIC,lod=1)
            for i in (-1,1):
                m.rod((i*.481,-.918,0),(i*.45,-.424,0),.038,IVORY,n=7)
            m.rod((-.526,-.821,0),(.526,-.821,0),.039,BRONZE,BRASS,n=7,lod=1)
            m.cyl((0,-1.084,.206*j),.088,.035,CREAM,LAMP,rx(pi/2),10,1)
    for h,r in [(-.436,.709),(-.902,.713)]:
        m.tube([(r*cos(a*.31416),h,r*.723*sin(a*.31416)) for a in range(20)],.034,CREAM,PAINT,7,0,True)
    yield m


def roof(m, r, y, h, tint, n=16, festive=False):
    for i in range(n):
        a,b = tau*i/n,tau*(i+1)/n
        color = tint if i%2 else CREAM
        for step in range(3):
            def v(t,k):
                return circle(t)*r*(1.-.305*k) + Y*(y+h*(k/3)**1.425)
            m.sheet([v(a,step),v(a,step+1),v(b,step+1),v(b,step)],color,FABRIC)
        m.tube([v(a,j) for j in range(4)],.017,GOLD,BRASS,6,1)
        mid = (a+b)*.5
        with m.at(circle(mid)*(r*cos(pi/n))+Y*(y-.108),pi/2-mid):
            w = r*sin(pi/n)
            m.box(O,(2*w+.012,.233,.099),color,.021)
            m.egg((0,-.118,0),(w,.118,.047),color,FABRIC,n=9,lod=1)
            if festive:
                m.bead((0,-.104,.048),.069,'ffe5a2',LAMP,1)
    m.cyl(Y*(y+h),r*.092,.08,tint,n=16)
    m.bead(Y*(y+h+.112),r*.068,GOLD,BRASS,0,10)


def rides():
    m = item("roundabout","별빛 회전목마 지붕과 무대")
    for y,h,r,c,mat in [(.114,.223,2.684,TEAL,PAINT),(.244,.075,2.663,GOLD,BRASS),(.328,.124,2.59,CREAM,PAINT),
                        (.395,.061,2.51,TIMBER,WOOD),(1.827,2.854,.509,RUST,PAINT),(2.981,.204,2.51,OAK,WOOD)]:
        m.cyl(Y*y,r,h,c,mat,n=36,rim=.018)
    for k in range(10):
        with m.at(O,tau*k/10):
            m.box((0,1.826,.492),(.249,1.89,.075),IVORY,.027,WOOD,lod=1)
            m.box((0,1.828,.529),(.188,1.745,.047),TEAL,.018,DARK_GLASS,lod=1)
            for h in [.642,2.986]:
                m.bead((0,h,.53),.09,GOLD,BRASS,1)
    for y in (.65,2.887):
        m.ring(Y*y,.53,.08,HONEY,BRASS,n=24)
    roof(m,2.686,3.34,.84,RUST,18,True)
    yield m

    m = item("pony_ring","달리는 회전목마 여섯 마리")
    for i in range(6):
        with m.at(O,i*tau/6):
            coat = [IVORY,'db864d','536877'][i%3]
            saddle = PALETTE[i]
            m.rod((1.85,.407,0),(1.85,3.042,0),.049,GOLD,BRASS,n=9)
            with m.at((1.85,1.227+(i%2)*.184,0)):
                m.egg(O,(.334,.311,.628),coat,n=13,rings=7)
                m.egg((0,.283,.377),(.219,.417,.22),coat,angle=rx(.343))
                m.egg((0,.577,.588),(.232,.227,.339),coat,angle=rx(.264),n=12)
                m.egg((0,.492,.828),(.199,.154,.168),tone(coat,.789),n=10,lod=1)
                m.egg((0,.225,-.08),(.377,.138,.295),saddle,FABRIC,n=10)
                m.tube([(0,.058,-.498),(0,.022,-.703),(0,-.18,-.864),(0,-.244,-.969)],
                       [.08,.123,.134,.019],BARK,WOOD,8)
                for j in range(6):
                    m.bead((0,.221+.092*j,.153+.036*j),.097,BARK,WOOD,1)
                for s in (-1,1):
                    m.egg((.112*s,.816,.461),(.062,.135,.068),coat,angle=rz(-.227*s),lod=1)
                    m.bead((s*.21,.609,.656),.039,JET,PAINT,0)
                    m.rod((s*.31,.215,-.037),(s*.338,-.237,-.076),.031,BRONZE,BRASS,6,1)
                    m.ring((s*.34,-.259,-.064),.072,.021,GOLD,BRASS,rz(pi/2),8,2)
                    for f in (-1,1):
                        m.rod((s*.143,0,.318*f),(s*.156,-.369,.492*f+.06*s),.089,coat,n=8,end=.068)
                        m.egg((s*.157,-.391,.524*f+.054*s),(.093,.084,.111),WALNUT,WOOD,n=7,rings=4,lod=1)
    yield m


def garden_rides():
    m = item("swing_frame","주철 그네 기둥")
    for s in (-1,1):
        x = s*1.677
        for end in (-1,1):
            foot = Vector((x,.091,1.08*end))
            top = Vector((x,2.803,0))
            m.rod(foot,top,.106,TEAL,n=12)
            m.rod(foot,foot.lerp(top,.136),.123,IRON,STEEL,n=12)
            m.cyl((x,.066,1.08*end),.159,.135,IRON,STEEL,n=12,rim=.014)
        m.box((x,1.131,0),(.139,.11,1.29),CREAM,.026,WOOD)
        m.cyl((1.794*s,2.819,0),.151,.096,GOLD,BRASS,rz(pi/2),14,rim=.02)
        for j in (-1,1):
            m.cyl((s*.705+j*.454,2.819,0),.128,.13,GOLD,BRASS,rz(pi/2),14,1)
    m.rod((-1.77,2.819,0),(1.77,2.819,0),.112,OAK,WOOD,n=14)
    yield m

    m = item("swing_baskets","두 자리 그네 의자와 사슬")
    for k in (-1,1):
        x = k*.705
        for z in (-1,1):
            m.box((x,-2.16,z*.109),(.997,.101,.209),OAK,.022,WOOD)
        for j in (-1,1):
            q = x+j*.454
            m.rod((q,-.014,0),(q,-1.897,0),.021,NAVY,STEEL,n=7)
            for z in (-1,1):
                m.rod((q,-1.874,0),(q,-2.164,.159*z),.025,BRONZE,BRASS,n=7)
            for h in range(17):
                m.ring((q,-.119-h*.11,0),.049,.012,GOLD,BRASS,rx(pi/2) if h%2 else rz(pi/2),8,2,5)
    yield m

    m = item("chute","물결 미끄럼틀")
    path = [(-1.81,2.164),(-1.422,2.164),(-1.238,2.082),(-.49,1.27),(.22,.587),
            (.698,.271),(1.023,.173),(1.372,.14),(1.952,.142)]
    for s in (-1,1):
        m.rod((s*.605,0,-1.777),(s*.605,2.317,-1.777),.069,TEAL,n=10)
        m.rod((s*.5,.023,.532),(s*.5,.646,.147),.065,TEAL,n=10)
        m.tube([(s*.571,2.157,-1.787),(s*.571,2.495,-1.787),(s*.571,2.618,-1.701),
                (s*.571,2.62,-1.322),(s*.571,2.465,-1.111),(s*.571,2.053,-1.064)],.051,TEAL,n=9)
        m.tube([(s*.618,y+.099,z) for z,y in path],.109,'f3aa4b',n=10)
        for i in range(8):
            m.cyl((s*.622,.234+.26*i,-1.78),.089,.056,CREAM,PAINT,n=8,lod=1)
    for i in range(7):
        m.box((0,.218+.28*i,-1.795),(1.173,.071,.238),OAK,.014,WOOD)
    for i in range(len(path)-1):
        (a,b),(c,d) = path[i:i+2]
        m.sheet([(-.628,b,a),(-.628,d,c),(.628,d,c),(.628,b,a)],'d95738')
        m.sheet([(-.628,b-.067,a),(.628,b-.067,a),(.628,d-.067,c),(-.628,d-.067,c)],'ac4536')
    m.rod((-.62,.115,1.952),(.62,.115,1.952),.044,RUST,n=9)
    yield m

    m = item("seesaw","벌꿀 시소")
    m.box((0,.104,0),(.779,.208,.667),IRON,.058,STEEL)
    for k in (-1,1):
        m.rod((0,.144,k*.262),(0,.684,k*.262),.129,TEAL,n=14,end=.083)
        m.cyl((0,.742,k*.317),.137,.161,GOLD,BRASS,rx(pi/2),12,rim=.027)
        m.box((k*1.654,.881,0),(.641,.117,.656),RUST if k>0 else TEAL,.054,FABRIC)
        m.tube([(k*1.19,.738,-.211),(k*1.19,1.204,-.211),(k*1.19,1.274,-.133),
                (k*1.19,1.274,.133),(k*1.19,1.204,.211),(k*1.19,.738,.211)],.041,CREAM,STEEL,n=8)
        m.cyl((k*1.19,1.272,0),.058,.383,NAVY,RUBBER,rx(pi/2),12)
        m.ring((k*1.63,.014,0),.246,.095,JET,RUBBER,rz(pi/2),18,1)
    m.box((0,.738,0),(3.986,.182,.446),HONEY,.043,WOOD)
    yield m

    m = item("sandpit","모래성 놀이터")
    m.box((0,.131,0),(3.426,.26,2.835),'edc684',.069,STONE)
    for s in (-1,1):
        m.box((s*1.71,.158,0),(.17,.316,2.984),TIMBER,.029,WOOD)
        m.box((0,.158,s*1.403),(3.267,.316,.17),OAK,.035,WOOD)
        for f in (-1,1):
            m.box((s*1.438,.346,f*1.196),(.686,.079,.566),RUST if f==s else TEAL,.034,WOOD)
            m.cyl((.504*s,.489,.304*f),.211,.46,'e3b16f',STONE,n=11,top=.171)
            m.cyl((.504*s,.713,.304*f),.219,.081,'f2d98e',STONE,n=12,rim=.018)
    m.box((0,.413,0),(1.02,.307,.664),'d9a463',.062,STONE)
    m.cyl((1.02,.436,.595),.178,.325,TEAL,n=14,top=.228)
    m.ring((1.02,.595,.595),.222,.018,GOLD,BRASS,n=16)
    m.box((-.67,.286,.901),(.303,.069,.375),RUST,.029,angle=.492,lod=1)
    m.rod((-.625,.312,.995),(-.99,.314,.411),.034,TIMBER,WOOD,n=9,lod=1)
    yield m


def feast():
    m = item("whirligig","바람개비 받침")
    m.cyl(Y*.851,.048,1.705,OAK,WOOD,n=12)
    m.cyl(Y*.119,.161,.233,TEAL,n=14,rim=.016)
    m.cyl((0,1.7,.063),.053,.197,GOLD,BRASS,rx(pi/2),12)
    yield m

    m = item("petal_rotor","종이 바람개비 날개")
    for i in range(5):
        with m.at(O,rz(tau*i/5)):
            m.sheet([O,(.117,.309,-.045),(-.095,.318,-.045)],PALETTE[i],FABRIC)
            m.sheet([O,(-.095,.318,-.045),(-.162,.221,.045),(-.083,.049,.051)],tone(PALETTE[i],1.192),FABRIC)
            m.rod((0,0,.012),(.118,.311,-.045),.007,CREAM,n=5,lod=1)
    m.bead((0,0,.031),.061,GOLD,BRASS,0,9)
    yield m

    m = item("streamer","물결치는 색동 깃발")
    booth(m,O,TEAL,3.07)
    for k in range(3):
        for j in range(9):
            def v(i,h):
                x = i*.146
                return (.072+x,3.02-k*.363-h*.347-x*.114,.119*sin(x*5.3)-.02)
            m.sheet([v(j,0),v(j,1),v(j+1,1),v(j+1,0)],[RUST,CREAM,TEAL][k],FABRIC)
    m.bead((1.394,2.398,.049),.083,HONEY,LAMP)
    yield m

    m = item("balloons","리본 하트 풍선 다발")
    m.box((0,.097,0),(.54,.193,.54),TEAL,.027)
    for i in (-1,0,1):
        x,h,z = i*.312,2.483-abs(i)*.467,-.136*i
        m.tube([(0,.13,0),(.125*i,.73,-.083),(x*.485,1.246,z*.74),(x,h-.348,z)],.013,CREAM,FABRIC,6)
        with m.at((x,h,z),rz(-i*.279)):
            for s in (-1,1):
                m.egg((s*.118,0,0),(.195,.362,.206),[RUST,PINK,'e9af36'][i+1],BODY,rz(-s*.56),12,8)
            m.egg((-.141,.179,.192),(.046,.076,.019),IVORY,angle=rz(-.71),lod=1)
            m.cyl((0,-.328,0),.062,.093,RUST,n=8,top=.024)
    yield m

    m = item("cub","마을 곰돌이 목각상")
    m.cyl((0,.161,0),.748,.322,'b59477',STONE,n=24,rim=.041)
    m.cyl((0,.32,0),.684,.08,BRONZE,BRASS,n=20,rim=.021)
    m.egg((0,1.,0),(.559,.71,.501),TIMBER,WOOD,n=18,rings=11)
    m.egg((0,.968,.353),(.354,.492,.179),OAK,WOOD,n=14,rings=9)
    m.egg((0,1.748,0),(.704,.627,.629),TIMBER,WOOD,n=19,rings=12)
    m.egg((0,1.576,.528),(.319,.242,.153),'f6ce8c',WOOD,n=12,rings=8)
    m.egg((0,1.663,.683),(.117,.084,.065),BARK,WOOD)
    m.ring((0,1.334,0),.469,.115,TEAL,FABRIC,n=19)
    m.box((.172,1.129,.517),(.202,.427,.099),TEAL,.032,FABRIC,rz(.177))
    for s in (-1,1):
        m.egg((s*.474,2.189,.012),(.232,.232,.141),TIMBER,WOOD,n=12,rings=7)
        m.egg((s*.474,2.192,.11),(.137,.133,.052),OAK,WOOD,lod=1)
        m.bead((s*.231,1.812,.584),.057,NAVY,PAINT,0,10)
        m.bead((s*.23+.016,1.83,.636),.014,WHITE,PAINT,2)
        m.egg((s*.545,1.132+.121*s,.134),(.161,.321,.196),TIMBER,WOOD,rz(-s*.534))
        m.egg((s*.373,.597,.292),(.211,.243,.291),TIMBER,WOOD)
    m.box((0,.153,.749),(.572,.179,.038),GOLD,.013,BRASS,lod=1)
    yield m

    m = item("rainbow","일곱 빛깔 구름 아치")
    for s in (-1,1):
        booth(m,(s*2.78,0,0),TEAL,3.559)
    for j,c in enumerate((BERRY,'f48953',HONEY,'78b362','45a1ae','507fc5','9678b5')):
        path = [((i-16)*.173,4.532-.0118*(i-16)**2*.346-.107*j,0) for i in range(33)]
        m.tube(path,.072,c,PAINT,8)
    for s in (-1,1):
        for j in range(3):
            m.egg((s*2.78+(j-1)*.28,3.299-(j-1)**2*.139,.057),(.319,.394,.271),WHITE,n=12)
        m.bead((s*2.775,3.281,.361),.114,GOLD,LAMP)
    yield m

    m = item("bandstand","벨벳 장막 야외 무대")
    m.box((0,.194,0),(5.952,.382,3.966),WALNUT,.064,WOOD)
    for i in range(15):
        m.box((0,.423,(i-7)*.259),(5.976,.085,.25),lerp(OAK,TIMBER,(i%3)/3),.016,WOOD,lod=1)
    m.box((0,2.081,-1.847),(5.673,3.29,.107),NAVY,.034)
    for s in (-1,1):
        for z in (-1.74,1.308):
            booth(m,(s*2.793,0,z),'9a546d',3.61)
        for i in range(5):
            m.cyl((s*(2.71-i*.172),2.061,1.206+.082*cos(pi*i)),.135,3.196,'9f4356',FABRIC,n=10,top=.162)
        m.box((s*2.301,1.083,1.644),(.684,1.233,.519),NAVY,.029)
        for y,r in [(.908,.247),(1.417,.131)]:
            m.cyl((s*2.301,y,1.91),r,.089,JET,RUBBER,rx(pi/2),14)
            m.cyl((s*2.301,y,1.943),r*.51,.036,IRON,STEEL,rx(pi/2),12,1)
    m.box((0,3.781,-.048),(6.056,.289,4.038),'934977',.074,ROOF)
    m.box((0,3.52,1.628),(5.88,.375,.271),TEAL,.069,WOOD)
    for i in range(13):
        m.bead(((i-6)*.431,3.522,1.787),.098,CREAM if i%2 else HONEY,LAMP,0,9)
    for x in (-.719,.719):
        m.cyl((x,.499,.837),.247,.099,IRON,STEEL,n=14,rim=.024,lod=1)
        m.rod((x,.438,.837),(x,1.819,.837),.033,SILVER,STEEL,lod=1)
        m.egg((x,1.839,.839),(.089,.14,.094),IRON,STEEL,rx(.69),lod=1)
    yield m

    m = item("bell_tower","구리 종과 팔각 종루")
    m.cyl((0,.227,0),1.971,.458,'b1a091',STONE,n=8,rim=.083)
    m.cyl((0,.469,0),1.817,.112,OAK,WOOD,n=8)
    for i in range(8):
        with m.at(O,tau*i/8):
            m.cyl((0,3.026,1.66),.164,5.442,RUST,WOOD,n=12)
            for h in (.812,4.784,5.389):
                m.cyl((0,h,1.66),.195,.208,GOLD,BRASS,n=12,lod=1)
            for s in (-1,1):
                m.rail((0,4.509,1.66),(s*.675,5.415,1.404),.156,.158,OAK,WOOD,1)
                m.rail((0,5.347,1.636),(s*.687,5.694,1.997),.166,.124,JADE,WOOD)
    for h,r in [(5.528,2.143),(6.931,1.197)]:
        m.lathe((0,h,0),[(0,r),(.118,r*1.047),(.236,r*.845),(.744,r*.568),(1.507,r*.222)],TEAL,ROOF,n=8)
        m.cyl((0,h,0),r,.099,OAK,WOOD,n=8)
    m.lathe(O,[(2.095,1.063),(2.276,1.068),(2.442,.886),(2.898,.836),(4.396,.743),(4.617,.477),(4.711,.114)],'b68b52',BRASS,n=32)
    for h,r in [(2.268,1.044),(2.641,.878),(3.946,.792),(4.331,.767)]:
        m.ring(Y*h,r,.043,GOLD,BRASS,n=26,lod=1)
    m.cyl((0,5.04,0),.133,.989,BRONZE,BRASS,n=12)
    m.rod((0,2.651,-1.485),(0,2.651,-.39),.107,WALNUT,WOOD)
    m.bead(Y*1.964,.172,BRONZE,BRASS,0,10)
    m.bead(Y*8.519,.182,HONEY,LAMP,0,12)
    yield m


def models():
    yield from spoked_wheel()
    yield from rides()
    yield from garden_rides()
    yield from feast()
