"""Kit for the home editor. Floor-centred origins, +Z faces the yard.

Keep the supported surfaces, portal widths and contact plane fixed. Roofs are
separate from their posts so the camera can cut them away without moving
anything in the plot. See home/layout.gd and home/yard_space.gd.
"""
from mesh import *
from moving import dye, BOTH, COTTON, CORAL, MAPLE, PECAN, MINT

# 20..40. Never reorder bought pieces. Paint masks are stored per vertex.
SHOP = [
    ("clapboard","가로 널판 벽"), ("sash","줄창과 덧창"), ("portal","꿀벌 문틀"),
    ("divider","반 칸 쪽벽"), ("plaid","수술 체크 러그"), ("parquet","참나무 쪽매마루"),
    ("pavers","엇갈린 점토벽돌"), ("porcelain","정비소 타일"),
    ("joinery","목수 작업대"), ("tyres","타이어 거치대"), ("compressor","이동식 압축기"),
    ("toolchest","공구 캐비닛"), ("photostand","기념사진 이젤"), ("hoist","두 기둥 정비 리프트"),
    ("hose","고압 호스 릴"), ("pasture","농장 목책"), ("lantern","육각 정원등"),
    ("tulips","튤립 화분"), ("settee","주철 정원 벤치"), ("topiary","둥근 정원수"),
    ("postbox","빨간 깃발 우편함")]
SLATE, WATERBLUE, CEDAR, CHROME = '374b50','76a7ba','996043','cfdbd6'
SMOKE, TYRE = '637782','303336'

def pin(m,p,r=.016,c=GOLD):
    m.cyl(p,r,.016,c,BRASS,rx(pi/2),8,2,.003)

def rosette(m,p,scale=.1):
    with m.at(p,0,1):
        for s in BOTH:
            m.egg((s*scale*.61,scale*.34,0),(scale*.71,scale*.416,scale*.22),
                  IVORY,PAINT,rz(s*.64),9,5)
        m.egg((0,0,scale*.09),(scale*.57,scale*.76,scale*.34),GOLD,BRASS)
        for j in [-.24,.14]:
            m.box((0,j*scale,.408*scale),(.958*scale,.127*scale,.052*scale),WALNUT,.006,WOOD,lod=2)

def partitions(m,kind):
    w = 1. if kind==23 else 2.
    jamb = .16
    # Every opening has identical detailing on the room and the yard side.
    with dye(m):
        if kind!=22:
            m.box((0,1.19,0),(w-.046,2.338,.112),TIMBER,.014,WOOD)
            for i in range(13):
                y=.199+(i+.5)*.154
                m.box((0,y,0),(w-.218,.149,.144),tone(OAK,1.-.021*(i%4)),.01,WOOD,lod=1)
        else:
            for s in BOTH:
                m.box((s*.92,1.18,0),(.16,2.36,.218),TEAL,.014,WOOD)
        m.box((0,2.294,0),(w-.012,.16,.189),TEAL if kind==22 else TIMBER,.014,WOOD)
    for side in BOTH:
        x=side*(w-jamb)*.5
        if kind!=22:
            m.box((x,1.19,0),(.145,2.38,.19),PECAN,.012,WOOD)
        m.box((x,.144,0),(.155,.28,.196),WALNUT,.012,WOOD,lod=1)
        for sign in BOTH:
            with m.at((x,0,0),0 if sign>0 else pi,lod=1):
                m.box((0,2.168,.099 if kind!=22 else .111),(.151,.099,.015),BRONZE,.003,BRASS)
                for y in [.146,2.17]: pin(m,(0,y,.114 if kind==22 else .103),.022)
    m.box((0,2.37,0),(w-.005,.093,.212),IVORY,.012,WOOD)
    if kind!=22:
        m.box((0,.118,0),(w-.18,.223,.173),BARK,.012,WOOD)
        m.box((0,.241,0),(w-.18,.045,.177),CREAM,.008,WOOD,lod=1)
    if kind in (20,23):
        for i in range(4):
            # The stain follows each long board, iron nails are fixed.
            for end in BOTH:
                for z in BOTH:
                    pin(m,(end*(w*.5-.197),.289+i*.614,.072*z),.013,BRONZE)
    if kind==21:
        for face in [0,pi]:
            with m.at(O,face):
                m.box((0,1.338,.078),(1.493,1.267,.041),WALNUT,.012,WOOD)
                m.box((0,1.338,.104),(1.39,1.142,.018),'507987',.005,GLASS)
                for s in BOTH:
                    m.box((s*.696,1.335,.114),(.083,1.32,.062),IVORY,.007,WOOD)
                    m.box((0,1.337+s*.62,.115),(1.528,.089,.084),IVORY,.008,WOOD)
                    m.box((s*.782,1.339,.112),(.1,1.195,.079),TEAL,.007,WOOD,lod=1)
                    for h in range(10):
                        m.box((s*.782,.82+.116*h,.151),(.089,.066,.02),MINT,.004,WOOD,rx(.46),2)
                for x in [-.233,.233]:
                    m.box((x,1.337,.125),(.042,1.21,.042),CREAM,.008,WOOD,lod=1)
                m.box((0,1.405,.126),(1.36,.052,.045),IVORY,.006,WOOD,lod=1)
                m.box((0,.659,.121),(1.61,.088,.128),TEAL,.016,WOOD,lod=1)
    if kind==22:
        for face in [0,pi]:
            with m.at(O,face):
                rosette(m,(0,2.293,.096),.066)
                for s in BOTH:
                    m.box((s*.558,2.291,.097),(.46,.026,.019),CREAM,.005,WOOD,lod=1)
                    m.box((s*.921,1.154,.113),(.056,1.556,.018),MINT,.004,WOOD,lod=2)

def floors(m,k):
    if k==24:
        with dye(m):
            m.box(O,(2.49,.022,1.85),CORAL,.01,FABRIC)
        for x in BOTH:
            for i in range(31):
                z=(i-15)*.057
                m.box((x*1.279,-.002,z),(.091,.013,.02),CREAM,.004,FABRIC,.11*sin(2*i+x),2)
        for a,w,d in [(0,2.472,1.838),(pi/2,1.838,2.472)]:
            with m.at((0,.012,0),a,lod=1):
                for j in range(-4,5):
                    z=j*(d-.301)/8
                    for i,c in [(-.014,CREAM),(.028,NAVY)]:
                        m.box((0,.0009 if a else 0,z+i),(w-.161,.0013,.049 if i<0 else .016),c,0,FABRIC)
                for side in BOTH:
                    m.box((0,.0026,side*(d*.5-.053)),(w-.066,.001,.044),IVORY,0,FABRIC)
    elif k==25:
        m.box(O,(1.994,.023,1.994),BARK,.006,WOOD)
        # Parquet squares with crossing grain, inset into an ash border.
        for x,z in product(range(4),repeat=2):
            with m.at(((x-1.5)*.481,.013,(z-1.5)*.481),pi*.5*((x+z)%2)):
                with dye(m):
                    for i in range(4):
                        m.box((0,0,(i-1.5)*.12),(.477,.011,.117),tone(OAK,.86+.044*((2*x+3*z+3*i)%5)),.003,WOOD)
        for a in range(4):
            with m.at(O,pi*.5*a):
                m.box((0,.013,.978),(1.922,.011,.029),MAPLE,.003,WOOD,lod=1)
    elif k==26:
        m.box(O,(1.996,.022,1.996),'856953',.006,STONE)
        with dye(m):
            for j in range(8):
                for x in range(4+j%2):
                    side = j%2 and x in (0,4)
                    px=x*.5-(1 if j%2 else .75)
                    if side: px*=.875
                    m.box((px,.012,(j-3.5)*.25),(.239 if side else .489,.015,.238),
                          tone('c57a57',.897+.04*((x*7+j)%5)),.007,STONE)
    else:
        m.box(O,(1.993,.022,1.993),SLATE,.004,STONE)
        with dye(m):
            for x,z in product(range(4),repeat=2):
                m.box(((x-1.5)*.5,.01,(z-1.5)*.5),(.493,.018,.493),
                      'a2b4b5' if (x+z)%2 else '839a9e',.006,STONE)
        for x,z in product(range(1,4),repeat=2):
            m.box(((x-2)*.5,.019,(z-2)*.5),(.068,.002,.068),SLATE,0,STONE,pi*.25,2)

def workbench(m):
    for s in BOTH:
        for d in BOTH:
            m.box((1.087*s,.391,.329*d),(.159,.782,.151),PECAN,.023,WOOD)
            m.box((1.087*s,.062,.329*d),(.177,.124,.175),SLATE,.02,STEEL,lod=1)
        m.box((s*1.125,1.312,-.382),(.097,1.16,.112),PECAN,.019,WOOD)
    m.box((0,.206,-.02),(2.126,.078,.729),TIMBER,.014,WOOD)
    with dye(m):
        m.box((0,.596,0),(2.146,.396,.781),TEAL,.025,PAINT)
        m.box((0,1.393,-.379),(2.179,.903,.094),SLATE,.024,STEEL)
        for j in range(3):
            x=(j-1)*.682
            m.box((x,.59,.39),(.657,.302,.057),MINT,.018,WOOD)
    for j in range(3):
        m.box(((j-1)*.682,.59,.43),(.231,.047,.04),GOLD,.013,BRASS,lod=1)
        m.box((0,.883,(j-1)*.3),(2.464,.181,.295),tone(OAK,1.-j*.052),.023,WOOD)
    m.box((0,1.861,-.348),(2.351,.096,.18),TIMBER,.014,WOOD)
    for i in range(5):
        x=.23*i-.98
        y=1.24+.033*i
        m.cyl((x,y,-.244),.038,.291,'da7853' if i%2 else GOLD,WOOD,n=10,rim=.016,lod=1)
        m.cyl((x,y+.226,-.244),.016,.237,CHROME,STEEL,n=8,lod=1)
        m.box((x,y+.372,-.244),(.161,.067,.058),CHROME,.012,STEEL,lod=1)
    m.box((-.518,1.343,-.238),(1.206,.038,.145),TIMBER,.011,WOOD,lod=1)
    for i in range(4):
        x=.311+.208*i
        y=1.618 if i%2 else 1.71
        m.ring((x,y,-.277),.059,.018,CHROME,STEEL,rx(pi/2),12,1)
        m.box((x,y-.191,-.277),(.057,.29,.038),SILVER,.011,STEEL,lod=1)
        m.box((x,y-.354,-.277),(.089,.158,.066),CORAL,.016,RUBBER,lod=1)
        pin(m,(x,y+.036,-.246),.028)
    # Carpenter's vice and its polished tommy bar.
    m.box((.742,1.001,.17),(.419,.112,.297),SLATE,.034,STEEL)
    for s in BOTH:
        m.box((.744,1.083,.18+s*.101),(.267,.159,.083),BERRY,.024,STEEL,lod=1)
        m.box((.744,1.163,.18+s*.101),(.29,.048,.091),SILVER,.009,STEEL,lod=1)
    m.rod((.743,1.074,.273),(.743,1.074,.418),.031,IRON,STEEL,lod=1)
    m.rod((.632,.954,.41),(.859,1.195,.41),.016,SILVER,STEEL,lod=2)

def tyres(m):
    with dye(m):
        for s in BOTH:
            for d in BOTH:
                m.box((s*.878,.94,d*.34),(.118,1.88,.119),TEAL,.018,STEEL)
                m.box((s*.878,.066,d*.34),(.134,.132,.135),IRON,.016,STEEL,lod=1)
            for h in [.134,1.013,1.79]:
                m.box((s*.878,h,0),(.127,.069,.724),SLATE,.011,STEEL,lod=1)
        for h in [.114,.97]:
            m.box((0,h,0),(1.813,.117,.8),SLATE,.017,STEEL)
    for h in [.114,.97]:
        m.box((0,h,.398),(1.619,.035,.02),HONEY,.004,PAINT,lod=1)
        for k in range(4):
            x=(k-1.5)*.4
            with m.at((x,h+.427,0),rz(pi*.5)):
                m.lathe(O,[(-.179,.286),(-.16,.344),(-.118,.376),
                        (.118,.376),(.16,.344),(.179,.286)],TYRE,RUBBER,n=20)
                for s in BOTH:
                    m.cyl((0,s*.178,0),.225,.014,SMOKE,STEEL,n=16,lod=1)
                    m.cyl((0,s*.19,0),.136,.02,SLATE,STEEL,n=12,lod=1)
                    m.ring((0,s*.07,0),.371,.009,JET,RUBBER,n=24,lod=1)
                for i in range(16):
                    with m.at(O,tau*i/16,lod=2):
                        m.box((0,0,.373),(.045,.21,.009),'424648',0,RUBBER,rz(.19))

def caster(m,x,z,rad,y=None):
    y=rad if y is None else y
    m.cyl((x,y,z),rad,.091,TYRE,RUBBER,rx(pi/2),16,rim=rad*.18)
    for s in BOTH:
        m.cyl((x,y,z+s*.046),rad*.558,.012,SILVER,STEEL,rx(pi/2),12,1,.003)
        m.cyl((x,y,z+s*.052),rad*.26,.012,BRONZE,BRASS,rx(pi/2),8,2)

def compressor(m):
    with dye(m):
        m.lathe((-.017,.433,0),[(-.645,.055),(-.631,.12),(-.601,.185),(-.524,.246),
              (-.449,.27),(.467,.27),(.526,.246),(.591,.185),(.626,.12),(.638,.045)],
              CORAL,STEEL,rz(pi/2),n=24)
    for x in [-.432,.407]:
        m.ring((x,.433,0),.27,.015,IRON,STEEL,rz(pi/2),20,1)
    for s in BOTH:
        caster(m,-.38,s*.277,.166)
        m.box((.39,.112,s*.146),(.138,.224,.078),SLATE,.014,STEEL)
    m.box((-.14,.72,0),(.722,.098,.426),IRON,.018,STEEL)
    m.cyl((-.243,.895,0),.182,.444,SLATE,STEEL,rz(pi/2),18,rim=.026)
    for j in range(6):
        m.cyl((-.398+.054*j,.895,0),.193,.021,SMOKE,STEEL,rz(pi/2),18,1,.005)
    for j in range(2):
        x=.091+.154*j
        m.cyl((x,.93,.126),.084,.139,IRON,STEEL,rx(pi/2),16,rim=.009)
        m.cyl((x,.93,.196),.068,.009,IVORY,PAINT,rx(pi/2),18,1)
        m.box((x,.934,.203),(.009,.093,.006),BERRY,.002,STEEL,rz(.85-j),2)
        m.cyl((x,.807,.107),.019,.143,GOLD,BRASS,lod=1)
    m.tube([(.51,.544,-.154),(.647,.829,-.154),(.647,.872,0),(.647,.829,.154),(.51,.544,.154)],.034,SMOKE,STEEL)
    m.tube([(.131,.879,-.145),(.32,.876,-.231),(.441,.639,-.216),(.394,.494,-.286),(.324,.427,-.224)],.018,JET,RUBBER,lod=2)
    m.box((0,.438,.263),(.341,.106,.026),IVORY,.019,PAINT,lod=1)
    for j in [-1,0,1]: m.box((j*.057,.441,.279),(.031,.074,.007),BERRY,.004,PAINT,rz(-.48),2)

def toolchest(m):
    with dye(m):
        m.box((0,.686,0),(1.466,.995,.699),BERRY,.039,STEEL)
    m.box((0,1.205,0),(1.509,.087,.751),SLATE,.019,RUBBER)
    for s in BOTH:
        for side in BOTH:
            caster(m,s*.594,side*.273,.098)
            m.cyl((s*.594,.184,side*.273),.042,.151,IRON,STEEL,n=8,lod=1)
        m.box((s*.694,.654,.341),(.045,.888,.031),IRON,.009,STEEL,lod=1)
    for j in range(5):
        y=.321+.18*j
        n=2 if j>1 else 1
        for k in range(n):
            x=(k-(n-1)/2)*1.314/n
            with dye(m):
                m.box((x,y,.351),(1.299/n,.168,.035),CORAL,.013,STEEL,lod=1)
            m.box((x,y+.05,.375),(1.117/n,.034,.019),SILVER,.005,STEEL,lod=1)
            m.box((x-.43/n,y-.028,.372),(.118,.041,.011),IVORY,.003,PAINT,lod=2)
    pin(m,(.606,1.09,.38),.028)

def photostand(m):
    # The live 768 x 528 photo occupies z=.206, exactly 1.62 m wide.
    for s in BOTH:
        m.rail((s*.669,0,.125),(s*.568,.953,.019),.085,.093,PECAN)
        m.rail((s*.653,0,-.173),(s*.577,.927,.013),.076,.074,PECAN)
        for d in BOTH:
            m.box((s*.662,.044,.171*d),(.132,.087,.125),BRONZE,.011,BRASS,lod=1)
    with dye(m): m.box((0,1.32,0),(1.887,1.393,.161),WALNUT,.046,WOOD)
    m.box((0,1.32,.087),(1.727,1.213,.06),IVORY,.037,WOOD)
    m.box((0,1.326,.123),(1.636,.949,.022),'c9dac8',.009,FABRIC)
    for s in BOTH:
        m.box((s*.893,1.32,.092),(.044,1.261,.042),GOLD,.005,BRASS,lod=1)
        m.box((0,1.32+s*.648,.09),(1.79,.04,.04),GOLD,.005,BRASS,lod=1)
        for j in BOTH:
            pin(m,(s*.891,1.32+j*.647,.122),.028)
    rosette(m,(0,1.94,.124),.068)
    m.box((0,.714,.136),(.435,.081,.028),TEAL,.011,STEEL,lod=1)
    for s in BOTH: pin(m,(s*.174,.714,.151))

def hoist(m):
    with dye(m):
        m.box((0,3.034,0),(4.349,.22,.462),'e4563c',.029,STEEL)
    m.box((0,3.096,.233),(1.188,.089,.015),IVORY,.008,PAINT,lod=1)
    for s in BOTH:
        x=s*2.015
        with dye(m): m.box((x,1.555,0),(.327,3.103,.476),'de5638',.033,STEEL)
        m.box((x,.047,0),(.349,.091,.933),SLATE,.016,STEEL)
        m.box((x,1.691,.223),(.195,2.34,.032),IRON,.014,STEEL,lod=1)
        m.cyl((x,1.691,.25),.035,2.334,SILVER,STEEL,n=10,lod=1)
        m.box((x,.503,.229),(.311,.378,.131),GOLD,.026,STEEL)
        m.box((x,1.401,.261),(.199,.379,.124),SLATE,.026,STEEL,lod=1)
        for i in range(3):
            m.cyl((x,1.478-.088*i,.33),.03,.026,[CORAL,MINT,HONEY][i],PAINT,rx(pi/2),10,2,.005)
        for d in BOTH:
            m.rail((x,.713,d*.213),(x,.074,d*.424),.061,.063,SMOKE,STEEL,1)
            for j in BOTH:
                m.cyl((x+.121*j,.091,d*.384),.021,.039,CHROME,STEEL,n=6,lod=2)
        m.tube([(x,.491,-.261),(x,2.79,-.261),(1.754*s,2.973,-.247),(0,2.973,-.247)],.023,JET,RUBBER,lod=1)

def hose(m):
    m.box((0,.079,0),(.677,.158,.744),IRON,.02,STEEL)
    with dye(m):
        m.box((0,.59,-.216),(.18,1.128,.161),TEAL,.027,STEEL)
        m.cyl((0,1.,-.112),.544,.078,TEAL,STEEL,rx(pi/2),28,rim=.013)
    m.cyl((0,1.,.043),.429,.188,SLATE,RUBBER,rx(pi/2),22,rim=.027)
    for i in range(6):
        m.ring((0,1.,.16),.234+.043*i,.029,'53676d',RUBBER,rx(pi/2),32,1,7)
    with dye(m):
        m.ring((0,1.,.219),.491,.032,MINT,STEEL,rx(pi/2),32)
        for i in range(4):
            with m.at((0,1.,.212),rz(i*pi/2+.33)):
                m.box((0,.258,0),(.067,.441,.04),MINT,.019,STEEL,lod=1)
    m.cyl((0,1.,.224),.137,.14,GOLD,BRASS,rx(pi/2),18,rim=.017)
    m.cyl((0,1.,.301),.083,.039,SLATE,STEEL,rx(pi/2),18,lod=1,rim=.013)
    m.tube([(.393,1.231,.156),(.506,.988,.128),(.492,.506,.151),(.352,.219,.197),
            (-.167,.151,.238),(-.442,.315,.219),(-.466,.655,.223)],.031,IRON,RUBBER,n=10,lod=1)
    m.box((-.467,.712,.248),(.113,.233,.116),HONEY,.023,PAINT,lod=1)
    m.cyl((-.467,.923,.248),.047,.224,GOLD,BRASS,n=10,lod=1,top=.029)

def pasture(m):
    with dye(m):
        for s in BOTH:
            m.box((s*.914,.456,0),(.161,.912,.164),IVORY,.014,WOOD)
            m.box((s*.914,.906,0),(.169,.067,.172),CREAM,.013,WOOD)
        for y in [.296,.698]:
            m.box((0,y,0),(1.992,.123,.072),CREAM,.012,WOOD)
        for s in BOTH:
            m.rail((0,.284,.017),(s*.861,.712,.017),.082,.074,IVORY,WOOD,1)
    for s in BOTH:
        m.box((s*.914,.088,0),(.168,.176,.171),PECAN,.013,WOOD,lod=1)
        for y in [.296,.698]:
            for j in BOTH: pin(m,(s*.914,y,j*.082),.016,BRONZE)

def lantern(m):
    with dye(m):
        m.lathe(O,[(0,.207),(.087,.207),(.098,.177),(.154,.177),(.184,.15),
                   (.285,.139),(.371,.084),(1.723,.054),(1.749,.095),(1.836,.116),
                   (1.865,.174),(1.93,.156)],SLATE,STEEL,n=16)
        m.lathe(O,[(2.366,.25),(2.39,.27),(2.436,.27),(2.453,.222),(2.531,.051)],
                SLATE,STEEL,n=6)
        for j in range(6):
            v=circle(tau*j/6)
            m.rod(Y*1.904+v*.155,Y*2.407+v*.245,.014,IRON,STEEL,n=8,lod=1)
    m.lathe(O,[(1.925,.151),(2.379,.226)],'ffdda1',LAMP,n=6)
    for y,r in [(.146,.176),(.357,.098),(1.727,.086),(1.905,.172)]:
        m.cyl((0,y,0),r,.033,GOLD,BRASS,n=14,lod=1,rim=.006)
    m.egg((0,2.521,0),(.053,.058,.053),GOLD,BRASS,lod=1)

def tulips(m):
    with dye(m):
        m.box((0,.23,0),(1.369,.374,.529),TEAL,.034,WOOD)
        for j in range(13):
            x=(j-6)*.103
            m.box((x,.233,0),(.097,.342,.548),MINT,.006,WOOD,lod=1)
    for y in [.082,.391]:
        m.box((0,y,0),(1.398,.079,.559),OAK,.014,WOOD)
    m.box((0,.433,0),(1.264,.022,.447),'583929',.006,STONE)
    for s in BOTH:
        m.box((s*.552,.043,0),(.107,.086,.47),WALNUT,.012,WOOD,lod=1)
    for j in range(12):
        with m.at(((j%6-2.5)*.209,.444,(j//6-.5)*.202),j*1.411):
            h=.162+.021*(j%4)
            m.cyl((0,h*.5,0),.011,h,MOSS,WOOD,n=6,lod=1)
            for s in BOTH:
                m.egg((s*.05,.046,0),(.041,.121,.029),FERN if j%3 else LIME,LEAF,rz(-s*.55),7,4,1)
            c=[IVORY,CORAL,GOLD,PINK][(j*7+j//6)%4]
            m.egg((0,h,0),(.066,.074,.066),c,FLOWER,n=8,rings=5,gradient=.25)
            for k in range(3):
                m.egg(Y*(h+.018)+circle(tau*k/3)*.044,(.027,.052,.036),
                      lerp(c,IVORY,.17),FLOWER,rot(-tau*k/3),6,4,2)

def settee(m):
    for s in BOTH:
        x=s*.818
        m.tube([(x,.039,.361),(x,.308,.242),(x,.371,.163),(x,.366,-.234),
                (x,.319,-.285),(x,.029,-.355)],.043,SLATE,STEEL,n=9)
        m.rail((x,.299,-.205),(x,1.011,-.389),.064,.041,IRON,STEEL)
        for side in BOTH: m.box((x,.025,side*.36),(.167,.048,.13),SLATE,.015,STEEL,lod=1)
        m.tube([(x,.39,.219),(x,.596,.204),(x,.641,.18),(x,.656,.131),
                (x,.656,-.193),(x,.571,-.276),(x,.39,-.256)],.027,SLATE,STEEL,n=8,lod=1)
        m.box((x,.667,-.008),(.104,.041,.395),WALNUT,.017,WOOD,lod=1)
    with dye(m):
        for i in range(5):
            m.box((0,.447,.338-i*.151),(2.11,.071,.143),tone(OAK,1-.032*i),.016,WOOD)
        for i in range(3):
            m.box((0,.602+i*.181,-.286-i*.044),(2.106,.172,.071),tone(TIMBER,1+.04*i),.014,WOOD,rx(-.24))
    for s in BOTH:
        for j in range(3): pin(m,(s*.819,.612+j*.181,-.25-j*.044))

def topiary(m):
    # Leave a very slim base under the canopy. Only the trunk collides.
    with dye(m):
        m.lathe(O,[(0,.402),(.065,.409),(.283,.371),(.37,.386),(.416,.383)],'a85f42',STONE,n=18)
    m.cyl((0,.412,0),.336,.015,PECAN,STONE,n=16,lod=1)
    m.lathe(O,[(.411,.213),(.602,.156),(1.318,.111),(2.231,.071)],BARK,WOOD,n=10)
    for j in range(7):
        v=circle(j*2.4)
        m.rod(Y*(.956+j*.116),v*.633+Y*(1.899+j*.122),.076,WALNUT,WOOD,end=.034)
    m.egg((0,2.621,0),(.941,.891,.907),LIME,LEAF,n=14,rings=9,bumps=.051,gradient=.425)
    for j in range(11):
        v=circle(j*2.396)
        y=2.043+(j%4)*.264
        center=v*(.562 if y>2.6 else .676)+Y*y
        m.egg(center,(.565,.491,.553),[FERN,'81b343',LIME,'64a452'][j%4],LEAF,
              n=11,rings=7,bumps=.082,gradient=.377)
        for k in range(3):
            a=center+v*.507+circle(k*2.094)*.097
            m.egg(a,(.047,.121,.055),LIME,LEAF,(.7,k,.812),6,4,2)
        if j%3:
            m.egg(center+v*.434-Y*.249,(.098,.092,.104),HONEY,FLOWER,n=10,rings=6,lod=1,gradient=.283)

def postbox(m):
    m.box((0,.5,0),(.125,1.,.13),OAK,.017,WOOD)
    m.box((0,.064,0),(.221,.128,.21),SLATE,.019,STEEL,lod=1)
    m.box((0,.928,0),(.515,.066,.611),PECAN,.018,WOOD)
    # Rolled steel over straight jambs, including curved rear and door.
    with dye(m):
        m.box((0,1.094,0),(.48,.282,.625),BERRY,.016,STEEL)
        m.cyl((0,1.215,0),.239,.627,BERRY,STEEL,rx(pi/2),24,rim=.019)
    for side in BOTH:
        with m.at((0,1.214,.312*side),0 if side>0 else pi):
            path=[(-.228,-.24,0)]+[(.227*cos(pi*k/12),.227*sin(pi*k/12),0) for k in range(12,-1,-1)]+[(.228,-.24,0)]
            m.tube(path,.014,IVORY,PAINT,6,1,closed=True)
    m.box((0,1.242,.319),(.315,.048,.025),SLATE,.009,STEEL)
    m.box((0,1.277,.326),(.347,.033,.036),GOLD,.007,BRASS,lod=1)
    rosette(m,(0,1.081,.321),.092)
    m.rod((.218,1.08,0),(.269,1.08,0),.047,CHROME,STEEL,lod=1)
    m.box((.268,1.235,0),(.026,.367,.047),TEAL,.007,STEEL,lod=1)
    m.box((.267,1.374,-.077),(.029,.12,.179),CORAL,.009,PAINT,lod=1)

def cottage(m):
    # Gable over the original 8 x 6.2 m room. Staggered rows of slate
    # leave a clean joint to the lower workshop eave to the right.
    h,t = 1.881,4.011
    pitch = atan2(h,t)
    length = sqrt(h*h+t*t)
    for s in BOTH:
        z=s*3.135
        m.sheet([(-t,0,z),(t,0,z),(0,h,z)],'e3b97c',WALL,normal=Z*s)
        m.box((0,.093,z),(8.018,.188,.145),IVORY,.024,WOOD)
        with m.at((0,0,z),0 if s>0 else pi):
            for i in range(10):
                y=.216+.155*i
                m.box((0,y,.018),(7.925*(1-(y+.06)/h),.153,.063),
                      tone('82aaa1',.968+.04*(i%3)),.011,WOOD,lod=1)
            for side in BOTH:
                m.rail((0,h,.093),(side*t,.01,.093),.164,.179,IVORY)
                m.rail((side*2.026,.121,.071),(side*.692,1.254,.071),.113,.143,CREAM,lod=1)
            m.cyl((0,.834,.108),.553,.122,WALNUT,WOOD,rx(pi/2),32,rim=.018)
            m.cyl((0,.834,.186),.474,.096,'457585',GLASS,rx(pi/2),36,rim=.013)
            m.ring((0,.834,.225),.491,.065,IVORY,WOOD,rx(pi/2),36,0,8)
            for a in [0,pi/2]:
                m.box((0,.834,.251),(.058,.881,.043),IVORY,.007,WOOD,rz(a),1)
            m.box((0,.277,.171),(1.227,.091,.304),PECAN,.019,WOOD,lod=1)
        with m.at((s*t*.5,h*.5,0),rz(-s*pitch)):
            m.box(O,(length+.04,.173,7.182),'3e6165',.025,ROOF)
            # Offset each row by half a slate, clipping the first/last to length.
            for i in range(11):
                x=length*((i+.5)/11.-.5)
                for j in range(13+i%2):
                    a=max(-.5, (j-(i%2)*.5)/13-.5)
                    b=min(.5, (j+1-(i%2)*.5)/13-.5)
                    m.box((x,.099,7.137*(a+b)*.5),(length/11+.022,.059,(b-a)*7.137-.004),
                          tone('3a7f7e',.95+.078*m.rng.random()),.018,ROOF,rz(s*.078),1)
            for end in BOTH:
                m.box((0,.039,3.522*end),(length+.063,.247,.127),IVORY,.019,WOOD)
            m.box((s*length*.5,-.04,0),(.112,.244,7.154),TIMBER,.017,WOOD)
    m.cyl((0,h+.079,0),.147,7.344,'346363',ROOF,rx(pi/2),12,rim=.023)
    for j in range(13):
        m.cyl((0,h+.079,(j-6)*.579),.154,.065,'437f79',ROOF,rx(pi/2),12,1,rim=.009)
    m.box((-2.57,1.411,-1.557),(.574,1.657,.704),'b86b51',.016,STONE)
    for j in range(7):
        m.box((-2.57,1.024+j*.171,-1.557),(.584,.028,.717),'ddaf8b',.008,STONE,lod=1)
    m.box((-2.57,2.23,-1.557),(.701,.169,.826),IVORY,.021,STONE)
    m.cyl((-2.57,2.384,-1.557),.196,.195,SLATE,STEEL,n=12,rim=.018)
    m.cyl((-2.57,2.508,-1.557),.248,.101,SLATE,STEEL,n=14,rim=.021,top=.073)
    # Small porch canopy centred over the editable starter door.
    with m.at((1.02,.086,3.414),rx(.161)):
        m.box(O,(2.471,.123,.991),TEAL,.032,ROOF)
        for j in range(9):
            m.box(((j-4)*.273,.054,0),(.259,.054,.974),IVORY if j%2 else MINT,.014,ROOF,lod=1)
    m.box((1.02,-.009,3.901),(2.484,.129,.104),IVORY,.014,WOOD)
    for s in BOTH:
        m.rail((1.02+s*1.057,.016,3.194),(1.02+s*1.057,.004,3.84),.092,.087,PECAN,lod=1)

def barn(m):
    # Open central bay, gambrel on the long axis. The suspended sign keeps
    # the live Korean lettering in the game, at its previous local origin.
    for side in BOTH:
        for z0,y0,z1,y1 in [(0,1.875,2.284,1.293),(2.284,1.293,3.638,-.017)]:
            mid=(z0+z1)*.5
            a=atan2(y0-y1,z1-z0)
            length=sqrt((z0-z1)**2+(y0-y1)**2)
            with m.at((0,(y0+y1)*.5,side*mid),rx(a*side)):
                m.box(O,(7.948,.176,length+.091),'9d4536',.017,ROOF)
                for j in range(17):
                    m.box(((j-8)*.486,.084,0),(.066,.086,length+.097),'d26e4b',.019,ROOF,lod=1)
                for end in BOTH:
                    m.box((end*3.946,.023,0),(.093,.291,length+.115),CREAM,.011,WOOD)
        x=side*3.84
        pts=[(x,.0,-3.618),(x,.0,3.618),(x,1.293,2.284),(x,1.875,0),(x,1.293,-2.284)]
        m.sheet(pts,'ad563f',WOOD,normal=X*side)
        for j in range(19):
            z=.33*(j-9)
            y=1.875-.255*abs(z) if abs(z)<2.284 else 1.293-.964*(abs(z)-2.284)
            m.box((x,y*.5,z),(.097,y,.298),tone('b16448',1+.049*(j%3)),.01,WOOD,lod=1)
        m.box((0,-.052,side*3.627),(7.963,.241,.198),CREAM,.018,WOOD)
        m.box((side*3.843,-.019,0),(.164,.175,7.173),TIMBER,.017,WOOD)
        m.box((side*3.818,-1.159,3.017),(.196,2.601,.207),PECAN,.014,WOOD)
        m.rail((side*3.818,-.719,3.017),(side*3.038,.025,3.016),.135,.143,TIMBER)
        m.box((side*3.818,-2.284,3.017),(.214,.334,.226),SLATE,.016,STEEL,lod=1)
    m.cyl((0,1.884,0),.147,7.997,'9b4232',ROOF,rz(pi*.5),12,rim=.011)
    for s in BOTH:
        m.box((s*1.315,.347,3.41),(.131,.117,.812),WALNUT,.008,WOOD)
        m.box((1.325*s,.519,3.724),(.079,.734,.081),BRONZE,.009,BRASS)
    m.box((0,.404,3.82),(3.795,.989,.188),TIMBER,.051,WOOD)
    m.box((0,.404,3.918),(3.649,.854,.066),'227470',.026,PAINT)
    for s in BOTH:
        for j in BOTH: pin(m,(s*1.732,.404+j*.327,3.951),.041)
    for i in range(14):
        a=Vector(((i-7)*.511,-.182-.219*sin(pi*i/14),3.627))
        b=Vector(((i-6)*.511,-.182-.219*sin(pi*(i+1)/14),3.627))
        m.rod(a,b,.021,SLATE,RUBBER,lod=1)
        m.cyl(a-Y*.049,.038,.111,BRONZE,BRASS,n=8,lod=1)
        m.egg(a-Y*.139,(.077,.092,.077),['ffb648','fff4bb','ef8b5d'][i%3],LAMP,n=9,rings=6,lod=1)

def carport(m):
    # Standing seam metal over the actual 6.45 x 8.45 m truck bay.
    for s in BOTH:
        m.box((3.225*s,-.076,0),(.267,.212,9.241),PECAN,.021,WOOD)
        m.box((0,-.046,4.225*s),(7.274,.297,.241),TIMBER,.022,WOOD)
    for s in BOTH:
        m.box((s*3.225,.239,0),(.169,.224,9.187),PECAN,.013,WOOD,rx(.071))
        for z in [-4.225,-2.,0.]:
            h=.168-.071*z
            m.box((s*3.225,h*.5,z),(.182,h,.176),TIMBER,.012,WOOD)
    for j in range(9):
        z=(j-4)*1.115
        m.box((0,.377-.071*z,z),(7.148,.127,.159),OAK,.019,WOOD)
    with m.at((0,.518,0),rx(.071)):
        m.box(O,(7.46,.156,9.479),'31665c',.03,ROOF)
        for i in range(18):
            x=(i-8.5)*.427
            m.box((x,.072,0),(.046,.084,9.472),'649984',.014,ROOF,lod=1)
        for s in BOTH:
            m.box((3.66*s,.019,0),(.135,.242,9.496),MINT,.018,STEEL)
            m.box((0,.026,4.695*s),(7.398,.164,.12),TEAL,.014,STEEL)
    for x in [-2.181,2.181]:
        m.box((x,-.146,4.352),(.313,.265,.089),IRON,.029,STEEL)
        m.box((x,-.132,4.411),(.218,.163,.074),IVORY,.021,LAMP)
    # The fixed sign and the light fixtures sit below the corrugated fascia.
    for s in BOTH:
        m.box((s*.614,-.124,4.509),(.112,.141,.646),BARK,.009,WOOD)
    m.box((0,-.103,4.814),(1.921,.589,.102),CEDAR,.035,WOOD)
    m.box((0,-.103,4.877),(1.807,.491,.047),SLATE,.014,STEEL)
    for s in BOTH: pin(m,(s*.82,-.102,4.902),.037)

def post(m):
    m.box((0,1.68,0),(.207,3.36,.207),OAK,.019,WOOD)
    m.box((0,.152,0),(.228,.304,.227),SMOKE,.031,STONE)
    m.box((0,.332,0),(.218,.135,.219),SLATE,.006,STEEL)
    m.box((0,3.131,0),(.224,.125,.221),BRONZE,.008,BRASS)
    for z in BOTH:
        for y in [.333,3.134]: pin(m,(0,y,.113*z),.026,CHROME)
    # Recessed diagonal paint on the front and back of the post.
    for s in BOTH:
        m.box((0,.971,s*.102),(.159,.808,.016),SLATE,.008,STEEL,lod=1)
        for j in range(5):
            m.box((0,.686+j*.143,s*.112),(.144,.061,.008),GOLD,.001,PAINT,rz(.536),2)

def welcome(m):
    for s in BOTH:
        x=s*1.241
        m.box((x,.869,-.067),(.167,1.738,.161),PECAN,.015,WOOD)
        m.box((x,.117,-.067),(.195,.234,.194),IRON,.016,STEEL)
        m.box((x,.719,-.067),(.174,.106,.174),OAK,.012,WOOD,lod=1)
        m.rail((x,.591,-.069),(s*.737,1.142,-.069),.099,.107,TIMBER)
    m.box((0,1.473,0),(3.083,.885,.191),WALNUT,.067,WOOD)
    m.box((0,1.47,.091),(2.977,.791,.052),'c67642',.02,WOOD)
    for s in BOTH:
        for y in [1.17,1.769]: pin(m,(s*1.373,y,.118),.043,CREAM)
    m.box((0,1.934,0),(3.256,.147,.414),TEAL,.038,ROOF)
    for j in range(15):
        m.box(((j-7)*.208,2.001,0),(.033,.047,.396),MINT,.01,ROOF,lod=1)
    m.cyl((0,1.984,.223),.233,.068,TEAL,STEEL,rx(pi/2),24,rim=.012)
    m.ring((0,1.984,.259),.211,.017,GOLD,BRASS,rx(pi/2),24,1)
    rosette(m,(0,1.984,.266),.144)

def models():
    build = [workbench,tyres,compressor,toolchest,photostand,hoist,hose,pasture,
             lantern,tulips,settee,topiary,postbox]
    for k,(key,label) in enumerate(SHOP,20):
        m = Model("plot_"+key,label,"homestead")
        if k<=23: partitions(m,k)
        elif k<=27: floors(m,k)
        else: build[k-28](m)
        yield m
    for key,label,draw in [
            ("attic","물빛 다락 지붕",cottage),("gambrel","전구 달린 심부름센터",barn),
            ("canopy","차고 금속 차양",carport),("bolster","차고 보호 기둥",post),
            ("bee","꿀벌 문패",welcome)]:
        m = Model("plot_"+key,label,"homestead")
        draw(m)
        yield m
