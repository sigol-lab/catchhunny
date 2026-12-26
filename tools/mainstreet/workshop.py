"""Equipment for the dispatch shelves, garage forecourt and industrial yards."""
from mesh import *


def suitcase(m,w,h,d,c,grip=True):
    m.box((0,h*.5,0),(w,h,d),c,.053,STEEL)
    m.box((0,h*.72,0),(w+.006,.035,d+.011),JET,.008,RUBBER)
    for s in (-1,1):
        x=w*.291*s
        m.box((x,h*.707,d*.5),(.07,.114,.049),SILVER,.013,STEEL,lod=1)
        m.box((x,h*.701,d*.5+.028),(.041,.032,.017),IRON,.004,STEEL,lod=1)
        for t in (-1,1):
            m.box((x,h*.083,d*.389*t),(.089,.074,.09),JET,.017,RUBBER,lod=1)
    if grip:
        m.tube([(-.157,h-.002,0),(-.15,h+.087,0),(-.114,h+.112,0),
                (.114,h+.112,0),(.15,h+.087,0),(.157,h,0)],.021,IRON,STEEL)
        m.rod((-.114,h+.112,0),(.114,h+.112,0),.034,JET,RUBBER,lod=1)

def gauge(m,p,r):
    with m.at(p):
        m.cyl(O,r,.051,IRON,STEEL,rx(pi/2),18)
        m.cyl((0,0,.027),r*.846,.024,IVORY,PAINT,rx(pi/2),18)
        for i in range(-3,4):
            with m.at(O,rz(i*.672)):
                m.box((0,.638*r,.042),(.009,.176*r,.007),BERRY if i>1 else JET,0,lod=2)
        m.rail((0,0,.046),(r*.493,r*.411,.046),.012,.008,BERRY,STEEL,r=.002)

def reel(m,p,r,w):
    with m.at(p):
        for s in (-1,1):
            m.cyl((s*w*.477,0,0),r,w*.074,RUST,STEEL,rz(pi/2),18,rim=.008)
            m.cyl((s*w*.531,0,0),r*.29,w*.053,SILVER,STEEL,rz(pi/2),12)
        m.cyl(O,r*.679,w*.86,IRON,RUBBER,rz(pi/2),16)
        for k in range(8):
            m.ring(((k-3.5)*w*.106,0,0),r*.726,w*.051,NAVY,RUBBER,rz(pi/2),14,1,5)

def pair(m,x,z,r):
    for s in (-1,1):
        m.cyl((s*x,r,z),r,.068,JET,RUBBER,rz(pi/2),16,rim=.016)
        m.cyl((s*(x+.035),r,z),r*.541,.021,ZINC,STEEL,rz(pi/2),11,lod=1)

ZINC = 'adbcca'

def shelves():
    m = Model('toolbox','잠금 공구함','workshop')
    suitcase(m,.769,.377,.427,BERRY)
    for j in range(2):
        m.box((0,.095+.082*j,.219),(.638,.061,.033),RUST,.008,STEEL,lod=1)
        m.box((0,.095+.082*j,.244),(.229,.025,.027),IVORY,.004,STEEL,lod=1)
    yield m
    m = Model('paint_tins','페인트 통과 붓','workshop')
    for j,c in enumerate([TEAL,HONEY,BERRY]):
        with m.at(((j-1)*.273,0,.064*sin(j*4.14))):
            m.cyl(Y*.158,.126,.311,IVORY,STEEL,n=16,rim=.016)
            m.cyl(Y*.153,.129,.15,c,FABRIC,n=16)
            for y in (.023,.301):
                m.ring(Y*y,.122,.011,SILVER,STEEL,n=18,lod=1)
            m.tube([(-.132,.193,0),(-.125,.126,.101),(-.041,.086,.157),(.041,.086,.157),
                    (.125,.126,.101),(.132,.193,0)],.007,IRON,STEEL,5,1)
    m.box((0,.338,0),(.441,.039,.059),OAK,.014,WOOD,rot(.329))
    m.box((.211,.342,-.079),(.164,.052,.129),RUST,.017,FABRIC,rot(.329))
    yield m
    m = Model('hose_reel','릴 호스','workshop')
    reel(m,(0,.289,0),.218,.426)
    for s in (-1,1):
        x = .255*s
        m.tube([(x,.28,0),(x,.031,-.193),(x,.027,.179),(x,.28,0)],.023,IRON,STEEL,n=7)
    m.rod((-.261,.032,-.194),(.262,.032,-.194),.02,IRON,STEEL,n=8)
    m.tube([(0,.397,.118),(.094,.428,.233),(.216,.371,.256),(.304,.262,.242)],.018,NAVY,RUBBER)
    m.rod((.303,.264,.241),(.355,.173,.231),.026,GOLD,BRASS)
    yield m
    m = Model('compressor','소형 공기 압축기','workshop')
    pair(m,.266,-.095,.091)
    m.cyl(Y*.204,.143,.601,'ca4d43',STEEL,rz(pi/2),20,rim=.079)
    m.box((0,.387,-.04),(.365,.153,.211),IRON,.027,STEEL)
    for i in range(6):
        m.box(((i-2.5)*.046,.462,-.036),(.024,.1,.198),SILVER,.009,STEEL,lod=1)
    gauge(m,(.195,.401,.092),.091)
    m.tube([(-.141,.49,-.051),(-.141,.568,-.051),(.141,.568,-.051),(.141,.482,-.051)],.019,NAVY,RUBBER)
    yield m
    m = Model('battery','파워 배터리','workshop')
    m.box(Y*.167,(.603,.331,.354),NAVY,.037,RUBBER)
    m.box(Y*.337,(.622,.063,.378),JET,.012,RUBBER)
    m.box((0,.172,.18),(.426,.186,.032),HONEY,.008)
    for s in (-1,1):
        m.cyl((s*.207,.386,0),.044,.077,BERRY if s>0 else SILVER,STEEL,n=10)
        m.box((s*.103,.164,.196),(.086,.027,.018),IVORY,.005)
    m.box((.103,.164,.196),(.027,.086,.018),IVORY,.005)
    yield m
    m = Model('first_aid','응급 상자','workshop')
    suitcase(m,.547,.403,.227,'ede9d8')
    for w,h in ((.18,.064),(.064,.18)):
        m.box((0,.161,.118),(w,h,.018),BERRY,.005,PAINT)
    yield m
    m = Model('work_lamp','접이식 투광등','workshop')
    m.tube([(-.27,.286,0),(-.27,.029,-.157),(-.27,.029,.134),(.27,.029,.134),(.27,.029,-.157),(.27,.286,0)],.027,HONEY,STEEL)
    m.box(Y*.284,(.537,.372,.144),NAVY,.042,RUBBER,rx(-.148))
    m.box((0,.303,.084),(.464,.303,.034),HONEY,.013,STEEL,rx(-.148))
    m.box((0,.304,.095),(.392,.246,.025),'fff9c9',.008,LAMP,rx(-.148))
    for j in range(4):
        m.box((0,.239+.048*j,.129),(.32,.014,.017),IVORY,.004,lod=2)
    yield m
    m = Model('twin_can','노즐 연료통','workshop')
    for s in (-1,1):
        with m.at((s*.165,0,0)):
            m.box(Y*.216,(.292,.427,.218),BERRY if s==1 else TEAL,.036,STEEL)
            m.tube([(-.086,.407,0),(-.081,.508,0),(.039,.508,0),(.056,.412,0)],.024,IRON,STEEL)
            m.cyl((.097,.432,0),.048,.039,JET,RUBBER,n=10)
            for k in (-1,1):
                m.rail((.108*k,.091,.113),(-.108*k,.332,.113),.036,.02,IRON,STEEL,1,.006)
    yield m
    m = Model('safety_set','귀마개와 안전모','workshop')
    m.egg(Y*.141,(.206,.214,.193),HONEY,PAINT,n=16,rings=9)
    m.egg((0,.116,.064),(.23,.037,.277),'f5b731',n=14,rings=5)
    for s in (-1,1):
        m.box((s*.052,.334,0),(.022,.049,.152),GOLD,.008,lod=1)
        m.egg((s*.211,.139,0),(.057,.112,.089),JET,RUBBER,n=10,rings=5)
    m.tube([(cos(i*pi/12)*.221,.163+.231*sin(i*pi/12),0) for i in range(13)],.014,IRON,STEEL)
    yield m
    m = Model('shop_vac','습식 청소기','workshop')
    pair(m,.153,0,.058)
    m.cyl(Y*.228,.143,.341,SILVER,STEEL,n=18,rim=.024)
    m.cyl(Y*.431,.159,.131,RUST,STEEL,n=18,rim=.029)
    m.cyl(Y*.494,.108,.08,IRON,STEEL,n=15,rim=.012)
    m.tube([(0,.286,.126),(0,.274,.192),(.163,.139,.234),(.309,.073,.143),(.361,.165,.046),(.307,.329,-.06)],.029,NAVY,RUBBER)
    m.rod((.305,.314,-.056),(.246,.532,-.129),.027,SILVER,STEEL)
    yield m
    m = Model('chain_block','체인 블록','workshop')
    m.cyl(Y*.321,.194,.184,RUST,STEEL,rx(pi/2),18,rim=.034)
    m.cyl(Y*.321+Z*.09,.129,.039,IRON,STEEL,rx(pi/2),18)
    for s in (-1,1):
        for j in range(5):
            m.ring((s*.161,.062+j*.056,0),.046,.011,SILVER,STEEL,rx(pi/2) if j%2 else rz(pi/2),10,1,4)
    m.ring(Y*.513,.063,.016,GOLD,BRASS,rx(pi/2),16)
    m.box(Y*.045,(.444,.081,.286),BARK,.017,WOOD)
    yield m
    m = Model('spray_kit','분사기와 거품통','workshop')
    m.box(Y*.043,(.756,.081,.31),TEAL,.014,STEEL)
    for i in range(4):
        with m.at(((i-1.5)*.178,.082,0)):
            m.lathe(O,[(0,.067),(.176,.075),(.224,.07),(.271,.033),(.313,.032)],IVORY,n=12)
            m.cyl(Y*.133,.076,.126,[TEAL,HONEY,LAKE,BERRY][i],FABRIC,n=12)
            m.box((0,.351,.029),(.086,.079,.177),IRON,.018)
            m.box((0,.308,.112),(.03,.103,.037),RUST,.009,PAINT,rx(-.376),1)
    yield m
    m = Model('clamp','탁상 바이스','workshop')
    m.cyl(Y*.048,.186,.096,IRON,STEEL,n=16,rim=.012)
    m.box((0,.143,0),(.446,.138,.183),TEAL,.025,STEEL)
    for s in (-1,1):
        m.box((s*.119,.21,0),(.126,.232,.207),TEAL,.019,STEEL)
        m.box((s*.086,.32,0),(.101,.044,.274),ZINC,.008,STEEL)
    m.rod((-.272,.165,0),(.331,.165,0),.029,ZINC,STEEL,n=10)
    m.rod((.277,.027,0),(.277,.333,0),.014,ZINC,STEEL)
    for p in (.027,.333):m.bead((.277,p,0),.029,IRON,STEEL,1)
    yield m
    m = Model('radio','작업장 라디오','workshop')
    suitcase(m,.677,.364,.204,TEAL)
    for s in (-1,1):
        x = .182*s
        m.cyl((x,.17,.117),.123,.032,IRON,STEEL,rx(pi/2),18)
        m.ring((x,.17,.139),.106,.012,SILVER,STEEL,rx(pi/2),16,1)
        for j in range(5):
            m.box((x,.17+(j-2)*.031,.138),(.167,.011,.009),JET,.002,lod=2)
    for y in (.124,.249):
        m.cyl((0,y,.121),.043,.051,IVORY,PAINT,rx(pi/2),14,lod=1)
    m.rod((.23,.327,0),(.388,.559,0),.011,SILVER,STEEL,lod=1)
    yield m
    m = Model('rotary_saw','원형 절단기','workshop')
    m.box(Y*.045,(.688,.093,.397),JET,.022,RUBBER)
    m.cyl(Y*.237+Z*.067,.197,.064,IRON,STEEL,rx(pi/2),24)
    m.cyl(Y*.237+Z*.1,.163,.039,SILVER,STEEL,rx(pi/2),24)
    m.cyl(Y*.237+Z*.134,.041,.039,IRON,STEEL,rx(pi/2),8)
    m.tube([(.22*cos(i*pi/13),.235+.22*sin(i*pi/13),.094) for i in range(14)],.037,HONEY,STEEL,n=10)
    m.tube([(-.24,.046,0),(-.224,.437,0),(-.169,.511,0),(.126,.513,0)],.036,TEAL,STEEL,n=8)
    yield m
    m = Model('cordless','충전 드릴','workshop')
    m.box((.032,.072,0),(.274,.144,.207),NAVY,.033,RUBBER)
    m.box((.039,.24,0),(.132,.257,.129),HONEY,.026,RUBBER,rz(.112))
    m.cyl((0,.406,0),.105,.348,HONEY,STEEL,rz(pi/2),16,rim=.032)
    m.cyl((-.186,.406,0),.087,.119,NAVY,STEEL,rz(pi/2),12,top=.046)
    m.rod((-.209,.406,0),(-.395,.406,0),.014,SILVER,STEEL)
    for i in range(5):
        m.box((.017+i*.028,.399,.102),(.011,.047,.011),JET,.002,lod=1)
    yield m
    m = Model('roller_tray','도장 롤러와 트레이','workshop')
    m.box(Y*.055,(.682,.112,.433),IRON,.025,STEEL)
    m.box(Y*.099,(.601,.044,.355),LAKE,.017,PAINT)
    m.cyl((-.139,.199,0),.078,.339,CREAM,FABRIC,rx(pi/2),16,rim=.016)
    m.tube([(-.137,.199,.149),(-.137,.199,.201),(.014,.183,.201),(.063,.178,0),(.216,.179,0)],.014,SILVER,STEEL)
    m.rod((.175,.177,0),(.398,.177,0),.036,HONEY,RUBBER)
    yield m
    m = Model('flask_rack','황동 밸브통','workshop')
    m.box(Y*.051,(.557,.102,.301),TIMBER,.018,WOOD)
    for s in (-1,1):
        with m.at((s*.122,.071,0)):
            m.cyl(Y*.179,.091,.351,LAKE if s==1 else RUST,STEEL,n=16,rim=.066)
            m.cyl(Y*.361,.042,.084,BRONZE,BRASS,n=10)
            m.ring(Y*.412,.069,.013,BERRY,STEEL,n=12)
            gauge(m,(0,.382,.071),.049)
    yield m

def models():
    yield from shelves()
    m = Model('rolling_chest','바퀴 달린 정비대','workshop')
    for s in (-1,1): pair(m,.526,.238*s,.081)
    m.box(Y*.662,(1.362,.981,.681),BERRY,.049,STEEL)
    m.box(Y*1.165,(1.412,.111,.728),NAVY,.023,RUBBER)
    for j in range(5):
        y = .283+j*.176
        m.box((0,y,.348),(1.26,.154,.058),RUST,.018,STEEL)
        m.box((0,y+.04,.378),(1.096,.047,.042),ZINC,.014,STEEL)
    yield m
    m = Model('tire_column','오프로드 타이어 더미','workshop')
    for j in range(3):
        with m.at((.029*sin(j),.192+.389*j,0),j*.59):
            m.lathe(O,[(-.192,.443),(-.163,.51),(-.119,.596),(.119,.596),(.163,.51),(.192,.421)],JET,RUBBER,n=24)
            m.cyl(Y*.193,.338,.014,IRON,STEEL,n=22)
            m.ring(Y*.194,.373,.033,SILVER,STEEL,n=22)
            m.ring(Y*.192,.473,.009,'555965',RUBBER,n=26,lod=1)
            for k in range(24):
                with m.at(O,k*tau/24,lod=1):
                    m.box((0,0,.593),(.093,.266,.031),'34393d',.006,RUBBER,rz(.232))
    yield m
    m = Model('lubricant','오일 드럼','workshop')
    m.cyl(Y*.55,.364,1.084,TEAL,STEEL,n=24,rim=.033)
    m.cyl(Y*.552,.369,.274,IVORY,STEEL,n=24)
    for y in (.047,.372,.714,1.071):
        m.ring(Y*y,.367,.023,IRON,STEEL,n=24)
    m.cyl((.183,1.096,0),.066,.043,BRONZE,BRASS,n=10,lod=1)
    yield m
    m = Model('sawhorse','안전 가림대','workshop')
    for s in (-1,1):
        for j in (-1,1):
            m.rail((.762*s,0,j*.267),(.762*s,1.055,-j*.041),.103,.09,IRON,STEEL)
        m.box((.76*s,1.04,0),(.122,.154,.124),HONEY,.014,LAMP,lod=1)
    m.box((0,.804,0),(1.965,.282,.121),IVORY,.019)
    for j in range(9):
        m.box(((j-4)*.216,.801,0),(.102,.267,.124),RUST,.009,PAINT,rz(-.407))
    yield m
    m = Model('cone','고무 라바콘','workshop')
    m.box(Y*.039,(.47,.079,.47),JET,.019,RUBBER)
    m.lathe(O,[(.06,.203),(.114,.172),(.339,.128),(.493,.098),(.668,.063),(.791,.048)],RUST,n=16)
    m.cyl(Y*.397,.138,.145,IVORY,n=16,top=.105)
    m.cyl(Y*.624,.086,.104,IVORY,n=16,top=.064)
    yield m

    m = Model('shelf','철제 부품 선반','workshop')
    m.box((0,1.164,-.268),(3.448,2.324,.423),'8e5942',.041,WOOD)
    for i in range(4):
        m.box((0,.134+.724*i,.078),(3.461,.127,.844),IVORY,.029,STEEL)
        m.box((0,.147+.724*i,.502),(3.42,.052,.028),OAK,.007,WOOD,lod=1)
        for x in (-1.124,0,1.124):
            h=.127+.724*i
            if i==3: continue
            m.box((x,h,.523),(.35,.083,.029),IRON,.009,STEEL,lod=1)
            m.box((x-.016,h,.541),(.206,.037,.013),'f0dfb9',.006,lod=2)
            m.bead((x+.134,h,.543),.021,HONEY,BRASS,lod=2)
    for x in (-1.68,-.565,.565,1.68):
        m.box((x,1.174,.007),(.063,2.351,.086),WALNUT,.016,WOOD,lod=1)
        m.box((x,1.185,.422),(.048,2.357,.066),TEAL,.012,STEEL,lod=1)
        for h in (.149,.868,1.585,2.314):
            m.cyl((x,h,.474),.032,.042,BRONZE,BRASS,rx(pi/2),n=6,lod=2)
    m.box((0,2.379,.123),(3.48,.043,.706),TIMBER,.016,WOOD,lod=1)
    for i in range(3):
        m.box((0,.785+i*.724,.212),(2.986,.047,.126),'fce8b1',.014,LAMP,lod=1)
    yield m

    m = Model('dispatch','출동 창고 대여대','workshop')
    m.box((0,.665,0),(3.238,1.199,1.392),TEAL,.058,WOOD)
    m.box((0,1.302,0),(3.511,.149,1.562),OAK,.041,WOOD)
    m.box((0,.101,0),(3.274,.169,1.422),WALNUT,.031,WOOD)
    for h in (.244,1.179):
        m.box((0,h,.704),(3.293,.076,.064),CREAM,.012,WOOD)
    for i in range(15):
        m.box(((i-7)*.207,.698,.698),(.199,.851,.05),tone(TEAL,.879+.157*sin(i)),.009,WOOD,lod=1)
    for s in (-1,1):
        m.box((s*1.572,.669,.714),(.106,1.198,.097),IVORY,.016,WOOD)
        m.box((s*.974,.689,.749),(.799,.066,.051),GOLD,.012,BRASS,lod=1)
        m.cyl((s*1.412,.687,.755),.039,.018,BRONZE,BRASS,rx(pi/2),n=8,lod=2)
    m.cyl((0,.697,.758),.413,.083,'1d5955',PAINT,rx(pi/2),n=24)
    m.cyl((0,.697,.811),.345,.048,CREAM,PAINT,rx(pi/2),n=6)
    for s in (-1,1):
        m.rod((s*.166,.854,.853),(-s*.174,.542,.853),.029,IRON,STEEL,n=9,lod=1)
        m.ring((s*.178,.859,.853),.056,.021,IRON,STEEL,rx(pi/2),n=12,lod=1)
        m.bead((s*.19,.529,.848),.051,RUST,PAINT,lod=1)
    yield m

    m = Model('rental_terminal','대여 확인 단말기','workshop')
    m.box((0,.054,0),(.681,.108,.375),JET,.024,RUBBER)
    m.cyl((0,.165,0),.084,.206,SILVER,STEEL,rim=.016)
    with m.at((0,.358,0),rx(-.123)):
        m.box(O,(.754,.413,.104),NAVY,.039,STEEL)
        m.box((0,.01,.052),(.654,.32,.032),'a8dbcb',.014,LAMP,lod=1)
        m.box((-.221,.01,.071),(.143,.251,.013),TEAL,.006,lod=1)
        for j in range(3):
            m.box((.097,.092-j*.077,.071),(.316-j*.048,.029,.014),SPRUCE,.006,lod=2)
        m.bead((.313,-.176,.056),.016,'a0ec6e',LAMP,lod=2)
    m.box((0,.071,.203),(.673,.062,.139),'435458',.018,STEEL,lod=1)
    for i in range(7):
        m.box(((i-3)*.08,.103,.215),(.065,.026,.056),CREAM if i<6 else RUST,.008,lod=2)
    yield m

    m = Model('dispatch_roof','곡선 천막 출동 지붕','workshop')
    for s in (-1,1):
        m.cyl((s*5.2,2.148,0),.117,4.303,'78563d',WOOD,n=16)
        for y in (.244,2.711,4.11):
            m.cyl((s*5.2,y,0),.154,.167,BRONZE,BRASS,n=14,rim=.012,lod=1)
        m.rail((s*5.2,2.792,0),(s*4.248,4.176,0),.181,.171,OAK)
        m.rail((s*5.2,2.971,0),(s*5.2,3.649,2.561),.146,.133,TIMBER)
    m.box((0,4.153,0),(11.887,.213,.32),WALNUT,.039,WOOD)
    m.box((0,3.618,2.556),(12.145,.184,.205),TIMBER,.045,WOOD)
    # Glued ribs under the fabric follow the fold at each knot.
    def curve0(k):
        return (4.512-.782*(k/5)**1.77,-1.874+.91*k)
    for col in (-5.2,-2.397,0,2.397,5.2):
        m.tube([(col,curve0(k)[0]-.068,curve0(k)[1]-.007) for k in range(6)],
               .061,TIMBER,WOOD,n=8,lod=1)
    for s in (-1,1):
        # The board projects past the valance. Mount it to the front beam.
        m.box((s*2.397,3.58,2.715),(.15,.162,.282),IRON,.014,STEEL,lod=1)
    for i in range(19):
        x=(i-9)*.631
        c=CREAM if i%2 else RUST
        # Folded canvas from the rear seam to the valance.
        left,right = (i-9.5)*.631,(i-8.5)*.631
        for j in range(5):
            h,z=curve0(j)
            yy,zz=curve0(j+1)
            m.sheet([(left,h,z),(left,yy,zz),(right,yy,zz),(right,h,z)],c,FABRIC)
        m.box((x,3.518,2.721),(.637,.432,.097),c,.025,FABRIC)
        m.egg((x,3.314,2.721),(.317,.117,.048),c,FABRIC,n=10,rings=5,lod=1)
        m.tube([(left,*curve0(k)) for k in range(6)],.017,'efc689',FABRIC,n=6,lod=1)
        if i%2==0:
            m.cyl((x,3.704,2.332),.052,.19,WALNUT,WOOD,n=10,lod=1)
            m.bead((x,3.538,2.332),.095,'ffdc90',LAMP,1)
    m.box((0,3.727,2.935),(5.689,1.214,.211),WALNUT,.067,WOOD)
    m.box((0,3.727,3.041),(5.456,1.013,.062),TEAL,.028)
    for s in (-1,1):
        for yy in (3.426,4.031):
            m.cyl((s*2.538,yy,3.076),.053,.043,GOLD,BRASS,rx(pi/2),8,1)
        m.box((s*2.033,3.721,3.084),(.588,.057,.038),CREAM,.017,WOOD,lod=1)
    yield m

    m = Model('dealer','차량 딜러 부스','workshop')
    m.box((0,.464,.595),(2.74,.84,.412),TEAL,.024,WOOD)
    m.box((0,.865,.621),(3.04,.106,.551),OAK,.033,WOOD)
    for i in range(13):
        m.box(((i-6)*.209,.459,.806),(.194,.73,.046),tone(TEAL,.905+.133*cos(i)),.011,WOOD,lod=1)
    for h in (.138,.771):
        m.box((0,h,.825),(2.752,.055,.057),CREAM,.009,WOOD)
    for s in (-1,1):
        m.box((s*1.263,1.45,-.362),(.142,2.9,.142),TIMBER,.024,WOOD)
        m.rail((s*1.267,1.962,-.362),(s*1.267,2.807,.627),.11,.091,TIMBER)
        for h in (.103,2.201):
            m.box((s*1.263,h,-.362),(.169,.172,.169),BRONZE,.026,BRASS,lod=1)
    m.box((0,2.789,-.354),(3.621,.149,.235),WALNUT,.039,WOOD)
    for k in range(11):
        x=(k-5)*.337
        c=HONEY if k%2==0 else IVORY
        m.box((x,2.962,0),(.338,.134,2.059),c,.022,FABRIC,rx(.107))
        m.egg((x,2.773,1.016),(.167,.161,.058),c,FABRIC,n=10,lod=1)
    m.box((0,2.671,1.097),(2.337,.358,.106),CREAM,.032,WOOD)
    for s in (-1,1):
        m.cyl((s*1.02,2.661,1.157),.074,.048,BRONZE,BRASS,rx(pi/2),n=8,lod=1)
    m.box((0,.436,.868),(.873,.264,.058),NAVY,.019,STEEL,lod=1)
    m.box((0,.518,.906),(.56,.123,.028),CREAM,.023,lod=1)
    m.box((0,.445,.917),(.662,.094,.021),GOLD,.009,lod=1)
    for s in (-1,1):
        m.cyl((s*.197,.389,.934),.061,.03,JET,RUBBER,rx(pi/2),n=9,lod=1)
        m.cyl((s*.197,.389,.959),.032,.021,SILVER,STEEL,rx(pi/2),n=7,lod=2)
    yield m

    m = Model('keys','차량 열쇠 진열장','workshop')
    m.box((0,.04,0),(.691,.081,.327),WALNUT,.019,WOOD)
    m.box((0,.282,-.072),(.635,.473,.079),TIMBER,.062,WOOD)
    m.box((0,.283,-.028),(.565,.381,.029),TEAL,.013)
    for i in range(3):
        x=(i-1)*.177
        m.cyl((x,.414,.021),.025,.092,BRONZE,BRASS,rx(pi/2),n=9,lod=1)
        m.ring((x,.381,.027),.052,.008,'ffdf92',BRASS,rx(pi/2),n=11,lod=1)
        m.box((x,.192,.027),(.036,.167,.028),SILVER,.007,STEEL,lod=1)
        m.box((x,.302,.031),(.089,.098,.048),[HONEY,IVORY,RUST][i],.021)
        for j in range(3):
            m.box((x+.026,.131+j*.036,.027),(.031,.021,.027),SILVER,.004,STEEL,lod=2)
    yield m
