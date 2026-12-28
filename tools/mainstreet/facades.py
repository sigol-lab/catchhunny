"""Architectural details for the actual street sets, in metres (+Z front).
The footprint and gameplay anchors are owned by the village simulation.
"""
from mesh import *
from trees import leaf, petals
from math import tan

COPPER='ac6950'
PATINA='46786e'
HARDWARE='364147'
LINEN='fff2db'
SLATE='455663'
PLANT=['34744c','699745','719c56','529057']
ROSES=['f59e95','c83942','ffca63','fff1ce','ff8155']

def room_for(key):
    if key=='glasshouse': return NURSERY
    if key in ('linen','posthouse','netloft','sailmaker'): return POST
    if key in ('suds','recovery','works','spares','cabinetry','granary','orchard_barn'): return SERVICE
    return LOUNGE

def wall_for(key,paint):
    if key in ('suds','recovery','works','spares','posthouse'):
        return BRICK,{'suds':'e1b881','recovery':'be684d','works':'dda968','spares':'b96946','posthouse':'d27954'}[key]
    if key in ('snowbell','linen','sailmaker','netloft','honeysuckle'):
        return LAP,{'honeysuckle':'ffdeb1','snowbell':'c88d62','netloft':'78aea1','sailmaker':'cfe3e1','linen':'f3ccb1'}[key]
    if key in ('granary','orchard_barn','cabinetry'): return UPRIGHT, paint
    if key=='bath': return FLAGSTONE,'d8ab7a'
    return WALL,paint

def curtain(m,w,h):
    # Pleated geometry, gathered below the crossbar and tied with braid.
    for side in [-1,1]:
        prev=None
        for v,width in [(0,.158),(.09,.132),(.334,.064),(.47,.119),(.82,.182),(1.,.245)]:
            row=[]
            for j in range(9):
                f=j/8
                x=side*((w-.147)*.5-width*f+.008)
                y=(h-.145)*(v-.5)+.013*cos(f*4*pi)*(1-v)
                z=.17+.025*cos(f*4*pi)+.009*sin(v*4)
                n=Vector((-.4*side*sin(f*4*pi),0,1)).normalized()
                row.append(m.vert((x,y,z),n,tone('ffe4bd',1.-.093*(j%2)),FABRIC))
            if prev:
                for j in range(8): m.face([prev[j],prev[j+1],row[j+1],row[j]],2)
            prev=row
        m.rod((side*(w*.5-.052),-h*.148,.213),(side*(w*.5-.171),-h*.14,.194),.018,GOLD,BRASS,7,2)
        m.bead((side*(w*.5-.173),-h*.146,.207),.029,GOLD,BRASS,2)

def window_box(m,w,h,accent):
    y=-h*.5-.209
    with m.at((0,y,.215),lod=1):
        m.box(O,(w+.139,.259,.364),WALNUT,.029,WOOD)
        for k in (-1,1):
            m.box((0,k*.052,.178),(w+.158,.094,.068),TIMBER,.013,WOOD)
            m.box((k*(.5*w-.099),-.013,.196),(.073,.266,.074),HARDWARE,.009,STEEL,lod=2)
            m.bead((k*(.5*w-.099),.019,.237),.021,GOLD,BRASS,2,6)
            m.rail((k*w*.34,-.32,-.175),(k*w*.34,-.108,.115),.061,.067,tone(accent,.63),STEEL,1)
        m.box((0,.11,0),(w+.218,.069,.437),OAK,.013,WOOD)
        m.box((0,.147,0),(w+.08,.022,.288),'4c362a',0,STONE)
        for j in range(10):
            x=(j-4.5)*w*.102
            m.egg((x,.169,.063),(.158,.107,.146),PLANT[j%4],LEAF,n=6,rings=3,gradient=.238)
            base=Vector((x,.19,.124))
            for k in range(4):
                tip=base+circle(2.454*k+j)*.174+Y*(.039+.147*cos(k+j))
                leaf(m,base,tip,.064,PLANT[(j+k)%4],Z+Y*.454,2,bend=.26)
            bud=base+Y*(.119+.045*cos(j))+Z*.053
            petals(m,bud,.078+(j%3)*.009,ROSES[(j*2)%5],Z+X*.3*cos(j)+Y*.642,5,2)
            if j%2==0:
                petals(m,base+Z*.153-Y*.043,.071,ROSES[(j+1)%5],Z+Y*.196,5,2)

def canvas(m,w,y,cloth,proj=.786,striped=True):
    # Thin, continuous canvas under tension. The hem is cut and piped as
    # a scallop, with the seams turned over at each edge.
    count=int(w/.306)//2*2+1
    width=w/count
    def profile(f):
        return Vector((0,y+.214-.337*(1.-cos(f*pi*.5)),.041+proj*sin(f*pi*.5)))
    for j in range(count):
        x=(j-(count-1)*.5)*width
        tone0=LINEN if striped and j%2 else cloth
        last=None
        for k in range(7):
            t=k/6
            q=profile(t)
            n=Vector((0,proj*cos(t*pi*.5),.337*sin(t*pi*.5))).normalized()
            row=[]
            for side in (-1,1):
                row.append(m.vert(q+X*side*width*.501+X*x,n,tone0,FABRIC))
            if last: m.face([last[0],last[1],row[1],row[0]])
            last=row
        base=profile(1)+X*x
        ends=[]
        prev=None
        for k in range(9):
            t=k/8
            q=base+X*width*(t-.5)
            d=q-Y*(.084+.138*sin(pi*t)**.61)+Z*.016
            ends.append(d+Z*.009)
            a=m.vert(q,Z,tone0,FABRIC)
            b=m.vert(d,Z,tone(tone0,.939),FABRIC)
            if prev: m.face([prev[0],prev[1],b,a])
            prev=(a,b)
        m.tube(ends,.011,'ffd091',FABRIC,5,2)
        if j!=count-1:
            m.tube([profile(k/6)+X*(x+width*.5)+Y*.005 for k in range(7)],
                   .009,LINEN,FABRIC,5,2)
    m.rod((-w*.5-.043,y-.113,proj+.025),(w*.5+.043,y-.113,proj+.025),.032,COPPER,BRASS,10,1)
    for s in (-1,1):
        x=s*(w*.5-.027)
        m.rod((x,y-.442,.045),(x,y-.122,proj),.029,COPPER,BRASS,8,1)
        m.tube([profile(k/8)+X*x-Y*.018 for k in range(9)],.027,OAK,WOOD,6,1)
        m.bead((x+s*.066,y-.113,proj+.025),.058,GOLD,BRASS,1,8)
        m.box((x,y-.364,.028),(.112,.227,.117),PATINA,.013,STEEL,lod=2)

def climbing(m,x,top,z,side,palette,run=1.18):
    with m.at((x,0,z),lod=1):
        rnd=m.rng
        path=[]
        for j in range(24):
            t=j/23
            point=Vector((.036*sin(2*j)-side*run*max(0.,t-.67)**1.37*4.64,
                          top*(1.-(1.-t)**1.91),.043*sin(j*2.41)+.061*t))
            path.append(point)
            if j<3: continue
            for k in range(3):
                b=point+Vector((.05*sin(j*k*2.4),.138*cos(k*j+.123),.052*k))
                col=rnd.choice(PLANT)
                if k==0:
                    m.egg(b,(.156,.12,.084),tone(col,.762),LEAF,n=6,rings=3,lod=1,gradient=.311)
                tip=b+Vector((.165*sin(5.417*j+k*1.84),-.164*cos(2.412*j+k*2.1),.143))
                leaf(m,b,tip,.095,col,Z+Y*.563,1,bend=.244)
                leaf(m,b,tip+X*rnd.uniform(-.148,.148)+Y*.13,.081,tone(col,1.13),Z+Y*.471,2)
            if j%3==0 or j in (19,23):
                bud=point+Z*.217+X*.043
                tint=rnd.choice(palette)
                petals(m,bud,.125,tint,Z+Y*.36,6,1)
                petals(m,bud+Z*.052,.073,tone(tint,1.148),Z+Y*.36,4,2)
        m.tube(path,[.033-.001*j for j in range(24)],WALNUT,WOOD,6,1)
        m.lathe(O,[(0,.134),(.067,.144),(.327,.209),(.338,.239),(.411,.221)],'b25942',STONE,n=12)
        m.ring(Y*.38,.224,.021,'efaf79',STONE,n=12,lod=1)

def door_bits(m,accent):
    # Brass hinges, thumb latch, letter flap and a woven coir mat.
    for y in [.281,1.143,1.938]:
        m.cyl((-.647,y,.288),.024,.152,BRONZE,BRASS,n=9,lod=2)
        m.box((-.585,y,.288),(.104,.071,.034),GOLD,.004,BRASS,lod=2)
    m.rod((.446,.971,.361),(.446,1.079,.394),.019,BRONZE,BRASS,7,2)
    m.bead((.443,1.007,.362),.023,NAVY,STEEL,2)
    m.box((0,1.111,.351),(.395,.041,.031),GOLD,.005,BRASS,rx(.39),2)
    m.box((0,.08,.351),(1.084,.031,.363),'976c45',.012,FABRIC,lod=1)
    for k in range(11):
        m.box((0,.099,.205+k*.029),(1.008,.012,.021),OAK if k%2 else WALNUT,0,FABRIC,lod=2)
    for s in [-1,1]:
        m.box((s*.464,.105,.351),(.023,.009,.356),accent,0,FABRIC,lod=2)

def eaves(m,w,d,h,peak,accent,tiles,slope):
    # Carved supports, copper gutter straps, ridge end plugs and flashing.
    for s in (-1,1):
        level=peak-(w*.5+.429)*tan(slope)-.018
        x=s*(w*.5+.429)
        for j in range(6):
            z=d*(j/5-.5)
            m.ring((x,level,z),.095,.014,COPPER,BRASS,rx(pi/2),10,2,5)
        for y in [.436,1.561,2.52]:
            m.cyl((s*(w*.5+.075),y,-d*.383),.078,.054,COPPER,BRASS,n=10,lod=2)
        for j in (-1,1):
            with m.at((s*(w*.5-.079),h-.211,j*(d*.5+.089)),0,lod=1):
                m.rail((0,-.385,0),(s*.166,.028,.229*j),.099,.112,tone(accent,.82),WOOD,1)
                m.box((s*.048,.003,j*.097),(.217,.133,.362),accent,.018,WOOD)
                m.bead((s*.059,-.061,j*.274),.046,GOLD,BRASS,2,7)
        z=(d*.5+.533)*s
        m.cyl((0,peak+.131,z),.146,.042,BRONZE,BRASS,rx(pi/2),16,1)
        m.cyl((0,peak+.131,z+s*.029),.094,.034,tone(tiles,.85),ROOF,rx(pi/2),12,1)
        m.bead((0,peak+.131,z+s*.057),.048,GOLD,BRASS,2,8)

def dormer(m,side,z,peak,slope,tiles,wall,accent):
    reach=2.32
    # The cheeks terminate below the roof surface. The overhanging ridge
    # runs back far enough to meet the main slope on the high side.
    with m.at((side*reach,peak-reach*tan(slope),z),side*pi/2):
        m.box((0,.497,-.382),(1.355,.878,.838),wall,.024,LAP)
        m.sheet([(-.678,.877,.041),(.678,.877,.041),(0,1.397,.041)],accent,WOOD,normal=Z)
        m.box((0,.611,.049),(1.102,.721,.106),LINEN,.026,WOOD)
        m.pane((0,.614,.113),.933,.568,LOUNGE)
        m.box((0,.616,.135),(.044,.595,.051),CREAM,.008,WOOD,lod=1)
        m.box((0,.625,.135),(.958,.044,.052),CREAM,.008,WOOD,lod=1)
        m.box((0,.287,.141),(1.265,.084,.261),accent,.018,WOOD)
        m.box((0,.188,.157),(1.264,.067,.197),COPPER,.015,BRASS,lod=1)
        m.cyl((0,1.112,.061),.082,.036,GOLD,BRASS,rx(pi/2),12,1)
        for s in (-1,1):
            m.box((s*.62,.617,.052),(.084,.711,.141),CREAM,.011,UPRIGHT,lod=1)
            with m.at((0,1.387,0),rz(-s*.574)):
                m.box((s*.496,0,-.949),(1.033,.113,2.32),tiles,.024,ROOF)
                m.box((s*.501,-.057,.195),(1.061,.131,.118),LINEN,.016,WOOD)
                for j in range(4):
                    m.box((s*(.152+j*.246),.052,-.503),(.053,.053,1.437),tone(tiles,1.193),.013,ROOF,lod=1)
        m.cyl((0,1.407,-.94),.081,2.476,tiles,ROOF,rx(pi/2),10,lod=1)

def balcony(m,w,accent):
    # The inn has a timber gallery below the second storey windows.
    with m.at((0,2.832,.339)):
        m.box(O,(w,.142,.821),WALNUT,.026,WOOD)
        m.box((0,.546,.382),(w+.072,.091,.108),accent,.019,WOOD)
        m.box((0,.165,.382),(w,.073,.069),accent,.011,WOOD,lod=1)
        for j in range(33):
            x=(j-16)*(w-.125)/32
            if j%4!=0 and abs(x)<1.419 and j%2: continue
            if j%4==0:
                m.box((x,.319,.38),(.117,.611,.116),IVORY,.012,UPRIGHT)
                m.bead((x,.659,.38),.078,OAK,BRASS)
                m.rail((x,-.365,-.304),(x,-.046,.24),.116,.1,accent,lod=1)
            else:
                m.box((x,.355,.38),(.042,.321,.062),LINEN,.006,UPRIGHT,lod=1)
        for s in [-1,1]:
            m.box((s*w*.489,.546,.043),(.098,.092,.73),accent,.016,WOOD,lod=1)
            for j in range(5):
                m.box((s*w*.487,.29,j*.122-.19),(.067,.498,.053),LINEN,.009,UPRIGHT,lod=1)
            with m.at((s*1.923,.721,.244)):
                window_box(m,1.037,.331,accent)

def gable(m,key,w,h,peak,tiles,accent):
    # Bracketed timber gable truss above the fanlight or medallion.
    dy=peak-h
    for side in (-1,1):
        x=side*(w/2-.213)
        if key in ('guesthouse','honeysuckle','snowbell','linen','posthouse','sailmaker','netloft'):
            m.rail((x,h+.003,.123),(side*.414,peak-dy*.136,.123),.105,.134,IVORY,WOOD,1)
            m.rail((x*.734,h-.006,.137),(x*.362,h+dy*.55,.137),.099,.127,accent,WOOD,1)
            m.box((x*.419,h+dy*.266,.116),(.116,dy*.562,.147),IVORY,.016,UPRIGHT,lod=1)
        if key in ('granary','orchard_barn','cabinetry'):
            m.rail((x*.947,h+.007,.115),(0.,peak-.094,.115),.137,.134,IVORY,WOOD,1)
            m.box((x*.4,h+.368,.113),(.132,.853,.14),CREAM,.024,UPRIGHT,lod=1)
            for j in range(5):
                m.box((side*.81,h+.173+j*.119,.173),(.627,.096,.091),WALNUT,.005,WOOD,rx(.27),1)
    m.box((0,h-.081,.114),(w+.097,.089,.163),tone(accent,.843),.015,WOOD,lod=1)
    if key=='posthouse':
        with m.at((0,h+dy*.38,.196)):
            clock(m,.466,accent)
    else:
        m.ring((0,h+dy*.332,.222),.493,.032,COPPER,BRASS,rx(pi/2),26,1)
        for j in range(8):
            a=j*tau/8
            m.bead((sin(a)*.486,h+dy*.332+cos(a)*.486,.266),.027,GOLD,BRASS,2,6)

def clock(m,r,c):
    m.cyl(O,r,.139,c,STEEL,rx(pi/2),32)
    m.ring(Z*.087,r*.976,.042,GOLD,BRASS,rx(pi/2),32,0)
    m.cyl(Z*.081,r*.865,.041,LINEN,STONE,rx(pi/2),32)
    for i in range(12):
        a=i*tau/12
        m.box((sin(a)*r*.716,cos(a)*r*.716,.112),(.026,.095 if i%3==0 else .052,.018),
              NAVY,.003,STEEL,rz(-a),1)
    m.rod((0,0,.134),(-r*.367,r*.215,.134),.028,NAVY,STEEL,7)
    m.rod((0,0,.147),(r*.569,r*.293,.147),.019,NAVY,STEEL,7)
    m.bead(Z*.172,.043,BRONZE,BRASS)

def barn_roof(m,h,color,accent):
    # Louvered ventilator and a weathervane at the ridge.
    with m.at((0,h,-.274)):
        m.box((0,.417,0),(1.144,1.331,1.138),CREAM,.038,WOOD)
        for i in range(4):
            with m.at(O,i*pi/2):
                m.box((0,.696,.573),(.867,.617,.067),tone(accent,.491),.022,WOOD)
                for j in range(5):
                    m.box((0,.462+j*.114,.638),(.814,.073,.107),accent,.008,WOOD,rx(.314),1)
        m.box((0,1.129,0),(1.454,.153,1.45),OAK,.036,WOOD)
        m.cyl((0,1.599,0),1.164,.882,color,ZINC,rot(pi/4),4,top=.117)
        m.bead(Y*2.058,.139,BRONZE,BRASS,0,10)
        m.cyl(Y*2.321,.031,.726,IRON,STEEL,n=8)
        with m.at(Y*2.439,.328):
            m.rod(-X*.544,X*.536,.032,IRON,STEEL)
            m.sheet([(.672,0,0),(.397,.144,0),(.397,-.144,0)],GOLD,BRASS,normal=Z)
            m.sheet([(-.202,0,0),(-.582,.165,0),(-.532,-.173,0)],BERRY,STEEL,normal=Z)

def barn_hardware(m):
    for side in (-1,1):
        for j in range(2):
            x=side*(.47+.826*j)
            m.box((x,2.692,.318),(.096,.441,.084),IRON,.011,STEEL,lod=1)
            m.cyl((x,2.897,.341),.108,.099,JET,STEEL,rx(pi/2),12,1)
            m.bead((x,2.897,.407),.047,GOLD,BRASS,2)
        m.tube([(side*.14,1.436,.292),(side*.14,1.368,.417),(side*.14,1.132,.417),
                (side*.14,1.063,.292)],.025,IRON,STEEL,8,1)
        for y in (.22,2.33):
            m.box((side*1.584,y,.301),(.346,.079,.065),HARDWARE,.012,STEEL,lod=1)
            m.cyl((side*1.689,y,.327),.047,.141,HARDWARE,STEEL,n=8,lod=1)
        m.box((side*.13,.854,.313),(.221,.163,.067),BRONZE,.017,BRASS,lod=1)
    m.rod((-.264,.864,.382),(.249,.864,.382),.031,SILVER,STEEL,7,1)
    m.box((0,.798,.411),(.131,.147,.073),GOLD,.013,BRASS,lod=2)

def sea_gear(m,w,h):
    # Rope, floats and a ring mounted beside the boat shed.
    x=w*.5-.195
    for k in range(5):
        m.ring((x,1.274-k*.056,.198+.019*k),.213,.026,OAK,FABRIC,rx(pi/2),13,1,5)
    m.rod((x,1.458,.017),(x,1.49,.357),.043,IRON,STEEL,8,1)
    for j in [-1,1]:
        m.cyl((x+j*.139,1.219,.309),.067,.247,IVORY,PAINT,n=9,lod=1,rim=.028)
        m.cyl((x+j*.139,1.241,.309),.069,.094,BERRY,PAINT,n=9,lod=1)
    for j in range(4):
        m.tube([(-x+.37*cos((k/12+j)*pi*.5),1.389+.37*sin((k/12+j)*pi*.5),.225)
                for k in range(13)],.091,CREAM if j%2 else RUST,PAINT,9,1)
    m.rod((-x,1.687,.003),(-x,1.742,.261),.047,IRON,STEEL,8,1)

def garage_hardware(m,w,d,h,peak,accent,tiles,key):
    # Sawtooth ridge monitor, pressed-steel cheeks and a louvered exhaust.
    with m.at((0,peak-.117,0)):
        m.box((0,.195,0),(1.814,1.133,4.226),tone(accent,.613),.035,ZINC)
        for s in [-1,1]:
            with m.at((s*.919,.467,0),s*pi/2):
                m.box((0,0,0),(4.222,.609,.085),IVORY,.011,STEEL)
                for j in range(7):
                    m.pane(((j-3)*.58,0,.05),.514,.461,SERVICE,1,crop=(.5+(j-3)*.124,.251,.055,.059))
            with m.at((0,.457,2.122*s),pi if s<0 else 0):
                for j in range(4):
                    m.box((0,.103*j-.166,.058),(1.412,.078,.118),STEEL_TONE,.01,STEEL,rx(.422),1)
        m.box((0,.832,0),(2.136,.147,4.591),tiles,.033,ZINC)
        m.box((0,.76,0),(2.086,.071,4.477),IVORY,.013,STEEL)
    for s in (-1,1):
        # Capped vents and conduit on the street-facing pillars.
        with m.at((w*.458*s,0,d/2)):
            m.box((0,1.523,.093),(.289,2.97,.253),accent,.019,STEEL)
            m.cyl((0,2.431,.249),.068,.753,'fff2bc',LAMP,n=10,lod=1)
            for sign in (-1,1):
                m.cyl((0,2.431+sign*.351,.249),.089,.091,NAVY,STEEL,n=10,lod=1)
            m.box((0,1.394,.236),(.237,.463,.157),IRON,.016,STEEL,lod=1)
            for k in range(3):
                m.cyl((0,1.273+k*.119,.337),.042,.071,[BERRY,GOLD,'83d592'][k],LAMP,rx(pi/2),8,2)
        with m.at((s*w*.5,0,0),s*pi/2):
            m.box((0,1.118,.095),(.694,1.063,.304),SLATE,.021,STEEL,lod=1)
            m.box((0,1.171,.257),(.59,.79,.08),SILVER,.016,STEEL,lod=1)
            m.cyl((0,1.312,.312),.204,.053,NAVY,STEEL,rx(pi/2),16,1)
            for j in range(6):
                a=tau*j/6
                m.egg((.109*cos(a),1.312+.109*sin(a),.353),(.082,.045,.018),SILVER,
                      STEEL,rz(a+.494),7,3,2)
            for j in range(4):
                m.box((0,.878+j*.067,.318),(.481,.039,.04),IRON,.005,STEEL,rx(.536),1)
            for k in range(2):
                x=-.223+.152*k
                m.tube([(x,1.489,.131),(x,2.07,.131),(x+.171,2.291,.131),(x+.171,h-.206,.131)],
                       .037,COPPER,BRASS,7,1)
    # Wide, shallow lintel carrying a luminous horizontal strip.
    m.box((0,h-.326,d*.5+.186),(w+.035,.301,.431),tone(tiles,.718),.035,ZINC)
    m.box((0,h-.343,d*.5+.409),(w-.137,.066,.031),'ffe4a7',.006,LAMP,lod=1)
    for s in [-1,1]:
        m.box((s*w*.292,h+.141,d*.5+.143),(w*.16,.362,.201),IVORY,.017,STEEL,lod=1)
        for j in range(4):
            m.box((s*w*.292,h+.031+j*.074,d*.5+.267),(w*.137,.042,.072),
                  HARDWARE,.007,STEEL,rx(.311),1)

STEEL_TONE='6c7a78'

def door_glazing(m,w,door_index,tint,key):
    y=1.921
    if key!='suds':
        m.box((0,y,.215),(w-.472,.564,.093),tone(tint,.48),.017,STEEL)
        panes=4 if w<4 else 7
        width=(w-.558)/panes
        for i in range(panes):
            x=(i-(panes-1)*.5)*width
            m.pane((x,y,.269),width-.059,.424,SERVICE,0,
                   crop=(.5+(i-(panes-1)*.5)*.809/panes,.433,.382/panes,.077 if w<4 else .061))
    for x in (-.344,.344):
        m.rod((x,.639,.233),(x,.639,.306),.033,HARDWARE,STEEL,lod=2)
    m.rod((-.349,.639,.314),(.349,.639,.314),.024,SILVER,STEEL,8,1)
    m.box((0,.087,.196),(w-.323,.078,.115),JET,.019,RUBBER,lod=1)
    for s in [-1,1]:
        m.box((s*(w*.5-.267),.256,.232),(.157,.07,.031),BERRY,.005,LAMP,lod=1)
    if w<4:
        x=w*.291
        m.cyl((x,1.264,.224),.204,.053,SLATE,STEEL,rx(pi/2),20,1)
        for i in range(door_index+1):
            x0=x+.09*(i-door_index*.5)
            m.box((x0,1.264,.265),(.041,.179,.024),IVORY,.008,PAINT,lod=1)

def greenhouse(m,w,d,h,a,tiles,accent):
    # Slender cast-iron ribs, clerestory, a brick plinth and visible plants.
    peak=h+.5*w*tan(a)
    m.box((0,.316,0),(w,.66,d),'b6694d',.046,BRICK)
    m.box((0,.663,0),(w+.146,.142,d+.145),CREAM,.023,STONE)
    for j in range(4):
        width,depth=(w,d) if j%2==0 else (d,w)
        with m.at(O,j*pi/2):
            with m.at((0,0,depth*.5)):
                cnt=5 if j%2==0 else 4
                dx=width/cnt
                for i in range(cnt):
                    x=(i+.5-.5*cnt)*dx
                    if not j and i==2:
                        m.box((0,1.311,.051),(dx+.128,2.624,.178),tiles,.017,UPRIGHT)
                        for s in [-1,1]:
                            m.pane((s*dx*.239,1.489,.152),dx*.428,1.869,NURSERY,crop=(.5+s*.116,.574,.107,.274))
                            m.box((s*dx*.237,.295,.159),(dx*.422,.364,.067),accent,.017,WOOD,lod=1)
                            m.bead((s*.091,1.095,.238),.051,GOLD,BRASS)
                            m.box((s*dx*.239,1.733,.173),(dx*.435,.052,.046),IVORY,.005,WOOD)
                    else:
                        m.pane((x,1.644,0),dx-.045,1.89,NURSERY,crop=(.286+.424*(i%2),.574,.212,.274))
                        m.box((x,1.67,.027),(.041,1.91,.046),accent,.006,STEEL,lod=1)
                    m.pane((x,2.99,0),dx-.055,.765,NURSERY,crop=(.286+.424*(i%2),.193,.212,.106))
                    for s in [-1,1]:
                        m.rail((x+s*dx*.461,2.656,.086),(x,3.262,.086),.043,.027,CREAM,STEEL,1,.005)
                for y,r,c in [(2.597,.139,tiles),(2.714,.047,IVORY),(h-.024,.172,tiles),(h+.077,.047,CREAM)]:
                    m.box((0,y,.064),(width+.12,r,.146),c,.014,STEEL)
                for i in range(cnt+1):
                    x=(i-cnt*.5)*dx
                    m.box((x,h*.5,.035),(.118,h,.13),tiles,.015,STEEL)
                    m.box((x,.368,.074),(.186,.796,.175),PATINA,.016,ZINC,lod=1)
                    m.box((x,2.57,.063),(.173,.189,.207),BRONZE,.012,BRASS,lod=1)
                if j%2==0:
                    m.sheet([(-w*.5,h,0),(w*.5,h,0),(0,peak,0)],LAKE,SKYLIGHT,normal=Z)
                    for k in range(-3,4):
                        x=k*w/8.61
                        y=peak-abs(x)*tan(a)-.042
                        m.rail((0,h+.046,.097),(x,y,.097),.073,.065,IVORY,STEEL)
    for s in [-1,1]:
        run=(w/2+.194)/cos(a)
        with m.at((0,peak,0),rz(-s*a)):
            m.box((s*run*.5,0,0),(run+.011,.077,d+.391),LAKE,.015,SKYLIGHT)
            for j in range(9):
                m.box((s*run*.5,.046,(j-4)*(d+.297)/8),(run+.085,.128,.117),
                      tiles,.019,ZINC)
            for j in range(1,5):
                m.box((s*run*j*.25,.031,0),(.073,.084,d+.359),PATINA,.012,ZINC,lod=1)
        with m.at((s*(w*.5+.044),.013,d*.363),0):
            m.cyl(Y*h*.5,.061,h,PATINA,STEEL,n=9,lod=1)
    with m.at((0,h+.161,d/2+.125)):
        clock(m,.364,tiles)
    m.box((0,peak+.046,0),(.255,.194,d+.743),tiles,.043,ZINC)
    for k in range(-6,7):
        z=k*d/11
        m.cyl((0,peak+.271,z),.063,.34,BRONZE,BRASS,n=8,lod=1,top=.015)
        m.bead((0,peak+.427,z),.052,GOLD,BRASS,1)
        if k<6:
            m.ring((0,peak+.157,z+d/22),.198,.024,tiles,STEEL,rz(pi/2),12,1,5)
    with m.at((0,0,d/2)):
        for s in [-1,1]: climbing(m,s*(w/2-.16),2.719,.158,s,[BERRY,'f08e62',CREAM],.742)
    return m

def wall_garden(m,w,d):
    """Small, soft planting inside the existing roof drip line. Keep the
    porch, workshop roller doors and paved plaza clear at every level."""
    if m.key in ('posthouse','honeysuckle'):
        return
    rng=Random('planting/'+m.key)
    meadow=m.key in ('glasshouse','bath','linen','guesthouse','orchard_barn','snowbell')
    rough=m.key in ('works','recovery','spares','suds','granary','cabinetry')
    flowers={'glasshouse':('ed7d8c','fff2a7'),'guesthouse':('ff9b99','fffdd9'),
             'linen':('c18ace','f4c6ef'),'snowbell':('d2eafa','fffefe'),
             'orchard_barn':('ffbd52','fff8bf'),'bath':('fb9987','df6779')}.get(m.key)
    # Space under the side windows is offset from the downpipe at the back
    # and from the central compressor on the repair buildings.
    for side in (-1,1):
        with m.at((side*w*.5,0.,0.),side*pi*.5,lod=1):
            for sign in (-1,1):
                center=sign*rng.uniform(1.08,1.727)
                with m.at((center,.012,.17)):
                    for j in (-1,0,1):
                        t=rng.uniform(.036,.096)
                        m.egg((j*.209,-.014,rng.uniform(.016,.047)),
                              (.123+rng.random()*.042,t,.099),rng.choice(('9c9280','9a8773','847664')),
                              STONE,angle=rng.random(),n=6,rings=3,lod=2,bumps=.142,gradient=.27)
                    scale=rng.uniform(.25,.38) if meadow else (.154 if rough else .232)
                    n=4 if rough else 9
                    for k in range(n):
                        u=(k/(n-1)-.5)*.87
                        root=Vector((u,.0,rng.uniform(-.082,.061)))
                        height=scale*rng.uniform(.58,1.)
                        colour=rng.choice(('648952','6b9b56','759f5d','4b7649','446b47'))
                        for h in range(4 if meadow else 3):
                            turn=k*2.4+h*1.66
                            target=root+Vector((.163*cos(turn),height*(.824+.247*sin(h+k)),.13*sin(turn)+.062))
                            leaf(m,root,target,.022 if rough else .064,colour,
                                 Z+Y*.681+X*cos(turn),1 if k%2==0 and h==1 else 2,bend=.112)
                        if flowers and k in (1,3,6):
                            tip=root+Vector((.077*cos(k),height+.094,.063))
                            m.rod(root,tip,.008,MOSS,PAINT,5,2)
                            petals(m,tip,.058+rng.random()*.017,flowers[sign>0],Y*.711+Z+X*.618*cos(k),5,2)
