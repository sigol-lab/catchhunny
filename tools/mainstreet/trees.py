"""Botanical silhouettes for the village, orchard and unpaved ridge."""
from mesh import *

def leaf(m, root, tip, width, c, normal=Y, lod=2, flower=False, bend=.14):
    d = Vector(tip)-Vector(root)
    length = d.length
    n = Vector(normal).normalized()
    side = d.cross(n)
    if side.length<.001:
        side = d.cross(X if abs(d.normalized().x)<.7 else Z)
    side.normalize()
    n = side.cross(d).normalized()
    if n.dot(normal)<0:
        n = -n
    m0 = FLOWER if flower else LEAF
    flex = .0041 if flower else min(.026,length*.061)
    root = Vector(root)
    mid = root+d*.49
    e = m.vert(mid+n*(length*bend+width*.205),n,tone(c,1.08),m0,flex*.58)
    a = m.vert(root,n,tone(c,.812),m0)
    t = m.vert(tip,n,tone(c,1.055),m0,flex)
    # Both sides are bowed across the midrib. Petals have a wider outer
    # lobe, orchard leaves taper at the tip. No alpha cards or flat cut-outs.
    for sign in (-1,1):
        tangent = side*sign
        shade = (n+tangent*.337).normalized()
        steps = [( .325,.68),(.689,1.),(.888,.68)] if flower else [(.312,.971),(.681,.816)]
        start = a
        for u,r in steps:
            p = root+d*u+n*(length*bend*sin(u*pi))+tangent*(width*r)
            v = m.vert(p,shade,tone(c,.863+.163*u),m0,flex*u)
            m.face((e,start,v),lod)
            start = v
        m.face((e,start,t),lod)

def petals(m,p,size,c,normal=Y,count=5,lod=2):
    normal = Vector(normal).normalized()
    q = Y.rotation_difference(normal)
    for j in range(count):
        a = tau*j/count
        v = q @ circle(a)
        leaf(m,p,Vector(p)+v*size+normal*size*.219,
             (.39 if count>6 else .51)*size,c,normal,lod,True,.219)
    m.egg(Vector(p)+normal*(size*.237),(size*.341,size*.184,size*.341),HONEY,
          FLOWER,q.to_matrix(),6,3,lod)

def spray(m,p,v,r,c,lod=2):
    up = v.normalized()
    w = up.cross(Z if abs(up.z)<.87 else X).normalized()
    for j in range(3):
        d = up*(1. if j==1 else .67) + w*((j-1)*.794) + Y*.176
        leaf(m,p,p+d*r,r*.317,tone(c,1.+(j-1)*.057),up+Y*.81,lod)

def blade(m,base,vector,normal,width,c,lod,mat=LEAF,lobes=False):
    """Creased leaf blades, broad for blossom and narrower for pine.
    The midrib anchors the wind weight, so the tip moves more than the petiole."""
    v=Vector(vector)
    t=v.normalized()
    n=normal.normalized()
    across=t.cross(n)
    if across.length<.0001:
        across=t.cross(Y if abs(t.y)<.91 else Z)
    across.normalize()
    n=across.cross(t).normalized()
    weight=min(.034,.067*v.length)
    flower=mat==FLOWER
    a=m.vert(base,n,tone(c,.776),mat)
    b=m.vert(base+v*.535+n*width*.43,n,tone(c,1.079),mat,.49*weight)
    d=m.vert(base+v,n,tone(c,1.134),mat,weight)
    for s in (-1,1):
        lateral=across*s
        prev=a
        knots=[(.43,1.),(.68,.522),(.758,.688)] if lobes else ([(.276,.661),(.635,1.),(.879,.618)] if flower else [(.47,1.)])
        for f,amount in knots:
            e=m.vert(base+v*f+lateral*width*amount,(n+lateral*.556).normalized(),
                     tone(c,.854+.15*f),mat,f*weight)
            m.face([b,prev,e],lod)
            prev=e
        m.face([b,prev,d],lod)

def blossom(m,p,dir0,size,ink,lod):
    n=dir0.normalized()
    q=Y.rotation_difference(n)
    for j in range(5):
        out=q@circle(tau*j/5)
        leaf(m,p,p+(out+n*.21)*size,size*.509,ink,n,lod,True,.152)
    m.egg(p+n*size*.14,Vector((.262,.124,.262))*size,'ffb55f',FLOWER,q.to_matrix(),5,2,lod=lod)

def canopy(m,p,size,c,kind,phase=0.):
    # Staggered, overlapping whorls. The trunk remains visible through
    # gaps in the lobes; the far silhouette is made of the same branches.
    rand=m.rng
    size=Vector(size)
    sakura=kind=='sakura'
    orchard=kind in ('apple','pear','mandarin')
    tint=lerp(c,'843c62',.139) if sakura else c
    m.egg(p,size*.887,tone(tint,.991),CANOPY,rot(phase),n=9,rings=5,bumps=.197,gradient=.217)
    for k in range(10):
        theta=k*2.399964+phase
        lift=(k-4.5)*.179
        axis=circle(theta)
        a=axis*sqrt(1.-lift**2)+Y*lift
        r=rand.uniform(.347,.484)
        q=p+size*a*rand.uniform(.664,.957)
        shade=rand.uniform(.937,1.077)+lift*.129
        local=tone(c,shade)
        if sakura: local=lerp(local,'ffbabe',max(0.,.254+.163*lift))
        lobe=size*r
        m.egg(q,lobe,local,CANOPY,rot(theta),n=8,rings=4,lod=1,bumps=.183,gradient=.204)
        twig=q-lobe*a*.146
        if k%2==0:
            m.tube([p-Y*size.y*.315,twig-Y*lobe.y*.162,q+lobe*a*.548],
                   [.052*size.x,.023*size.x,.005],tone(BARK,.918),TRUNK,5,1)
        for j in range(6):
            angle=theta+(j-2.5)*.601
            d=circle(angle)
            v=(d+Y*rand.uniform(-.879,1.127)).normalized()
            # Seat each stem inside its own lobe. The petals attach to the
            # tip of the stem, including when the crown is moving in wind.
            tip=q+v*lobe*rand.uniform(.756,.951)
            base=q.lerp(tip,.933)
            length=min(.326,size.x*rand.uniform(.149,.246))
            top=(v+Y*.68).normalized()
            if j%3==1 and not sakura:
                b=base+v*length*.196
                m.egg(b,Vector((length,length*.76,length*.747)),tone(local,1.041),CANOPY,
                      rot(angle),n=6,rings=3,lod=2,bumps=.263,gradient=.192)
            for i in range(7 if sakura else 5):
                weight=.924+.164*cos(2.49*i)+.108*v.y
                co=tone(local,weight+.103)
                if sakura and i==3:
                    co=lerp(co,'b44971',.274)
                rot0=angle+i*2.4
                push=circle(rot0)*.824+v*.861+Y*(.146+.329*sin(angle+i))
                aim=push.normalized()*length*rand.uniform(.972,1.607)
                lx=length*(.329 if sakura else .304 if kind!='willow' else .234)
                blade(m,base,aim,top,lx,co,1 if i==0 and j%2==1 else 2,
                      FLOWER if sakura else LEAF,kind=='maple')
            if sakura and j%2==1:
                # Face the cluster out from the lobe. Keep the blossoms above
                # the central volume, on their own short side branch.
                bloom=q+v*lobe*1.08+v*length*.234
                m.rod(q.lerp(base,.72),bloom,.014,'984e40',TRUNK,4,2,end=.007)
                blossom(m,bloom,v,length*.401,rand.choice(['ffb3c2','ff9eaf','ffe5e1','ffcfda']),2)
                ray=v.cross(Y).normalized()
                stem=bloom-ray*length*.433+Y*length*.207
                m.rod(base,stem,.008,'884336',TRUNK,4,2,end=.004)
                blossom(m,stem,v-ray*.417,length*.298,'ffbfcb',2)
            elif sakura:
                stem=q+v*lobe*1.072
                m.rod(base,stem,.007,'874043',TRUNK,4,2,end=.004)
                blossom(m,stem,v,length*.342,'ffe2d5' if k%3==2 else 'ff91b0',2)
            if orchard and j==2 and k%2==0:
                point=tip-Y*.061+v*.09
                m.rod(q.lerp(base,.672)+Y*.06,point+Y*.119,.018,BARK,TRUNK,4,1,end=.007)
                fruit(m,point,kind,min(.139,size.x*.127))

def fruit(m,p,key,r):
    c = {'mandarin':'ff941e','apple':'ce3726','pear':'e0cd4d'}[key]
    if key=='pear':
        m.lathe(p,[(-r,.4*r),(-.2*r,r),(.55*r,.644*r),(r,.371*r)],c,FLOWER,n=8,lod=1)
    else:
        m.egg(p,(r,r*.934,r),c,FLOWER,n=9,rings=5,lod=1,gradient=.216)
    m.rod(p+Y*r*.82,p+Y*r*1.41+X*r*.104,r*.084,WALNUT,WOOD,5,2)
    leaf(m,p+Y*r*1.121,p+(X+Y)*r*1.134,r*.327,FERN)

def roots(m,w,c):
    # Flaring, branching roots rather than a post ending abruptly at grade.
    for j in range(8):
        d=circle(j*2.39996)
        u=d.cross(Y)
        knee=Y*w*.413+d*w*1.167
        toe=d*w*(2.464+.219*sin(j))+u*w*.438-Y*w*.101
        m.tube([Y*w*2.223+d*w*.63,knee,d*w*1.828+u*.043+Y*w*.126,toe],
               [w*.342,w*.529,w*.306,w*.109],tone(c,1.+.079*sin(j)),TRUNK,n=7,lod=1)
        m.tube([knee-.033*Y,d*w*1.644-u*w*.37,d*w*1.91-u*w*1.012-Y*.017],
               [w*.36,w*.216,w*.102],tone(c,.954),TRUNK,n=6,lod=2)
        for k in range(8):
            p=d*w*(1.244+k*.209)-u*w*.583
            vec=Y*(.116+.065*(k%4))+d*.133+u*.133*cos(3.281*k)
            blade(m,p,vec,d,.031+.011*sin(k),lerp(MOSS,'afc463',k/9.),2)
        if j%2:
            m.egg(d*w*1.71-u*.028,(.154,.069,.113),'788844',CANOPY,
                  n=6,rings=3,lod=2,bumps=.225,gradient=.173)

def deciduous(key,label,h,width,branches,c0,c1,bark):
    m=Model(key,label,'trees')
    w=.239 if h>5 else .186
    roots(m,w,bark)
    bend=-.42 if key in ('willow','sakura') else -.113 if key=='aspen' else .244
    start=Vector((bend*.371,h*.303,-.074))
    shoulder=Vector((bend,h*.465,-.092))
    path=[-Y*.163,Y*h*.124, start,shoulder,Y*h*.66+X*bend*.462+Z*.137,
          Y*h*.836+X*.241]
    m.tube(path,[w*1.438,w,w*.891,w*.789,w*.468,w*.137],bark,TRUNK,12)
    # Ridges spiral up into the crotches instead of cutting through them.
    for i in range(7):
        axis=circle(tau*i/7)
        ridges=[]
        for k in range(7):
            t=k/6.
            mid=path[1].lerp(start,t*2.) if k<3 else start.lerp(shoulder,2*t-1.)
            ridges.append(mid+circle(tau*i/7+.078*sin(k*1.3+i))*w*(.971-.201*t))
        m.tube(ridges,[.034,.033,.028,.026,.017,.012,.004],tone(bark,.739 if i%2 else 1.161),TRUNK,5,2)
    if key=='aspen':
        for j in range(25):
            u=j/24
            f=j*2.374
            p=(path[1].lerp(start,2.*u) if j<12 else start.lerp(shoulder,2.*u-1.))
            p+=circle(f)*w*(1.-.214*u)
            m.egg(p,(.094+.027*(j%3),.029,.016),'665046',TRUNK,rot(-f+pi/2),6,3,2)
    for i in range(branches):
        a=tau*i/branches+.221*(i%2)+.183
        axis=circle(a)
        side=axis.cross(Y)
        lift=.17 if key=='aspen' else .057 if key=='pear' else .0
        dy=h*(.527+.231*i/branches+.041*sin(2*a)+lift*.434)
        spread=width*(.961-.116*(i%3))
        p=axis*spread+Y*dy+X*bend*.496
        foot=start.lerp(shoulder,(i+.138)/branches)
        elbow=foot.lerp(p,.491)-Y*h*.045+side*.16
        crotch=elbow.lerp(p,.546)-side*.064
        m.tube([foot,elbow,crotch,p,p+axis*.105],[w*.683,w*.441,w*.296,w*.167,w*.042],tone(bark,.932),TRUNK,7)
        for j in (-1,1):
            a0=elbow.lerp(crotch,.275 if j>0 else .437)
            pt=p+side*(j*width*.437)-axis*.074
            b0=a0.lerp(pt,.623)-Y*.069
            m.tube([a0,b0,pt],[w*.234,w*.139,w*.028],tone(bark,.997),TRUNK,6,1)
            tail=b0+side*(j*width*.071)+Y*h*.116
            m.rod(b0,tail,w*.116,bark,TRUNK,5,2,end=w*.016)
        shade=lerp(c0,c1,m.rng.uniform(.214,.711))
        canopy(m,p,(width*.73,h*(.154+lift*.146),width*.792),shade,key,a)
        if key=='willow':
            for j in range(10):
                d=circle(a+(j-4.5)*.344)
                b=p+d*width*.585
                v=b-Y*h*m.rng.uniform(.166,.428)+axis*.437
                points=[b.lerp(v,k/6)+d*.19*sin(pi*k/6) for k in range(7)]
                m.tube(points,[.021,.019,.018,.016,.013,.01,.004],shade,LEAF,4,1)
                for k in range(6):
                    t=points[k]
                    blade(m,t,-Y*.477+circle(k*2.4)*.179,d,.082,tone(c1,1.-k*.039),1)
                    blade(m,t,-Y*.323+circle(k*2.4+1.93)*.227,d,.077,shade,2)
    canopy(m,Y*h*.809+X*bend*.664,(width*.934,h*.193,width*.914),lerp(c0,c1,.783),key,1.33)
    return m

def bough(m,root,reach,fall,width,shade,lod):
    side=reach.cross(Y).normalized()
    normal=Y*.88+reach.normalized()*.31
    tip=root+reach-Y*fall
    bow=Y*width*.341
    a=m.vert(root,normal,tone(shade,.733),NEEDLE)
    b=m.vert(root.lerp(tip,.38)+bow,normal,tone(shade,.942),NEEDLE,.006)
    c=m.vert(root.lerp(tip,.78)+bow*.457,normal,tone(shade,1.109),NEEDLE,.013)
    d=m.vert(tip,normal,tone(shade,1.14),NEEDLE,.027)
    for s in (-1,1):
        n=normal*.734+side*s*.62
        # Shorter feathers meet below the spine leaving irregular gaps for skylight.
        e=m.vert(root.lerp(tip,.581)+side*width*s-Y*width*.182,n,tone(shade,.812),NEEDLE,.016)
        f=m.vert(root.lerp(tip,.896)+side*width*s*.657-Y*width*.208,n,tone(shade,.995),NEEDLE,.024)
        for tri in [(a,e,b),(b,e,c),(c,e,f),(c,f,d)]: m.face(tri,lod)
    return tip

def needles(m,start,tip,spine_width,c,phase,grade,teeth,width):
    """New growth along each side of a branch. Leave gaps between the
    final buds so even a snow-covered crown keeps a broken outline."""
    d=tip-start
    t=d.normalized()
    across=t.cross(Y).normalized()
    normal=across.cross(t).normalized()
    for sign in (-1,1):
        for k in range(teeth):
            rnd=sin(k*2.398+sign*2.104+phase)
            f=.263+.704*(k+.239*rnd)/teeth
            s=across*sign
            u=1.-.37*f
            # Follow the three straight segments of the bent spine in bough().
            rise=f/.38 if f<.38 else 1.-.543*(f-.38)/.4 if f<.78 else .457*(1.-f)/.22
            p=start+d*f+Y*(spine_width*.341*rise)
            v=d*(.19+.089*f+.039*rnd)+s*width*u*(1.362+.245*rnd)
            v-=Y*width*(.467+.374*cos(phase+f*11.372))
            n=(normal+s*(.418+.118*rnd)).normalized()
            half=width*(.235+.078*rnd)*u
            blade(m,p,v,n,half,tone(c,1.049+.099*rnd),grade,NEEDLE)
            if k%2==0 and grade==1:
                v0=v*.561+s*width*.336+Y*width*.179
                mid=p+v*.535+v.cross(n).cross(v).normalized()*half*.43
                blade(m,mid,v0,n,width*.128,tone(c,1.129+.037*rnd),2,NEEDLE)

def conifer(key,label,h,r,tier,c0,c1):
    m=Model(key,label,'trees')
    slim=key=='cypress'
    w=.212 if h>6. else .129 if slim else .177
    roots(m,w,BARK)
    m.tube([-Y*.148,Y*h*.138,Y*h*.422+X*.073,Y*h*.784-X*.031,Y*h*.977],
           [w*1.452,w,w*.807,w*.433,w*.049],BARK,TRUNK,10)
    tiers=tier+4
    for i in range(tiers):
        f=i/tiers
        y=h*(.253+.631*f)
        radius=r*(.965-.714*f if not slim else .907-.068*f-.413*f*f)
        drop=h*(.126-.077*f)
        color=lerp(c0,c1,.076+.852*f)
        count=9 if not slim else 8
        for j in range(count):
            a=tau*(j+m.rng.uniform(-.18,.18))/count+i*2.399
            axis=circle(a)
            side=axis.cross(Y)
            length=radius*m.rng.uniform(.862,1.159)
            fall=drop*m.rng.uniform(.59,1.44)
            if slim: fall*=-.566
            p=Y*(y+drop*.776+(.041+.034*f)*sin(a*2.+i))+axis*.017
            col=tone(color,m.rng.uniform(.864,1.154))
            end=bough(m,p,axis*length,fall,radius*.293,col,0)
            needles(m,p,end,radius*.293,col,a+i,1,6,radius*.309)
            if j%2==1 or i<2:
                m.tube([p,p.lerp(end,.414),end],[w*.237,w*.141,w*.023],BARK,TRUNK,5,1)
            for s in [-1,1]:
                b=p.lerp(end,.325)+Y*radius*.033
                d=axis*length*.511+side*s*radius*.427
                q=bough(m,b,d,.826*fall,radius*.145,tone(col,1.041),1)
                needles(m,b,q,radius*.145,tone(col,1.063),a+1.22*s,2,5,radius*.198)
                d1=axis*length*.424+side*s*radius*.233
                u=p.lerp(end,.579)+Y*.04
                next0=bough(m,u,d1,fall*.561,radius*.093,tone(col,1.11),2)
                needles(m,u,next0,radius*.093,tone(col,1.157),a+1.617*s,2,4,radius*.136)
                if i<2 and j%3==1 and s==1:
                    cone=p.lerp(end,.665)-Y*radius*.142
                    m.egg(cone,(.037,.094,.043),TIMBER,TRUNK,rx(.17),7,4,2,gradient=.36)
    # A tapered leader with interleaved terminal sprays. The whorls
    # overlap the upper branches, even at the lowest mesh tier.
    for k in range(3):
        for i in range(8):
            v=circle(i*tau/8+k*.392)
            q=Y*h*(.901+k*.043)
            l=r*(.326-.092*k)
            a=bough(m,q,v*l,h*(.051-.009*k),l*.39,tone(c1,.954+.12*k),0)
            needles(m,q,a,l*.39,c1,i+k,1,4,l*.41)
            blade(m,a-Y*.019,v*l*.339-Y*.082,v+Y,l*.143,c1,1)
    for j in range(7):
        u=circle(j*2.4)
        blade(m,Y*h*.944,u*r*.043+Y*h*.061,u,r*.041,c1,0,NEEDLE)
    return m

def palms():
    m=Model('palm','야자나무','trees')
    for i in range(16):
        y=.235*i+.117
        c=lerp(TIMBER,WALNUT,i/23.)
        m.cyl((i*i*.00161,y,0),.27-.0053*i,.287,c,TRUNK,
              rz(-i*.014),10,0,.023,.237-.0053*i)
        m.ring((i*i*.00161,y+.129,0),.227-.0043*i,.021,tone(c,.763),TRUNK,rz(-i*.014),10,1,5)
    p=Vector((.416,3.694,0))
    for j in range(16):
        d=circle(2.4*j)
        w=d.cross(Y)
        length=2.363 if j<10 else 1.746
        color=[FERN,'65aa76','427e4f',MOSS][j%4]
        path=[]
        for k in range(12):
            f=k/11
            v=p+d*length*f+Y*(1.158*sin(f*2.92)+f*(-.859 if j<10 else .716))+.198*w*sin(f*3.5*j)
            path.append(v)
        m.tube(path,[.061-.004*k for k in range(12)],tone(color,.769),LEAF,5,1)
        for k in range(11):
            a,b=path[k],path[k+1]
            u=.028+.239*sin(pi*k/11)
            v=.028+.239*sin(pi*(k+1)/11)
            m.sheet([a-w*u,a+w*u,b+w*v,b-w*v],color,LEAF,0,Y+d*.41)
            for side in (-1,1):
                tip=a+d*.437+w*side*(.117+.491*sin(k*.291))-Y*.312
                leaf(m,a,tip,.118,tone(color,1.164-.021*k),Y+w*side*.29,1)
                blade(m,a,tip-a+Y*.098+d*.104,Y+w*side*.311,.049,tone(color,1.177),2)
    for j in range(6):
        m.egg(p+circle(j*pi/3)*.315-Y*(.137+.107*cos(j)),(.162,.197,.162),TIMBER,TRUNK,
              rz(.476*cos(j)),n=9,rings=5,lod=1,gradient=.2)
    return m

def models():
    yield deciduous('sakura','겹벚나무',5.19,1.233,5,'e5798f','ffd6cd','6a4431')
    yield deciduous('mandarin','온주 귤나무',4.03,1.13,5,'367b3d','a4c655','835239')
    yield conifer('spruce','청가문비나무',5.47,1.564,4,'225a4c','73a875')
    yield conifer('cedar','삼나무',8.71,2.083,5,'1d5145','6bac78')
    yield deciduous('maple','홍단풍',7.914,1.721,5,'aa3b22','ff9a3b','7c503a')
    yield deciduous('aspen','백양나무',8.171,1.537,5,'468a49','b8d548','e5d2ab')
    yield deciduous('willow','수양버들',5.764,1.6,6,'417750','b4c853','654437')
    yield deciduous('apple','사과나무',4.789,1.253,4,'285f3c','8fb345','805238')
    yield deciduous('pear','돌배나무',5.238,1.05,6,'30684d','8bc980','764832')
    yield deciduous('gingko','황금 은행나무',6.18,1.229,5,'bf872f','ffde58','674236')
    yield deciduous('oak','참나무',6.757,1.881,6,'2c5c44','99be48','6d4733')
    yield conifer('cypress','사이프러스',5.211,.837,6,'1c554b','639454')
    yield palms()
