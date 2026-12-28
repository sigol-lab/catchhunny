"""A family of country buildings. All doors face +Z. Footprints use the
original clearances. Panels and bays never cross the public footpath.
"""
from mesh import *
import facades as F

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
    room=F.room_for(m.key)
    if m.key in COUNTRY and m.origin.x<0: room=POST if m.origin.y<2.8 else NURSERY
    if m.key in FISH and m.origin.x>0: room=NURSERY
    if m.key in MOTOR and m.origin.x<0: room=POST
    m.pane((0,0,.144),w-.147,h-.148,room,offset=.084*sin(m.origin.x+m.origin.z))
    if blinds: F.curtain(m,w,h)
    for i in range(1,4 if w>2 else 2):
        m.box((w*(i/(4 if w>2 else 2)-.5),0,.19),(.047,h-.06,.062),CREAM,.009,WOOD,lod=1)
    m.box((0,h*.103,.191),(w,.056,.047),CREAM,.009,WOOD,lod=1)
    m.box((0,h*.5+.045,.083),(w+.23,.108,.264),IVORY,.026,WOOD,lod=1)
    m.box((0,-h*.5-.035,.106),(w+.248,.122,.297),frame,.025,WOOD,lod=1)
    if shutters:
        for s in [-1,1]:
            with m.at(((w/2+.252)*s,.02,.05),s*.08,1):
                m.box(O,(.316,h+.11,.084),frame,.016,UPRIGHT)
                for j in range(8):
                    m.box((0,(j-3.5)*h/8,.06),(.257,.143,.027),tone(frame,1.1),0,WOOD,rx(-.26),2)
                for sign in [-1,1]:
                    m.box((s*.071,sign*h*.344,.084),(.215,.043,.022),BRONZE,.006,BRASS,lod=2)
    if planter: F.window_box(m,w,h,frame)

def door(m,accent,key):
    F.door_bits(m,accent)
    m.box((0,1.196,.044),(1.61,2.392,.185),WALNUT,.04,WOOD)
    m.box((0,1.21,.098),(1.559,2.398,.218),IVORY,.039,WOOD)
    m.box((0,1.112,.194),(1.312,2.243,.116),tone(accent,.69),.027,WOOD)
    m.box((0,1.096,.248),(1.224,2.166,.079),accent,.016,UPRIGHT)
    for i in [-1,1]:
        m.box((.268*i,.569,.291),(.45,.731,.057),tone(accent,.73),.014,WOOD,lod=1)
        m.box((.268*i,.572,.313),(.373,.648,.057),tone(accent,1.095),.015,WOOD,lod=1)
    m.box((0,1.655,.292),(1.02,.819,.084),IVORY,.03,WOOD,lod=1)
    m.pane((0,1.659,.341),.897,.703,NURSERY if key in COUNTRY and key!='posthouse' else LOUNGE,
           crop=(.421,.46,.18,.15))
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
        for j in (range(-4,5) if m.key not in MOTOR else (0,)):
            x = j*(w*.098)
            high = (w*.5-abs(x))*sin(a)/cos(a)
            m.box((x,h+high*.5,z+s*.052),(.087,high,.08),tone(body,.77),.01,UPRIGHT,lod=1)
    for s in [-1,1]:
        with m.at((0,peak,0),rz(-a*s)):
            m.box((s*run/2,0,0),(run+.079,.173,2*front),WALNUT,.029,WOOD)
            m.box((s*run/2,.082,0),(run+.079,.119,2*front),color,.028,ZINC if metal else ROOF)
            for sign in [-1,1]:
                m.box((s*run/2,.009,sign*(front+.004)),(run+.194,.235,.144),CREAM,.028,WOOD)
                m.box((s*run/2,.121,sign*(front+.021)),(run+.163,.116,.154),tone(color,.8),.024,ROOF)
                for j in range(5):
                    m.bead((s*(j+.54)*run/5,.001,sign*(front+.077)),.031,BRONZE,BRASS,2,6)
            if metal:
                for i in range(14):
                    m.box((s*run*.5,.158,(i-6.5)*2*front/14),(run,.073,.063),tone(color,1.17),.018,ZINC,lod=1)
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
    m.box((0,h*.5,0),(.611,h,.631),'b76044',.029,BRICK)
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
                m.pane((0,1.452,.166),dx-.303,1.78,SERVICE,0,crop=(.5,.512,.416,.297))
                for k in [-1,0,1]:
                    m.box((k*(dx-.29)*.25,1.45,.198),(.039,1.808,.043),accent,.005,STEEL,lod=1)
            for i in range(10):
                y = .194+i*.264
                if key!='suds' or i<3 or i>7:
                    m.box((0,y,.143),(dx-.291,.222,.084),tone(accent,1.+.063*sin(i)),.015,STEEL)
                m.box((0,y+.113,.177),(dx-.286,.031,.073),tone(accent,.74),.009,STEEL,lod=1)
            F.door_glazing(m,dx,j,accent,key)
            for s in (-1,1):
                m.box((s*(dx*.5-.079),1.452,.166),(.184,2.908,.236),CREAM,.022,STEEL)
                for i in range(4):
                    m.box((s*(dx/2-.078),.212+.214*i,.296),(.193,.1,.023),JET if i%2 else HONEY,.005,STEEL,lod=2)
    m.box((0,2.899,.295),(w-.641,.173,.731),color,.027,STEEL)
    m.box((0,2.9,.622),(w-.623,.054,.102),GOLD,.016,BRASS,lod=1)
    for s in (-1,1):
        m.cyl((s*(w*.5-.375),2.54,.153),.126,.192,'ffdf8e',LAMP,rx(pi/2),14,1)

UPPER = {
    'guesthouse': ('여관가 하숙집','efd6aa'),
    'posthouse': ('우체국 별관','efbf81'),
    'linen': ('재봉사의 다락집','ead3ca'),
    'snowbell': ('목재 여관','cc9265'),
}

def upstairs(m,w,d,accent,key):
    # An independent residential floor instead of vertically stretching
    # a shop and its two-metre door. The annex keeps the original footprint.
    for j in range(4):
        span,depth=(w,d) if j%2==0 else (d,w)
        with m.at(O,j*pi/2):
            with m.at((0,0,depth/2)):
                m.box((0,4.793,.037),(span-.292,2.89,.095),UPPER[key][1],.016,LAP)
                m.box((0,3.203,.089),(span+.158,.179,.303),tone(accent,.752),.022,WOOD)
                m.box((0,3.346,.133),(span+.211,.116,.374),IVORY,.024,WOOD)
                m.box((0,3.413,.129),(span+.237,.052,.416),'907354',.012,ZINC,lod=1)
                for side in (-1,1):
                    x=span*.286*side
                    with m.at((x,4.819,.091)):
                        window(m,1.153,1.463,accent,key=='snowbell',True,not j and key=='linen')
                    m.box((side*(span*.5-.136),4.826,.113),(.164,2.893,.137),CREAM,.019,UPRIGHT)
                    m.rail((side*(span*.5-.261),6.026,.154),(side*(span*.5-.697),5.698,.154),
                           .106,.098,accent,WOOD,1)
                    for y in (3.621,5.998):
                        m.cyl((side*(span*.5-.131),y,.18),.032,.034,BRONZE,BRASS,rx(pi/2),7,2)
                if j==0:
                    if key=='guesthouse':
                        with m.at((0,.535,.138)): F.balcony(m,w-.514,accent)
                    else:
                        m.box((0,3.674,.257),(1.814,.152,.524),WALNUT,.022,WOOD,lod=1)
                        for n in range(-5,6):
                            m.rod((n*.157,3.725,.481),(n*.157,4.37,.481),.021,IRON,STEEL,n=6,lod=1)
                        for y in (3.811,4.372):
                            m.box((0,y,.481),(1.837,.054,.069),accent,.011,STEEL,lod=1)
                        for s in (-1,1):
                            m.box((s*.853,4.377,.319),(.068,.058,.399),accent,.009,STEEL,lod=1)
                            m.rail((s*.733,3.451,.099),(s*.733,3.664,.447),.092,.089,IRON,STEEL,1)
                    with m.at((0,4.609,.123)):
                        window(m,1.336,1.915,accent,False,True)
                        for n in (-1,1):
                            m.box((n*.319,-.647,.191),(.574,.44,.038),accent,.017,UPRIGHT,lod=1)
                            m.bead((n*.089,-.183,.225),.031,BRONZE,BRASS,2)
                elif j==2:
                    with m.at((0,4.961,.091)): window(m,.861,1.158,accent,False,False)


def house(data,loft=False):
    key, label, wall, tiles, accent, h, slope = data
    m = Model(key,label,'houses')
    if loft: h=6.469
    motor = key in MOTOR
    w = 7.574 if motor else 6.1 if key=='posthouse' else 6.9
    d = 5.424 if motor else 5.24
    F.wall_garden(m,w,d)
    if key=='glasshouse': return F.greenhouse(m,w,d,h,.539,tiles,accent)
    finish,wall=F.wall_for(key,wall)
    m.box((0,h*.5,0),(w,h,d),wall,.064,finish)
    m.box((0,.202,0),(w+.042,.432,d+.04),'937864',.033,STONE)
    m.box((0,.464,0),(w+.129,.127,d+.119),CREAM,.024,STONE,lod=1)
    peak = roof(m,w,d,h,slope,wall,tiles,motor or key in FISH,key=='snowbell' and not loft)
    F.eaves(m,w,d,h,peak,accent,tiles,slope)
    if key in ('guesthouse','honeysuckle'):
        F.dormer(m,-1 if key=='guesthouse' else 1,.642,peak,slope,tiles,wall,accent)
    if key in BARN: F.barn_roof(m,peak,tiles,accent)
    if motor: F.garage_hardware(m,w,d,h,peak,accent,tiles,key)
    if loft: upstairs(m,w,d,accent,key)
    # Staggered split-face stone courses and clapboards run around all facades.
    for j in range(4):
        span,offset = (w,d*.5) if not j%2 else (d,w*.5)
        with m.at(O,j*pi/2):
            with m.at((0,0,offset)):
                m.box((0,h-.246,.035),(span,.158,.155),accent,.015,WOOD,lod=1)
                for r in range(2):
                    num = int(span/.577)
                    for k in range(num):
                        x = span*((k+.5)/num-.5)+.024*sin(k*3.241+r)
                        if j==0 and abs(x)<(w*.391 if motor else 1.): continue
                        m.box((x,.116+.201*r,.022),(span/num-.048,.181+.012*sin(k*2.159),.069+.008*cos(k)),
                            m.rng.choice(['976f59','b7896c','a57960','a97a64']),.012,STONE,lod=2)
                if key in BARN:
                    for k in range(14):
                        m.box(((k-6.5)*span/14,h*.5+.136,.013),(.063,h-.64,.087),tone(wall,.751),.009,UPRIGHT,lod=1)
                if j:
                    for s in (-1,1):
                        height=3.37 if loft else h
                        with m.at((s*span*.233,height*.535,0)):
                            window(m,span*.262,height*.42,accent,key=='guesthouse',key in COUNTRY)
                for s in (-1,1):
                    m.box((s*(span*.5-.068),h*.5,.033),(.247,h,.126),CREAM,.018,UPRIGHT)
                    m.box((s*(span*.5-.068),.283,.064),(.285,.551,.165),'bda48d',.024,STONE,lod=1)
    with m.at((0,0,d/2)):
        if motor:
            workshop(m,w,h,tiles,accent,key)
        elif key in BARN:
            F.barn_hardware(m)
            for s in (-1,1):
                x = s*.838
                m.box((x,1.374,.093),(1.638,2.748,.166),accent,.027,WOOD)
                for k in range(7):
                    m.box((x+(k-3)*.215,1.342,.195),(.192,2.684,.059),tone(accent,1.+.061*cos(k)),.008,UPRIGHT,lod=1)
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
                         True,key not in FISH)
            if key not in ('bath','guesthouse'):
                F.canvas(m,w-.444 if key in ('linen','posthouse','netloft') else 2.532,2.827,tiles,.782,key!='snowbell')
            if key in FISH: F.sea_gear(m,w,h)
            if key in ('honeysuckle','linen','guesthouse','bath','posthouse'):
                colors = ['ff8595','fcecaa','db4233'] if key!='linen' else ['9e78ba','d9b6fb','ffdcdd']
                height=3.362 if loft else h
                F.climbing(m,-w*.5+.139,height-.38,.152,-1,colors)
                if key in ('guesthouse','honeysuckle','linen'):
                    F.climbing(m,w*.5-.132,height-.251,.174,1,colors[::-1],.948)
            if key=='bath':
                for j in range(5):
                    m.box(((j-2)*.348,2.095,.453),(.333,.887,.051),accent,.012,FABRIC,lod=1)
                    m.egg(((j-2)*.348,2,.487),(.067,.113,.018),CREAM,PAINT,n=7,rings=4,lod=2)
                m.rod((-1.064,2.55,.454),(1.064,2.55,.454),.048,TIMBER,WOOD)
        if key=='guesthouse' and not loft:
            F.balcony(m,w-.537,accent)
            for s in (-1,1):
                with m.at((s*1.946,3.38,0)):
                    window(m,1.45,.696,tiles,False,False)
        F.gable(m,key,w,h,peak,tiles,accent)
        if key!='posthouse':
            with m.at((0,h+(peak-h)*.332,.192)):
                emblem(m,key,accent)
        else:
            with m.at((0,2.64,.889)):
                m.box(O,(.638,.371,.079),CREAM,.016,WOOD,lod=1)
                for s in [-1,1]:
                    m.rail((s*.297,.151,.054),(0,-.061,.054),.033,.038,tiles,lod=1)
    if key in COUNTRY or key in ('cabinetry','spares'):
        with m.at((-w*.208 if key=='honeysuckle' else w*.234,h-.148,-d*.23)):
            chimney(m,peak-h+(.999 if key in ('honeysuckle','guesthouse') else .653))
    if loft:
        m.key=key+'_loft'
        m.label=UPPER[key][0]
    return m

def models():
    for row in STYLES:
        yield house(row)
    for row in STYLES:
        if row[0] in UPPER: yield house(row,True)
