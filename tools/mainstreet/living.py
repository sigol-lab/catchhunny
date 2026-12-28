"""Hand-built furnishings. Never change the 41..60 plot IDs or joint origins.
Each silhouette has a coarse, medium and close tier. Small moving sections
are separate meshes in the same library and pivot about their actual hinges.
"""
from mesh import *
from moving import BOTH, CORAL, MAPLE, PECAN, MINT, TAR, COTTON, dye, pillow, legs, blossom
POT='c26849'
MILK='ffe7bd'
CHALK='ede6ce'
CHOC='4a2921'
TEALBLUE='37778a'
PLUM='856ba3'
PALE='bbdbda'
CHAR='393640'
SMOKE='59504e'
NIGHT='253541'
SPEC=[
 ('breeze','산들바람 누빔 소파',2.65,1.23,1.16,'7ab9ba'),
 ('veil','별빛 커튼 침대',2.68,2.42,2.14,'826eaa'),
 ('peach','천도복숭아 빈백',1.28,1.03,1.31,'ed937e'),
 ('mantle','벽난로와 탁상시계',2.02,2.13,.63,'ad6550'),
 ('meadow','자수 꽃매트',2.48,.037,2.48,'de955a'),
 ('moon','달을 보는 토끼등',.78,1.56,.68,'82acc1'),
 ('lagoon','산호초 수족관',1.91,1.63,.7,'418b8e'),
 ('weave','라탄 삼단 가리개',2.16,1.95,.48,'cb9452'),
 ('basin','황동 수전 세면대',2.29,2.06,.75,'72a6a5'),
 ('enamel','주물 욕조',2.19,1.13,1.11,'a3d3c9'),
 ('press','골목 커피 로스터',1.86,1.59,.83,'368479'),
 ('buns','갓 구운 빵 진열장',1.75,1.78,.71,'d99653'),
 ('gram','빈티지 턴테이블',1.5,1.09,.76,'995039'),
 ('upright','호두나무 피아노',1.92,1.52,.83,'714b41'),
 ('folk','통기타와 가죽끈',.9,1.67,.68,'c47948'),
 ('palette','전망대의 노을 그림',1.19,1.83,.76,'c68855'),
 ('arc','복고풍 게임 캐비닛',1.03,1.97,1.05,'467a9c'),
 ('tower','고양이 캣타워',1.42,1.96,.89,'e8a372'),
 ('treadle','실패와 재봉틀',1.71,1.47,.85,'d47769'),
 ('porch','줄무늬 차양 그네',2.77,2.49,1.52,'67a69b')
]


def post(m,x,z,y,d=.05,ink=OAK):
    m.cyl((x,y/2,z),d,y,ink,WOOD,n=14,rim=.01)
    for h in [.074,y-.126]:
        m.cyl((x,h,z),d+.011,.049,BRONZE,BRASS,n=14,lod=1,rim=.006)
        m.ring((x,h+.047,z),d,.009,PECAN,WOOD,0,14,2)


def stud(m,p,r=.021,c=GOLD):
    m.cyl(p,r,.019,c,BRASS,rx(pi*.5),10,1,.004)


def base(m,w,d,h,shade,foot=.126,doors=2):
    legs(m,w-.197,d-.157,foot+.026,.049)
    m.box((0,(h+foot)*.5,0),(w,h-foot,d),shade,.028,WOOD)
    for y in [h-.017,foot+.037]:
        m.box((0,y,0),(w+.032,.066,d+.035),PECAN,.022,WOOD,lod=1)
    for j in range(doors):
        x=(j-(doors-1)*.5)*(w-.042)/doors
        with m.at((x,foot+(h-foot)*.5,d*.5)):
            a=(w-.042)/doors-.021
            m.box(O,(a,h-foot-.145,.05),tone(shade,1.23),.022,WOOD)
            m.box((0,0,.037),(a-.083,h-foot-.23,.036),shade,.014,WOOD,lod=1)
            for k in range(5):
                m.box(((k-2)*(a-.12)/5,0,.055),(.011,h-foot-.26,.007),tone(shade,.76),.003,WOOD,lod=2)
            m.rod((-.073,.0,.085),(.073,.0,.085),.018,GOLD,BRASS,8,1)
            for s in BOTH:
                m.rod((.072*s,0,.044),(.072*s,0,.086),.015,BRONZE,BRASS,8,1)
    m.box((0,h,0),(w+.067,.078,d+.066),OAK,.024,WOOD)


def bouquet(m,p,s=1.):
    p=Vector(p)
    m.cyl(p+Y*.093*s,.094*s,.187*s,POT,PAINT,n=13,top=.128*s,rim=.008)
    m.cyl(p+Y*.192*s,.131*s,.043*s,IVORY,n=14)
    m.cyl(p+Y*.214*s,.109*s,.009*s,BARK,STONE,n=12,lod=1)
    for k in range(7):
        d=circle(k*2.4)
        stem=(d*.108+Y*(.025+.066*(k%3)))*s
        m.egg(p+Y*.256*s+stem,(.039*s,.145*s,.033*s),FERN if k%2 else LIME,LEAF,Y.rotation_difference(stem).to_matrix(),8,4,lod=1)


def breeze(m,c):
    legs(m,2.157,.784,.245,.073)
    m.box((0,.226,0),(2.424,.218,.984),BARK,.05,WOOD)
    with dye(m):
        pillow(m,(0,.311,0),(2.48,.277,1.012),c,seam=PECAN)
        for s in BOTH:
            pillow(m,(1.133*s,.602,0),(.359,.693,1.117),c,soft=.49,seam=IVORY)
            pillow(m,(.489*s,.843,-.371),(1.065,.731,.334),tone(c,.96),rx(-.16),seam=MINT)
    for s in BOTH:
        pillow(m,(.485*s,.478,.078),(.967,.226,.934),COTTON,seam=OAK)
        for y in [.814,1.034]:
            for x in [.257,.495,.733]:
                m.egg((s*x,y,-.21-(y-.85)*.16),(.03,.028,.021),CREAM,FABRIC,n=8,rings=5,lod=1)
        pillow(m,(s*.817,.755,-.047),(.415,.473,.237),PINK if s<0 else HONEY,(-.18,s*.12,s*.187),.661,CREAM)
        blossom(m,(s*.803,.756,.08),.077,CREAM)
        for k in range(18):
            m.box((s*(.055+k*.051),.429,.522),(.027,.007,.009),MAPLE,.0,FABRIC,lod=2)


def veil(m,c):
    for s in BOTH:
        for t in BOTH:
            post(m,1.217*s,.947*t,2.281,.058)
            m.egg((1.217*s,2.321,.947*t),(.091,.091,.091),GOLD,BRASS,n=12,rings=6)
            with dye(m):
                for j in range(4):
                    m.egg((s*(1.058+j*.052),1.59,t*(.902+.029*sin(2*j))),(.067+.009*j,.704,.079),tone(c,.891+.058*j),FABRIC,rz(s*(j-1.5)*.119),n=10,rings=9,lod=1 if j%2 else 0)
                m.egg((1.184*s,.797,t*.91),(.15,.387,.124),c,FABRIC,rz(s*.22),n=12,rings=8)
            m.ring((s*1.177,1.046,t*.905),.151,.022,GOLD,BRASS,n=16,lod=1)
        m.box((s*1.219,2.28,0),(.073,.098,1.95),OAK,.027,WOOD)
        m.box((0,2.271,s*.938),(2.437,.116,.099),OAK,.028,WOOD)
        for j in range(11):
            t=(j-5)/5
            m.egg((t*1.046,2.238+.07*abs(t),s*.943),(.143,.116,.053),IVORY if j%2 else tone(c,1.32),FABRIC,n=9,rings=6,lod=1)
            if j%2: m.bead((t*1.046,2.122+.07*abs(t),s*.954),.032,HONEY,LAMP,2)
    m.box((0,.285,0),(2.46,.281,1.997),PECAN,.065,WOOD)
    m.box((0,.796,-.912),(2.281,1.13,.168),OAK,.067,WOOD)
    pillow(m,(0,.511,0),(2.312,.23,1.894),IVORY,seam=TIMBER)
    with dye(m): pillow(m,(0,.629,.231),(2.289,.165,1.452),c,seam=CREAM)
    for i in range(7):
        for j in range(4):
            x,z=(i-3)*.296,.24+(j-1.5)*.299
            m.egg((x,.711-.013*(abs(i-3)/3)**4,z),(.032,.008,.032),IVORY,FABRIC,n=8,rings=4,lod=1)
            if (i+j)%2:
                m.ring((x,.703,z),.057,.007,MAPLE,FABRIC,n=12,lod=2)
    for s in BOTH:
        pillow(m,(s*.538,.869,-.632),(.968,.251,.465),MILK,rx(.877),.47,seam=PINK)


def peach(m,c):
    # A pinched top, lumbar crescent, cord piping, and peach leaf handle.
    with dye(m):
        pillow(m,(0,.271,.04),(1.203,.538,1.163),c,soft=.796,seam=CREAM)
        m.egg((0,.539,-.246),(.57,.496,.381),tone(c,.89),FABRIC,rx(-.237),22,12)
        for s in BOTH:
            m.egg((s*.464,.389,.037),(.164,.296,.492),tone(c,1.08),FABRIC,rx(.281),16,9)
    for s in BOTH:
        pts=[(s*sin(a)*.53,.382+cos(a)*.576,-.416+.236*sin(a)+.194*cos(a)) for a in [j*pi/31 for j in range(17)]]
        m.tube(pts,.012,CREAM,FABRIC,6,1)
    m.egg((.114,.983,-.331),(.143,.035,.075),JADE,LEAF,rz(.413),14,7)
    m.tube([(0,.94,-.34),(-.064,1.0,-.31),(-.051,1.059,-.322)],.019,BARK,WOOD,7,1)
    for s in BOTH: m.bead((s*.084,.832,-.047),.024,CHOC,RUBBER,1)


def mantle(m,c):
    m.box((0,.163,0),(2.0,.303,.616),SMOKE,.053,STONE)
    m.box((0,.874,-.142),(1.792,1.22,.253),NIGHT,.037,STONE)
    for s in BOTH:
        for j in range(5):
            with dye(m):
                m.box((s*.737,.405+j*.218,0),(.419,.205,.533),tone(c,.783+j*.055),.037,STONE)
            m.box((s*.739,.51+j*.218,.032),(.37,.019,.44),MILK,.007,STONE,lod=1)
    for k in range(9):
        angle = (k-4)*.199
        m.box((.851*sin(angle),.546+.84*cos(angle),.006),(.204,.304,.522),OAK if k==4 else tone(c,1.+.143*sin(k)),.038,STONE,rz(-angle))
    m.box((0,1.565,0),(1.924,.151,.559),OAK,.024,WOOD)
    m.box((0,1.654,0),(2.009,.09,.622),WALNUT,.024,WOOD)
    for k in range(3):
        p = Vector(((k-1)*.26,.413,.163))
        m.cyl(p,.102,.26,PECAN,WOOD,rx(pi*.5),15)
        m.cyl(p+Z*.135,.079,.015,MAPLE,WOOD,rx(pi*.5),14,1)
        m.ring(p+Z*.144,.047,.005,BARK,WOOD,rx(pi*.5),14,2)
    for i in range(7):
        m.rod(((i-3)*.153,.32,.307),((i-3)*.153,.534,.307),.017,IRON,STEEL,8,1)
    m.rod((-.49,.532,.307),(.49,.532,.307),.023,IRON,STEEL,10)
    p=Vector((.534,1.876,0))
    m.cyl(p,.191,.131,BRONZE,BRASS,rx(pi*.5),24,rim=.023)
    m.cyl(p+Z*.072,.158,.023,CREAM,PAINT,rx(pi*.5),22,1)
    for j in range(12): stud(m,p+Z*.085+Vector((.137*sin(j*pi/6),.137*cos(j*pi/6),0)),.008,BARK)
    for d in [(0,.121,0),(.061,-.053,0)]: m.rod(p+Z*.094,p+Z*.094+Vector(d),.008,CHAR,STEEL,6,1)
    bouquet(m,(-.54,1.704,0),.85)


def meadow(m,c):
    m.cyl((0,.009,0),.981,.018,PECAN,FABRIC,n=40)
    for i in range(12):
        with m.at(O,i*tau/12):
            with dye(m):
                m.egg((0,.016,.913),(.304,.011,.339),tone(c,1.-.072*(i%2)),FABRIC,n=16,rings=6)
            for k in range(6):
                m.box(((k-2.5)*.043,.018,1.205),(.022,.009,.092),IVORY,.003,FABRIC,lod=2)
    for i in range(5):
        m.ring((0,.02,0),.422+i*.09,.049,CREAM if i%2 else HONEY,FABRIC,n=36,lod=1,wire=7)
    m.cyl((0,.021,0),.488,.019,MAPLE,FABRIC,n=36)
    for i in range(10):
        p=circle(i*pi/5)*.251
        m.egg(p+Y*.036,(.069,.008,.176),IVORY,FABRIC,rot(i*pi/5),10,4,1)
    m.cyl((0,.034,0),.14,.011,BERRY,FABRIC,n=20)

def moon(m,c):
    m.lathe((0,0,0),[(0,.244),(.019,.289),(.085,.292),(.147,.218),(.178,.186)],TEALBLUE,STEEL,n=26)
    m.ring((0,.086,0),.286,.012,GOLD,BRASS,n=26,lod=1)
    with dye(m):
        m.cyl((0,.571,-.061),.047,.871,c,STEEL,n=17,rim=.012)
        m.egg((0,.36,.021),(.222,.239,.206),c,FABRIC,n=18,rings=11)
    m.egg((0,.639,.091),(.256,.226,.221),IVORY,FABRIC,n=19,rings=10)
    for side in BOTH:
        m.egg((side*.129,.881,.012),(.078,.174,.068),CREAM,FABRIC,rz(-side*.266),12,7)
        m.egg((side*.137,.912,.061),(.041,.113,.024),PINK,FABRIC,rz(-side*.266),10,5,1)
        m.egg((side*.091,.651,.293),(.02,.032,.013),CHOC,n=9,rings=5)
        m.egg((side*.135,.592,.272),(.051,.027,.01),PINK,n=10,rings=5,lod=1)
        m.egg((side*.203,.399,.118),(.054,.111,.067),IVORY,FABRIC,rz(side*.384))
    m.egg((0,.61,.308),(.024,.018,.017),CORAL)
    m.cyl((0,1.091,-.031),.319,.067,BRONZE,BRASS,n=29,rim=.021)
    for k in range(30):
        a=k*tau/30
        with m.at((0,1.11,-.031),a):
            m.sheet([(-.034,0,.317),(.034,0,.317),(.023,.35,.241),(-.023,.35,.241)],'ffde92' if k%2 else 'ffe9ba',LAMP)
    with dye(m): m.ring((0,1.466,-.031),.24,.021,c,FABRIC,n=32)
    m.cyl((0,1.454,-.031),.24,.021,IVORY,LAMP,n=26)
    m.bead((0,1.51,-.031),.04,GOLD,BRASS,0)


def lagoon(m,c):
    with dye(m):
        base(m,1.799,.572,.692,c,foot=.105,doors=3)
    m.box((0,1.083,-.278),(1.84,.811,.091),'387783',.03,WATER)
    m.box((0,1.553,0),(1.891,.136,.68),NAVY,.041,STEEL)
    m.box((0,1.486,.034),(1.56,.023,.32),'8af1eb',.008,LAMP,lod=1)
    for s in BOTH:
        for j in BOTH: m.cyl((s*.885,1.11,j*.277),.037,.824,IRON,STEEL,n=12,rim=.008)
    rng=Random(80)
    for i in range(30):
        p = Vector((rng.uniform(-.798,.798),rng.uniform(.722,.783),rng.uniform(-.13,.216)))
        m.egg(p,(.087,.063,.07),[MAPLE,CHALK,IVORY,BRONZE][i%4],STONE,lod=i%2)
        if i%3==0:
            for t in BOTH:
                m.egg(p-Z*.109+Y*.143,(.047,.263,.038),[FERN,LIME,MOSS][(i//3)%3],LEAF,rz(.33*t),9,5,lod=1)
    for j in range(6):
        m.bead((.599-.033*cos(j),.922+.086*j,.131),.021+.003*(j%3),PALE,DARK_GLASS,2)


def shoal(m):
    for i,c in enumerate([CORAL,HONEY,'62d5ec']):
        with m.at(((i-1)*.407,-.081+.173*sin(i*1.47),.095),.12*sin(i)):
            m.egg(O,(.162,.094,.067),c,PAINT,n=16,rings=7)
            m.egg(O,(.042,.098,.071),CREAM,n=10,rings=6,lod=1)
            for s in BOTH:
                m.egg((-.17,s*.039,0),(.056,.074,.024),c,angle=rz(s*.57))
                m.egg((.102,.017,s*.049),(.017,.017,.011),NIGHT)
                m.egg((-.053,-.031,.057*s),(.05,.029,.011),CREAM,angle=rz(.228),lod=1)


def weave(m,c):
    for j in range(-1,2):
        with m.at((j*.68,0,abs(j)*.126-.063),-.345*j):
            with dye(m):
                for t in BOTH:
                    post(m,t*.317,0,1.89,.037,c)
                    m.bead((t*.317,1.908,0),.045,GOLD,BRASS,1)
                for h in [.106,1.835]: m.box((0,h,0),(.648,.112,.061),c,.024,WOOD)
                m.box((0,.98,-.007),(.611,1.652,.027),OAK,.009,FABRIC)
            for i in range(12):
                x=(i-5.5)*.049
                m.rod((x,.162,.016),(x,1.776,.016),.009,PECAN,WOOD,6,1)
            for i in range(24):
                y=.193+i*.067
                for s in BOTH:
                    m.rod((-.292,y,.026*s),(.292,y,.026*s),.012,MAPLE if i%2 else TIMBER,WOOD,6,2)
            for y in [.3,1.61]:
                for s in BOTH: stud(m,(s*.315,y,.045),.017)


def faucet(m,x,y,z):
    p=Vector((x,y,z))
    m.cyl(p+Y*.031,.063,.082,GOLD,BRASS,n=12,rim=.009)
    m.tube([p+Vector((0,.073,0)),p+Vector((0,.209,0)),p+Vector((0,.268,.028)),p+Vector((0,.289,.101)),p+Vector((0,.282,.177)),p+Vector((0,.249,.224)),p+Vector((0,.196,.224))],.024,BRONZE,BRASS,10)
    for s in BOTH:
        v=p+X*.152*s+Y*.046
        m.cyl(v,.038,.103,BRONZE,BRASS,n=12,rim=.008,lod=1)
        m.rod(v-X*.057+Y*.066,v+X*.057+Y*.066,.014,IVORY,PAINT,7,1)
        m.bead(v+Y*.077,.017,BERRY if s<0 else TEALBLUE,PAINT,2)


def basin(m,c):
    with dye(m):
        base(m,2.186,.614,.812,c,foot=.144,doors=4)
    m.box((0,.852,.015),(2.275,.057,.726),IVORY,.025,STONE)
    m.box((0,1.447,-.299),(2.199,1.107,.061),PECAN,.026,WOOD)
    for s in BOTH:
        x=s*.523
        faucet(m,x,.877,-.214)
        m.lathe((x,.866,.073),[(0,.223),(.054,.28),(.123,.344),(.17,.334),(.175,.303),(.138,.298),(.054,.187)],CHALK,PAINT,n=24,depth=.704,caps=False)
        m.egg((x,.913,.073),(.198,.009,.157),PALE,DARK_GLASS,n=18,rings=4)
        m.cyl((x,1.56,-.231),.429,.081,GOLD,BRASS,rx(pi*.5),26,rim=.021)
        m.cyl((x,1.56,-.181),.395,.029,'b0d6d7',DARK_GLASS,rx(pi*.5),30,rim=.021)
        for j in range(3):
            m.egg((x+(j-1)*.111,1.971,-.178),(.034,.034,.053),'ffdaa8',LAMP,lod=1)
    bouquet(m,(0,.879,0),.672)


def enamel(m,c):
    for s in BOTH:
        for a in BOTH:
            m.egg((.655*s,.14,.311*a),(.118,.143,.099),BRONZE,BRASS,n=12,rings=7)
            m.ring((.655*s,.1,.311*a),.109,.012,GOLD,BRASS,n=13,lod=1)
    with dye(m):
        m.lathe((0,.202,0),[(.0,.714),(.07,.872),(.311,1.009),(.54,1.054),(.634,1.089)],c,PAINT,n=40,depth=.493)
    m.lathe((0,.812,0),[(0,1.053),(.031,1.092),(.079,1.062),(.096,.998),(.056,.931),(-.059,.877),(-.085,.851)],IVORY,PAINT,n=40,depth=.492,caps=False)
    m.egg((0,.806,0),(.936,.015,.471),'80ccd4',WATER,n=36,rings=5)
    faucet(m,-.662,.839,-.285)
    rng=Random(62)
    for i in range(24):
        r=rng.uniform(.022,.061)
        p=Vector((rng.uniform(-.565,.561),.818,rng.uniform(-.349,-.209)))
        m.egg(p,(r,r*.72,r),IVORY,PAINT,lod=1 if i%2 else 2)
    m.egg((.311,.853,.082),(.106,.068,.067),HONEY,n=14,rings=7)
    m.bead((.252,.938,.092),.054,HONEY,PAINT,0,12)
    m.egg((.2,.934,.104),(.034,.017,.032),CORAL)
    m.bead((.232,.95,.137),.011,JET,lod=1)

def cup(m,p,ink):
    with m.at(p):
        m.cyl(Y*.059,.071,.117,ink,n=14,rim=.012)
        m.cyl(Y*.118,.061,.009,CHOC,n=16,lod=1)
        m.ring((.078,.061,0),.036,.011,ink,PAINT,rx(pi*.5),12,1)
        m.ring((0,.012,0),.087,.012,CREAM,PAINT,n=14,lod=1)


def press(m,c):
    with dye(m): base(m,1.756,.7,.862,c,.17,3)
    m.box((-.264,.944,0),(.991,.108,.562),IRON,.032,STEEL)
    m.box((-.264,1.218,-.185),(.976,.509,.245),SILVER,.033,STEEL)
    with dye(m):
        m.box((-.264,1.425,.012),(1.043,.238,.614),c,.054,STEEL)
    for j in range(2):
        x=-.459+j*.368
        m.cyl((x,1.27,.157),.088,.125,BRONZE,BRASS,n=14,rim=.013)
        m.rod((x,1.252,.159),(x+.115,1.226,.351),.026,WALNUT,WOOD,n=10,lod=1)
        cup(m,(x,1.,.16),CREAM)
        for k in [-1,0,1]: stud(m,(x+.079*k,1.448,.326),.022,'ec6145' if k==1 else GOLD)
    x=.546
    m.cyl((x,1.086,-.122),.176,.358,NAVY,STEEL,n=18,rim=.032)
    m.cyl((x,1.379,-.122),.103,.266,BARK,DARK_GLASS,n=18,top=.196,rim=.021)
    m.cyl((x,1.533,-.122),.209,.043,BRONZE,BRASS,n=18,rim=.012)
    cup(m,(.442,.911,.225),TEALBLUE)
    cup(m,(.691,.911,.216),PINK)
    m.rod((.085,1.249,.016),(.108,1.011,-.018),.022,SILVER,STEEL,n=8,lod=1)


def buns(m,c):
    with dye(m):
        base(m,1.656,.593,.747,c)
        m.box((0,1.686,0),(1.726,.127,.699),c,.036,WOOD)
    m.box((0,1.187,-.287),(1.623,.948,.056),PECAN,.024,WOOD)
    for s in BOTH:
        for t in BOTH:
            m.rail((s*.778,.797,t*.295),(s*.778,1.632,t*.295),.072,.093,OAK)
    rng=Random(28)
    for k in range(2):
        y=.796+k*.427
        m.box((0,y,0),(1.665,.077,.643),COTTON,.023,WOOD)
        for j in range(3):
            x=(j-1)*.483
            m.box((x,y,.339),(.207,.102,.018),BRONZE,.008,BRASS,lod=1)
            m.box((x,y,.353),(.188,.084,.009),IVORY,.003,PAINT,lod=2)
            if k==0:
                m.egg((x,y+.163,0),(.213,.134,.233),'c97531',n=19,rings=9,gradient=.53)
                for i in [-1,0,1]:
                    m.egg((x+i*.079,y+.283-.011*abs(i),0),(.025,.019,.082),MILK,angle=.261,n=10,rings=5,lod=1)
            else:
                p=Vector((x,y+.142,0))
                m.ring(p,.129,.078,'ce8139',PAINT,n=16,wire=9)
                m.ring(p+Y*.046,.13,.068,[PINK,MILK,CHOC][j],PAINT,n=18,wire=9)
                for n in range(12):
                    v=circle(rng.random()*tau)*.133+p+Y*.115
                    m.egg(v,(.016,.009,.008),[GOLD,IVORY,MINT,CORAL][n%4],angle=n,lod=2,n=6,rings=4)
    for k in range(11):
        x=(k-5)*.151
        m.egg((x,1.646,.305),(.08,.076,.066),CREAM if k%2 else CORAL,FABRIC,n=9,rings=4,lod=1)


def gram(m,c):
    legs(m,1.267,.55,.204,.062)
    with dye(m):
        m.box((0,.48,0),(1.47,.591,.688),c,.052,WOOD)
    m.box((0,.786,0),(1.499,.128,.735),PECAN,.035,WOOD)
    m.box((-.344,.451,.329),(.644,.47,.053),NIGHT,.019,STEEL)
    for k in range(13):
        x=-.619+k*.045
        m.box((x,.449,.361),(.035,.42-.028*sin(k),.029),[BERRY,OAK,CREAM,TEALBLUE,IVORY][k%5],.006,FABRIC,rz(.042),1)
        m.box((x,.385,.38),(.023,.033,.007),CREAM,.002,PAINT,lod=2)
    for i in range(2):
        pos=Vector((.174+i*.346,.46,.34))
        m.cyl(pos,.15,.063,BRONZE,BRASS,rx(pi*.5),19,rim=.015)
        m.cyl(pos+Z*.031,.128,.02,NIGHT,RUBBER,rx(pi*.5),20,lod=1)
        m.ring(pos+Z*.043,.092,.014,TAR,RUBBER,rx(pi*.5),20,1)
        m.bead(pos+Z*.028,.046,IRON,STEEL,2)
    m.cyl((-.304,.884,0),.342,.065,BRONZE,BRASS,n=36,rim=.012)
    m.cyl((.396,.954,-.166),.083,.211,IRON,STEEL,n=16,rim=.012)
    m.rod((.394,1.029,-.18),(-.023,.99,.178),.019,SILVER,STEEL,n=10)
    m.box((-.041,.986,.179),(.089,.044,.064),BERRY,.011,PAINT,angle=.696)
    for k in range(3):
        m.cyl((.212+k*.138,.879,.246),.049,.062,SILVER,STEEL,n=12,lod=1,rim=.011)


def vinyl(m):
    m.cyl((0,-.016,0),.324,.027,CHAR,RUBBER,n=44)
    m.cyl((0,.003,0),.121,.018,HONEY,PAINT,n=33,rim=.009)
    for i in range(6):
        m.ring((0,.0,0),.143+i*.032,.003,'594b45',STEEL,n=36,lod=2,wire=4)
    m.cyl((0,.021,0),.023,.042,SILVER,STEEL,n=13)
    m.egg((.054,.012,0),(.032,.003,.019),BERRY,lod=1)


def upright(m,c):
    with dye(m):
        m.box((0,.803,-.143),(1.846,1.365,.53),c,.021,WOOD)
        m.box((0,1.48,-.122),(1.917,.067,.593),tone(c,1.18),.018,WOOD)
        m.box((0,.795,.116),(1.85,.145,.563),c,.024,WOOD)
        for s in BOTH:
            post(m,s*.861,.257,.752,.074,c)
            m.box((s*.864,.089,-.004),(.113,.144,.75),c,.027,WOOD)
            m.box((s*.859,.875,.26),(.104,.131,.28),tone(c,1.14),.027,WOOD)
    for i in range(35):
        x=(i-17)*.045
        m.box((x,.903,.265),(.043,.07,.262),IVORY,.006)
        if i%7 in [0,1,3,4,5]: m.box((x+.022,.956,.218),(.025,.05,.149),JET,.006,RUBBER)
    for j in [-1,0,1]:
        m.box((j*.089,.122,.235),(.058,.031,.224),GOLD,.013,BRASS,rx(-.154),1)
        m.box((j*.579,1.22,.118),(.055,.321,.029),PECAN,.01,WOOD,lod=1)
    m.box((0,1.063,.171),(1.024,.046,.129),PECAN,.014,WOOD)
    for s in BOTH:
        m.box((s*.185,1.253,.167),(.367,.362,.025),CREAM,.009,PAINT,(-.121,s*.071,0),1)
        for j in range(8):
            m.box((s*.184,1.151+j*.029,.199-j*.0034),(.28,.003,.006),SMOKE,0,PAINT,lod=2)


def folk(m,c):
    m.rod((0,.053,-.232),(0,1.336,-.219),.031,IRON,STEEL)
    for s in BOTH:
        m.rod((0,.051,-.216),(.367*s,.034,.287),.031,IRON,STEEL)
        m.rod((.19*s,.021,.065),(.19*s,.282,.059),.021,IRON,STEEL)
        m.rod((.19*s,.136,.234),(.19*s,.206,-.106),.029,TAR,RUBBER)
    with m.at((0,.51,.079),rx(-.151)):
        m.box((0,.676,0),(.118,.878,.069),PECAN,.013,WOOD)
        m.box((0,1.066,.0),(.172,.253,.073),PECAN,.032,WOOD)
        for y,w,h in [(-.128,.347,.303),(.161,.267,.236)]:
            m.egg((0,y,0),(w,h,.121),PECAN,WOOD,n=22,rings=10)
            with dye(m): m.egg((0,y,.065),(w*.978,h*.985,.064),c,WOOD,n=24,rings=10)
        m.cyl((0,.114,.121),.119,.026,CREAM,PAINT,rx(pi*.5),24)
        m.cyl((0,.114,.138),.093,.015,CHOC,WOOD,rx(pi*.5),22)
        m.box((0,-.233,.14),(.254,.054,.026),WALNUT,.011,WOOD)
        m.box((0,.606,.065),(.116,.695,.074),WALNUT,.009,WOOD)
        for k in range(15):
            m.box((0,.335+.037*k,.106),(.119,.006,.011),SILVER,.002,STEEL,lod=1)
        for j in range(6):
            x=(j-2.5)*.015
            m.rod((x,-.224,.161),(x,.968,.115),.0023,IVORY,STEEL,5,1)
            m.bead((.092*(1 if j%2 else -1),1.019+.054*(j//2),.0),.022,GOLD,BRASS,1)

def palette(m,c):
    for x in [-.514,.514]:
        m.rail((x,.036,.302),(x*.164,1.659,.0),.092,.087,OAK)
    m.rail((0,.026,-.33),(0,1.681,.004),.083,.083,PECAN)
    with dye(m): m.box((0,1.149,.104),(1.043,1.132,.086),c,.019,WOOD)
    m.box((0,.554,.185),(1.15,.088,.297),TIMBER,.024,WOOD)
    m.box((0,1.708,.025),(.141,.219,.159),PECAN,.028,WOOD)
    stud(m,(0,1.758,.114),.038)
    for j,ink in enumerate([LAKE,PALE,'f6ce9c','efa479','d76e5f','a7799c','605887']):
        m.box((0,.702+j*.144,.151),(.956,.146,.023),ink,.004,FABRIC)
    m.cyl((.173,1.229,.175),.187,.021,'ffdb82',PAINT,rx(pi*.5),31)
    for k in range(3):
        y=.774+k*.142
        z=.206-.007*k
        shade=[NAVY,'507791','818799'][k]
        for j in range(18):
            a=-.473+j*.052
            h=y+.036*j/18+.039*sin(j*.495+k)+.059*cos(j*.264+k*1.44)
            b=a+.052
            m.sheet([(a,.65,z),(b,.65,z),(b,h+.021,z),(a,h,z)],shade,FABRIC)
    for j in range(5):
        p=(-.304+j*.143,.626,.267)
        m.cyl(p,.046,.072,[BERRY,GOLD,FERN,PLUM,CREAM][j],n=11,lod=2,rim=.009)


def arc(m,c):
    with dye(m):
        m.box((0,.402,-.024),(.967,.802,.751),c,.051,STEEL)
        for s in BOTH:
            m.box((s*.441,1.203,-.214),(.092,1.156,.532),tone(c,.887),.039,WOOD)
            m.box((s*.458,1.78,-.025),(.067,.244,.828),c,.026,WOOD)
        m.box((0,1.802,-.093),(1.026,.304,.876),c,.056,STEEL)
    m.box((0,1.792,.351),(.852,.157,.048),GOLD,.024,LAMP)
    for j in range(9):
        m.box(((j-4)*.086,1.784+.019*cos(j),.385),(.047,.054,.01),[BERRY,LAKE,NAVY][j%3],.004,PAINT,rz(.76),1)
    with m.at((0,1.29,.067),rx(-.17)):
        m.box(O,(.918,.828,.289),CHAR,.056,STEEL)
        m.box((0,0,.127),(.764,.583,.099),'2b4756',.046,DARK_GLASS)
        for j in range(5):
            for i in range(3):
                m.box(((j-2)*.12,.065+i*.056,.184),(.099,.042,.017),[CORAL,GOLD,MINT][i],.006,LAMP,lod=1)
        m.box((.126,-.171,.187),(.2,.025,.012),IVORY,.004,LAMP,lod=1)
        m.bead((-.041,-.08,.196),.024,IVORY,LAMP,1)
    m.box((0,.871,.319),(.986,.159,.407),CHAR,.042,STEEL,rx(.13))
    m.rod((-.259,.94,.321),(-.267,1.106,.354),.022,SILVER,STEEL,n=9)
    m.egg((-.267,1.117,.354),(.069,.069,.069),BERRY,n=12,rings=7)
    for s in range(3): m.cyl((.082+s*.123,.96,.38),.046,.042,[BERRY,GOLD,MINT][s],n=12,lod=1,rim=.012)
    m.box((0,.552,.362),(.349,.255,.056),NIGHT,.024,STEEL)
    for s in BOTH: m.box((s*.082,.56,.399),(.034,.145,.033),GOLD,.011,BRASS,lod=1)


def tower(m,c):
    with dye(m): pillow(m,(0,.089,0),(1.39,.176,.85),c,.0,.248,seam=CREAM)
    for i,(x,z,h) in enumerate([(-.463,.155,1.198),(.432,-.157,1.68),(-.247,-.177,.52)]):
        m.cyl((x,h*.5+.114,z),.093,h,OAK,FABRIC,n=14,rim=.021)
        for k in range(int(h/.066)):
            m.ring((x,.188+k*.066,z),.093,.013,CREAM,FABRIC,n=11,lod=2,wire=5)
    with dye(m):
        pillow(m,(.412,1.776,-.151),(.584,.121,.551),c,soft=.271,seam=CREAM)
        pillow(m,(-.392,1.289,.101),(.634,.119,.616),c,soft=.257)
        m.box((-.027,.743,-.088),(.842,.608,.634),c,.104,FABRIC)
    p=Vector((-.14,.741,.228))
    m.cyl(p,.232,.019,PECAN,WOOD,rx(pi*.5),24)
    m.cyl(p+Z*.014,.199,.026,CHOC,RUBBER,rx(pi*.5),22)
    for s in BOTH:
        with dye(m): m.egg(p+Vector((s*.138,.176,.0)),(.084,.102,.043),c,FABRIC,rz(s*-.45),11,6)
    m.ring((.41,1.869,-.151),.233,.058,IVORY,FABRIC,n=24,wire=8)
    m.rod((.27,1.71,.089),(.238,1.311,.12),.009,PECAN,FABRIC,n=5,lod=1)
    m.egg((.238,1.291,.12),(.066,.067,.066),PINK,FABRIC,n=10,rings=6)


def treadle(m,c):
    for s in BOTH:
        m.box((s*.648,.427,0),(.075,.748,.512),PECAN,.016,WOOD)
        m.box((s*.648,.073,0),(.21,.121,.71),WALNUT,.032,WOOD)
    m.box((0,.782,0),(1.685,.098,.826),TIMBER,.027,WOOD)
    m.rail((-.646,.321,-.061),(.646,.321,-.061),.071,.104,WALNUT)
    m.box((0,.22,.06),(.481,.054,.364),CHAR,.021,STEEL,rx(-.22))
    with dye(m):
        m.box((-.073,.878,0),(1.079,.107,.481),c,.041,STEEL)
        m.box((.297,1.08,-.029),(.237,.447,.338),c,.079,STEEL)
        m.box((-.056,1.261,-.024),(.949,.178,.318),c,.065,STEEL)
        m.box((-.392,1.189,.034),(.219,.283,.287),tone(c,1.1),.065,STEEL)
    m.rod((-.406,.948,.056),(-.406,1.08,.056),.009,SILVER,STEEL,n=7)
    m.rod((-.396,.943,.051),(-.326,.943,.061),.016,BRONZE,BRASS,n=6)
    m.cyl((.433,1.222,-.048),.137,.137,CHAR,STEEL,rz(pi*.5),20,rim=.014)
    for k in range(3):
        p=Vector((-.124+.127*k,1.384,.031))
        m.cyl(p,.042,.102,[BERRY,MINT,GOLD][k],FABRIC,n=14)
        for s in BOTH: m.cyl(p+Y*s*.054,.054,.02,PECAN,WOOD,n=10,lod=1,rim=.004)
    for j in range(10):
        m.box((-.617+j*.134,.835,.321),(.006,.009,.06 if j%2 else .035),SMOKE,0,lod=2)
    m.egg((.638,.883,.159),(.109,.061,.111),BERRY,FABRIC,n=13,rings=6)
    for j in range(5):
        p=Vector((.638,.912,.159))+circle(j*tau/5)*.056
        m.rod(p,p+Y*.086,.004,SILVER,STEEL,n=5,lod=1)
        m.bead(p+Y*.086,.016,CREAM if j%2 else MINT,lod=1)


def porch(m,c):
    for s in BOTH:
        for k in BOTH:
            m.rail((s*1.245,.018,k*.659),(s*1.191,2.234,0),.144,.148,TIMBER)
            m.box((s*1.245,.054,k*.659),(.164,.108,.162),IRON,.019,STEEL,lod=1)
        m.box((s*1.224,.632,0),(.135,.067,1.035),WALNUT,.025,WOOD)
        for y in [.657,2.07]:
            stud(m,(s*1.196,y,.131),.034)
    m.box((0,2.214,0),(2.667,.184,.206),PECAN,.03,WOOD)
    for j in range(11):
        x=(j-5)*.248
        def stripe(colour):
            for side in BOTH:
                m.box((x,2.371,side*.363),(.249,.044,.774),colour,.015,FABRIC,rx(.232*side))
                m.egg((x,2.219,side*.728),(.124,.114,.031),colour,FABRIC,n=12,rings=6)
                m.rod((x-.124,2.284,side*.727),(x+.124,2.284,side*.727),.014,CREAM,FABRIC,7,1)
        if j%2:
            stripe(IVORY)
        else:
            with dye(m): stripe(c)


def swing(m,c):
    with m.at((0,-2.157,0)):
        for s in BOTH:
            m.ring((s*.991,2.157,0),.086,.022,BRONZE,BRASS,rx(pi*.5),16)
            for t in BOTH:
                m.rod((s*.991,2.09,0),(s*.991,.437,t*.34),.023,CREAM,FABRIC,n=9)
                for n in range(5):
                    m.ring((s*.991,.49+n*.03,t*(.33-.006*n)),.026,.008,PECAN,WOOD,n=10,lod=2)
            m.box((s*.93,.78,0),(.123,.094,.772),TIMBER,.029,WOOD)
            m.box((s*.93,.629,.28),(.084,.31,.083),BARK,.014,WOOD)
        m.box((0,.422,0),(2.063,.155,.863),OAK,.041,WOOD)
        with dye(m):
            pillow(m,(0,.536,0),(1.826,.161,.853),c,seam=IVORY)
            pillow(m,(0,.839,-.342),(1.852,.692,.187),c,rx(-.15),seam=IVORY)
        for j in range(5):
            m.egg(((j-2)*.361,.966,-.274),(.034,.034,.021),MILK,FABRIC,lod=1)


def fit_plot(m,extent):
    bottom=Vector([min(p[j] for p in m.xyz) for j in range(3)])
    top=Vector([max(p[j] for p in m.xyz) for j in range(3)])
    mid=(bottom+top)*.5
    mid.y=bottom.y
    # Preserve play heights and moving joints; shrink only overhanging details.
    scale=Vector([min(1.,extent[j]/(top[j]-bottom[j])) for j in range(3)])
    for k,p in enumerate(m.xyz):
        m.xyz[k]=(p-mid)*scale
        m.norm[k]=Vector([m.norm[k][j]/scale[j] for j in range(3)]).normalized()


def models():
    for key,label,w,h,d,c in SPEC:
        m=Model("room_"+key,label,"living")
        globals()[key](m,c)
        fit_plot(m,(w,h,d))
        yield m
    for key,label,fn in [('fish','수족관의 물고기들',shoal),('vinyl','레코드 회전부',vinyl),
                         ('swing','그네 흔들 의자',lambda m:swing(m,SPEC[-1][-1]))]:
        m=Model('room_'+key,label,'living')
        fn(m)
        yield m
    for key,label,fn in [('pendant','황동 케이지 전등',pendant),('batten','정비고 작업등',batten),
                         ('beam','도르래가 달린 장선',joist),('wire','매립 배선과 코일',conduit)]:
        m=Model('room_'+key,label,'living')
        fn(m)
        yield m


def pendant(m):
    # The ceiling rose is the origin. Keep all hardware overhead.
    m.cyl(O,.154,.069,BRONZE,BRASS,n=20,rim=.016)
    m.cyl((0,-.164,0),.016,.3,JET,RUBBER,n=8)
    m.cyl((0,-.28,0),.073,.111,GOLD,BRASS,n=14,rim=.012)
    m.lathe((0,-.373,0),[(-.038,.239),(-.02,.247),(.03,.174),(.059,.085),(.094,.071)],
            '287169',PAINT,n=28)
    m.cyl((0,-.411,0),.23,.018,IVORY,PAINT,n=22)
    m.ring((0,-.412,0),.239,.014,GOLD,BRASS,n=26)
    m.egg((0,-.471,0),(.081,.113,.081),'fff4b9',LAMP,n=14,rings=10)
    m.ring((0,-.5,0),.156,.009,BRONZE,BRASS,n=18,lod=1)
    for i in range(4):
        with m.at(O,i*pi/4):
            m.tube([(-.184,-.398,0),(-.147,-.537,0),(-.098,-.591,0),(0,-.616,0),
                    (.098,-.591,0),(.147,-.537,0),(.184,-.398,0)],.009,BRONZE,BRASS,n=6,lod=1)


def batten(m):
    for s in BOTH:
        m.rod((s*.612,.01,0),(s*.612,-.221,0),.016,IRON,STEEL)
        m.box((s*.612,0,0),(.1,.049,.21),BRONZE,.013,STEEL,lod=1)
        m.box((s*.824,-.267,0),(.076,.133,.314),JET,.029,STEEL)
        for j in BOTH:
            m.cyl((s*.824,-.338,j*.071),.015,.019,GOLD,BRASS,n=6,lod=2)
        m.cyl((0,-.303,s*.067),.04,1.612,'fff9d8',LAMP,rz(pi*.5),14,rim=.013)
        m.box((0,-.257,s*.143),(1.623,.113,.041),SILVER,.009,STEEL,rx(s*.281))
    m.box((0,-.226,0),(1.711,.115,.222),IVORY,.016,STEEL)
    m.box((0,-.291,0),(1.612,.018,.246),'f1f0df',PAINT,lod=1)
    for i in range(-4,5):
        m.tube([(i*.157,-.273,-.145),(i*.157,-.351,-.111),(i*.157,-.351,.111),
                (i*.157,-.273,.145)],.0054,IRON,STEEL,n=5,lod=2)


def joist(m):
    m.box(O,(7.698,.184,.141),TIMBER,.018,WOOD)
    for s in BOTH:
        m.rail((s*1.717,.075,0),(s*3.447,.724,0),.134,.132,WALNUT,WOOD)
        for x in [1.73,3.732]:
            m.box((s*x,0,0),(.126,.2,.155),IRON,.009,STEEL,lod=1)
            for j in BOTH:
                m.cyl((s*x,0,j*.083),.035,.027,SILVER,STEEL,rx(pi*.5),6,2,.004)
    m.box((1.044,-.115,0),(.129,.084,.183),IRON,.012,STEEL)
    m.cyl((1.044,-.21,0),.097,.095,BRONZE,BRASS,rx(pi*.5),18,rim=.012)
    for j in BOTH:
        m.cyl((1.044,-.21,.061*j),.103,.019,IRON,STEEL,rx(pi*.5),18,rim=.005)
        m.cyl((1.044,-.21,.079*j),.03,.031,GOLD,BRASS,rx(pi*.5),8,1)
    m.tube([(.951,-.221,0),(.951,-.324,0),(.98,-.375,0),(1.04,-.396,0),
            (1.102,-.38,0),(1.131,-.334,0),(1.135,-.21,0)],.016,HONEY,RUBBER,n=8,lod=1)


def conduit(m):
    # Front face of a bolster. Hang the coil high, behind the bay line.
    m.cyl((0,2.681,.124),.019,1.315,'738286',STEEL,n=10)
    for y in (2.24,2.619,3.03):
        m.box((0,y,.134),(.132,.038,.051),BRONZE,.009,BRASS,lod=1)
        for s in BOTH:
            m.cyl((s*.043,y,.161),.01,.012,IVORY,STEEL,rx(pi*.5),6,2)
    m.box((0,1.991,.145),(.194,.262,.091),'4c656a',.02,STEEL)
    m.box((0,1.998,.197),(.153,.197,.019),SILVER,.012,STEEL,lod=1)
    m.cyl((0,2.033,.218),.053,.047,RUST,RUBBER,rx(pi*.5),16,rim=.006)
    m.rod((0,1.84,.113),(0,1.84,.252),.025,IRON,STEEL)
    for j in range(3):
        m.ring((0,1.653,.145+.042*j),.188+j*.005,.022,'cd623d',RUBBER,rx(pi*.5),24)
    m.tube([(.121,1.81,.228),(.156,1.77,.23),(.179,1.69,.232),(.163,1.54,.236),
            (.157,1.46,.23),(.114,1.38,.205)],.017,'cd623d',RUBBER,n=8,lod=1)
    m.cyl((.114,1.352,.205),.035,.093,CHAR,RUBBER,n=10,rim=.009)
