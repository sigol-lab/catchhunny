"""Vehicle-specific fittings, equipment and wear plates. All coordinates
are relative to the owning 2.0 joint except the explicitly placed cab packs.
"""
from shapes import *
from coach import cab,woodfloor,roof

def worklamp(m,p,angle=pi,w=.211):
    with m.at(p,angle):
        plaque(m,O,w,.119,.098,.034,SEAL,SEAM,q=3)
        plaque(m,(0,0,.051),w-.037,.088,.026,.021,'76929f',LENS,q=3)
        for s in (-1,0,1):
            m.cyl((s*w*.246,0,.065),.031,.019,POLISH,ALLOY,AB,n=10)
            m.cyl((s*w*.246,0,.077),.022,.013,ICE,LENS,AB,n=10)

def stamp(m,p,text,w=.55,angle=0,c=WARM,base=SEAL):
    with m.at(p,angle):
        plaque(m,O,w,.174,.022,.023,base,SEAM,q=3)
        lettering(m,(0,0,.013),text,min(.104,.953*w/(.85*len(text))),c,ALLOY,weight=.128)
        for s in S:bolt(m,(s*(w*.5-.023),.061,.014),.009,AB)

def pin(m,p,side,r):
    # Grease cap, dust seal and castellated locking nut.
    with m.at(p,SIDE if side>0 else rz(pi/2)):
        m.cyl(O,r,.036,INK,ALLOY,n=18,rim=.007)
        m.cyl((0,.02,0),r*.809,.025,'afb9c1',ALLOY,n=18,rim=.005)
        m.cyl((0,.037,0),r*.49,.027,GUN,ALLOY,n=6,rim=.004)
        m.cyl((0,.052,0),r*.214,.011,TOFFEE,ALLOY,n=8)

def reel(m,p,r,w,angle,paint=SIGNAL):
    with m.at(p,angle):
        m.cyl(O,r*.73,w,'383c46',SEAM,n=24)
        for sign in S:
            h=sign*(w/2+.008)
            m.cyl((0,h,0),r,.031,paint,ALLOY,n=26,rim=.007)
            m.cyl((0,h+sign*.017,0),r*.442,.038,GUN,ALLOY,n=14,rim=.008)
            m.cyl((0,h+sign*.04,0),r*.234,.039,ASH,ALLOY,n=6)
        for j in range(9):
            lip(m,(0,w*(j-4)/9.,0),r*.78,w*.055,'85898a',SHEET,I,20)

def handrail(m,points,r=.024,c=GUN):
    m.tube(points,r,c,ALLOY,8)
    for a,b in ((points[0],points[1]),(points[-1],points[-2])):
        d=(Vector(b)-Vector(a)).normalized()
        m.rod(a,Vector(a)+d*.071,r*1.54,SEAL,SEAM,n=8)

def locker(m,p,w,h,angle=0,color=GUN):
    with m.at(p,angle):
        plaque(m,O,w,h,.039,.046,SEAL,SEAM,q=3)
        plaque(m,(0,0,.025),w-.047,h-.044,.031,.034,color,SHEET,q=3)
        m.box((0,h*.118,.045),(.24,.109,.026),SEAL,.011,SEAM)
        m.box((0,h*.118,.065),(.164,.036,.031),POLISH,.01,ALLOY)
        for s in S:
            m.cyl((s*w*.323,-h*.408,.061),.021,.131,ASH,ALLOY,SIDE,n=8)

def digger(v):
    m=v.add('turret')
    # Everything on the upper works rotates with the slew bearing. Work
    # in absolute factory coordinates here, then convert to turret space.
    with m.at(-v.pos['turret']):
        # Rolled counterweight, step and wraparound cooling screen.
        press(m,(0,1.479,1.094),[(-.246,2.121,1.029,.328),(-.196,2.388,1.154,.352),
            (-.052,2.441,1.214,.384),(.293,2.407,1.19,.337),(.384,2.238,1.083,.281),
            (.405,2.135,.997,.249)],'eeefec',PAINTED,q=8)
        plaque(m,(0,1.558,1.702),1.864,.474,.065,.134,SEAL,SEAM)
        plaque(m,(0,1.575,1.734),1.213,.256,.029,.065,GUN,MESH)
        lettering(m,(0,1.576,1.756),'HUNNY',.169,WARM,ALLOY,weight=.144,spacing=1.21)
        chevrons(m,(0,1.405,1.743),1.648,.064,24,colors=(WARM,SIGNAL))
        for s in S:
            # Service covers, exposed radiator core and side work lights.
            fins(m,(s*1.213,1.63,1.022),.479,.348,6,s*pi/2)
            marker(m,(s*1.231,1.379,.96),s*pi/2,SUNSET,.23)
            m.box((s*1.187,1.2,.165),(.153,.082,.738),GUN,.024,STEP)
            for j in range(5):
                m.box((s*1.244,1.195,.197+(j-2)*.124),(.087,.097,.045),ASH,.007,ALLOY)
            m.cyl((s*.768,1.597,1.737),.098,.04,'4b2c26',SEAM,AB,n=20)
            lip(m,(s*.768,1.597,1.768),.077,.012,'e4c6a4',ALLOY,AB,16)
        stamp(m,(1.143,1.716,-.213),'HX-04',.617,pi/2)
        # A folded service rail on the right, independent of the engine lid.
        handrail(m,[(1.046,1.84,-.551),(1.054,2.026,-.551),(1.054,2.081,-.494),
                    (1.054,2.081,.344),(1.054,2.016,.392),(1.054,1.814,.392)],.026)
        # Cab front gasket, fold-out mirror, inspection lamp and skid strip.
        m.box((-.5,2.544,-.736),(1.109,.135,.075),INK,.016,SEAM,rx(.15))
        m.box((-.5,2.675,-.832),(1.312,.062,.143),GUN,.029,ALLOY)
        m.box((-.5,1.508,-.84),(1.144,.156,.061),'45535b',.021,ALLOY)
        for s in S:
            x=-.5+s*.574
            m.rod((x,1.456,-.857),(x,2.581,-.69),.038,GUN,ALLOY)
            m.rod((x,1.846,-.813),(x,2.27,-.751),.041,'aebaac',ALLOY)
        m.tube([(-1.093,2.551,-.615),(-1.243,2.586,-.73),(-1.341,2.574,-.778),
                (-1.341,2.299,-.778)],.022,INK,SEAM)
        plaque(m,(-1.34,2.317,-.77),.178,.286,.097,.038,INK,SEAM)
        plaque(m,(-1.34,2.32,-.712),.147,.246,.025,.031,'9eb4bf',LENS)
        worklamp(m,(-.22,2.689,.654),0)
        m.box((-.44,2.756,.631),(.537,.073,.176),GUN,.021,ALLOY)
        for i in range(4):
            m.cyl((.844,2.08+i*.068,1.165),.116,.022,ASH,ALLOY,n=16)
        m.cyl((.845,2.401,1.307),.063,.019,INK,SEAM,rx(.735),n=16)
        # Hydraulic tank, filters and quick disconnects.
        for i in range(2):
            x=.826+i*.16
            m.cyl((x,1.919,.225),.086,.226,GUN,ALLOY,n=16,rim=.018)
            m.cyl((x,2.041,.225),.069,.032,SUNSET,ALLOY,n=10)
            hose(m,[(x,1.91,.227),(x,2.119,.115),(.741+i*.077,2.112,-.25),
                    (.742+i*.055,1.972,-.354)],.026)
    # Rear lenses remain independent of the new fairing and keep game bindings.
    for i,s in enumerate(S):
        n='stop'+str(i)
        lamp=v.add(n,True)
        lamp.cyl(Vector((s*.768,1.597,1.767))-v.pos[n],.064,.043,SIGNAL,LENS,AB,n=18,rim=.01)
        door=v.add('door'+str(i))
        door.box((s*.057,.447,.654),(.048,.221,1.231),'e6e3dd',.023,PAINTED)
        door.box((s*.082,.535,.656),(.016,.046,1.194),SEAL,.008,SEAM)
        door.box((s*.074,1.053,1.052),(.049,.943,.046),GUN,.012,ALLOY)
        handrail(door,[(s*.039,.746,.924),(s*.116,.771,.924),
                       (s*.116,1.016,.924),(s*.039,1.047,.924)],.019,ASH)
        m2=v.add('tracks')
        for side in S:
            z=side*1.18
            for j in range(10):
                a=tau*j/10
                bolt(m2,(1.373*s,.42+.207*cos(a),z+.207*sin(a)),.022)
            pin(m2,(1.379*s,.42,z),s,.118)
        # A fixed bearing cover behind the animated shoes.
        m2.box((s*1.332,.539,0),(.073,.097,1.644),GUN,.019,PATINA)
        for j in range(7):
            bolt(m2,(s*1.371,.544,-.737+.244*j),.018)
    boom=v.add('boom')
    arm=v.add('stick')
    bucket=v.add('scoop')
    for s in S:
        # Flexible returns run on the protected outer face of each link.
        xx=s*.247
        hose(boom,[(xx,.082,-.189),(.283*s,.174,-.429),(.284*s,.368,-1.145),
                   (.284*s,.446,-1.488),(.284*s,.426,-1.844),(.284*s,.241,-2.756),(.22*s,.123,-3.086)],.022)
        for j in range(3):
            z=-.57-.64*j
            y=(.392 if j==1 else .41 if j==2 else .214)
            boom.cyl((.273*s,y,z),.033,.084,ASH,ALLOY,AB,n=10)
            boom.box((.26*s,y-.018,z),(.062,.092,.048),ASH,.009,ALLOY)
        with boom.at((.262*s,.063,-2.432),rx(-.055)):
            stamp(boom,O,'HUNNY',.805,s*pi/2)
        pin(boom,(.398*s,0,0),s,.143)
        pin(boom,(s*.357,0,-3.3),s,.137)
        # Cast bosses and a narrow wear strip on the dipper and tooth adapters.
        hose(arm,[(s*.19,.161,-.501),(s*.241,.221,-.672),(s*.236,.181,-1.142),
                  (s*.234,.133,-1.891),(s*.157,.071,-2.235)],.019)
        for y,z in ((.311,-.653),(-.245,-.522)):pin(arm,(s*.258,y,z),s,.081)
        handrail(arm,[(s*.176,-.087,-.725),(s*.203,-.105,-.803),
                      (s*.204,-.105,-1.83),(s*.176,-.081,-1.969)],.019,ASH)
        pin(bucket,(s*.412,0,0),s,.118)
        # Curved reinforcing cheeks with a contrasting worn side cutter.
        with bucket.at((.582*s,0,0)):
            bucket.rail((0,.061,.33),(0,-.244,.798),.042,.063,'b4a58b',PATINA)
            bucket.rail((0,-.305,.724),(0,-.334,.123),.046,.067,ASH,PATINA)
            bucket.cyl((0,-.117,.036),.129,.049,'465461',ALLOY,SIDE,n=22,rim=.013)
            for a in range(3):
                bolt(bucket,(.029*s,-.117+.073*cos(a*2*pi/3),.036+.073*sin(a*2*pi/3)),.021)
    for j in range(-2,3):
        x=j*.221
        bucket.box((x,-.292,.865),(.156,.097,.214),'a49a84',.014,PATINA,rx(.203))
        bucket.box((x,-.306,.949),(.141,.069,.068),'d6c7aa',.009,PATINA,rx(.203))
        bucket.cyl((x,-.228,.789),.029,.024,ASH,ALLOY,n=8)
        bucket.box((x,-.379,.357),(.101,.038,.545),'6b6a67',.014,PATINA)
    bucket.box((0,-.294,.525),(1.002,.046,.351),'756e62',.014,PATINA)

def forklift(v):
    m=v.add()
    # Open overhead guard. Two beaded channels are centred above the pillars.
    for s in S:
        m.box((s*.778,2.331,.057),(.091,.133,1.393),SEAL,.025,SEAM)
        m.box((s*.803,2.341,.058),(.072,.086,1.344),ASH,.019,ALLOY)
        handrail(m,[(s*.721,1.318,.601),(s*.811,1.401,.568),
                    (s*.811,1.972,.526),(s*.721,2.041,.513)],.024,ASH)
        with m.at((.983*s,1.045,.94),s*pi/2):
            plaque(m,O,.486,.321,.052,.062,'c4bbb5',PAINTED)
            fins(m,(0,0,.036),.408,.259,5)
        stamp(m,(s*.934,.725,-.029),'FL-25',.464,s*pi/2)
        # Black rubber toe-boards and punched steel step.
        m.box((s*.909,.536,-.015),(.237,.029,.705),ASH,.009,STEP)
        m.box((s*.803,.577,-.013),(.051,.094,.707),SEAL,.009,SEAM)
        marker(m,(s*.635,1.148,1.361),0,SUNSET,.174)
        worklamp(m,(s*.52,2.24,.747),0)
        m.box((s*.531,2.248,.657),(.119,.149,.151),GUN,.022,ALLOY)
    cab(m,0,.731,.09)
    plate(m,(0,.553,1.426),v.k,False,.435)
    stamp(m,(0,1.154,1.406),'HUNNY',.669)
    chevrons(m,(0,.685,1.397),1.16,.079,16,colors=(SUNSET,SEAL))
    mast=v.add('mast')
    lift=v.add('carriage')
    for s in S:
        # Protected hose loop and sheaves fixed to the mast. Bearing pads,
        # locking pins and heel plates belong to the travelling carriage.
        x=.748*s
        hose(mast,[(.625*s,.261,.073),(.791*s,.436,.121),(.8*s,2.642,.127),
                   (.8*s,2.843,.033),(.8*s,2.869,-.115),(.8*s,2.649,-.158),
                   (.79*s,1.026,-.154),(.672*s,.887,-.053)],.022)
        for j in range(4):
            mast.box((s*.749,.498+.633*j,.081),(.152,.067,.098),ASH,.014,ALLOY)
            bolt(mast,(s*.83,.498+.633*j,.086),.022)
        mast.box((.72*s,1.596,-.122),(.04,2.675,.021),'9eadb3',.007,SHEET)
        for j in range(2):
            pin(mast,(s*.737,.167+2.632*j,0),s,.081)
            pin(lift,(s*.768,.123+.248*j,.023),s,.076)
        with lift.at((s*.439,0,0)):
            lift.box((0,.049,-.868),(.185,.012,1.19),'a6a199',.004,PATINA)
            lift.box((0,.346,-.196),(.183,.631,.026),'707572',.009,PATINA)
            for j in S:
                lift.box((j*.083,.012,-.831),(.016,.041,1.223),GUN,.006,ALLOY)
            lift.cyl((0,.725,-.121),.058,.044,GUN,ALLOY,n=12,rim=.006)
            lift.rod((0,.795,-.113),(s*.101,.795,-.113),.022,SIGNAL,ALLOY,n=8)
        lift.box((s*.671,.683,-.022),(.051,.872,.109),GUN,.011,ALLOY)
    stamp(mast,(0,2.979,-.15),'FL-25',.681,pi)
    lift.box((0,.251,-.121),(1.397,.177,.024),GUN,.01,ALLOY)
    chevrons(lift,(0,.251,-.135),1.277,.134,16,pi,(SUNSET,SEAL))
    lift.box((0,1.127,-.063),(1.324,.059,.033),ASH,.014,ALLOY)

def equip(v):
    if v.k in (7,8,12,14,15,20,21) and 'glass' not in v.mats:
        v.mats['glass']=len(v.doc['materials'])
        v.doc['materials'].append(dict(name='glass',doubleSided=True,alphaMode='BLEND',
            pbrMetallicRoughness=dict(baseColorFactor=[.116,.272,.315,.273],metallicFactor=.18,roughnessFactor=.127)))
    if v.k in (0,7,9,10,11,12):light_transport(v)
    if v.k==4:digger(v)
    if v.k==3:forklift(v)
    if v.k in (8,14,15,20,21):open_machine(v)
    if v.k in (2,6):delivery(v)
    if v.k in (13,14):basket(v)
    if v.k in (5,16,22,23):heavy_lift(v)
    if v.k==17:mixer(v)
    if v.k==18:pumper(v)
    if v.k in (19,24):service(v)

def open_machine(v):
    m=v.add()
    k,h,z=v.k,v.h,v.z
    width=1.94 if k==14 else 1.556
    half=width*.5
    offset=z-.782
    # Safety cage with bead-rolled mudguard, sliding hand grip and steps.
    # The open sides remain open for the original mounting animation.
    for s in S:
        x=s*(half-.076)
        m.rail((x,h+.274,offset-.018),(x,h+1.458,offset+.044),.113,.126,
               SEAL,SEAM,r=.024)
        m.rail((x,h+.256,z+.717),(x,h+1.482,z+.717),.128,.165,GUN,ALLOY,r=.027)
        m.box((x,h+.307,z+.484),(.101,.509,.396),GUN,.05,SEAM)
        handrail(m,[(x,h+.358,offset+.065),(x+s*.065,h+.398,offset+.201),
                    (x+s*.065,h+1.121,offset+.201),(x,h+1.169,offset+.033)],.022,TOFFEE)
        m.box((s*(half+.034),h*.764,z),(.235,.311,1.34),'303840',.047,SEAM)
        m.box((s*(half+.023),h*.764+.16,z),(.289,.058,1.253),ASH,.018,STEP)
        if k!=21:
            m.box((s*(half+.144),h*.486,z),(.204,.064,.887),GUN,.016,STEP)
            for a in S:
                m.box((s*(half+.107),h*.58,z+.389*a),(.049,h*.304,.076),GUN,.012,ALLOY)
        worklamp(m,(x*.832,h+1.401,offset-.099))
        worklamp(m,(x*.821,h+1.408,z+.827),0)
        m.rod((x,h+1.181,offset+.056),(s*(half+.136),h+1.21,offset+.013),.023,GUN,ALLOY)
        plaque(m,(s*(half+.135),h+1.148,offset+.016),.128,.211,.071,.031,INK,SEAM,AB)
        plaque(m,(s*(half+.135),h+1.148,offset+.051),.109,.184,.023,.023,ASH,LENS,AB)
    m.box((0,h+.391,offset+.038),(width-.128,.323,.146),SEAL,.055,SEAM)
    m.box((0,h+1.329,offset+.022),(width-.107,.173,.117),GUN,.031,ALLOY)
    m.box((0,h+.917,offset+.014),(width-.188,.846,.022),WHITE,.01,'glass',rx(.04))
    m.box((0,h+.908,z+.727),(width-.174,.945,.026),WHITE,.01,'glass')
    m.rod((0,h+1.303,offset-.048),(.329,h+.815,offset-.067),.014,INK,SEAM)
    m.box((.286,h+.872,offset-.081),(.033,.611,.027),SEAL,.01,SEAM,rz(.19))
    if k in (15,20,21):
        cab(m,0,h,z)
        # Side service cowls and radiator louvres.
        for s in S:
            panel_x=v.w*.372+.035
            with m.at((s*panel_x,h+.272,1.269),s*pi/2):
                plaque(m,O,1.045,.549,.089,.095,'dbddda',PAINTED)
                fins(m,(.102,0,.053),.615,.344,6)
                for j in S:bolt(m,(.438*j,.206,.062),.024,AB)
            marker(m,(s*panel_x,h-.018,1.627),s*pi/2)
        m.cyl((-.744,h+1.1,1.66),.124,.632,GUN,MESH,n=24,rim=.012)
        for a in S:
            m.cyl((-.744,h+1.1+a*.305,1.66),.137,.037,ASH,ALLOY,n=18)
        hose(m,[(-.744,h+1.555,1.66),(-.744,h+1.738,1.66),(-.744,h+1.804,1.788)],.086,GUN,16)
        m.cyl((-.744,h+1.803,1.809),.069,.033,INK,SEAM,rx(1.107),n=16)
        # Vent frame, counterweight and tow hitch under the rear registration.
        plaque(m,(0,h+.224,1.912),1.638,.443,.077,.073,SEAL,SEAM)
        fins(m,(0,h+.224,1.967),1.458,.36,6)
        m.box((0,h-.119,1.909),(1.777,.221,.211),'b5bdba',.058,PAINTED)
        plate(m,(0,h-.119,2.03),k,False,.49)
        for s in S:
            chevrons(m,(.558*s,h-.115,2.023),.463,.114,6,colors=(SUNSET,INK))
            lip(m,(s*.577,h-.257,1.998),.067,.022,ASH,ALLOY,AB,16)
    if k==8:
        cab(m,0,h,z)
        for s in S:
            with m.at((s*.725,1.128,-.852),pi*s/2):
                fins(m,O,.681,.352,7)
                plaque(m,(0,.239,0),.891,.109,.022,.019,SEAL,SEAM)
                lettering(m,(0,.242,.015),'HT-80',.066,ICE,ALLOY,weight=.147)
            # Crescent rear guards.
            for r,cs,ma in ((.857,'f4f0e2',PAINTED),(.81,INK,SEAM)):
                m.tube([(s*1.316,.736+r*sin(t*.073+1.021),1.02+r*cos(t*.073+1.021)) for t in range(17)],
                       .036,cs,ma,n=7)
            m.box((s*1.048,1.599,1.065),(.557,.059,.943),'e8e6df',.021,PAINTED)
            marker(m,(s*1.083,1.572,1.649),0,'d0261b',.234)
            hose(m,[(s*.635,.679,-.581),(s*.801,.741,-.397),
                    (s*.821,.762,.089),(s*.642,.784,.212)],.039)
        m.cyl((.415,1.984,-1.036),.107,.516,'655e55',MESH,n=16)
        m.cyl((.415,2.537,-1.015),.075,.149,SEAL,SEAM,rx(.289),n=14)
        plow=v.add('plow')
        plow.box((0,-.388,-.267),(3.234,.091,.055),'ada28e',.017,PATINA)
        for j in range(-6,7):
            bolt(plow,(j*.247,-.386,-.301),.027,AB)
        m=v.add('trailer')
        woodfloor(m,1.923,2.18,(0,.831,0),9)
        for s in S:
            m.box((0,1.067,1.124*s),(1.871,.096,.09),'9c6c4d',.021,BED)
            m.box((s*1.016,1.063,0),(.112,.115,2.217),'aa7653',.016,BED)
            for j in S:
                handrail(m,[(s*.997,1.249,.694*j),(s*.997,1.417,.694*j),
                            (s*.997,1.417,.938*j),(s*.997,1.248,.938*j)],.02,ASH)
            m.box((s*.94,1.29,0),(.069,.073,2.25),GUN,.013,ALLOY)
        plate(m,(0,.717,1.206),k,False)
    if k==15:
        scoop=v.add('scoop')
        # Replaceable hardened tips and scalloped relief below the top lip.
        scoop.box((0,-.092,-.612),(2.367,.035,.745),'876f54',.011,PATINA)
        scoop.box((0,-.123,-1.027),(2.646,.096,.137),'726f68',.017,PATINA)
        for i in range(-4,5):
            x=i*.287
            scoop.box((x,-.119,-1.117),(.148,.062,.32),'b7afa2',.016,PATINA,rx(-.066))
            bolt(scoop,(x,-.076,-1.018),.03,I)
        for s in S:
            with scoop.at((1.354*s,.126,-.617),pi/2*s):
                plaque(scoop,O,.586,.317,.047,.048,GUN,ALLOY)
                chevrons(scoop,(0,0,.027),.489,.182,6,colors=(SUNSET,INK))
            pin(scoop,(s*1.394,.213,-.287),s,.112)
        for i in range(7):
            x=(i-3)*.336
            scoop.box((x,.436,-.16),(.091,.483,.149),'dddfe2',.025,PAINTED,rx(.187))
    if k==20:
        drum=v.add('drum')
        drum.cyl(O,.71,1.881,'b2a997',PATINA,SIDE,n=64,rim=.027)
        for s in S:
            drum.cyl((1.015*s,0.,0.),.714,.126,'b1b4ad',SHEET,SIDE,n=52,rim=.021)
            pin(drum,(1.22*s,0,0),s,.142)
            lip(drum,(1.147*s,0,0),.459,.024,'74716b',PATINA,SIDE,36)
            for j in range(12):
                bolt(drum,(1.179*s,.454*cos(tau*j/12),.454*sin(tau*j/12)),.024,SIDE)
        m.box((0,1.48,-1.223),(2.142,.068,.372),GUN,.031,STEP)
        for s in S:
            m.rod((s*1.094,.729,-1.205),(s*1.094,1.462,-1.205),.056,ASH,ALLOY)
    if k==21:
        blade=v.add('blade')
        # Continuous curved cutting face and welded hardened lip.
        for i in range(16):
            lo,hi=-.559+1.118*i/16,-.559+1.118*(i+1)/16
            f=[]
            for a,x in ((lo,-1.624),(lo,1.624),(hi,1.624),(hi,-1.624)):
                f.append(blade.vert((x,1.26*sin(a),1.251*(cos(a)-1)-.153),
                     (0,-sin(a),-cos(a)),('b9a28b' if a<-.34 else '807e77' if a<.13 else '76736a'),PATINA))
            blade.face(f)
        blade.box((0,-.678,-.342),(3.475,.133,.052),'b7aa89',.013,PATINA)
        for i in range(-6,7):
            bolt(blade,(i*.266,-.657,-.373),.031,AB)
        for s in S:
            pin(blade,(1.778*s,.019,-.18),s,.129)
            for j in range(4):
                blade.box((s*1.762,-.428+j*.278,-.169),(.063,.103,.414),GUN,.016,ALLOY)
            for j in range(5):
                pin(v.add('track'),(1.49*s,.464,.782*(j-2)),s,.178)
        chevrons(blade,(0,.586,-.314),1.037,.125,12,pi,(SUNSET,INK))

def delivery(v):
    # The side boxes, load runners and rollers tilt with the tray.
    # The tail lift's pivots and the flat surface at y=.096 stay unobstructed.
    m=v.add('tray')
    van=v.k==2
    w=v.w
    for s in S:
        if van:
            # Rolled aluminium edge rails, curtain fasteners and signboard.
            with m.at(((w*.5+.034)*s,1.704,0),s*pi/2):
                plaque(m,O,2.886,1.005,.033,.138,'526170',ALLOY)
                plaque(m,(0,0,.022),2.842,.964,.032,.131,'f6edda',BONE)
                gasket(m,(0,0,.044),2.739,.867,.106,.018,'235d69',ALLOY)
                m.cyl((-.894,0,.058),.348,.049,'204756',SEAM,AB,6,rim=.019)
                m.cyl((-.894,0,.082),.27,.039,SUNSET,STRIP,AB,6,rim=.014)
                lettering(m,(-.894,.003,.105),'H',.297,'273843',SEAM,weight=.156)
                lettering(m,(.31,.109,.064),'HUNNY',.319,'213b48',SEAM,spacing=1.046,weight=.142)
                lettering(m,(.321,-.223,.064),'MOVING',.153,'ac5e32',SEAM,spacing=1.29,weight=.144)
                for x in S:
                    m.box((.326+x*.72,-.223,.063),(.216,.023,.01),'ad6131',.004,ALLOY)
                for j in range(5):
                    m.box(((j-2)*.639,.671,0),(.056,.175,.067),GUN,.016,ALLOY)
                    bolt(m,((j-2)*.639,.715,.046),.021,AB)
            m.box((s*1.461,2.679,0),(.103,.125,3.597),ASH,.026,SHEET)
            for j in range(8):
                bolt(m,(s*1.512,2.673,(j-3.5)*.449),.019)
            for j in range(4):
                with m.at((1.509*s,.642,(j-1.5)*.767),s*pi/2):
                    m.box(O,(.235,.226,.033),GUN,.016,ALLOY)
                    m.box((0,.004,.027),(.183,.085,.027),SEAL,.009,SEAM)
                    m.box((0,.024,.047),(.148,.048,.029),POLISH,.009,ALLOY)
            # Inner rub rails and cargo anchor rings.
            for j in range(4):
                m.box((s*1.317,.39+.531*j,.016),(.046,.107,3.316),ASH,.017,SHEET)
                for t in range(-4,5):
                    m.box((s*1.289,.39+.531*j,.367*t),(.016,.039,.157),INK,.004,SEAM)
            for j in (-1,0,1):
                marker(m,(s*1.5,2.529,j*1.538),s*pi/2,SUNSET,.154)
            m.box((s*1.415,1.369,1.846),(.113,2.694,.054),'92a0a6',.019,SHEET)
            chevrons(m,(s*1.414,1.363,1.879),2.331,.087,22,rz(pi/2),(SIGNAL,WARM))
        else:
            m.box((s*.812,.117,0),(.672,.029,3.948),'7d858e',.009,STEP)
            for j in range(-6,7):
                # Oval perforations for the sliding tyre tie-downs.
                m.box((s*.82,.132,j*.288),(.48,.014,.098),'27343d',.006,SEAM)
                m.box((s*.82,.14,j*.288),(.461,.007,.024),ASH,0,ALLOY)
            with m.at((s*1.402,.187,.019),s*pi/2):
                m.box(O,(3.65,.181,.042),SEAL,.014,SEAM)
                for j in range(-5,6):
                    m.box((j*.324,0,.032),(.259,.058,.024),WARM if j%2 else SIGNAL,.009,STRIP)
            for j in (-1,0,1):
                m.box((s*1.263,.404,j*1.25),(.141,.061,.348),GUN,.024,ALLOY)
                lip(m,(s*1.261,.456,j*1.25),.093,.019,ASH,ALLOY,SIDE,16)
    if van:
        m.box((0,1.793,-1.881),(2.73,1.556,.109),'dad9d5',.05,PAINTED)
        fins(m,(0,2.162,-1.967),1.617,.469,6,pi)
        for s in S:
            worklamp(m,(s*1.133,2.514,1.855),0)
            m.box((s*.72,2.754,0),(.061,.038,3.484),ASH,.016,ALLOY)
    else:
        reel(m,(0,.448,-1.791),.278,.856,SIDE,'c84233')
        m.cyl((0,.237,-1.446),.071,.57,POLISH,ALLOY,SIDE,n=14)
        for s in S:
            m.box((s*.302,.244,-1.448),(.079,.31,.177),GUN,.029,ALLOY)
            pin(m,(s*.351,.237,-1.446),s,.058)
    gate=v.add('gate')
    for s in S:
        gate.box((w*s*.312,-.053,.662),(.536,.081,1.419),GUN,.017,STEP)
        gate.cyl((w*s*.338,-.019,.027),.09,.546,GUN,ALLOY,SIDE,n=17,rim=.016)
        gate.box((w*.449*s,-.07,.67),(.089,.094,1.409),ASH,.018,ALLOY)
        for j in range(5):
            bolt(gate,(w*.449*s,-.123,j*.302+.085),.023,rx(pi))
    gate.box((0,-.095,1.314),(w*.924,.073,.113),SEAL,.019,SEAM)
    chevrons(gate,(0,-.135,1.319),w*.901,.087,24,rx(pi/2),(SUNSET,SEAL))

def basket(v):
    m=v.add('basket')
    l,w=(1.396,1.831) if v.k==13 else (1.774,1.995)
    m.box((0,.096,0),(w*.914,.026,l*.876),ASH,.009,STEP)
    for s in S:
        with m.at((s*(w*.47+.013),.469,0),s*pi/2):
            m.box((0,0,0),(l*.843,.351,.023),'596671',.009,MESH)
            for a in S:
                m.box((l*.414*a,.007,0),(.046,.364,.036),ASH,.011,ALLOY)
            m.box((0,-.227,.047),(l*.794,.173,.025),SEAL,.009,SEAM)
            chevrons(m,(0,-.227,.062),l*.748,.123,10,colors=(SUNSET,SEAL))
        handrail(m,[(s*.69,.339,-l*.45),(s*.707,.422,-l*.51),
                    (s*.707,.789,-l*.51),(s*.69,.923,-l*.45)],.027,ASH)
        marker(m,(s*w*.355,.25,l*.45+.041),0,SIGNAL,.219)
        worklamp(m,(s*.618,-.017,l*.508),0)
    m.box((-.256,.789,-l*.437),(.293,.25,.077),GUN,.024,SEAM)
    m.box((-.256,.807,-l*.437+.045),(.227,.157,.028),'8fb0ad',.01,LENS)
    if v.k!=13:return
    for j in range(3):
        rail=v.add('rail'+str(j))
        width=1.05-j*.167
        for s in S:
            x=(width/2+.076)*s
            # Cables and sheaves stay on their own nested section.
            rail.cyl((x,.206,1.882),.017,3.856,GUN,ALLOY,AB,n=8)
            for a in (0.,3.788):
                rail.cyl((x,.119,a),.103,.053,SEAL,SEAM,SIDE,n=14,rim=.01)
                pin(rail,(x+s*.039,.119,a),s,.07)
            for i in range(6):
                rail.rail((x,.039,.577*i+.163),(x,.354,.577*i+.448),.033,.052,ASH,ALLOY)
        for i in range(5):
            rail.box((0,.059,.724*i+.163),(width*.823,.026,.096),'b4b9be',.006,STEP)
    m=v.add()
    for s in S:
        for j in range(3):
            locker(m,(1.436*s,1.291,1.172*j-.169),1.046,.562,s*pi*.5,'b1b8b9')
        m.box((1.359*s,1.691,.972),(.239,.083,3.405),ASH,.021,STEP)
        handrail(m,[(s*1.302,1.664,-.241),(s*1.302,1.813,-.241),
                    (s*1.302,1.813,2.473),(s*1.302,1.664,2.473)],.025)

def heavy_lift(v):
    m=v.add()
    k=v.k
    if k in (5,22,23):
        # Deck lockers, rear access stair, lashing cleats, recovery eyes.
        for s in S:
            x=s*(v.w*.46)
            m.box((x,.965,.958),(.319,.09,v.l*.49),'6e7f84',.013,STEP)
            for i in (-1,1):
                m.box((x,.954,.95+.823*i),(.343,.236,1.57),GUN,.042,SEAM)
                locker(m,(x+s*.173,1.06,.95+.823*i),1.34,.332,s*pi/2)
            for j in range(4):
                p=(s*(v.w*.46+.18),.936,-.299+.828*j)
                marker(m,p,s*pi/2,SUNSET,.179)
            for i in range(3):
                m.box((s*.98,.411+i*.254,v.l*.5+.016),(.447,.069,.192),'8e99a0',.019,STEP)
            handrail(m,[(s*.778,.398,v.l*.5),(s*.778,1.012,v.l*.5),
                     (s*.778,1.222,v.l*.5-.129),(s*.778,.976,v.l*.5-.235)],.029)
            handrail(m,[(s*1.182,.398,v.l*.5),(s*1.182,1.012,v.l*.5),
                     (s*1.182,1.222,v.l*.5-.129),(s*1.182,.976,v.l*.5-.235)],.029)
    if k==5:
        boom=v.add('boom')
        for s in S:
            pin(boom,(s*.368,.0,-3.37),s,.178)
            pin(boom,(s*.366,.0,-.016),s,.198)
            boom.box((s*.289,.168,-1.608),(.031,.067,2.755),ASH,.01,ALLOY)
            hose(boom,[(s*.238,-.057,-.288),(s*.302,-.179,-.417),(s*.308,-.179,-2.916),
                       (s*.234,-.039,-3.135)],.022)
            stamp(boom,(s*.308,.031,-1.787),'HC-50',.716,pi*s/2)
            for j in range(4):
                boom.box((s*.294,-.166,-.781-j*.67),(.088,.107,.086),ASH,.011,ALLOY)
        reel(boom,(0,.038,-.382),.281,.684,SIDE,'465668')
        m.cyl((0,1.228,.683),.823,.183,GUN,ALLOY,n=36,rim=.034)
        for j in range(20):
            bolt(m,(.747*cos(j*pi/10),1.332,.683+.747*sin(j*pi/10)),.039,I)
    if k==16:
        tip=v.add('tip')
        for s in S:
            with tip.at((s*1.406,.652,-1.773),s*pi/2):
                tip.box((0,0,0),(3.579,.86,.048),'dadee0',.018,PAINTED)
                for j in range(4):
                    x=(j-1.5)*.703
                    plaque(tip,(x,-.026,.014),.537,.698,.071,.086,'bfc5c3',PAINTED,q=3)
                    gasket(tip,(x,-.026,.054),.426,.599,.071,.018,'b18d60',ALLOY,n=3)
                tip.box((0,-.426,.073),(3.619,.076,.041),GUN,.014,ALLOY)
                for j in range(9):
                    tip.box(((j-4)*.39,-.429,.102),(.337,.04,.033),SIGNAL if j%2 else WARM,.01,STRIP)
            tip.box((s*1.177,.295,-1.791),(.07,.241,3.551),'a9896a',.026,PATINA)
            pin(tip,(1.421*s,.177,-.056),s,.107)
        tip.box((0,.131,-1.741),(2.382,.047,3.586),'9b978c',.014,PATINA)
        tip.box((0,1.598,-3.662),(2.86,.133,.523),GUN,.037,STEP)
    if k==22:
        for j,s in enumerate(S):
            jaw=v.add('jaw'+str(j))
            for a in S:
                with jaw.at((s*.668,-.366,.287*a)):
                    lip(jaw,(0,0,a*.051),.087,.02,ASH,ALLOY,AB,n=14)
                    bolt(jaw,(0,0,a*.075),.043,AB)
                for i in range(4):
                    jaw.box((s*.588,-.556-i*.104,a*.247),(.121,.052,.166),'afa694',.011,PATINA,rz(-s*.324))
                    jaw.box((s*(.318+.095*i),-.959,a*.251),(.059,.134,.166),'a39884',.013,PATINA,rz(.298*s))
            hose(jaw,[(s*.097,.023,0),(s*.277,.139,.0),(s*.493,.035,0),
                      (s*.644,-.197,0)],.028)
    if k==23:
        bit=v.add('bit')
        # Separate hardfacing along the actual spiral cutting edge.
        path=[]
        for i in range(181):
            a=i*pi/30
            path.append((.449*cos(a),.088+i*.0115,.449*sin(a)))
        bit.tube(path,.022,'baaa8d',PATINA,n=6)
        for j in range(6):
            a=j*tau/6
            with bit.at(O,rot(a)):
                bit.box((.26,.082,0),(.121,.136,.096),'a69879',.021,PATINA,rz(-.387))
        bit.cyl((0,2.168,0),.243,.239,GUN,ALLOY,n=18,rim=.027)
        for j in range(10):
            a=j*tau/10
            with bit.at(O,a):
                bolt(bit,(.252,2.186,0),.038)

def mixer(v):
    m=v.add('barrel')
    # Two enamel helices around the taper of the rotating drum, with a
    # thin edge of exposed metal on the slip rings and a ribbed end casting.
    stations=[(-1.89,.62),(-1.82,.734),(-1.32,1.023),(-.41,1.26),
              (.36,1.26),(1.31,1.022),(1.86,.716)]
    for sign in S:
        old=None
        for i in range(81):
            z=-1.76+3.49*i/80.
            for (z0,r0),(z1,r1) in zip(stations,stations[1:]):
                if z0<=z<=z1:break
            r=r0+(r1-r0)*(z-z0)/(z1-z0)+.018
            theta=.12*60*((z+1.78)/3.55)+(.0 if sign==1 else pi)
            ring=[]
            for off in (-.125,.37):
                a=theta+off
                ring.append(m.vert((r*sin(a),r*cos(a),z),(sin(a),cos(a),(r0-r1)/(z1-z0)),
                                   WHITE if sign<0 else 'f2b24a',PAINTED if sign<0 else STRIP))
            if old:m.face([old[0],old[1],ring[1],ring[0]])
            old=ring
    for z,r in ((-1.747,.816),(-.372,1.282),(.376,1.281),(1.714,.821)):
        lip(m,(0,0,z),r,.033,'b5b6ae',SHEET,AB,n=48)
    for j in range(16):
        with m.at(O,rz(j*pi/8)):
            m.box((0,.761,1.808),(.074,.054,.175),GUN,.01,ALLOY,rx(.37))
            bolt(m,(0,.661,1.874),.031,AB)
    m=v.add()
    # Chassis-mounted water reservoir, filler tube and inspection ladder.
    m.cyl((0,1.818,-.689),.329,2.368,'72808a',SHEET,SIDE,n=30,rim=.077)
    for s in S:
        for z in (.044,1.817):
            locker(m,(s*1.293,1.233,z),.813,.412,s*pi/2)
        lip(m,(.883*s,1.818,-.689),.327,.033,INK,SEAM,SIDE,24)
        handrail(m,[(s*1.209,1.002,2.216),(s*1.339,1.073,2.278),
                    (s*1.339,2.973,2.278),(s*1.316,3.064,2.259),(s*1.147,3.064,2.262)],.031,ASH)
        handrail(m,[(s*1.205,.971,2.804),(s*1.339,1.082,2.804),
                    (s*1.339,2.963,2.804),(s*1.297,3.028,2.804),(s*1.148,3.028,2.802)],.031,ASH)
        for j in range(7):
            m.box((1.334*s,1.046+j*.292,2.542),(.097,.055,.538),GUN,.013,STEP)
        m.box((1.151*s,3.045,2.523),(.462,.079,.782),GUN,.021,STEP)
        # Both platforms are attached to the chassis even as the drum turns.
        for z in (2.277,2.784):
            m.rail((1.127*s,1.173,z),(1.118*s,3.038,z),.11,.094,ASH,ALLOY)

def pumper(v):
    m=v.add()
    for s in S:
        # Roll-up lockers, chrome hose couplings and inset control panel.
        for j in range(2):
            z=.177+j*1.738
            with m.at((s*1.444,1.636,z),s*pi/2):
                plaque(m,O,1.626,1.298,.044,.055,'383f46',SEAM)
                plaque(m,(0.,0,.027),1.553,1.219,.028,.039,'a9b0ae',SHEET,q=3)
                for i in range(-5,6):
                    m.box((0,i*.098,.043),(1.522,.023,.019),'647481',.004,ALLOY)
                    m.box((0,i*.098+.017,.045),(1.522,.011,.011),'cdd7d8',.004,ALLOY)
                m.box((0,-.341,.052),(.448,.107,.042),SEAL,.011,SEAM)
                m.box((0,-.337,.095),(.388,.043,.074),POLISH,.017,ALLOY)
                m.box((0,.344,.061),(1.528,.126,.029),'d43a2c',.008,STRIP)
                if j==0:
                    plaque(m,(0,.154,.062),.611,.498,.038,.047,'b32e24',STRIP)
                    lettering(m,(0,.159,.093),'119',.318,WARM,ALLOY,weight=.169)
        m.box((1.246*s,2.471,1.078),(.416,.057,3.726),'a0aab1',.019,STEP)
        handrail(m,[(s*1.317,2.447,-.675),(s*1.317,2.722,-.675),
                    (s*1.317,2.789,-.595),(s*1.317,2.789,2.702),
                    (s*1.317,2.722,2.766),(s*1.317,2.447,2.766)],.033,ASH)
        for z in (.317,1.538):
            m.cyl((s*1.318,2.594,z),.021,.357,ASH,ALLOY,n=8)
        # Bundled 65 mm hose in a deep red cradle on top of the lockers.
        for j in range(3):
            m.cyl((s*(.777+j*.113),2.549,1.442),.073,2.761,SIGNAL if j%2 else 'cfba9b',UPHOLSTERY,AB,n=12)
        for z in (.317,1.406,2.582):
            m.box((.891*s,2.616,z),(.464,.069,.114),INK,.018,SEAM)
        m.box((s*1.191,1.711,2.986),(.308,1.329,.143),GUN,.059,SEAM)
        for j in range(3):
            m.box((s*1.191,2.088-j*.249,3.072),(.237,.193,.067),
                  (SIGNAL,SUNSET,WARM)[j],.031,STRIP)
        for j in range(3):
            lip(m,(s*.69,1.663,3.201),.347-j*.081,.033,'954036',UPHOLSTERY,AB,n=28)
        m.cyl((s*.692,1.664,3.231),.126,.116,ASH,ALLOY,AB,n=16)
        m.cyl((s*.692,1.664,3.302),.098,.058,INK,SEAM,AB,n=16)
        for j in S:
            m.box((s*.692+j*.117,1.666,3.268),(.047,.078,.08),TOFFEE,.014,ALLOY)
        worklamp(m,(s*.886,2.36,2.992),0)
    m.box((0,2.203,3.),(.401,.347,.095),'b6ab8f',.033,STEP)
    for s in S:
        m.cyl((.084*s,2.234,3.057),.072,.04,GUN,ALLOY,AB,n=14)
        m.cyl((.084*s,2.234,3.081),.057,.019,WARM,LENS,AB,n=14)
        m.box((.084*s,2.243,3.097),(.012,.073,.016),SIGNAL,0,ALLOY,rz(.62*s))
    m=v.add('monitor')
    # Do not cap the nozzle, the live water jet starts at this aperture.
    for j in range(5):
        lip(m,(0,0,-1.335+.059*j),.233,.014,GUN,SEAM,AB,n=24)
    m.cyl((0,0,-1.406),.19,.019,INK,SEAM,AB,n=26)
    lip(m,(0,0,-1.42),.16,.023,POLISH,ALLOY,AB,n=22)
    for s in S:
        handrail(m,[(s*.137,.01,-.177),(s*.268,.115,-.275),
                    (s*.268,.116,-.692),(s*.137,.021,-.811)],.028,ASH)
        pin(m,(s*.279,0,-.02),s,.136)

def service(v):
    m=v.add()
    if v.k==19:
        for j,s in enumerate(S):
            with m.at((s*1.147,1.639,1.084),s*pi/2):
                fins(m,O,1.297,.733,9)
                stamp(m,(0,.487,0),'SW-19',.623)
            hose(m,[(s*.912,1.36,.255),(s*1.136,1.174,.136),
                    (s*1.147,.971,.014),(s*1.123,.817,-.488)],.092,INK,n=12)
            m.box((s*.907,2.311,1.044),(.167,.108,1.671),GUN,.033,ALLOY)
            # Staggered bundles follow each real brush's rotation.
            b=v.add('brush'+str(j))
            lip(b,(0,.106,0),.517,.022,GUN,ALLOY,I,n=32)
            b.cyl((0,.198,0),.175,.087,GUN,ALLOY,n=18,rim=.016)
            for t in range(36):
                with b.at(O,t*tau/36):
                    for a in S:
                        b.rod((a*.044,-.021,.55),(.097+a*.038,-.299,.792),.021,
                              '514e43' if t%3 else '767360',SEAM,n=5,end=.036)
                    if t%3==0:bolt(b,(0,.122,.461),.024,I)
        m.box((0,2.274,1.107),(1.428,.115,1.687),'676f70',.049,STEP)
    if v.k==24:
        for s in S:
            x=1.439*s
            with m.at((x,1.827,.934),s*pi/2):
                # Rounded inset watertight rear hopper and broom carrier.
                plaque(m,O,3.438,1.441,.095,.186,'cfd6d4',PAINTED)
                gasket(m,(0,.041,.054),3.237,1.229,.114,.021,ASH,ALLOY,n=5)
                for j in (-1,0,1):
                    m.box((j*.812,.0,.069),(.113,1.213,.136),'b6bdc4',.035,PAINTED,rz(.241))
                plaque(m,(0,.002,.143),1.849,.719,.068,.217,'eee3cd',BONE)
                lettering(m,(0,.006,.184),'CLEAN',.301,'237565',SEAM,weight=.147,spacing=.997)
                for j in (-1,0,1):
                    m.box((j*1.072,-.593,.088),(.809,.055,.051),WARM if j else SIGNAL,.009,STRIP)
                marker(m,(1.436,.433,.084),0,SUNSET,.171)
            handrail(m,[(1.366*s,1.136,3.101),(1.478*s,1.253,3.169),
                       (1.478*s,2.632,3.169),(1.37*s,2.71,3.023)],.034,ASH)
            m.box((1.224*s,.623,3.339),(.371,.127,.458),GUN,.023,STEP)
            for j in range(2):
                worklamp(m,(1.132*s,2.592-j*.172,3.342),0)
            hose(m,[(s*1.273,2.814,2.496),(s*1.344,2.953,2.672),
                    (s*1.344,2.934,3.051),(s*1.244,2.691,3.203)],.043)
        c=v.add('crusher')
        c.box((0,.042,.323),(1.723,.187,.039),SEAL,.012,SEAM)
        chevrons(c,(0,.041,.35),1.598,.153,18,colors=(SUNSET,SEAL))
        c.box((0,-.187,.003),(1.752,.067,.451),'948468',.018,PATINA)

def light_transport(v):
    m=v.add()
    if v.k==0:
        # A low glass sunroof and chrome carrier feet on the narrow city car.
        y=v.h+1.622
        plaque(m,(0,y,v.z+.054),1.318,.912,.041,.164,'212d35',SEAM,I,q=6)
        plaque(m,(0,y+.018,v.z+.054),1.247,.828,.024,.152,'385769',LENS,I,q=6)
        gasket(m,(0,y+.03,v.z+.054),1.268,.859,.161,.009,ASH,ALLOY,I,6)
        for s in S:
            handrail(m,[(.764*s,y-.086,v.z-.581),(.764*s,y+.023,v.z-.471),
                        (.764*s,y+.023,v.z+.461),(.764*s,y-.086,v.z+.581)],.025,ASH)
            marker(m,(.674*s,v.h-.134,v.l*.5+.042),0,SIGNAL,.19)
        # Rear window demister and high-mounted brake lamp.
        marker(m,(0,v.h+1.409,v.z+v.d*.5+.043),0,SIGNAL,.384)
        m.rod((-.656,y-.051,v.z+.63),(-.656,y+.256,v.z+.791),.014,SEAL,SEAM,n=6,end=.008)
    if v.k==7:
        # Split front screen, rubber hand rails and a pair of club sleeves
        # behind the occupants. Neither side of the cart is closed in.
        m.box((0,v.h+.951,v.wind+.008),(1.675,.887,.031),WHITE,.011,'glass')
        for y in (.542,.924,1.39):
            m.box((0,v.h+y,v.wind-.014),(1.705,.051,.053),SEAL,.019,SEAM)
        for s in S:
            handrail(m,[(s*.86,v.h+1.31,v.wind+.116),(s*.86,v.h+1.198,v.wind+.177),
                        (s*.86,v.h+1.198,v.wind+.478),(s*.86,v.h+1.315,v.wind+.557)],.022,ASH)
            m.box((s*.487,v.h+.497,v.z+.551),(.371,.362,.106),'57392d',.039,UPHOLSTERY)
            marker(m,(s*.751,v.h+.068,v.l*.5+.038),0,SIGNAL,.193)
            m.box((s*.875,v.h*.704,.008),(.259,.061,.936),GUN,.019,STEP)
    if v.k==9:
        steering=v.add('steering')
        # Twin brake housings on a hinged, folding alloy column; the controls
        # follow the steering mesh, the lower cable follows the fork yoke.
        for s in S:
            for j in range(6):
                steering.cyl((s*(.269+.035*j),.0,.0),.076,.019,
                             SEAL if j!=5 else ASH,ALLOY,SIDE,n=16,rim=.003)
            steering.box((s*.178,.01,-.014),(.098,.143,.122),SEAL,.022,SEAM)
            steering.cyl((s*.176,.094,-.019),.034,.034,SUNSET if s<0 else SIGNAL,STRIP,n=14)
            hose(steering,[(s*.192,-.032,-.037),(s*.206,-.211,-.086),
                           (s*.129,-.267,-.041),(s*.038,-.184,-.026)],.011)
            m.rod((s*.107,.234,-.659),(s*.064,.516,-.607),.026,GUN,ALLOY)
            m.rod((s*.077,.234,.637),(s*.144,.223,.435),.034,GUN,ALLOY)
            pin(m,(s*.098,.23,.651),s,.061)
            m.box((s*.23,.23,.087),(.023,.071,.952),'222b2c',.009,SEAM)
            for i in range(3):
                m.box((s*.242,.237,-.341+.397*i),(.017,.043,.19),
                      SIGNAL if i==2 else SUNSET,.006,STRIP)
        steering.box((0,.126,0),(.201,.036,.123),'111a22',.015,LENS)
        lettering(steering,(0,.146,0),'20',.061,'81fcdc',STRIP,rx(-pi/2),.155)
        m.cyl((0,.518,-.602),.094,.222,ASH,SHEET,rx(.137),n=20,rim=.012)
        for h in (.435,.491,.581):
            m.cyl((0,h,-.602+(h-.518)*.142),.098,.019,INK,SEAM,rx(.144),n=16)
        m.cyl((0,.39,-.605),.075,.269,GUN,ALLOY,SIDE,n=16,rim=.017)
        pin(m,(-.139,.39,-.605),-1,.067)
        m.box((0,.33,.064),(.379,.026,.924),'454c52',.011,STEP)
        for i in S:m.box((.141*i,.344,.066),(.018,.009,.812),ICE,0,STRIP)
        m.tube([(0,.239+.277*sin(a*.12),.651+.267*cos(a*.12)) for a in range(6,23)],
               .078,'dadde0',PAINTED,n=14)
        marker(m,(0,.433,.851),0,SIGNAL,.143)
    if v.k==10:
        # Keep the existing image on the original handle. Shape the corner
        # shields, caster swivel collars and the chain under the coin slot.
        for s in S:
            for j in S:
                x,z=.439*s,.677*j
                m.cyl((x,.369,z),.116,.158,ASH,ALLOY,n=16,rim=.014)
                m.cyl((x,.351,z),.126,.042,GUN,ALLOY,n=18,rim=.007)
                pin(m,(s*.579,.179,z),s,.046)
                cx,cz=.527*s,.785*j
                m.cyl((cx,1.058,cz),.069,.199,'dee0d7',PAINTED,n=18,rim=.014)
                lip(m,(cx,1.093,cz),.068,.009,ASH,ALLOY,I,14)
                m.rod((cx,.489,cz),(cx,1.099,cz),.033,'a6b5c4',ALLOY,n=12)
            for i in range(8):
                z=-.627+i*.178
                m.rod((s*.531,.486,z),(s*.531,1.098,z+.094),.011,ASH,ALLOY,6)
            m.rod((s*.514,1.124,.781),(s*.518,1.265,.954),.052,GUN,ALLOY)
        for i in range(15):
            t=i/14.
            lip(m,(.399+.067*sin(t*3.1415),1.273-.262*sin(t*pi)-.097*t,
                   .978-.172*t),.021,.005,ASH,ALLOY,AB if i%2 else SIDE,10)
        with m.at((0,.88,-.861),pi):
            plaque(m,O,.841,.331,.049,.084,'e8e5c8',BONE)
            plaque(m,(0,0,.024),.781,.274,.028,.063,'234544',ALLOY)
            lettering(m,(0,.049,.043),'HUNNY',.111,'fff8de',ALLOY,weight=.127)
            lettering(m,(0,-.071,.045),'MART',.071,SUNSET,STRIP,weight=.148)
        m.box((0,.519,.649),(.903,.042,.271),GUN,.013,STEP)
    if v.k==11:
        cab(m,0,.564,.417)
        for s in S:
            fins(m,(s*.468,.804,-.513),.653,.249,4,pi/2*s)
            m.box((s*.696,.432,-.123),(.146,.059,.674),ASH,.019,STEP)
            m.rod((s*.433,.618,.461),(s*.517,1.053,.179),.027,ASH,ALLOY)
            m.egg((s*.517,1.053,.179),(.046,.058,.046),GUN,SEAM)
            m.cyl((s*.633,.974,.753),.086,.105,GUN,ALLOY,n=14,rim=.013)
        m.box((0,.931,1.286),(1.139,.372,.338),GUN,.088,MESH)
        m.box((0,1.088,1.29),(1.163,.131,.352),SEAL,.057,SEAM)
        handrail(m,[(-.287,1.138,1.262),(-.287,1.214,1.301),
                    (.287,1.214,1.301),(.287,1.139,1.262)],.026)
        m=v.add('plow')
        for s in S:
            lip(m,(s*.812,.073,.0),.456,.028,ASH,ALLOY,I,32)
            for j in range(6):
                a=j*tau/6
                bolt(m,(s*.814+.367*cos(a),.119,.364*sin(a)),.024,I)
            m.rod((s*.341,.106,.09),(s*.749,.172,0.),.034,GUN,ALLOY)
        m.box((.992,.013,-.006),(.457,.197,.544),SEAL,.051,SEAM,rz(-.087))
        chevrons(m,(1.239,.019,.0),.417,.115,8,pi/2,(SUNSET,INK))
    if v.k==12:
        # Bow cap and overlapping teak deck with a framed spray deflector.
        woodfloor(m,2.006,3.406,(0,.724,.386),14)
        for i in range(8):
            wid=1.962-i*.157
            m.box((0,.743+.006*i,-1.369-.13*i),(wid,.034,.119),'d7a166',.009,BED)
        m.box((0,.949,-.47),(1.986,.444,.227),'e1daca',.078,BONE)
        m.box((0,1.245,-.484),(1.922,.511,.031),WHITE,.011,'glass',rx(.36))
        for s in S:
            m.rod((s*.936,1.018,-.571),(s*.936,1.496,-.391),.038,POLISH,ALLOY,n=12)
            handrail(m,[(s*.94,1.466,-.397),(s*1.023,1.451,-.266),
                        (s*1.062,.985,.181),(s*1.055,.825,.289)],.029,ASH)
            handrail(m,[(s*1.104,.769,-1.038),(s*1.09,1.138,-1.086),
                        (s*.936,1.159,-1.637),(s*.642,1.183,-2.03),
                        (s*.22,1.194,-2.404),(s*.214,.921,-2.398)],.024,ASH)
            for z in (-1.298,.28,1.52):
                hose(m,[(1.134*s,.799,z-.088),(1.223*s,.989,z-.047),
                        (1.296*s,.901,z),(1.292*s,.764,z)],.015,'e4ce9f')
            marker(m,(s*.917,1.071,-.57),pi,'e6382b' if s<0 else '51c78d',.134)
            stamp(m,(1.249*s,.516,.993),'CH-12',.716,pi*s/2)
            m.box((s*.825,.736,2.427),(.526,.107,.573),'b69e77',.039,BED)
        m.rod((-.938,1.487,-.39),(.938,1.487,-.39),.039,ASH,ALLOY,n=14)
        for x in (-.869,-.597):
            handrail(m,[(x,.764,2.367),(x,.889,2.453),(x,.889,2.638),(x,.18,2.683)],.024,ASH)
        for y in (.243,.469,.704):
            m.box((-.733,y,2.673),(.324,.062,.171),ASH,.017,STEP)
        # Spare mooring line and anti-slip pads.
        for j in range(4):lip(m,(.541,.773+.034*j,1.608),.243-j*.016,.019,'dbba77',BED,I,n=24)
        m.box((0,.887,2.759),(.553,.473,.099),GUN,.047,ALLOY)
        fins(m,(0,.816,2.821),.461,.253,4)
        marker(m,(0,1.042,2.832),0,SIGNAL,.275)
