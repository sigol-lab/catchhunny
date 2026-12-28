"""Stamped coachwork, headlamp inserts, glazing and road-going body variants."""
import numpy as np
from shapes import *

def remap(v,name,mat,pos,norm,color,ids):
    """Keep old material islands and moving frames. Retire superseded panels,
    bend the windshield frame above the belt line and darken panel returns."""
    k=v.k
    origin=np.asarray(v.pos[name])
    points=pos+origin
    x,y,z=points.T
    local_y=y-v.h
    keep=np.ones(len(ids),dtype=bool)
    def remove(mask):
        keep[np.all(mask[ids],axis=1)]=False
    if v.road:
        if name in ('door0','door1') and mat=='OrchardTrim':return ids[0:0]
        if name=='coach':
            if mat=='vanilla':
                # Old flat double roof, including embossed ribs.
                remove((local_y>1.403)&(np.abs(z-v.z)<v.d*.5+.154))
            if mat=='OrchardTrim':
                remove(z < -v.l*.5)
            if mat in ('amber','brass','vanilla','seal','deep','nickel','graphite'):
                remove((z< -v.l*.5-.098)&(np.abs(x)<v.w*.239)&(local_y<.46)&(local_y>-.137))
        if name in ('coach','pane0','pane1','window0','window1','door0','door1'):
            front=v.wind
            pickup_shift=.095 if k in (0,7) else .041
            f=np.clip((y-v.h-.58)/.87,0,1)
            take=np.clip((front+v.d-z)/v.d,0,1)
            mask=(z>front-.141)&(z<front+v.d+.145)&(local_y>.577)&(local_y<1.535)
            if name=='coach' and mat not in ('vanilla','enamel','seal','graphite','deep','silver'):
                mask&=False
            # The side windows retract by scaling Y only, so only the
            # fixed A-pillar and windscreen rake inward.
            if name in ('pane0','coach'):
                # Fade across the door return. A hard Z cut would fold
                # the small hatchback's narrow windshield gasket onto itself.
                fade=np.clip((front+.348-z)/.222,0.,1.)
                tilt=take*fade*pickup_shift
                pos[mask,2]+=f[mask]*tilt[mask]
                norm[mask,1]-=norm[mask,2]*tilt[mask]/.87
            if name in ('window0','window1'):
                mask=(z<front+.12)
                pos[mask,2]+=f[mask]*pickup_shift
    elif k==1:
        if name=='brightwork':
            remove((y>2.785)|(z< -2.507)&(np.abs(x)<.292))
            remove((y>1.484)&(y<1.532)&(z>.79)&(z<2.32)&(np.abs(x)<.936))
        if name in ('glass','ws_frame','ws_seal') and mat!='chrome':
            top=np.clip((y-1.876)/.921,0,1)
            pos[:,2]+=.115*top
            norm[:,1]-=.124*norm[:,2]
        if name=='body' and mat=='OrchardTrim':
            remove(z< -2.409)
        if name in ('tailgate','door_R','door_L') and mat=='OrchardTrim':
            return ids[0:0]
    if mat=='glass':
        color[:,:3]*=np.clip(1.-.235*(y-y.min())/max(.029,np.ptp(y)),.72,1)[:,None]
    elif mat not in ('reflector','lamp_red','lamp_lens'):
        # Subtle ground darkening on downward-facing parts and underside
        # of the chassis. Vertex tint remains multiplicative on dealer paint.
        shadow=.71+.26*np.clip(y/1.22,0.,1.)+.03*np.clip(norm[:,1],0,1)
        shadow*=.87+.13*np.clip(norm[:,1]+1,0,1)
        if mat in ('paint_teal',PAINTED):
            shadow*=1.-.088*np.maximum(0,np.cos(4.6*y+.27))
        color[:,:3]*=shadow[:,None]
    return ids[keep]

def roof(m,p,w,depth,paint=BONE,c='f0e5cc',ribs=True):
    # A rolled drip lip, the undercut, two shoulder radii and a shallow crown.
    with m.at(p):
        press(m,O,[(-.026,w-.081,depth-.085,.12),(-.015,w-.034,depth-.03,.119),
                   (.011,w-.023,depth-.023,.125)],SEAL,SEAM,q=7)
        press(m,O,[(0,w-.051,depth-.06,.117),(.018,w,depth,.14),
                   (.049,w,depth,.142),(.09,w-.043,depth-.041,.151),
                   (.134,w-.157,depth-.146,.177),(.161,w-.321,depth-.306,.193),
                   (.176,w-.517,depth-.571,.218),(.19,w*.56,depth*.47,.162)],c,paint,q=8)
        gasket(m,(0,.023,0),w,depth,.142,.012,POLISH,ALLOY,I,7)
        if ribs:
            for i in range(-2,3):
                x=i*w*.131
                m.egg((x,.175-.006*abs(i),.024),(.036,.025,depth*.335),c,paint,n=10,rings=4)
        for s in S:
            x=(w/2-.069)*s
            m.tube([(x,.041,-depth*.414),(x,.072,-depth*.369),
                    (x,.08,depth*.36),(x,.041,depth*.414)],.018,GUN,ALLOY,8)

def hood(m,span,depth,rally):
    # A rolled bonnet with a raised central pressing, two creases and a
    # recessed vent. The engine cover rotates about its original rear edge.
    d=depth
    p=(0,.012,-d*.5+.008)
    press(m,p,[(-.043,span-.059,d-.012,.068),(-.019,span,d,.077),(.019,span,d,.083),
               (.039,span-.064,d-.035,.1),(.061,span-.28,d-.1,.113),
               (.081,span*.624,d*.71,.09),(.087,span*.39,d*.52,.069)],WHITE,PAINTED,q=7)
    gasket(m,(0,-.008,p[2]),span+.009,d+.012,.083,.013,INK,SEAM,I)
    if d>.385:
        for s in S:
            x=span*.322*s
            m.tube([(x*.85,.031,-.92*d),(x*.94,.064,-.79*d),(x,.071,-.263*d),
                   (x,.035,-.042*d)],.013,'e0e5e5',PAINTED,6)
        if not rally:
            for s in S:
                with m.at((s*.197*span,.088,-d*.27)):
                    plaque(m,O,.305,min(.178,d*.29),.022,.031,GUN,ALLOY,I,3)
                    for j in range(4):
                        m.box((0,.012,(j-1.5)*min(.037,.063*d)),(.254,.012,.017),SEAL,.004,SEAM)
    if d>.54:
        for s in S:
            m.cyl((span*.413*s,.048,-.82*d),.029,.026,ASH,ALLOY,n=10)
            m.cyl((span*.413*s,.063,-.82*d),.017,.013,INK,SEAM,n=6)

def badge(m,p,size=.084):
    with m.at(p):
        m.cyl(O,size*1.2,.034,INK,ALLOY,AB,6,rim=.007)
        m.cyl((0,0,-.021),size*1.08,.017,TOFFEE,ALLOY,AB,6,rim=.006)
        m.cyl((0,0,-.029),size*.854,.016,GUN,ALLOY,AB,6)
        lettering(m,(0,0,-.04),'H',size*.981,WARM,ALLOY,pi,.167)

def face(m,w,p,style):
    # Deep shadow box, screen, blades and a continuous rolled chrome surround.
    with m.at(p):
        h=.344 if style!='pickup' else .333
        if style=='small': h=.296
        r=.076 if style!='small' else .131
        plaque(m,O,w+.044,h+.037,.066,r,SEAL,SEAM,q=6)
        plaque(m,(0,0,-.037),w,h,.027,r*.928,'464f57',MESH,q=6)
        gasket(m,(0,0,-.051),w+.01,h+.009,r,.024,POLISH,ALLOY,n=6)
        gasket(m,(0,0,-.053),w-.04,h-.028,r*.81,.01,ASH,ALLOY)
        if style in ('utility','fire'):
            for j in range(-6,7):
                x=j*w*.067
                m.box((x,0,-.052),(.027,h-.055-(.042 if abs(j)==6 else 0),.038),
                      ASH,.01,ALLOY)
            m.box((0,.01,-.074),(w*.947,.047,.048),POLISH,.014,ALLOY)
        else:
            for j in range(-2,3):
                width=w-(.147 if abs(j)==2 else .064)
                m.box((0,j*h*.168,-.052),(width,.023,.047),
                      POLISH if j==0 or style=='pickup' else ASH,.009,ALLOY,rx(-.18))
        badge(m,(0,0,-.084),h*.292)

def headlight(v,name):
    front=name.startswith(('headlamp','light'))
    lo,hi=v.edges(name)
    radius=(hi.x-lo.x)*.5
    if radius<.071:return
    h=(hi.y-lo.y)*.5
    parent=v.parents.get(name,v.main)
    if parent not in v.nodes or 'mesh' not in v.nodes[parent]:return
    bezel=v.add(parent)
    p=v.pos[name]-v.pos[parent]+(lo+hi)*.5
    sign=-1 if front else 1
    turn=rx(pi) if front else I
    # The illuminated projector and stop lens remain the game's original
    # switchable mesh. Their fixed surrounds are on the parent panel.
    if .81<radius/h<1.19 and front:
        if v.k in (2,5,6,13,16,17,18,19,22,23,24):
            return composite(v,bezel,p,name,lo,hi)
        v.cleared.add(name)
        focus=v.add(name)
        with bezel.at(p,turn):
            r=radius
            off=max(.037,r*.327)
            # Solid housing covers the retired stamped lens.
            bezel.cyl((0,0,.019),r*1.048,off*1.34,'18232b',ALLOY,AB,n=30,rim=.013)
            lip(bezel,(0,0,off+.019),r*1.032,.087*r,'d8d9d1',ALLOY,AB)
            lip(bezel,(0,0,off+.02),r*.856,.053*r,ICE,LENS,AB)
            bezel.lathe((0,0,off+.007),[(0,r*.783,'8798a3'),(.009,r*.701,'dce1d8'),
               (.013,r*.546,'61778a'),(.026,r*.458,INK)],POLISH,ALLOY,AB,n=28,caps=False)
            lip(bezel,(0,0,off+.035),r*.457,.038*r,POLISH,ALLOY,AB,24)
            for j in range(14):
                with bezel.at((0,0,off+.016),rz(tau*j/14)):
                    bezel.box((0,r*.706,0),(.012,r*.168,.008),ICE if j%2 else POLISH,0,LENS)
        with focus.at((lo+hi)*.5,turn):
            focus.lathe((0,0,off+.019),[(0,r*.414),(.024,r*.384),(.031,r*.25),
                         (.034,r*.07)],'b8d5dd',LENS,AB,n=24)
            lip(focus,(0,0,off+.022),r*.779,.031*r,ICE,LENS,AB,28)
    else:
        with bezel.at(p,turn):
            z=(hi.z-lo.z)*.5
            if .81<radius/h<1.19:
                lip(bezel,(0,0,z+.009),radius*.95,.009,ASH,ALLOY,AB,20)
            else:
                gasket(bezel,(0,0,z+.006),radius*2.044,h*2.045,.026,.01,GUN,ALLOY)
                for i in (-1,1):
                    bezel.box((0,i*h*.43,z+.005),(radius*1.956,.006,.009),
                              '8ba3b2' if front else '782d2d',0,ALLOY)

def trim_door(m,side,d,rally=False):
    # Profiles wrap the forward edge. The mirrors, quarter light, stampings
    # and armrest follow the actual door even when swung wide open.
    s=side
    x=.081*s
    if not rally:
        with m.at((s*.089,.241,d*.422),s*pi*.5):
            plaque(m,O,min(d*.584,.746),.198,.017,.042,INK,SEAM,q=4)
            plaque(m,(0,0,.011),min(d*.584,.746)-.013,.182,.016,.041,'dedfe0',PAINTED,q=4)
            gasket(m,(0,0,.022),min(d*.584,.746)-.013,.182,.036,.006,ASH,ALLOY,AB,n=3)
            lettering(m,(0,0,.028),'HUNNY',.083,WARM,ALLOY,weight=.131)
    m.box((x,.568,d*.51),(.024,.038,d-.118),POLISH,.009,ALLOY)
    for offset in (-.122,.122):
        m.cyl((s*.112,.442,d*.5+.264+offset),.019,.019,ASH,ALLOY,SIDE,9)
    m.box((s*.094,.397,d*.5+.268),(.017,.055,.166),SEAL,.008,SEAM)
    m.box((s*.114,.448,d*.5+.268),(.045,.042,.244),POLISH,.017,ALLOY)
    m.box((s*.071,.619,.172),(.096,.109,.267),SEAL,.028,SEAM)
    m.rod((s*.084,.642,.144),(s*.201,.776,.189),.025,POLISH,ALLOY)
    plaque(m,(s*.232,.921,.2),.205,.34,.112,.062,'263441',SEAM)
    plaque(m,(s*.232,.929,.259),.187,.269,.028,.041,'9ebaca',LENS)
    m.box((s*.234,.888,.141),(.177,.035,.028),SUNSET,.011,STRIP)
    if not rally:
        m.box((s*.029,.989,.296),(.034,.827,.033),SEAL,.011,SEAM)
    m.box((-s*.072,.272,d*.517),(.082,.357,d*.722),'784a33',.037,UPHOLSTERY)
    m.box((-s*.114,.327,d*.518),(.142,.084,.589),GUN,.038,SEAM)

def cab(m,x,y,z):
    # Stitched head restraint with two chromed posts. Keep the centre open
    # for characters and for the steering/pilot seat anchor.
    with m.at((x,y,z)):
        for s in S:
            m.cyl((s*.131,.9,.376),.021,.198,ASH,ALLOY,n=8)
            m.box((s*.294,.534,.221),(.085,.548,.127),'74452c',.042,UPHOLSTERY,rx(.12))
        plaque(m,(0,.996,.388),.536,.238,.18,.084,'79442c',UPHOLSTERY)
        gasket(m,(0,.997,.301),.431,.142,.049,.006,'c8a074',UPHOLSTERY)
        for i in range(-2,3):
            m.box((i*.102,.522,.156),(.092,.423,.06),'a66441',.028,UPHOLSTERY,rx(.12))

def woodfloor(m,width,depth,p,n):
    with m.at(p):
        for j in range(n):
            x=((j+.5)/n-.5)*width
            w=width/n-.006
            c=('bf895e','daa776','d09b66','c28e5c','ca9c69')[(j*3)%5]
            m.box((x,0,0),(w,.021,depth),c,.005,BED)
            for s in S:
                m.cyl((x,.011,s*(depth/2-.077)),.013,.008,GUN,ALLOY,n=7)
        for s in S:
            m.box((s*width*.5,.009,0),(.024,.014,depth),ASH,.004,SHEET)

def pickup(v):
    # Replace the pop-top slab with an arched metal hardtop and a rolled
    # rear window frame. Cargo sockets and the four original hinges don't move.
    m=v.add()
    top=v.add('canopy',True)
    roof(top,(0,2.803,-.171),2.318,1.768,'canopy_cream',WHITE,False)
    for s in S:
        top.box((s*1.034,2.239,.545),(.151,1.216,.162),WHITE,.057,'canopy_cream',rx(-.031))
        top.box((s*1.05,2.751,-.152),(.127,.109,1.498),SEAL,.023,SEAM)
        top.box((s*1.091,2.777,-.15),(.073,.113,1.524),WHITE,.022,'canopy_cream')
        top.box((s*.956,2.419,.562),(.126,.736,.108),WHITE,.042,'canopy_cream')
        # Wing mirror stems are connected at the A-post, outside the roll-down glass.
        m.rod((1.056*s,1.808,-.904),(1.221*s,1.921,-1.011),.028,ASH,ALLOY)
        m.box((1.117*s,1.648,1.495),(.029,.48,1.45),'dadbdd',.014,PAINTED)
        m.box((1.134*s,1.423,1.496),(.03,.019,1.452),ASH,.008,ALLOY)
        m.box((1.135*s,1.847,1.496),(.028,.022,1.452),'d2b683',.008,ALLOY)
        # Cup-shaped tie-down latches, not intersecting the load deck.
        for z in (.878,2.257):
            with m.at((1.147*s,1.816,z),s*pi/2):
                plaque(m,O,.177,.23,.024,.031,GUN,ALLOY)
                m.box((0,.01,.027),(.069,.156,.043),ASH,.015,ALLOY)
                bolt(m,(0,.036,.054),.027,AB)
        cab(m,s*.506,1.204,.093)
        for z in (-1.554,1.554):
            # Arch piping and the fasteners of the rolled wheel well.
            path=[(s*1.229,.638+.716*sin(a*pi/32),z+.716*cos(a*pi/32)) for a in range(33)]
            m.tube(path,.014,ASH,ALLOY,7)
            for j in (2,8,16,24,30):
                bolt(m,path[j],.018,SIDE)
        # Additional seals and sliding window latch move with each actual door.
        side='_L' if s<0 else '_R'
        door=v.add('door'+side)
        door.box((s*.057,.779,.636),(.044,.034,1.234),POLISH,.011,ALLOY)
        door.box((s*.019,1.307,.184),(.032,1.038,.034),SEAL,.013,SEAM)
        door.box((s*.019,1.307,1.243),(.04,1.038,.045),SEAL,.014,SEAM)
        with door.at((s*.104,.503,.528),pi*s/2):
            plaque(door,O,.655,.251,.021,.039,INK,SEAM)
            plaque(door,(0,0,.013),.631,.231,.019,.036,'304852',ALLOY)
            gasket(door,(0,0,.022),.613,.212,.031,.009,TOFFEE,ALLOY)
            lettering(door,(0,0,.028),'HUNNY',.102,WARM,ALLOY,weight=.134)
            for h in S:door.box((0,h*.079,.031),(.419,.008,.005),TOFFEE,0,ALLOY)
        door.box((s*.114,.651,1.047),(.041,.042,.235),ASH,.016,ALLOY)
        door.cyl((s*.092,.559,1.102),.037,.031,ASH,ALLOY,SIDE,n=16)
        door.box((-s*.078,.399,.623),(.078,.528,1.08),'875437',.034,UPHOLSTERY)
        door.box((-s*.122,.471,.61),(.128,.083,.527),SEAL,.038,SEAM)
    top.box((0,2.751,.547),(2.051,.125,.167),WHITE,.037,'canopy_cream')
    top.box((0,1.835,.577),(2.042,.453,.101),GUN,.038,SEAM)
    gasket(top,(0,2.364,.594),1.839,.687,.063,.033,SEAL,SEAM)
    rear=top
    rear.box((0,2.361,.557),(1.848,.68,.023),WHITE,.009,'glass')
    for s in S:
        top.box((s*.307,2.364,.573),(.033,.665,.037),SEAL,.014,SEAM)
    marker(top,(0,2.759,.63),0,'c72714',.406)
    v.dropped['body'].add('OrchardTrim')
    for name in ('axle_trim','rim_detail_1','rim_detail_2','rim_detail_3'):
        # Retain each original linked child node as a small brake drum.
        v.add(name,True).cyl(O,.227,.394,GUN,SHEET,SIDE,n=16)
    # The bevelled hood sits above the engine, including its two chrome strips.
    hood(v.add('hood',True),1.748,1.087,True)
    strip=v.add('bonnet_trim',True)
    for s in S:
        strip.box((s*.331,1.792,-1.487),(.376,.019,.173),INK,.009,SEAM)
        for j in range(4):
            strip.box((s*.331,1.803,-1.43-.037*j),(.336,.017,.019),ASH,.004,ALLOY,rx(.31))
    face(v.add('grille',True),.938,(0,1.504,-2.468),'pickup')
    plaque(m,(0,.856,-2.432),1.979,.419,.107,.117,'dadde1',PAINTED)
    plaque(m,(0,.849,-2.488),1.145,.302,.066,.066,SEAL,SEAM)
    plaque(m,(0,.849,-2.523),1.063,.236,.026,.044,'657180',MESH)
    for i in S:m.box((0,.846+i*.073,-2.539),(1.058,.023,.026),ASH,.008,ALLOY)
    press(m,(0,.613,-2.423),[(-.066,1.791,.125,.05),(-.027,2.003,.235,.096),(.026,2.04,.249,.103),
                           (.051,1.982,.213,.082)],'303a46',SEAM)
    for s in S:
        with m.at((s*.797,.859,-2.513)):
            m.cyl(O,.154,.139,GUN,ALLOY,AB,28,rim=.022)
            m.cyl((0,0,-.061),.121,.043,'221e1b',SEAM,AB,24)
            lip(m,(0,0,-.081),.116,.012,POLISH,ALLOY,AB,24)
            m.egg((0,0,-.083),(.099,.099,.034),'e3a444',LENS,n=18,rings=8)
            for a in (-1,0,1):
                m.box((0,a*.037,-.117),(.189,.011,.012),GUN,0,ALLOY)
    plate(m,(0,1.15,-2.656),v.k,True,.583)
    plate(m,(0,1.173,2.622),v.k,False,.562)
    woodfloor(m,1.808,1.496,(0,1.506,1.545),10)
    gate=v.add('tailgate')
    plaque(gate,(0,.229,.056),1.619,.243,.029,.05,'dddfe0',PAINTED)
    gasket(gate,(0,.229,.072),1.593,.212,.049,.011,SEAL,SEAM)
    lettering(gate,(0,.226,.078),'HUNNY',.137,'efdfc1',ALLOY,weight=.139,spacing=1.307)
    for s in S:
        gate.cyl((.59*s,.028,.067),.047,.233,ASH,ALLOY,SIDE,n=12)
        marker(m,(s*.871,.751,2.455),0,'cb3328',.182)

def road(v):
    m=v.add()
    k,w,l,z,h,d,wz=v.k,v.w,v.l,v.z,v.h,v.d,v.wind
    small=k in (0,7)
    truck=not small
    front=-l*.5
    style='small' if small else 'fire' if k==18 else 'utility' if k in (5,6,13,16,17,22,23,24) else 'classic'
    roof(m,(0,h+1.431,z+.042),w*.973+.072,d+.165,ribs=truck)
    if k!=7:
        hood(v.add('hood',True),w*.783,max(.255,wz-front-.03),False)
    face(m,w*(.464 if small else .457),(0,h+.225,front-.18),style)
    plate(m,(0,h-.051,front-.273),k,True,.424 if small else .536)
    # Rounded two-level bumper and low intake. The nose overhang is within
    # the truck's existing front guard and auxiliary light brackets.
    if truck:
        plaque(m,(0,h-.221,front-.172),w*.944,.224,.138,.086,'384655',SEAM)
        plaque(m,(0,h-.216,front-.253),w*.47,.142,.042,.039,'61717e',MESH)
        m.box((0,h-.29,front-.276),(w*.696,.033,.066),ASH,.014,ALLOY)
        plate(m,(0,h-.196,l*.5+.127),k,False,.512)
    else:
        m.box((0,h-.219,front-.125),(w*.878,.127,.169),'34434e',.061,SEAM)
    # Rain visor, pressed return lip and panoramic cab header.
    q=w*.973
    if k!=7:
        tilt=.096 if small else .046
        m.box((0,h+1.343,wz+.121+tilt),(q-.284,.127,.043),'1c333e',.019,SEAM,rx(.211))
        m.box((0,h+1.444,wz-.018),(q-.04,.069,.301),WHITE,.031,PAINTED,rx(-.154))
        m.box((0,h+1.411,wz-.162),(q-.128,.023,.031),POLISH,.009,ALLOY)
    if truck:
        for i in range(3):
            m.box(((i-1)*.241,h+1.523,wz+.046),(.143,.073,.153),SEAL,.022,SEAM)
            marker(m,((i-1)*.241,h+1.537,wz-.026),pi,SUNSET,.126)
    for s in S:
        if k!=7:
            trim_door(v.add('door'+str(int(s>0))),s,d,small)
        cab(m,s*(.59 if k==25 else min(.54,w*.213)),h,z)
        x=s*(w*.5-.122)
        if truck:
            # Bolted deflector, twin fog modules and chromed towing eye.
            m.box((s*w*.358,h-.215,front-.252),(.401,.149,.071),INK,.032,SEAM)
            for j in S:
                xx=s*w*.358+j*.086
                m.cyl((xx,h-.218,front-.287),.065,.033,ASH,ALLOY,AB,n=16)
                m.cyl((xx,h-.218,front-.307),.048,.022,ICE,LENS,AB,n=16)
            marker(m,(s*w*.441,h+.201,front-.133),pi,SUNSET,.124)
            m.box((s*(q*.5-.099),h+1.02,wz+.045),(.101,.879,.069),INK,.029,SEAM,rx(.19))
            # Braced seat step and the front tyre brow.
            pos=z+.346
            m.box((s*(w*.5-.024),h*.646,pos),(.221,.092,.904),'4e5762',.039,SEAM)
            m.box((s*(w*.5-.024),h*.708,pos),(.249,.052,.864),ASH,.012,STEP)
            for a in S:
                m.box((x,h*.533,pos+a*.34),(.106,.21,.074),GUN,.013,ALLOY)
            if k not in (25,19):
                m.box((s*(w*.5-.092),.526,.477),(.141,.257,.994),GUN,.044,SEAM)
                m.box((s*(w*.5-.022),.525,.464),(.061,.218,.923),ASH,.026,STEP)
                for t in (-.29,.29):bolt(m,((w*.5+.006)*s,.527,.465+t),.029)
        for wheel_id in (n for n in v.nodes if n.startswith(('front','axle'))):
            point=v.pos[wheel_id]
            if point.x*s<=0:continue
            r=point.y
            x=point.x+s*(.179 if small else .231)
            # Paint and the wheel remain separate so the fender does not spin.
            z0=point.z
            with m.at((x,r,z0)):
                def arc(radius):
                    return [(0,radius*sin(i*pi/28),radius*cos(i*pi/28)) for i in range(29)]
                if k not in (13,16,17,18,24) or z0<0:
                    m.tube(arc(r+.058),.023,INK,SEAM,7)
                    m.tube(arc(r+.084),.015,ASH,ALLOY,6)
                    for j in (3,9,14,19,25):bolt(m,arc(r+.071)[j],.017)
        if truck and k not in (18,5,6,2,13,23):
            marker(m,(s*w*.465,h+1.489,wz+.019),pi,SUNSET,.12)
    if k in (0,2,7,25):
        width=w*.922
        length={0:1.11,2:3.63,7:.92,25:3.015}[k]
        tray=v.add('tray')
        woodfloor(tray,width,length-.075,(0,.107,0),9 if small else 12)
        for s in S:
            if k!=2:
                with tray.at((s*(w/2+.003),.244,0),s*pi/2):
                    margin=.472 if length>1.4 else .318
                    plaque(tray,O,length-margin,.249,.029,.048,'d5d8db',PAINTED,q=3)
                    gasket(tray,(0,0,.015),length-margin,.238,.047,.008,ASH,ALLOY)
                    if not small:
                        for j in (-1,0,1):
                            x=j*length*.284
                            tray.cyl((x,.088,.025),.039,.051,SEAL,ALLOY,AB,n=8)
                            lip(tray,(x,.022,.056),.066,.011,ASH,ALLOY,AB,15)
            if k==25:
                tray.box((s*.923,.174,length*.5),(.11,.192,.082),ASH,.019,ALLOY)
        if k in (0,7):
            gate=v.add('gate')
            lettering(gate,(0,.166,.074),'HUNNY',.104,POLISH,ALLOY,weight=.142)
            plate(m,(0,h-.213,l/2+.098),k,False,.399)

def coachwork(v):
    if v.k==1:
        pickup(v)
        pickup_package(v)
    if v.road:
        road(v)
        road_package(v)
    for name in v.nodes:
        if name.startswith(('light','stop','headlamp_','taillamp_')):
            headlight(v,name)

def composite(v,bezel,p,name,lo,hi):
    """Horizontal projector pods on city service cabs, twin sealed beams on
    work trucks. The switchable light still belongs to light0 / light1."""
    dynamic=v.add(name,True)
    s=1 if p.x>0 else -1
    k=v.k
    city=k in (2,6,18,19,24)
    width=.455 if v.w>2.53 else .369
    h=.294 if city else .356
    with bezel.at(p):
        plaque(bezel,(0,0,.016),width+.063,h+.054,.092,.074,'243342',SEAM)
        plaque(bezel,(0,0,-.028),width+.025,h+.02,.039,.051,ASH,ALLOY)
        plaque(bezel,(0,0,-.048),width,h,.026,.045,'1c252c',SEAM)
        gasket(bezel,(0,0,-.066),width-.008,h-.014,.041,.01,POLISH,ALLOY)
        if city:
            # Light pipe under the twin projectors.
            bezel.box((0,-.078,-.068),(width*.837,.043,.039),ICE,.013,LENS)
            bezel.box((s*width*.409,.009,-.069),(.039,.182,.037),
                      'f3962e' if k!=18 else SIGNAL,.014,STRIP)
        for j in S:
            x=j*width*.198-.024*s if city else j*width*.216
            r=(width*.165 if city else width*.198)
            y=.032 if city else .009
            bezel.cyl((x,y,-.064),r*1.124,.041,GUN,ALLOY,AB,22,rim=.006)
            lip(bezel,(x,y,-.085),r,.014,ASH,ALLOY,AB,22)
            lip(bezel,(x,y,-.093),r*.713,.009,POLISH,LENS,AB,22)
            dynamic.egg(Vector((x,y,-.094))+(lo+hi)*.5,(r*.65,r*.65,r*.27),'cce2e7',LENS,n=16,rings=6)
        if city:
            dynamic.box((0,-.078,-.089),(width*.806,.032,.012),ICE,.005,LENS)
        else:
            for j in S:
                bezel.box((0,j*.138,-.087),(width*.989,.018,.057),ASH,.007,ALLOY)
                bezel.box((j*.122,0,-.116),(.014,.306,.019),GUN,.006,ALLOY)

def road_package(v):
    m=v.add()
    k,w,h=v.k,v.w,v.h
    front=-v.l*.5
    if k!=7:
        for j in range(2):
            arm=v.add('wiper'+str(j),True)
            # Springs and blades rotate about their original hard points.
            reach=min(.662,w*.276)
            arm.cyl((0,0,-.023),.048,.051,INK,SEAM,AB,n=14,rim=.007)
            arm.cyl((0,0,-.054),.031,.021,ASH,ALLOY,AB,n=6)
            arm.rail((0,.016,-.031),(-reach*.336,.142,-.028),.021,.025,SEAL,SEAM)
            arm.box((-reach*.287,.143,-.016),(reach,.034,.031),SEAL,.009,SEAM,rz(-.105))
            arm.box((-reach*.287,.143,-.044),(reach*.56,.017,.021),GUN,.007,ALLOY,rz(-.105))
    if k in (2,6,19,24):
        # Flush fascia, shoulder strips and corner reflectors on modern cabs.
        m.box((0,h+.426,front-.143),(w*.836,.056,.131),'d9e0df',.024,PAINTED)
        m.box((0,h+.476,front-.109),(w*.762,.031,.096),'76878c',.013,ALLOY)
        for s in S:
            m.box((s*(w*.5-.031),h+.34,front+.303),(.056,.113,.378),GUN,.022,SEAM)
            marker(m,(s*(w*.5+.002),h+.338,front+.301),pi*s/2,SUNSET,.246)
    elif k in (5,13,16,17,22,23):
        # Ribbed steel bumper skids and protected recovery eyes.
        for s in S:
            m.box((s*w*.274,h-.174,front-.288),(.134,.347,.131),INK,.034,SEAM)
            lip(m,(s*w*.257,h-.33,front-.332),.078,.024,'b67c43',ALLOY,AB,18)
            m.box((s*w*.446,h+.098,front-.122),(.137,.071,.061),ASH,.018,ALLOY)
            with m.at((s*w*.47,h+.282,front+.325),pi*s/2):
                plaque(m,O,.402,.185,.085,.036,INK,SEAM,q=3)
                chevrons(m,(0,0,.047),.313,.116,6,colors=(SUNSET,INK))
        plaque(m,(0,h-.374,front-.158),1.261,.165,.171,.041,'78848a',SHEET)
        for i in range(7):
            m.box(((i-3)*.158,h-.377,front-.245),(.082,.074,.022),INK,.011,SEAM)
    if k==18:
        # Broad white service stripes and inset red/blue emergency pods.
        m.box((0,h+.453,front-.126),(2.448,.128,.104),WARM,.043,BONE)
        m.box((0,h+.438,front-.192),(2.112,.042,.039),SIGNAL,.014,STRIP)
        for s in S:
            with m.at((s*1.369,h+.286,front+.237),pi*s/2):
                plaque(m,O,.368,.217,.063,.053,WARM,BONE)
                lettering(m,(0,0,.037),'119',.123,'992121',SEAM,weight=.156)
            m.box((s*.347,h-.204,front-.289),(.327,.113,.073),SEAL,.023,SEAM)
            for j in range(4):
                m.box((s*.347+(j-1.5)*.07,h-.203,front-.326),(.054,.078,.022),
                      SIGNAL if s<0 else '65d0e5',.009,STRIP)
    if k==25:
        # Inboard tie rail on a shallow headboard, safely clear of the rear window.
        head=v.add('tray')
        for s in S:
            head.box((s*1.221,.619,-1.452),(.137,1.214,.096),GUN,.019,ALLOY)
            m.box((s*1.21,h+.218,front+.369),(.27,.18,.499),WHITE,.051,PAINTED)
            for j in range(4):
                m.box((s*1.351,h+.234,front+.238+j*.087),(.029,.134,.038),
                      INK,.011,SEAM,rx(.259))
        head.box((0,.531,-1.461),(2.437,.96,.069),'9ca4a0',.026,SHEET)
        for j in range(3):
            head.box((0,.195+j*.285,-1.405),(2.433,.067,.064),GUN,.016,ALLOY)
        head.box((0,1.199,-1.457),(2.532,.083,.089),GUN,.017,ALLOY)
        for s in S:
            marker(head,(s*1.219,1.177,-1.401),0,SIGNAL,.117)

def pickup_package(v):
    m=v.add()
    # Rear step, hitch, bumper plugs and inset fog/reverse modules.
    plaque(m,(0,.777,2.449),1.973,.319,.089,.113,'30404a',SEAM)
    m.box((0,.792,2.517),(1.291,.091,.204),ASH,.022,STEP)
    m.box((0,.664,2.533),(.264,.186,.227),GUN,.036,ALLOY)
    m.box((0,.671,2.651),(.164,.118,.028),INK,.012,SEAM)
    m.box((0,.621,2.667),(.181,.071,.234),GUN,.018,ALLOY)
    m.cyl((0,.69,2.691),.058,.172,ASH,ALLOY,n=14)
    m.egg((0,.767,2.69),(.074,.076,.074),POLISH,ALLOY,n=18,rings=9)
    for s in S:
        m.box((s*.821,.826,2.503),(.229,.161,.055),GUN,.021,ALLOY)
        marker(m,(s*.821,.817,2.539),0,SIGNAL,.184)
        m.cyl((s*.704,.546,2.347),.082,.346,ASH,SHEET,AB,n=20,rim=.018)
        m.cyl((s*.704,.546,2.525),.067,.027,INK,SEAM,AB,n=18)
        # Edge of each arch is formed by a continuous cap above the wheel,
        # with a cap rail crease and a fine seal below the outer break.
        for z in (-1.554,1.554):
            outer=[]
            for j in range(35):
                a=j*pi/34
                ring=[]
                for offset,r,dy,nx,scale in ((1.086,.803,0,.12,.4),(1.165,.786,.017,.42,.91),
                                            (1.216,.754,.018,.77,1.),(1.239,.727,0,.996,.92)):
                    p=(s*offset,.638+r*sin(a)+dy,z+r*cos(a))
                    n=(s*nx,sin(a)*(1.-nx),cos(a)*(1.-nx))
                    ring.append(m.vert(p,n,tone('eff8f5',scale),PAINTED))
                if outer:
                    for i in range(3):m.face([outer[i],ring[i],ring[i+1],outer[i+1]])
                outer=ring
        # Slatted air extractor and waist trim on the front wing.
        with m.at((1.12*s,1.509,-1.287),s*pi/2):
            plaque(m,O,.422,.175,.033,.055,'40505b',SEAM)
            for j in range(5):
                m.box(((j-2)*.066,0,.024),(.023,.126,.027),ASH,.008,ALLOY,rz(-.247*s))
        with m.at((s*1.151,1.594,1.551),s*pi/2):
            for j in S:
                m.box((0,j*.061,0),(1.11,.027,.044),'eff0e9',.012,PAINTED)
        m.box((s*.554,.649,-2.492),(.117,.142,.353),GUN,.026,ALLOY)
        m.box((s*.554,.713,-2.457),(.156,.123,.276),INK,.022,SEAM)
        lip(m,(s*.554,.557,-2.646),.064,.019,'bd7b3a',ALLOY,AB,16)
        # Hood clamps and side mirror glass surround.
        m.box((s*.895,1.683,-2.053),(.062,.039,.146),GUN,.013,ALLOY)
        m.box((s*.892,1.704,-2.054),(.044,.029,.069),ASH,.009,ALLOY)
        m.box((s*1.245,1.947,-1.047),(.172,.036,.015),'f8bc64',.007,STRIP)
        m.box((s*.714,2.899,-.958),(.219,.084,.174),GUN,.029,SEAM)
        marker(m,(s*.714,2.903,-1.046),pi,SUNSET,.155)
    # Front rain visor above the raked windscreen. Aerial is angled rearward.
    m.box((0,2.82,-.943),(2.118,.066,.318),WHITE,.029,PAINTED,rx(-.117))
    m.box((0,2.791,-1.096),(2.042,.027,.039),POLISH,.013,ALLOY)
    m.cyl((.836,1.731,-1.136),.047,.078,INK,SEAM,n=12)
    m.rod((.836,1.758,-1.136),(.819,2.372,-1.018),.009,'737b80',ALLOY,n=6,end=.005)
