"""Articulated equipment geometry. Executed by build_fleet.py in Blender.
Dimensions are in metres. All vertices use the same machine datum as rig.gd.
"""
palette.update(iron='637583',tread='242834',brass='e19e48',seal='172333')
AX=(1,0,0)
AZ=(0,0,1)

def cheek(x,outline,width,m,bevel=.018):
    """Rounded, extruded side profile. Outline points are game (y,z)."""
    bm=bmesh.new()
    n=len(outline)
    row=[bm.verts.new(v((x+t*width/2,y,z))) for t in [-1,1] for y,z in outline]
    bm.faces.new(row[:n])
    bm.faces.new(row[n:][::-1])
    for i in range(n):
        j=(i+1)%n
        bm.faces.new([row[i],row[j],row[j+n],row[i+n]])
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    if bevel:bmesh.ops.bevel(bm,geom=list(bm.edges),offset=bevel,segments=3,affect='EDGES',clamp_overlap=True)
    bm.verts.index_update()
    add([p.co.copy() for p in bm.verts],[[p.index for p in f.verts] for f in bm.faces],m,True)
    bm.free()

def beacon(x,y,z):
    cyl(x,y,z,.13,.064,'seal',n=18)
    cyl(x,y+.041,z,.113,.024,M,n=18)
    revolved((x,y,z),(0,1,0),[(.052,.104),(.083,.104),(.156,.09),(.19,.067),(.2,.041)],A,20)
    for j in range(3):cyl(x,y+.076+.025*j,z,.105-.003*j,.008,'brass',n=18)

def port(x,y,z,w,d,rows=5):
    # Inset vertical ventilation grille
    s=1 if x>0 else -1
    box(x,y,z,.038,w,d,'seal',.018)
    for n in range(rows):
        box(x+.021*s,y+w*((n+.5)/rows-.5),z,.037,w*.39/rows,d*.92,G,.009)

def line(points,r,m,n=8):
    for a,b in zip(points,points[1:]):pipe(a,b,r,m,n)

def forklift():
    group('coach')
    box(0,.483,.0,1.722,.473,2.51,G,.172)
    box(0,.624,0,1.807,.241,2.545,P,.112)
    box(0,.752,.011,1.58,.114,1.243,'seal',.046)
    box(0,.912,.931,1.847,.76,.884,P,.26)
    box(0,1.275,.928,1.521,.158,.651,G,.075)
    box(0,1.175,1.343,1.199,.104,.092,C,.046)
    box(0,.849,1.366,.835,.292,.055,'seal',.027)
    for j in [-1,0,1]:stripe(0,.85+.073*j,1.394,.762,.024,.028,G)
    box(0,.537,1.304,1.446,.177,.177,'tread',.087)
    box(0,.55,1.394,.475,.135,.031,'brass',.013)
    for s in [-1,1]:
        for z in [-.88,.84]:
            rubber(.82*s,z,.38,.36,z>0)
            # Rolled steel mud guards
            cheek(.791*s,[(.54,z-.46),(.773,z-.388),(.867,z-.212),(.867,z+.212),(.773,z+.388),(.54,z+.458),(.54,z+.394),(.728,z+.344),(.796,z+.184),(.796,z-.184),(.728,z-.344),(.54,z-.394)],.394,P,.019)
        box(.883*s,.466,-.016,.26,.103,.733,G,.041)
        for j in range(6):box(.908*s,.521,-.31+.116*j,.187,.02,.024,M,.006)
        port(.91*s,1.036,.902,.26,.442,4)
        for i in range(3):
            box(.926*s,.646,(i-1)*.171,.03,.119,.079,H,.007,.36)
        # Open rollover cage and hand rails
        pipe((.711*s,.695,-.774),(.711*s,2.302,-.486),.064,G)
        pipe((.711*s,1.154,.679),(.711*s,2.302,.616),.067,G)
        pipe((.718*s,2.298,-.539),(.718*s,2.298,.662),.071,G)
        line([(.718*s,1.053,-.713),(.802*s,1.083,-.591),(.811*s,1.525,-.5),(.718*s,1.566,-.615)],.031,A)
        box(.714*s,2.122,-.581,.114,.186,.083,'seal',.041)
        box(.714*s,2.122,-.535,.097,.155,.012,M,.005)
        # Hydraulic valve block and paired levers
        box(.49*s,1.028,.064,.224,.201,.622,G,.078)
        box(.49*s,1.141,.138,.181,.085,.39,'tread',.039)
    for s in range(3):
        x=.386+s*.089
        pipe((x,1.1,-.161),(x,1.363,-.264),.018,M)
        cyl(x,1.363,-.264,.041,.096,R if s==0 else D,(0,1,-.31),12)
    seats(1.55,.73,.09,False,False,False)
    box(0,2.348,.053,1.598,.125,1.375,G,.052)
    for j in range(7):box((j-3)*.202,2.415,.051,.093,.039,1.182,'iron',.018)
    box(0,2.357,-.628,1.47,.089,.061,P,.029)
    beacon(.526,2.435,.407)
    for j,s in enumerate([-1,1]):
        lamp(s*.517,2.247,-.618,j,False,.091)
        lamp(s*.592,1.018,1.337,j,True,.086)
    group('mast',(0,.19,-1.24))
    for s in [-1,1]:
        box(.637*s,1.655,-1.24,.142,3.06,.205,'seal',.029)
        for a in [-1,1]:box(.637*s,1.655,-1.24+a*.094,.194,3.06,.048,'iron',.016)
        box(.451*s,1.636,-1.281,.104,2.914,.136,G,.022)
        cyl(.45*s,1.641,-1.363,.034,2.8,M,n=12)
        box(.324*s,1.623,-1.317,.041,2.824,.052,'seal',.009)
        for i in range(20):stripe(.324*s,.336+i*.134,-1.342,.046,.036,.025,'iron')
        cyl(s*.395,3.043,-1.255,.137,.187,'tread',AX)
        cyl(s*.49,3.043,-1.255,.061,.032,M,AX)
        cyl(s*.731,.258,-1.199,.107,.088,'iron',AX)
        bolt(s*.788,.258,-1.199,s,.057)
    box(0,3.17,-1.255,1.469,.134,.239,'seal',.048)
    box(0,.233,-1.247,1.36,.152,.214,G,.034)
    group('carriage',(0,.19,-1.39),'mast')
    box(0,.441,-1.403,1.579,.379,.184,P,.048)
    for s in [-1,1]:
        for y in [.313,.551]:
            cyl(.638*s,y,-1.344,.111,.132,G,AX)
            bolt(.715*s,y,-1.344,s,.052)
        box(.72*s,.857,-1.404,.064,.91,.069,G,.022)
        # Tapered forged forks with an unbroken upper bearing surface.
        x=.44*s
        cheek(x,[(.905,-1.442),(.905,-1.579),(.294,-1.579),(.238,-1.646),(.238,-2.966),(.221,-2.991),(.197,-2.991),(.145,-2.434),(.145,-1.541),(.178,-1.442)],.183,'iron',.016)
        box(x,.233,-2.91,.186,.024,.129,A,.008)
        box(x,.898,-1.51,.202,.049,.215,'tread',.021)
        cyl(x,.948,-1.51,.04,.063,M)
    for i in range(7):
        x=(i-3)*.172
        box(x,.96,-1.414,.032,.703,.036,G,.011)
        box(x,.433,-1.503,.08,.27,.019,'seal',.006,.0)
    box(0,1.316,-1.404,1.508,.077,.081,P,.029)
    group('coach')

def trackbed():
    group('tracks')
    box(0,.517,0,2.151,.516,2.683,'iron',.19)
    box(0,.798,0,1.961,.239,2.211,P,.099)
    cyl(0,.955,0,.953,.227,'seal',n=48)
    cyl(0,1.048,0,.901,.089,'iron',n=48)
    cyl(0,1.091,0,.878,.036,'brass',n=48)
    for side,s in enumerate([-1,1]):
        x=.998*s
        # Continuous stadium-shaped side wall under the individual track shoes.
        points=[]
        for end in [-1,1]:
            for j in range(15):
                t=pi*j/14
                points.append((.42+.317*cos(t)*(-end),end*(1.18+.317*sin(t))))
        cheek(x,points,.573,'tread',.022)
        box(x,.431,0,.624,.426,2.41,G,.135)
        box(x,.517,0,.645,.117,2.305,P,.039)
        for j,z in enumerate([-1.18,-.653,-.223,.223,.653,1.18]):
            end=j in (0,5)
            r=.282 if end else .197
            y=.42 if end else .323
            cyl(1.295*s,y,z,r,.079,'seal',AX,24)
            cyl(1.33*s,y,z,r*.804,.048,P if end else 'iron',AX,24)
            ring(1.353*s,y,z,r*.652,.016,G,AX,24)
            cyl(1.36*s,y,z,r*.343,.051,'iron' if end else H,AX,16)
            if end:
                for m in range(8):
                    a=m*tau/8
                    bolt(1.356*s,y+cos(a)*.14,z+sin(a)*.14,s,.022)
        group("shoe"+str(side),(x,.775,0),'tracks')
        box(x,.775,0,.65,.075,.162,G,.018)
        box(x,.817,0,.589,.033,.047,'tread',.011)
        for n in [-1,1]:box(x+.248*n,.813,0,.056,.013,.135,'iron',.006)
        cyl(x+.317*s,.765,0,.046,.036,H,AX,10)
        bolt(x+.339*s,.765,0,s,.024)
        group('tracks')

def dress_blend(objects):
    # Blender shows a full chain. The game instances the same linked tread
    # with MultiMesh, driven by the left and right track distance separately.
    if k not in (4,21):return
    cx,cy,gap,radius,count=(.998,.42,2.36,.355,40) if k==4 else (1.044,.486,3.076,.413,48)
    for side,s in enumerate([-1,1]):
        shoe=objects['shoe'+str(side)]
        for i in range(count):
            item=shoe if i==0 else shoe.copy()
            if i:bpy.context.collection.objects.link(item)
            dist=i*(2*gap+tau*radius)/count
            angle=0
            if dist<gap:
                z=gap/2-dist
            elif dist<gap+radius*pi:
                angle=(dist-gap)/radius
                z=-gap/2-radius*sin(angle)
            elif dist<2*gap+radius*pi:
                angle=pi
                z=dist-1.5*gap-radius*pi
            else:
                angle=pi+(dist-2*gap-radius*pi)/radius
                z=gap/2-radius*sin(angle)
            item.location=v((s*cx,cy+radius*cos(angle),z))
            item.rotation_euler.x=-angle
    if k==21:return
    objects['boom'].rotation_euler.x=.62
    objects['stick'].rotation_euler.x=-1.62
    objects['scoop'].rotation_euler.x=.77

def operator_cab():
    group('turret')
    x=-.5
    box(x,1.24,-.076,1.3,.158,1.586,'seal',.076)
    box(x,1.338,-.076,1.192,.156,1.476,G,.075)
    box(x,1.467,-.081,.718,.167,.684,L,.078)
    box(x,1.737,.21,.732,.694,.214,L,.103,.108)
    box(x,1.799,.103,.593,.478,.094,W,.046,.108)
    for s in [-1,1]:
        # Dual travel sticks and armrest levers.
        xx=x+.449*s
        box(xx,1.537,-.093,.188,.196,.651,G,.068)
        box(xx,1.655,.039,.173,.101,.325,H,.047)
        pipe((xx,1.589,-.28),(xx,1.79,-.353),.026,M)
        cyl(xx,1.82,-.365,.057,.126,D,(0,1,-.328),12)
        cyl(xx,1.876,-.382,.044,.043,R,(0,1,-.328),12)
        box(x+s*.185,1.345,-.595,.209,.064,.304,G,.03,.337)
        # Sloping A-pillars, curved roof cap and dark glass seals
        xx=x+.594*s
        pipe((xx,1.265,-.854),(xx,2.701,-.65),.056,'seal')
        box(xx,2.001,.505,.101,1.481,.153,'seal',.046)
        group('door'+str(int(s>0)),(xx,1.023,-.8),'turret')
        box(xx,2.013,.221,.047,1.341,.051,G,.021)
        box(xx,1.466,-.16,.091,.264,1.301,P,.041)
        box(xx,1.601,-.115,.094,.065,1.316,'seal',.028)
        box(xx+.045*s,1.769,.123,.057,.181,.046,M,.021)
        group('turret')
        box(xx,2.66,-.095,.102,.112,1.376,'seal',.052)
    box(x,2.711,-.121,1.398,.154,1.628,C,.075)
    box(x,2.79,-.121,1.143,.081,1.327,C,.037)
    box(x,2.829,-.121,.868,.041,.989,G,.019)
    for i in range(6):box(x+(i-2.5)*.149,2.845,-.121,.049,.042,.939,'iron',.018)
    box(x,1.521,-.842,1.16,.111,.194,G,.046)
    box(x,2.001,.495,1.128,1.159,.033,B,.014)
    for i,s in enumerate([-1,1]):
        group('window'+str(i),(x+.594*s,2.131,-.177),'door'+str(i))
        cheek(x+.594*s,[(1.62,-.785),(2.642,-.642),(2.642,.455),(1.62,.455)],.023,B,.005)
        group('turret')
        box(x+.409*s,2.658,-.918,.268,.18,.129,'seal',.043)
        group('light'+str(i),(x+.409*s,2.658,-.989),'turret')
        box(x+.409*s,2.658,-.989,.211,.122,.04,X,.019)
    group('pane0',(x,2.094,-.739),'turret')
    box(x,2.094,-.739,1.166,1.188,.029,B,.01,.143)
    group('wiper0',(x-.237,1.602,-.869),'turret')
    pipe((x-.237,1.602,-.869),(x+.05,2.108,-.807),.017,G)
    box(x+.05,2.108,-.813,.033,.733,.033,D,.014,.143)
    group('turret')
    beacon(-.99,2.793,.438)

def pin_at(x,y,z,r,w):
    cyl(x,y,z,r,w,G,AX,26)
    for side in [-1,1]:
        cyl(x+side*.5*w,y,z,r*.77,.049,'iron',AX,18)
        bolt(x+side*(.5*w+.031),y,z,side,r*.389)

def excavator():
    trackbed()
    group('coach')
    cyl(0,1.11,0,.839,.127,G,n=44)
    group('turret',(0,1.15,0))
    box(0,1.224,.216,2.394,.235,2.515,P,.104)
    box(0,1.559,.982,2.366,.764,1.098,P,.294)
    box(0,1.871,.974,2.14,.177,.939,G,.08)
    # The service hatch is on the rear of the rotating counterweight.
    group('hood',(0,1.966,1.47),'turret')
    box(0,1.949,.974,2.144,.115,.934,P,.055)
    for s in [-1,1]:
        box(.404*s,2.014,.977,.563,.044,.59,'iron',.021)
        for j in range(6):box(.404*s,2.039,.754+j*.09,.451,.02,.039,'seal',.008)
        cyl(.706*s,1.951,1.45,.048,.251,'iron',AX,12)
    group('turret')
    box(.74,1.427,-.105,.834,.41,1.455,G,.137)
    box(.982,1.641,-.031,.295,.597,1.165,P,.118)
    box(0,1.695,1.509,1.792,.176,.06,'tread',.029)
    for i in [-1,0,1]:
        box(i*.123,1.693,1.547,.059,.137,.035,C,.014,.311,'Y')
    box(0,1.311,1.472,1.817,.131,.088,G,.043)
    for i,s in enumerate([-1,1]):
        port(1.171*s,1.555,.99,.421,.533,6)
        if s>0:port(1.111,1.664,-.036,.296,.854,6)
        box(.883*s,1.494,1.487,.302,.136,.079,G,.031)
        group('stop'+str(i),(.883*s,1.493,1.533),'turret')
        box(.883*s,1.493,1.533,.237,.098,.035,R,.017)
        group('turret')

    cyl(.846,2.114,1.165,.081,.417,'seal')
    cyl(.846,2.143,1.165,.107,.221,'iron')
    pipe((.846,2.248,1.165),(.846,2.394,1.297),.08,G,18)
    # Fixed hydraulic hoses from power pack to slew pivots.
    for s in [-1,1]:
        xx=.54+s*.192
        line([(xx,1.97,.594),(xx,2.072,.307),(xx,2.066,.092),(xx,1.829,-.128)],.03,H)
    operator_cab()
    group('turret')
    for xx in [.246,.834]:
        cheek(xx,[(1.332,.117),(1.962,-.043),(2,-.226),(1.635,-.961),(1.326,-.975)],.088,P,.022)
    pin_at(.54,1.54,-.974,.104,.606)
    group('boom',(.54,1.77,-.15),'turret')
    # A tapered raised elbow lofted in profile around the actual 3.30 m link.
    cheek(.54,[(1.596,.025),(1.948,.002),(2.284,-1.373),(2.313,-1.67),(1.971,-3.497),(1.862,-3.648),(1.61,-3.542),(1.565,-3.389),(1.697,-1.82),(1.546,-.155)],.459,P,.054)
    for side in [-1,1]:
        x=.54+side*.235
        cheek(x,[(1.78,-.504),(2.19,-1.45),(2.194,-1.597),(1.932,-2.968),(1.904,-2.441),(2.076,-1.592),(2.057,-1.461)],.026,'brass',.006)
        box(x,1.874,-1.445,.042,.173,.59,'seal',.019,-.111)
        for i in [-1,0,1]:box(x+side*.022,1.876-i*.011,-1.445+i*.112,.025,.119,.052,C,.007,.28)
        line([(.54+side*.154,1.95,-.139),(.54+side*.154,2.37,-1.419),(.54+side*.154,2.39,-1.724),(.54+side*.154,2.056,-3.456)],.032,H)
    # The live hydraulic rods in workshop_art.gd attach to these eyes.
    for y,z in [(1.51,-2.617),(2.151,-.827)]:
        box(.54,y,z,.304,.241,.253,P,.058)
        pin_at(.54,y,z,.096,.364)
    pin_at(.54,1.77,-.15,.214,.708)
    pin_at(.54,1.77,-3.45,.226,.608)
    group('stick',(.54,1.77,-3.45),'boom')
    cheek(.54,[(1.561,-3.32),(1.964,-3.33),(2.17,-3.952),(2.113,-4.265),(1.926,-5.931),(1.764,-6.122),(1.61,-6.018),(1.512,-4.091)],.365,P,.051)
    for side in [-1,1]:
        x=.54+side*.176
        line([(x,1.987,-3.339),(x,2.215,-3.966),(x,2.169,-4.213),(x,1.957,-5.482)],.024,'seal')
        box(x,1.767,-4.779,.046,.086,1.072,'brass',.021,-.031)
    pin_at(.54,2.081,-4.103,.097,.434)
    pin_at(.54,1.525,-3.972,.101,.427)
    # Backhoe, not a loader. +Z is inboard (toward the cab). Keep the
    # hydraulic clevis above the heel and author the shell about the wrist
    # without a negative scale so normals and tangent space stay consistent.
    pivot=(.54,1.77,-5.94)
    group('scoop',pivot,'stick')
    def plate(x,profile,width,paint,bevel=.017):
        cheek(pivot[0]+x,[(pivot[1]+y,pivot[2]+z) for y,z in profile],width,paint,bevel)
    pin_at(*pivot,.143,.73)
    pin_at(.54,2.166,-6.231,.087,.624)
    for side in [-1,1]:
        plate(side*.243,[(-.09,.093),(.106,.09),(.469,-.251),(.469,-.336),
              (.379,-.393),(.068,-.235),(-.141,-.123)],.083,G,.019)
        plate(side*.531,[(.163,-.178),(.183,.066),(.052,.348),(-.203,.782),
              (-.303,.818),(-.371,.683),(-.386,.086),(-.294,-.143),(-.121,-.218)],.086,'iron')
        # Hardened side cutter and replaceable fasteners.
        plate(side*.583,[(.061,.251),(.09,.348),(-.216,.825),(-.298,.809)],.043,M,.012)
        for u in [.28,.68]:
            bolt(.54+side*.608,1.824-u*.316,-5.651+u*.516,side,.032)
    plate(0,[(.176,-.206),(-.105,-.223),(-.246,-.171),(-.338,-.088),(-.383,.051),
             (-.389,.361),(-.368,.751),(-.282,.743),(-.295,.252),(-.278,.047),
             (-.209,-.066),(-.095,-.113),(.176,-.101)],1.064,G,.016)
    box(.54,1.452,-5.212,1.162,.107,.146,'iron',.018)
    for j in range(-2,3):
        plate(j*.221,[(-.236,.614),(-.225,.769),(-.284,.965),(-.341,.965),(-.362,.654)],.139,H,.012)
        cyl(.54+j*.221,1.548,-5.239,.034,.025,M,n=8)
    for j in [-1,0,1]:
        plate(j*.302,[(-.392,.047),(-.385,.592),(-.426,.536),(-.431,.081)],.095,'iron',.009)
    group('coach')
