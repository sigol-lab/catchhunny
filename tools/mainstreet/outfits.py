"""The village tailor. Fixed origins in metres, Y up, the dolls face +Z.

Each item is one indexed draw, with a removable seam/detail tier. The unlit
swatch in the Blender file is its first colour. UV.y stores a tint mask and
the baked weight, so changing dyes will never bleach thread, brass or soles.
"""
from math import sin, cos, pi, tau, sqrt
from mesh import (Model, Vector, X, Y, Z, O, rx, rz, rot, rgb, tone, FABRIC, RUBBER,
                  PAINT, GLASS, STEEL, BRASS, DARK_GLASS)

# Temporary markers turned into the primary fabric before baking.
MAIN, EDGE, SEAM = (1., 0., 1.), (.79, 0., .79), (.62, 0., .62)
MILK, WHITE, COCOA, INK = 'fff0cc', 'fffaf1', '653b2a', '30273a'
GOLD, HONEY, BROWN, NAVY = 'ffc05b', 'e79332', 'ac633b', '233c60'
ROSE, TEAL, LEAF, RED = 'f77f89', '299886', '61ab57', 'e04638'
ICE, SKY, SOLE = 'b9e3e8', '61b2d5', '40404c'
SIDES = (-1, 1)


class Wear(Model):
    def __init__(self, group, index, name, ink):
        super().__init__(f'wear_{group}_{index:02d}', name, 'outfits')
        self.ink = ink

    def vert(self, p, normal, color, mat, index=0.):
        r, g, b = rgb(color)
        if r == b and g == 0 and r:
            index, color = -.11, tone(self.ink, r)
        return super().vert(p, normal, color, mat, index)

    def bake(self, samples):
        super().bake(samples)
        for i, (surface, weight) in enumerate(self.uv):
            if weight < 0.:
                # Preserve both panel value and the deterministic contact bake.
                linear = max(self.clr[i])
                weight = (1.055*linear**(1/2.4)-.055)/max(rgb(self.ink))
                self.uv[i] = (surface, -.115*min(1., weight))
        return self

    def oval(self, p, size, color, angle=0., lod=0, mat=FABRIC, n=16, rings=9):
        self.egg(p, size, color, mat, angle, n, rings, lod)

    def welt(self, y, x, z, size, color, lod=1, wave=0., offset=0., mat=FABRIC):
        self.tube([(x*sin(t), y+wave*cos(t*12), offset+z*cos(t))
                   for t in angles(48 if wave else 36)], size, color, mat, 6, lod, True)

    def button(self, p, r=.024, color=GOLD, lod=1):
        with self.at(p, rx(pi/2), lod):
            self.cyl(O, r, .013, COCOA, STEEL, n=14, rim=.003)
            self.cyl(.009*Y, r*.88, .014, color, BRASS, n=14, rim=.004)
            for x in SIDES:
                self.cyl(X*x*r*.29+.016*Y, r*.124, .0018, BROWN, PAINT, n=6, lod=2)

    def daisy(self, p, r=.062, color=WHITE, center=GOLD, petals=6, angle=0., lod=1):
        with self.at(p, angle, lod):
            for a in angles(petals):
                self.oval(rz(a) @ (Y*r*.543), (r*.263, r*.474, r*.134), color,
                          rz(a), n=9, rings=5)
            self.oval(Z*r*.11, (r*.34, r*.34, r*.24), center, n=11, rings=6)

    def bow(self, p, size, color, angle=0., lod=1):
        with self.at(p, angle, lod):
            for s in SIDES:
                self.oval((s*size*.53, .071*size, 0), (size*.522, size*.46, size*.237),
                          color, rz(.26*s), n=18)
                self.oval((s*size*.415, size*.079, .191*size), (size*.244, size*.051, size*.043),
                          tone(color,.79), rz(.213*s), lod=2)
                self.oval((s*size*.31, -.337*size, 0), (size*.147, size*.447, size*.125),
                          color, rz(s*.55))
            self.oval((0, 0, .165*size), (size*.24, size*.262, size*.21), color)

    def wing(self, p, k, color=WHITE):
        with self.at(p, rz(-k*.44), 1):
            self.oval((k*.042,.077,0), (.069,.139,.037), color, rz(-k*.22))
            self.oval((k*.082,.005,0), (.051,.105,.033), color, rz(-k*1.21))

    def patch(self, p, size, color, angle=0., lod=1):
        w,h = size
        with self.at(p, angle, lod):
            self.box(O,(w,h,.045),color,.019,FABRIC)
            self.box(Y*h*.25+Z*.019,(w+.009,h*.425,.037),tone(color,.91),.016,FABRIC)
            self.button((0, h*.196, .033),.015, MILK,2)
            for i in range(5):
                self.box((w*(i-2)*.169,-h*.36,.022), (w*.084,.004,.004),
                         MILK,.001,FABRIC,lod=2)


def angles(count):
    return (tau*i/count for i in range(count))


def star(m, p, r, color, n=5, lod=1, angle=0.):
    with m.at(p,angle,lod):
        pts = [rz(-pi*i/n) @ (Y*r*(.54 if i%2 else 1.)) for i in range(2*n)]
        for i,a in enumerate(pts):
            b = pts[i-1]
            m.sheet([b,a,Z*r*.23],color,FABRIC,normal=Z)
            m.sheet([b,a,a-Z*r*.149,b-Z*r*.149],tone(color,.83),FABRIC,normal=(a+b).normalized())


# Garments sit at the spine anchor, 0.646 m above the floor at rest.
PROFILE = [(-.423,.08),(-.397,.181),(-.355,.265),(-.284,.354),(-.19,.412),
           (-.088,.443),(0.,.45),(.105,.439),(.188,.415),(.277,.369),(.33,.31),(.402,.139)]


def front(x,y):
    r = next((a+(b-a)*(y-u)/(v-u) for (u,a),(v,b) in zip(PROFILE,PROFILE[1:]) if u<=y<=v),.42)
    return Vector((x,y,.857*sqrt(max(0.,r*r-x*x))))


def stripe(m,y,h,c,offset=.007):
    run = []
    for z in (y-h*.5,y,y+h*.5):
        run.append((z,front(0,z).z/.857+offset))
    m.lathe(O,run,c,FABRIC,n=40,depth=.857,caps=False)


def zipline(m,c,lo=-.236,hi=.26):
    line = [front(0,lo+(hi-lo)*i/14) for i in range(15)]
    m.tube(line,.018,c,FABRIC,8,1)
    m.tube([p+.016*Z for p in line],.006,MILK,FABRIC,6,1)
    for j in range(14):
        m.rail(line[j]+.021*Z-X*.008,line[j]+.021*Z+X*.008,.006,.006,
               GOLD,BRASS,2,r=.002)
    m.box(front(0,hi-.062)+.026*Z,(.044,.075,.023),GOLD,.008,BRASS,lod=1)


def bib(m):
    # Shoulder straps and bib lie on the curved front, not a flat rectangle
    # hidden behind the belly. Leave a narrow contrasting folded edge.
    def panel(x0, x1, y0, y1, dx, offset, color):
        rows = []
        for j in range(7):
            y = y0+(y1-y0)*j/6
            row = []
            for k in range(13):
                x = x0+(x1-x0)*k/12+dx*j/6
                p = front(x,y)
                normal = Vector((x,y,p.z*1.31)).normalized()
                row.append(m.vert(p+offset*normal,normal,color,FABRIC))
            if rows:
                for k in range(12):
                    m.face([rows[-1][k],rows[-1][k+1],row[k+1],row[k]])
            rows.append(row)
    panel(-.252,.252,-.13,.117,0.,.012,MAIN)
    panel(-.252,.252,.092,.117,0.,.018,EDGE)
    for s in SIDES:
        panel(s*.193-.045,s*.193+.045,.091,.259,s*.073,.021,EDGE)
        panel(s*.193-.032,s*.193+.032,.093,.253,s*.071,.024,MAIN)
        for j in range(6):
            q = front(s*.233,-.103+.035*j)
            m.oval(q+Z*.025,(.0035,.0085,.0022),MILK,lod=2,n=6,rings=4)
        m.button(front(s*.196,.091)+.031*Z,.03)
    for k in range(11):
        q = front((k-5)*.028,.104)
        m.oval(q+Z*.021,(.008,.0035,.002),MILK,lod=2,n=6,rings=4)


def coats():
    names = [('꿀벌 니트','f4ab32'),('데님 멜빵','3a7fb1'),('우비','ed6446'),
             ('세일러복','317eb0'),('빵집 앞치마','ac704e'),('별 후드티','a28adb'),
             ('야구 점퍼','db504e'),('꽃 원피스','eb83a1'),('탐험 조끼','4e996e'),
             ('반사 작업복','f1823e'),('겨울 패딩','50a5aa')]
    for i,(name,ink) in enumerate(names,1):
        m = Wear('coat',i,name,ink)
        if i==8:
            m.lathe(O,[(-.383,.428),(-.362,.458),(-.338,.464),(-.29,.46),(-.156,.43),
                       (-.087,.447),(0,.45),*PROFILE[7:]],MAIN,FABRIC,n=48,depth=.857)
        elif i in (2,5):
            m.lathe(O,PROFILE[:5]+[(-.129,.435),(-.12,.435)],MAIN,FABRIC,n=40,depth=.857)
            m.lathe(O,[(-.125,.433),*PROFILE[5:]],MILK,FABRIC,n=40,depth=.857)
            bib(m)
        elif i==11:
            profile = [(-.395,.174)]
            for j in range(4):
                y = -.314+j*.16
                r = (.345,.431,.448,.404)[j]
                profile.extend([(y,r*.974),(y+.025,r*1.032),(y+.081,r*1.071),
                                (y+.123,r*1.045),(y+.154,r*.977)])
            m.lathe(O,profile+[(.381,.17)],MAIN,FABRIC,n=40,depth=.863)
        else:
            m.lathe(O,PROFILE,MAIN,FABRIC if i!=3 else PAINT,n=40,depth=.857)
        if i in (1,6,7,9):
            stripe(m,-.249,.067,EDGE)
            m.welt(-.21,.412,.351,.008,MILK)
        if i==1:
            for y in [-.159,.009,.174]:
                stripe(m,y,.074,'653c33')
            m.oval((0,0,.381),(.124,.115,.026),MILK,lod=1)
            for s in SIDES:
                m.oval((s*.04,.043,.408),(.041,.042,.012),ICE,rz(-s*.32),1)
            m.oval((0,-.012,.409),(.071,.044,.022),HONEY,lod=1)
            for s in SIDES:
                m.oval((s*.022,-.012,.418),(.009,.044,.016),COCOA,lod=2)
        if i in (2,5):
            for s in SIDES:
                m.rail((s*.092,-.011,-.357),(-s*.257,.327,-.106),.055,.033,BROWN,FABRIC,1)
            m.welt(-.15,.431,.368,.014,BROWN)
            if i==2:
                m.patch((0,-.044,.4),(.25,.162),EDGE)
                m.box((.093,-.065,.432),(.043,.043,.016),RED,.005,FABRIC,lod=2)
                for s in SIDES:
                    m.tube([front(x*s,-.169+abs(x)*.14)+.008*Z
                            for x in (.132,.19,.256,.31)],.007,MILK,FABRIC,lod=2)
            else:
                m.oval((0,-.018,.392),(.151,.117,.034),MILK,lod=1)
                m.oval((0,-.018,.427),(.113,.073,.034),HONEY,rz(.25),1)
                for j in [-1,0,1]:
                    m.oval((j*.05,-.012+j*.013,.457),(.009,.034,.008),MILK,rz(.73),2)
                m.bow((0,-.167,-.378),.108,RED,rot(pi))
        if i==3:
            m.welt(.235,.381,.344,.053,EDGE,0)
            m.welt(.257,.393,.364,.015,MILK)
            stripe(m,-.224,.046,'ffd682')
            zipline(m,SEAM)
            for s in SIDES:
                m.patch(front(s*.231,-.081)+Z*.01,(.146,.142),MAIN,rot(s*.491))
            m.oval((-.145,.092,.362),(.04,.059,.016),ICE,rz(-.46),1)
        if i==4:
            stripe(m,-.218,.023,WHITE)
            stripe(m,-.168,.023,WHITE)
            for s in SIDES:
                m.tube([front(s*x,y)+.011*Z for x,y in ((.334,.164),(.241,.124),(.116,.06),(0,.029))],
                       .052,WHITE,FABRIC,10,0)
                m.tube([front(s*x,y)+.059*Z for x,y in ((.335,.164),(.241,.124),(.116,.06),(0,.029))],
                       .009,NAVY,FABRIC,6,1)
            m.bow((0,.025,.431),.128,RED)
            m.box((0,.101,-.337),(.534,.25,.052),WHITE,.021,FABRIC,rx(-.31))
            m.box((0,.037,-.383),(.499,.024,.009),MAIN,.004,FABRIC,rx(-.31),1)
        if i==6:
            m.oval((0,.223,-.257),(.388,.194,.187),MAIN,n=28)
            m.welt(.253,.375,.329,.052,EDGE,0)
            m.box((0,-.132,.35),(.361,.126,.058),EDGE,.024,FABRIC,rx(-.27))
            star(m,(0,.044,.396),.105,GOLD)
            for s in SIDES:
                m.tube([front(s*x,y)+Z*.024 for x,y in ((.126,.219),(.142,.154),(.137,.07),(.157,.01))],
                       .012,WHITE,FABRIC,lod=1)
                m.oval(front(s*.157,.01)+Z*.024,(.016,.026,.019),GOLD,lod=1)
        if i==7:
            stripe(m,-.253,.015,MILK,.014)
            m.tube([front(0,y)+.002*Z for y in (-.245,-.15,0,.15,.24)],.023,EDGE,FABRIC)
            for j in range(4):
                m.button(front(0,-.176+j*.102)+.023*Z,.018,MILK)
            with m.at(front(-.186,.061)+.005*Z,rot(-.41),1):
                m.oval(O,(.057,.043,.02),MILK)
                for j in [-1,0,1]:
                    m.oval((j*.046,.067-.018*abs(j),0),(.018,.025,.014),MILK,rz(-.29*j))
            for s in SIDES:
                m.rail(front(s*.19,-.136),front(s*.263,-.046),.024,.036,WHITE,FABRIC,1)
        if i==8:
            m.welt(-.35,.465,.402,.018,WHITE,0,wave=.015)
            m.welt(-.037,.44,.381,.04,MILK,0)
            m.bow((0,-.047,.414),.116,RED)
            for k,a in enumerate(angles(16)):
                y = -.184-.058*(k%2)
                m.daisy((sin(a)*.454,y,cos(a)*.386),.043 if k%2 else .062,
                        angle=rot(a),petals=5)
            for s in SIDES:
                m.oval((s*.123,.167,.341),(.128,.088,.043),WHITE,rot(s*.29)@rz(.44*s),1)
        if i in (9,10):
            if i==10:
                for y in [-.192,.025]:
                    stripe(m,y,.077,'d2ff8f')
                    stripe(m,y,.036,WHITE,.014)
                for s in SIDES:
                    m.rail(front(s*.207,.034),front(s*.252,.262),.083,.035,'d2ff8f',FABRIC)
                    m.rail(front(s*.207,.034)+.023*Z,front(s*.252,.262)+.022*Z,.04,.019,WHITE,FABRIC)
            else:
                for s in SIDES:
                    for row,y in enumerate((-.094,.093)):
                        m.patch(front(s*.19,y)+.007*Z,(.178-.023*row,.143),EDGE,rot(s*.426)@rx(y*1.62))
                m.box(front(-.167,.12)+.055*Z,(.087,.036,.016),GOLD,.006,BRASS,rot(-.42),1)
            zipline(m,INK)
        if i==11:
            m.welt(.235,.392,.366,.081,RED,0)
            m.welt(.192,.394,.374,.061,'d7483b',0)
            with m.at((.202,.046,.384),rot(.281)@rz(.337)):
                m.box(O,(.134,.316,.077),RED,.032,FABRIC)
                for y in (-.107,-.071):
                    m.box((0,y,.036),(.124,.021,.012),MILK,.004,FABRIC,lod=1)
                for j in range(5):
                    m.rod((.025*(j-2),-.136,.003),(.029*(j-2),-.204,.009),.009,RED,FABRIC,lod=2)
            for y,z in ((-.176,.377),(-.01,.419),(.119,.397)):
                m.button((-.036,y,z),.026)
        yield m

# The pivot is the animated ankle. A single shoe is instanced on both feet.
def shoes():
    for i,(name,ink) in enumerate([('캔버스화','d55245'),('등산화','b97142'),
                                   ('고무장화','edb439'),('메리제인','a44248'),
                                   ('곰 슬리퍼','de975c'),('러닝화','4797c5'),
                                   ('태슬 로퍼','733e33')],1):
        m = Wear('boot',i,name,ink)
        bottom = SOLE if i in (2,3,7) else COCOA if i==4 else MILK
        # Variable toe depth and an upturned rubber rim.
        m.lathe((0,-.127,.037),[(-.04,.13),(-.035,.153),(-.023,.174),
                (.003,.18),(.036,.176),(.043,.161)],bottom,RUBBER,n=32,depth=1.49)
        if i not in (5,7):
            m.welt(-.098,.177,.267,.009,MILK if i!=1 else EDGE,1,offset=.037,mat=RUBBER)
        for j in range(5):
            m.box((0,-.164,-.11+j*.074),(.211+.046*sin(j*pi/4),.012,.036),
                  tone(bottom,.87),.005,RUBBER,lod=2)
        m.oval((0,-.046,.063),(.174,.129,.244),MAIN,n=28,rings=14,mat=RUBBER if i==3 else FABRIC)
        m.oval((0,.015,-.045),(.161,.143,.172),MAIN,n=24)
        if i==1:
            m.oval((0,-.051,.207),(.159,.095,.107),WHITE,rx(.13),n=22,mat=RUBBER)
            m.welt(.096,.144,.152,.015,WHITE,offset=-.045)
            for s in SIDES:
                with m.at((s*.163,.031,-.041),rot(s*pi/2),1):
                    m.oval(O,(.055,.053,.009),WHITE)
                    star(m,(0,0,.011),.04,NAVY,lod=2)
        if i in (1,2,6):
            count = 4 if i==2 else 3
            with m.at((0,.079,.121),rx(.63)):
                m.box((0,-.026,-.02),(.152,.066,.216),EDGE,.026,FABRIC)
                for j in range(count):
                    z = .066-.045*j
                    for s in SIDES:
                        m.cyl((s*.074,.008,z),.017,.009,GOLD if i==2 else EDGE,BRASS,n=10,lod=2)
                        m.rod((s*.072,.016+.003*s,z),(-s*.071,.018+.003*s,z-.035),.01,
                              GOLD if i==2 else WHITE,FABRIC,lod=1)
            m.box((0,.114,-.186),(.048,.094,.029),RED if i!=1 else MAIN,.011,FABRIC,rx(-.2),1)
        if i in (2,3):
            h = .26 if i==3 else .164
            m.lathe((0,0,-.032),[(0,.152),(h*.6,.162),(h-.035,.169),(h,.154)],
                    MAIN,RUBBER if i==3 else FABRIC,n=28,depth=1.075)
            m.welt(h-.025,.157,.181,.024,EDGE if i==3 else COCOA,0,offset=-.032)
            for j in range(5):
                for s in SIDES:
                    m.box((.137*s,-.127,-.099+j*.072),(.075,.066,.037),
                          SOLE,.011,RUBBER,rot(.24*s),1)
            if i==3:
                m.welt(.164,.16,.179,.013,WHITE,offset=-.032)
                m.oval((0,.053,.277),(.046,.031,.017),RED,lod=1)
        if i in (4,7):
            if i==4:
                m.oval((0,.092,-.019),(.142,.099,.145),WHITE,n=20)
                m.tube([(.149*cos(a),.067+.081*sin(a),.063) for a in (j*pi/12 for j in range(13))],
                       .026,EDGE,FABRIC,n=10)
                m.bow((0,.044,.211),.089,ROSE,rx(-.68))
            else:
                m.welt(-.021,.158,.211,.009,BROWN,offset=.074)
                m.box((0,.061,.137),(.217,.045,.136),EDGE,.017,FABRIC,rx(.434))
                m.rod((-.062,.078,.17),(.062,.078,.17),.014,GOLD,BRASS,lod=1)
                for s in SIDES:
                    m.oval((s*.033,.064,.209),(.028,.026,.054),BROWN,rx(.58),1)
        if i==5:
            m.oval((0,.041,.164),(.171,.129,.141),MAIN,n=22,rings=14)
            for s in SIDES:
                m.oval((s*.129,.129,.128),(.056,.068,.046),EDGE,rz(-s*.27))
                m.oval((s*.064,.062,.294),(.012,.017,.013),INK,lod=1)
            m.oval((0,.029,.302),(.069,.044,.021),MILK)
            m.oval((0,.044,.326),(.023,.013,.01),COCOA,lod=1)
        if i==6:
            for s in SIDES:
                for j in range(3):
                    m.rail((s*.143,.065,-.081+.047*j),(s*.174,-.059,.016+.057*j),
                           .025,.023,WHITE if j!=1 else GOLD,FABRIC,1)
            m.oval((0,-.106,-.07),(.174,.059,.166),NAVY,n=22,mat=RUBBER)
        yield m


# Local coordinates of the hood, leaving a clear region in front of the eyes.
def hats():
    for i,(name,ink) in enumerate([('방울 비니','d64d48'),('야구 모자','388972'),
             ('꽃 밀짚모자','e7b462'),('벙거지','f38351'),('귤 모자','f39a32'),
             ('제빵사 모자','fff3dc'),('왕리본','e35f79'),('안전모','ffb739'),
             ('선장 모자','fff8db'),('꿀벌 더듬이','fcc851')],2):
        m = Wear('hat',i,name,ink)
        if i==2:
            m.lathe(O,[(.231,.427),(.267,.492),(.333,.484),(.413,.432),(.517,.323),
                       (.572,.205),(.601,.057)],MAIN,FABRIC,n=42,depth=.948)
            m.lathe(O,[(.212,.446),(.222,.49),(.245,.506),(.319,.497),(.338,.464)],
                    EDGE,FABRIC,n=44,depth=.949)
            for t in angles(44):
                with m.at((.501*sin(t),.274,.476*cos(t)),rot(t),1):
                    m.oval(O,(.022,.046,.011),MAIN,rx(-.107),n=8,rings=6)
            m.welt(.352,.48,.447,.018,MILK)
            m.welt(.4,.447,.416,.012,MILK)
            m.egg((0,.669,0),(.124,.123,.124),MILK,FABRIC,n=22,rings=13,bumps=.115)
        if i in (3,9,10):
            hard = i==9
            mat = PAINT if hard else FABRIC
            m.oval((0,.23,-.015),(.496,.361,.461),MAIN,mat=mat,n=40,rings=18)
            m.oval((0,.234,.381),(.451,.034,.32),EDGE if i==3 else MAIN if hard else NAVY,
                   rx(.112),mat=mat,n=36)
            m.welt(.236,.491,.458,.018,EDGE,0)
            if i==3:
                for t in angles(6):
                    with m.at(O,rot(t),1):
                        m.tube([Vector((0,.23+.362*sin(a),.461*cos(a)))-Z*.015*cos(t)
                                for a in (j*pi/26 for j in range(13))],.008,EDGE,FABRIC,6)
                m.oval((0,.591,-.015),(.051,.033,.051),EDGE)
                m.oval((0,.378,.406),(.091,.087,.016),MILK,rx(-.424),1)
                star(m,(0,.379,.424),.071,RED,angle=rx(-.424))
            if hard:
                m.welt(.245,.494,.453,.029,MAIN,mat=PAINT)
                for x in [-.176,0,.176]:
                    m.tube([(x,.211+(.402-abs(x)*.34)*sin(t),(.432-abs(x)*.25)*cos(t))
                            for t in (pi*(.025+j*.95/18) for j in range(19))],
                           .034 if x else .047,MAIN,PAINT,10)
                m.box((0,.352,.448),(.184,.142,.024),WHITE,.009,PAINT,rx(-.277),1)
                for s in SIDES:
                    m.box((0,.353,.466+.001*s),(.107,.038,.019),TEAL,.006,PAINT,
                          rx(-.277)@rz((s-1)*pi/4),2)
            if i==10:
                m.oval((0,.444,-.017),(.556,.176,.504),MAIN,rx(-.085),n=40,rings=14)
                m.lathe(O,[(.222,.475),(.25,.492),(.347,.498)],NAVY,FABRIC,n=40,depth=.94)
                m.welt(.267,.497,.464,.014,GOLD)
                m.welt(.34,.505,.474,.013,GOLD)
                m.oval((0,.417,.473),(.095,.09,.018),NAVY,rx(-.2),1)
                m.ring((0,.454,.503),.022,.007,GOLD,BRASS,rx(pi/2),lod=1)
                m.rod((0,.438,.504),(0,.355,.504),.009,GOLD,BRASS,lod=1)
                m.tube([(-.056,.408,.503),(-.042,.37,.503),(0,.351,.503),
                        (.042,.37,.503),(.056,.408,.503)],.009,GOLD,BRASS,lod=1)
        if i in (4,5):
            straw = i==4
            m.lathe(O,[(.254,.441),(.293,.455),(.449,.415),(.513,.379),(.553,.295),(.568,.061)],
                    MAIN,FABRIC,n=42,depth=.96)
            m.lathe(O,[(.19,.724),(.215,.724),(.226,.698),(.289,.468),(.294,.402)]
                    if straw else [(.118,.586),(.135,.591),(.23,.517),(.316,.454),(.319,.394)],
                    MAIN,FABRIC,n=54,depth=.948,caps=False)
            m.welt(.202 if straw else .131,.719 if straw else .589,.684 if straw else .554,
                   .016,EDGE if straw else MILK)
            m.lathe(O,[(.29,.464),(.364,.451)],RED if straw else EDGE,FABRIC,n=42,depth=.963,caps=False)
            if straw:
                for j in range(6):
                    m.welt(.236+j*.01,.674-.035*j,.639-.033*j,.006,EDGE,2)
                for k in range(3):
                    a = -.77+k*.293
                    m.daisy((sin(a)*.47,.328-.013*(k%2),cos(a)*.456),
                            .095 if k==1 else .071,angle=rot(a)@rx(-.18))
            else:
                for s in SIDES:
                    for z in (.11,-.044):
                        m.ring((s*.43,.403,z),.023,.007,MILK,STEEL,rz(pi*.5),lod=2)
                with m.at((0,.415,.415),rx(-.207),1):
                    m.oval(O,(.052,.043,.019),GOLD)
                    m.oval((0,.041,0),(.032,.037,.017),GOLD,rz(-.6))
                    m.oval((.033,.037,0),(.023,.01,.009),RED)
        if i==6:
            m.oval((0,.394,-.047),(.493,.232,.454),MAIN,n=40,rings=18)
            m.lathe((0,0,-.025),[(.234,.442),(.256,.465),(.287,.462),(.31,.446)],
                    EDGE,FABRIC,n=40,depth=.913)
            m.rod((0,.585,0),(-.018,.725,.006),.026,COCOA,FABRIC)
            m.oval((.103,.692,0),(.164,.041,.082),LEAF,rz(.327),n=22)
            m.tube([(-.009,.662,.027),(.119,.7,.046),(.242,.741,.023)],.009,'91ca66',FABRIC,lod=1)
            for j in (0,1,2):
                m.oval((-.21+.046*j,.451+.025*(j%2),.353+.029*j),
                       (.014,.02,.009),'ffe496',lod=2)
        if i==7:
            m.lathe(O,[(.24,.458),(.275,.476),(.45,.452),(.559,.49)],MAIN,FABRIC,n=42,depth=.933)
            for j,a in enumerate(angles(8)):
                m.oval((sin(a)*.34,.517+.027*(j%2),cos(a)*.315),
                       (.218,.201,.212),MAIN,n=22,rings=12)
            m.oval((0,.628,0),(.387,.159,.377),MAIN,n=26,rings=13)
            m.welt(.273,.476,.446,.018,BROWN,0)
            m.welt(.316,.478,.445,.009,GOLD)
            for x in range(-2,3):
                m.oval((x*.058,.369,.439-.004*x*x),(.018,.041,.011),EDGE,rz(-.465),1)
        if i==8:
            m.tube([(.489*cos(t),.007+.455*sin(t),.15)
                    for t in (j*pi/24 for j in range(25))],.034,MAIN,FABRIC,10)
            m.bow((-.157,.432,.218),.278,MAIN,rx(-.393)@rz(.221),0)
            m.oval((-.165,.453,.308),(.046,.043,.023),GOLD,rx(-.331),1)
        if i==11:
            m.tube([(.49*cos(t),.007+.449*sin(t),-.125)
                    for t in (j*pi/24 for j in range(25))],.034,COCOA,FABRIC,9)
            for s in SIDES:
                m.tube([(s*.121,.42,-.103),(s*.145,.591,-.099),(s*.234,.674,-.076)],
                       .021,COCOA,FABRIC,10)
                m.oval((s*.244,.703,-.07),(.084,.084,.084),MAIN,n=18)
                m.oval((s*.221,.729,-.001),(.018,.017,.017),MILK,lod=1)
        yield m


def frames():
    # Eyes are centred at (+/-0.17, .015, .51) and project to z=.54.
    for i,(name,ink) in enumerate([('동글 안경','563c3c'),('선글라스','342a3f'),
                       ('하트 안경','f35870'),('작업 고글','fa9539'),
                       ('네모 안경','203a51'),('별 안경','fabb43'),('비행 안경','a05734')],1):
        m = Wear('frame',i,name,ink)
        for s in SIDES:
            # Temples wrap around the outside of the hood.
            m.tube([(s*.324,.025,.529),(s*.421,.024,.347),(s*.51,.023,.183),
                    (s*.533,.026,-.015),(s*.511,-.03,-.129)],
                   .033 if i in (4,7) else .013,EDGE,FABRIC,8)
            m.oval((s*.331,.032,.532),(.019,.02,.024),GOLD,mat=BRASS,lod=1)
            with m.at((s*.177,.016,.568),rot(s*.203)):
                if i==3:
                    path = [(.0092*16*sin(a)**3,.009*(13*cos(a)-5*cos(2*a)-2*cos(3*a)-cos(4*a))+.026,0)
                            for a in angles(40)]
                elif i==6:
                    path = [(sin(a)*(.109 if j%2 else .171),cos(a)*(.109 if j%2 else .171),0)
                            for j,a in enumerate(angles(10))]
                elif i in (2,4,5):
                    power = .68 if i==2 else .48
                    path = [(sin(t)*abs(sin(t) or 1.)**(power-1)*.143,
                             cos(t)*abs(cos(t) or 1.)**(power-1)*(.119 if i!=5 else .096),0)
                            for t in angles(32)]
                else:
                    path = [(.134*sin(t),.131*cos(t),0) for t in angles(36)]
                m.tube(path,.0135 if i in (1,5) else .027 if i in (4,7) else .019,
                       MAIN,PAINT,8,0,True)
                if i in (2,7):
                    for k,p in enumerate(path):
                        m.sheet([p,path[k-1],Z*.029],'25324a' if i==2 else '426c83',
                                DARK_GLASS,normal=Z)
                    for t in (0.,.052):
                        m.oval((s*.048-t,.054,.024),(.013 if t else .021,.046,.008),
                               ICE,rz(-.668),1,GLASS)
                if i==4:
                    m.tube([(x*.839,y*.784,.011) for x,y,_ in path],.009,NAVY,RUBBER,6,1,True)
                    m.oval((.069,.042,.029),(.01,.032,.005),WHITE,rz(-.608),1)
        m.tube([(-.061,.011,.581),(0,.032,.592),(.061,.011,.581)],
               .025 if i in (4,7) else .011,MAIN,PAINT)
        if i in (2,7):
            m.rod((-.152,.118,.574),(.152,.118,.574),.011,MAIN,STEEL,lod=1)
        yield m


def backs():
    # The front of a backpack points away from the wearer, towards -Z.
    for i,(name,ink) in enumerate([('꿀단지','f4a431'),('등산 배낭','539d7d'),
                ('딸기 가방','ed565f'),('곰 인형','c17a4c'),
                ('필름 카메라','497f8a'),('우체부 가방','b65e39')],2):
        m = Wear('bag',i,name,ink)
        for s in SIDES:
            m.tube([(s*.162,-.204,-.271),(s*.17,.073,-.391),(s*.204,.251,-.275),
                    (s*.245,.281,-.093),(s*.278,.215,.058)],.041,BROWN if i!=4 else TEAL,FABRIC,10)
        with m.at((0,-.037,-.393),rot(pi)):
            if i==2:
                m.lathe(O,[(-.225,.139),(-.201,.188),(-.118,.232),(0,.251),
                           (.109,.233),(.184,.166),(.195,.19),(.226,.19),(.242,.163)],
                        MAIN,PAINT,n=32,depth=.757)
                m.welt(.199,.19,.152,.021,COCOA,0)
                m.welt(.108,.237,.175,.012,MILK)
                m.oval((0,-.018,.187),(.13,.109,.022),MILK)
                star(m,(0,-.011,.212),.083,BROWN,n=6)
                m.cyl((0,.244,0),.145,.031,HONEY,PAINT,n=28,rim=.009)
                for s in SIDES:
                    m.wing((s*.197,.027,-.019),s)
            if i==3:
                m.box(O,(.506,.492,.249),MAIN,.096,FABRIC)
                m.patch((0,-.09,.135),(.349,.201),EDGE)
                with m.at((0,.224,.043),rz(-pi/2)):
                    m.cyl(O,.103,.569,MILK,FABRIC,n=22,rim=.022)
                    for s in SIDES:
                        m.cyl(Y*s*.168,.109,.041,BROWN,FABRIC,n=20)
                        m.ring(Y*s*.285,.054,.008,HONEY,FABRIC,lod=2)
                for s in SIDES:
                    m.box((s*.236,-.019,.041),(.095,.227,.159),EDGE,.039,FABRIC)
                    m.box((s*.132,.053,.134),(.04,.127,.022),BROWN,.008,FABRIC,lod=1)
                    m.button((s*.132,.019,.147),.017)
            if i==4:
                m.lathe(O,[(-.259,.046),(-.221,.122),(-.105,.216),(.02,.27),
                           (.113,.264),(.174,.213),(.206,.147),(.221,.067)],
                        MAIN,FABRIC,n=30,depth=.684)
                for a in angles(7):
                    m.oval((sin(a)*.106,.206,.049+cos(a)*.081),
                           (.064,.032,.159),LEAF,rot(a)@rx(.41),n=14)
                m.rod((0,.2,0),(.019,.298,.015),.021,'52954c',FABRIC)
                for j,(y,r) in enumerate([(-.142,.185),(-.058,.242),(.036,.269),(.121,.256)]):
                    for k in range(5):
                        t = (k-2)*.563+.14*(-1)**j
                        m.oval((sin(t)*r,y,cos(t)*r*.692),(.014,.024,.013),
                               MILK,rot(t)@rx(-.283),2,n=10,rings=5)
            if i==5:
                m.oval((0,-.073,.026),(.163,.185,.115),MAIN,n=22,rings=12)
                for s in SIDES:
                    m.oval((s*.139,.196,.081),(.074,.079,.058),EDGE)
                    m.oval((s*.133,.199,.116),(.047,.047,.031),MILK,lod=1)
                    m.oval((s*.152,-.039,.084),(.063,.119,.056),MAIN,rz(-.82*s))
                    m.oval((s*.11,-.203,.083),(.078,.099,.086),EDGE)
                    m.oval((s*.108,-.222,.156),(.043,.046,.018),MILK,lod=1)
                m.oval((0,.093,.096),(.194,.161,.139),MAIN,n=24,rings=12)
                m.oval((0,.056,.223),(.084,.061,.024),MILK)
                for s in SIDES:
                    m.oval((s*.071,.119,.221),(.013,.018,.012),INK,lod=1)
                m.oval((0,.078,.246),(.024,.016,.012),COCOA,lod=1)
                m.bow((0,-.057,.156),.072,RED)
            if i==6:
                m.box(O,(.506,.314,.183),MAIN,.056,PAINT)
                m.box((0,.107,0),(.51,.074,.185),MILK,.032,STEEL)
                m.box((-.023,.158,.021),(.191,.082,.144),NAVY,.029,PAINT)
                m.box((.144,.131,.084),(.08,.073,.043),WHITE,.014,GLASS,lod=1)
                m.cyl((-.182,.16,0),.033,.042,RED,PAINT,n=14,rim=.01)
                with m.at((-.026,-.016,.089),rx(pi/2)):
                    for r,y,d,c,mat in ((.126,.016,.051,INK,RUBBER),(.104,.047,.052,MILK,STEEL),
                                        (.088,.071,.016,NAVY,DARK_GLASS),(.062,.08,.016,'52859a',GLASS)):
                        m.cyl(Y*y,r,d,c,mat,n=24,rim=.005)
                    m.oval((.024,.091,-.024),(.021,.009,.013),WHITE,lod=1)
            if i==7:
                m.box(O,(.519,.367,.199),MAIN,.083,FABRIC)
                m.box((0,.064,.092),(.517,.218,.077),EDGE,.031,FABRIC,rx(.113))
                m.rail((-.214,.149,.143),(0,-.014,.147),.013,.013,MILK,FABRIC,1)
                m.rail((.214,.149,.143),(0,-.014,.147),.013,.013,MILK,FABRIC,1)
                m.box((0,-.046,.115),(.092,.177,.062),BROWN,.021,FABRIC,lod=1)
                m.button((0,-.055,.145),.038,GOLD)
                m.tube([(-.106,.151,0),(-.092,.226,0),(.092,.226,0),(.106,.151,0)],.018,SEAM,FABRIC)
        yield m


def models():
    for make in (coats, shoes, hats, frames, backs):
        yield from make()
