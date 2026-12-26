"""A family of country buildings. All doors face +Z. Footprints use the
original clearances. Panels and bays never cross the public footpath.
"""
from mesh import *

# key, Korean display name, plaster, roof, trim, eave height, pitch in radians
STYLES = [
    ('honeysuckle','인동꽃 우리집','ffe2b4','367e7d','4b9a88',3.37,.466),
    ('suds','구름 세차소','ffe2ac','427b9a','49a9b1',3.37,.327),
    ('linen','라벤더 세탁소','ffddb4','775981','946288',3.37,.39),
    ('spares','철이 부품상','e3bc82','47596d','c67537',3.37,.298),
    ('guesthouse','나리 별채 여관','ffe6c1','b54a45','6e9885',4.16,.465),
    ('recovery','백구 견인소','f4e2ba','32758a','e49332',3.37,.35),
    ('granary','곡물 창고','bc5742','484e5e','a74431',3.37,.47),
    ('posthouse','제비 우체국','fff0ce','c66141','387978',3.37,.46),
    ('cabinetry','한솔 목공소','e6b679','587859','9d643d',3.37,.39),
    ('netloft','산호 그물집','ffdfac','c35654','438587',3.37,.427),
    ('snowbell','눈꽃 산장','d49557','447181','477e7e',3.37,.552),
    ('sailmaker','파도 돛 공방','e9ede2','317493','bc5939',3.37,.372),
    ('bath','살구 온천','efd39e','445767','a14730',3.37,.385),
    ('works','바퀴 장비 정비소','f9c981','386358','399989',3.37,.308),
    ('glasshouse','유리 온실','95c1b9','377765','6d9b7d',3.37,.39),
    ('orchard_barn','과수원 헛간','e8b35c','a54133','447276',3.37,.558),
]
MOTOR = {'works','suds','spares','recovery'}
BARN = {'cabinetry','granary','orchard_barn'}
COUNTRY = {'honeysuckle','guesthouse','snowbell','posthouse','bath'}
FISH = {'netloft','sailmaker'}

def window(m,w,h,frame,shutters=False,blinds=True,planter=False):
    m.box((0,0,.024),(w+.13,h+.13,.105),WALNUT,.018,WOOD,lod=1)
    m.box((0,0,.063),(w+.085,h+.08,.15),IVORY,.026,WOOD)
    m.box((0,0,.14),(w-.147,h-.148,.034),'407185',.011,GLASS)
    if blinds:
        for s in [-1,1]:
            with m.at((s*(w*.5-.14),0,.162),lod=2):
                m.sheet([(s*.043,-h*.42,0),(-s*.08,-h*.42,0),(s*.02,-h*.14,0),(-s*.155,h*.415,0),(s*.043,h*.415,0)],'f5d5ae',FABRIC,normal=Z)
                m.box((0,-h*.13,.01),(.106,.062,.037),GOLD,.008,BRASS)
    for i in range(1,4 if w>2 else 2):
        m.box((w*(i/(4 if w>2 else 2)-.5),0,.19),(.047,h-.06,.062),CREAM,.009,WOOD,lod=1)
    m.box((0,h*.103,.191),(w,.056,.047),CREAM,.009,WOOD,lod=1)
    m.box((0,h*.5+.045,.083),(w+.23,.108,.264),IVORY,.026,WOOD,lod=1)
    m.box((0,-h*.5-.035,.106),(w+.248,.122,.297),frame,.025,WOOD,lod=1)
    if shutters:
        for s in [-1,1]:
            with m.at(((w/2+.252)*s,.02,.05),s*.08,1):
                m.box(O,(.316,h+.11,.084),frame,.016,WOOD)
                for j in range(8):
                    m.box((0,(j-3.5)*h/8,.06),(.257,.143,.027),tone(frame,1.1),0,WOOD,rx(-.26),2)
                for sign in [-1,1]:
                    m.box((s*.071,sign*h*.344,.084),(.215,.043,.022),BRONZE,.006,BRASS,lod=2)
    if planter:
        y = -h/2-.2
        m.box((0,y,.216),(w+.122,.254,.352),TIMBER,.028,WOOD,lod=1)
        m.box((0,y+.073,.216),(w+.18,.06,.398),OAK,.013,WOOD,lod=1)
        for i in range(8):
            with m.at(((i-3.5)*w/8,y+.154,.323),i*2.39,1):
                m.egg(O,(.19,.126,.186),[FERN,MOSS,'78a037'][i%3],LEAF,n=6,rings=4,gradient=.35)
                for j in range(2):
                    c = [BERRY,'ff845d','ffb34a','fae9c7'][int(m.rng.random()*4)]
                    m.bead((.094*j,.132-.062*j,.05+.065*j),.078,c,FLOWER,lod=2,n=6)

def door(m,accent,key):
    arch = key in COUNTRY
    m.box((0,1.196,.044),(1.61,2.392,.185),WALNUT,.04,WOOD)
    m.box((0,1.21,.098),(1.559,2.398,.218),IVORY,.039,WOOD)
    m.box((0,1.112,.194),(1.312,2.243,.116),tone(accent,.69),.027,WOOD)
    m.box((0,1.096,.248),(1.224,2.166,.079),accent,.016,WOOD)
    for i in [-1,1]:
        m.box((.268*i,.569,.291),(.45,.731,.057),tone(accent,.73),.014,WOOD,lod=1)
        m.box((.268*i,.572,.313),(.373,.648,.057),tone(accent,1.095),.015,WOOD,lod=1)
    m.box((0,1.655,.292),(1.02,.819,.084),IVORY,.03,WOOD,lod=1)
    m.box((0,1.659,.329),(.897,.703,.03),'407282',.008,GLASS)
    for s in [-1,1]:
        m.box((s*.153,1.648,.361),(.032,.752,.035),CREAM,.008,WOOD,lod=2)
    m.box((0,1.646,.361),(.935,.028,.041),CREAM,.008,WOOD,lod=1)
    m.box((.443,1.073,.311),(.105,.225,.052),WALNUT,.014,BRASS,lod=2)
    m.bead((.443,1.103,.392),.068,GOLD,BRASS)
    m.box((0,1.073,.313),(.412,.101,.064),BRONZE,.009,BRASS,lod=2)
    m.box((0,1.081,.35),(.339,.032,.022),JET,.004,PAINT,lod=2)
    m.box((0,.034,.279),(1.937,.075,.559),'bf9d83',.024,STONE,lod=1)
    for s in [-1,1]:
        x = s*.952
        y = 2.105
        m.box((x,y,.094),(.131,.354,.183),NAVY,.02,STEEL,lod=1)
        m.cyl((x,y,.244),.122,.284,'ffdfa1',LAMP,n=8,lod=1)
        m.cyl((x,y+.18,.244),.179,.131,IRON,STEEL,n=8,lod=1,top=.068)
        m.cyl((x,y-.155,.244),.137,.04,BRONZE,BRASS,n=8,lod=2)
        for j in (-1,1):
            m.rod((x+.09*j,y-.131,.322),(x+.09*j,y+.157,.322),.011,IRON,STEEL,5,2)

def shade_plane(y,proj):
    sag = min(.29,proj*.312)
    return y+.084,atan2(sag,proj),y+.084-sag*.5

def shade(m,w,y,accent,striped=True,proj=.75,wall_braces=True):
    center,slope,hem = shade_plane(y,proj)
    slices = int(w/.29)//2*2+1
    dx = w/slices
    for i in range(slices):
        c = IVORY if i%2 and striped else accent
        x = (i-(slices-1)/2)*dx
        m.box((x,center,proj*.5),(dx+.001,.072,proj/cos(slope)+.032),c,.009,FABRIC,rx(slope))
        m.box((x,hem-.071,proj),(dx,.174,.075),c,.023,FABRIC,lod=1)
        m.egg((x,hem-.145,proj),(dx*.5,.081,.039),c,FABRIC,n=8,rings=4,lod=1)
    if not wall_braces:
        return
    for sign in (-1,1):
        x = sign*(w/2-.1)
        m.rod((x,y-.331,.035),(x,hem-.018,proj*.87),.033,BRONZE,BRASS,lod=1)

def roof(m,w,d,h,a,body,color,metal,snow):
    span = w*.5+.429
    run = span/cos(a)
    peak = h+.027+w*.5*sin(a)/cos(a)
    front = d*.5+.424
    for s in [-1,1]:
        z = s*d*.5
        m.sheet([(-w/2,h-.14,z),(w/2,h-.14,z),(0,peak-.012,z)],body,WALL,normal=Z*s)
        m.box((0,h-.098,z+s*.041),(w+.11,.128,.136),CREAM,.02,WOOD)
        for j in range(-4,5):
            x = j*(w*.098)
            high = (w*.5-abs(x))*sin(a)/cos(a)
            m.box((x,h+high*.5,z+s*.052),(.087,high,.08),tone(body,.86),.01,WOOD,lod=1)
    for s in [-1,1]:
        with m.at((0,peak,0),rz(-a*s)):
            m.box((s*run/2,0,0),(run+.079,.173,2*front),WALNUT,.029,WOOD)
            m.box((s*run/2,.082,0),(run+.079,.119,2*front),color,.028,ROOF)
            for sign in [-1,1]:
                m.box((s*run/2,.009,sign*(front+.004)),(run+.194,.235,.144),CREAM,.028,WOOD)
                m.box((s*run/2,.121,sign*(front+.021)),(run+.163,.116,.154),tone(color,.8),.024,ROOF)
                for j in range(5):
                    m.bead((s*(j+.54)*run/5,.001,sign*(front+.077)),.031,BRONZE,BRASS,2,6)
            if metal:
                for i in range(14):
                    m.box((s*run*.5,.158,(i-6.5)*2*front/14),(run,.073,.063),tone(color,1.15),.018,STEEL,lod=1)
            else:
                # Overlapping courses with staggered cut edges. Distance mesh
                # retains rows and flashing, the near tier has separate tiles.
                count = 10 if a>.45 else 9
                dx = run/count
                columns = 17
                dz = (front*2-.109)/columns
                for i in range(count):
                    x = s*(i+.5)*dx
                    paint = tone(color,1.045-i*.012)
                    m.box((x,.145,0),(dx+.016,.053,2*front-.112),tone(paint,.846),.012,ROOF,lod=1)
                    for j in range(columns+(i%2)):
                        q = i%2 and j in (0,columns)
                        z = (j-columns*.5+.5-.5*(i%2))*dz
                        if q: z += (.25 if j==0 else -.25)*dz
                        width = dz*(.5 if q else 1.)-.009
                        tint = tone(paint,m.rng.uniform(.911,1.091))
                        # Relief across each exposed nose, with a curved leading edge.
                        with m.at((x,.178,z),rz(.09*s),lod=2):
                            u,v = s*dx*.51,width/2
                            m.sheet([(-u,0,-v),(u,0,-v),(u*1.061,0,-v*.65),
                                     (u*1.061,0,v*.65),(u,0,v),(-u,0,v)],tint,ROOF,normal=Y)
                            m.sheet([(u*1.061,-.046,-v*.65),(u*1.061,0,-v*.65),
                                     (u*1.061,0,v*.65),(u*1.061,-.046,v*.65)],tone(tint,.76),ROOF,normal=X*s)
            if snow:
                m.box((s*run*.5,.207,0),(run+.09,.149,front*1.81),'fff9eb',.059,PAINT)
                for j in range(22):
                    m.egg((s*run,.21,(j-10.5)*front/12),(.135,.155+.084*cos(j),.213),WHITE,n=7,rings=4,lod=1)
            # Sombrero bracket returns line up with rafter tails.
            for j in range(8):
                m.box((s*(run-.402),-.128,(j-3.5)*d/7.6),(.782,.135,.107),TIMBER,.022,WOOD,lod=1)
        level = peak-run*sin(a)-.018
        m.cyl((span*s,level,0),.093,2*front+.08,'586464',STEEL,rx(pi/2),12,1)
        m.tube([(s*span,level,-d*.383),(s*span,level-.219,-d*.383),
                (s*(w/2+.075),level-.517,-d*.383),(s*(w/2+.075),.392,-d*.383),
                (s*(w/2+.167),.198,-d*.383)],.063,'656657',STEEL,lod=1)
    m.cyl((0,peak+.13,0),.19,front*2+.215,tone(color,.76),ROOF,rx(pi/2),16)
    for i in range(15):
        m.cyl((0,peak+.158,(i-7)*front*2/15),.186,front*2/15-.012,tone(color,1.036),ROOF,rx(pi/2),12,1,.015)
    return peak

def chimney(m,h):
    m.box((0,h*.5,0),(.611,h,.631),'ac6043',.029,WALL)
    for i in range(1,7):
        y = h-i*.138
        m.box((0,y,0),(.625,.014,.649),'dfac87',0,STONE,lod=2)
        for s in [-1,1]:
            m.box((s*(.15 if i%2 else .034),y+.067,s*.318),(.017,.128,.013),'e5ab8f',0,STONE,lod=2)
    for y,d,c in [(h-.185,.809,'855040'),(h-.095,.729,TIMBER),(h,.836,CREAM)]:
        m.box((0,y,0),(d,.11,d),c,.025,STONE)
    for i in (-1,1):
        m.cyl((i*.172,h+.14,0),.129,.24,IRON,STEEL,n=12,lod=1,rim=.018)
        m.cyl((i*.172,h+.265,0),.107,.015,JET,STEEL,n=12,lod=1)

def emblem(m,key,paint):
    m.cyl(O,.437,.121,paint,WOOD,rx(pi/2),24)
    m.ring(Z*.062,.412,.031,CREAM,BRASS,rx(pi/2),24,1)
    p = .092
    if key=='honeysuckle':
        for s in (-1,1):
            m.egg((s*.095,.042,p),(.132,.248,.075),'f16d5a',PAINT,rz(-s*.61),12,7)
    elif key=='posthouse':
        m.box((0,0,p),(.559,.366,.052),IVORY,.016)
        for s in (-1,1):
            m.rail((s*.263,.147,p+.039),(0,-.058,p+.039),.041,.033,BERRY)
    elif key in MOTOR:
        m.ring(Z*p,.209,.053,CREAM,BRASS,rx(pi/2),22,0,8)
        for i in range(8):
            a = tau*i/8
            m.box((sin(a)*.257,cos(a)*.257,p),(.079,.119,.062),CREAM,.008,BRASS,rz(-a),1)
        m.bead(Z*p,.082,GOLD,BRASS)
    elif key in FISH:
        m.egg((.05,0,p),(.198,.131,.066),CREAM,PAINT,n=10,lod=1)
        m.sheet([(-.145,.0,p),(-.293,.155,p),(-.293,-.141,p)],GOLD,BRASS,normal=Z)
        m.bead((.127,.028,p+.055),.026,NAVY)
    elif key=='bath':
        for j in (-1,0,1):
            m.tube([(j*.155+.035*sin(k*1.36),k*.064-.153,p) for k in range(7)],.027,CREAM,lod=1)
        m.egg((0,-.204,p),(.243,.047,.038),IVORY)
    else:
        for i in range(6):
            a = i*pi/3.
            m.egg((sin(a)*.178,cos(a)*.178,p),(.076,.133,.043),IVORY,FLOWER,rz(-a),7,4,1)
        m.bead((0,0,p+.025),.093,GOLD,BRASS)

def workshop(m,w,h,color,accent,key):
    n = 1 if key in ('spares','recovery') else 2
    for j in range(n):
        dx = (w-1.264)/n
        bx = dx*(j-(n-1)/2)
        with m.at((bx,0,0)):
            m.box((0,1.409,.052),(dx-.082,2.818,.158),NAVY,.034,STEEL)
            if key=='suds':
                m.box((0,1.395,.117),(dx-.269,2.558,.066),LAKE,.017,GLASS)
            for i in range(10):
                y = .194+i*.264
                if key!='suds' or i<3 or i>7:
                    m.box((0,y,.143),(dx-.291,.222,.084),tone(accent,1.+.063*sin(i)),.015,STEEL)
                m.box((0,y+.113,.177),(dx-.286,.031,.073),tone(accent,.74),.009,STEEL,lod=1)
            if key in ('works','recovery'):
                for i in range(n*2 if n==1 else 3):
                    x = (i-(.5 if n==1 else 1.))*(dx-.414)/max(2,3 if n==2 else 2)
                    m.box((x,2.02,.22),(.674,.377,.043),CREAM,.018,STEEL,lod=1)
                    m.box((x,2.013,.246),(.593,.316,.023),LAKE,.009,GLASS,lod=1)
            for s in (-1,1):
                m.box((s*(dx*.5-.079),1.452,.166),(.184,2.908,.236),CREAM,.022,STEEL)
                for i in range(4):
                    m.box((s*(dx/2-.078),.212+.214*i,.296),(.193,.1,.023),JET if i%2 else HONEY,.005,STEEL,lod=2)
    m.box((0,2.899,.295),(w-.641,.173,.731),color,.027,STEEL)
    m.box((0,2.9,.622),(w-.623,.054,.102),GOLD,.016,BRASS,lod=1)
    for s in (-1,1):
        m.cyl((s*(w*.5-.375),2.54,.153),.126,.192,'ffdf8e',LAMP,rx(pi/2),14,1)

def house(data):
    key, label, wall, tiles, accent, h, slope = data
    m = Model(key,label,'houses')
    motor = key in MOTOR
    w = 7.574 if motor else 6.1 if key=='posthouse' else 6.9
    d = 5.424 if motor else 5.24
    m.box((0,h*.5,0),(w,h,d),wall,.064,WALL)
    m.box((0,.202,0),(w+.042,.432,d+.04),'937864',.033,STONE)
    m.box((0,.464,0),(w+.129,.127,d+.119),CREAM,.024,STONE,lod=1)
    peak = roof(m,w,d,h,slope,wall,tiles,motor or key in FISH,key=='snowbell')
    # Staggered split-face stone courses and clapboards run around all facades.
    for j in range(4):
        span,offset = (w,d*.5) if not j%2 else (d,w*.5)
        with m.at(O,j*pi/2):
            with m.at((0,0,offset)):
                m.box((0,h-.246,.035),(span,.158,.155),accent,.015,WOOD,lod=1)
                for r in range(2):
                    num = int(span/.577)
                    for k in range(num):
                        x = span*((k+.5)/num-.5)
                        if j==0 and abs(x)<(w*.391 if motor else 1.): continue
                        m.box((x,.116+.201*r,.022),(span/num-.022,.188,.07),
                            m.rng.choice(['976f59','b7896c','a57960','a97a64']),.012,STONE,lod=2)
                if key in BARN or key in FISH or key=='snowbell':
                    for k in range(12):
                        horizontal = key in FISH or key=='snowbell'
                        if horizontal:
                            m.box((0,.625+k*(h-.751)/12,.012),(span-.214,.028,.052),
                                  tone(wall,.814),.007,WOOD,lod=1)
                        else:
                            m.box(((k-5.5)*span/12,h*.5+.136,.013),(.057,h-.64,.087),tone(wall,.87),.009,WOOD,lod=1)
                if j:
                    many = key=='glasshouse'
                    for s in (-1,1):
                        with m.at((s*span*.233,h*.535,0)):
                            window(m,span*(.405 if many else .262),h*(.713 if many else .42),accent,False,key in COUNTRY)
                for s in (-1,1):
                    m.box((s*(span*.5-.068),h*.5,.033),(.247,h,.126),CREAM,.018,WOOD)
                    m.box((s*(span*.5-.068),.283,.064),(.285,.551,.165),'bda48d',.024,STONE,lod=1)
    with m.at((0,0,d/2)):
        if motor:
            workshop(m,w,h,tiles,accent,key)
        elif key in BARN:
            for s in (-1,1):
                x = s*.838
                m.box((x,1.374,.093),(1.638,2.748,.166),accent,.027,WOOD)
                for k in range(7):
                    m.box((x+(k-3)*.215,1.342,.195),(.192,2.684,.059),tone(accent,1.+.061*cos(k)),.008,WOOD,lod=1)
                for t in (-1,1):
                    m.rail((x-.742,1.372+t*1.21,.236),(x+.742,1.372-t*1.21,.236),.143,.075,CREAM)
                with m.at((s*2.573,1.864,0)):
                    window(m,1.024,1.333,tiles,False,False)
            m.box((0,2.882,.201),(4.519,.135,.244),NAVY,.026,STEEL)
        else:
            door(m,accent,key)
            for s in (-1,1):
                with m.at((w*.302*s,1.775,0)):
                    window(m,1.438 if key!='posthouse' else 1.212,1.479,accent,
                         key in ('honeysuckle','guesthouse','snowbell','sailmaker'),
                         key!='glasshouse',key!='glasshouse' and key not in FISH)
            if key not in ('bath','glasshouse'):
                shade(m,w-.444 if key in ('linen','posthouse','netloft') else 2.532,2.827,tiles,key!='snowbell',.782)
            if key=='bath':
                for j in range(5):
                    m.box(((j-2)*.348,2.095,.453),(.333,.887,.051),accent,.012,FABRIC,lod=1)
                    m.egg(((j-2)*.348,2,.487),(.067,.113,.018),CREAM,PAINT,n=7,rings=4,lod=2)
                m.rod((-1.064,2.55,.454),(1.064,2.55,.454),.048,TIMBER,WOOD)
        if key=='guesthouse':
            for s in (-1,1):
                with m.at((s*1.946,3.38,0)):
                    window(m,1.45,.696,tiles,False,False)
                m.box((s*1.94,2.98,.15),(1.94,.119,.519),TIMBER,.02,WOOD,lod=1)
        with m.at((0,h+(peak-h)*.332,.18)):
            emblem(m,key,accent)
    if key in COUNTRY or key in ('cabinetry','spares'):
        with m.at((w*.24,h-.148,-d*.19)):
            chimney(m,peak-h+.518)
    return m

def models():
    for row in STYLES:
        yield house(row)
