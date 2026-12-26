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

def crown(m,p,size,c,kind):
    rand = m.rng
    size = Vector(size)
    m.egg(p,size,c,LEAF,n=9,rings=5,bumps=.185,gradient=.297)
    for k in range(8):
        theta = k*2.399964
        lift = (k-3.5)*.22
        a = circle(theta)*sqrt(1.-lift**2)+Y*lift
        q = p+size*a*rand.uniform(.687,.889)
        r = rand.uniform(.312,.547)
        color = tone(c,rand.uniform(.929,1.108)+lift*.112)
        m.egg(q,size*r,color,LEAF,n=9,rings=5,lod=1,bumps=.196,gradient=.302)
        for j in range(8):
            az = theta+(j-3.5)*.458
            out = circle(az)+Y*rand.uniform(-.7,.856)
            v = q+out.normalized()*size*(r*.929)
            spray(m,v,out,size.x*rand.uniform(.151,.273),tone(color,1.117),2)
            if kind=='sakura' and j%3==0:
                petals(m,v+out*.044,size.x*.132,rand.choice(['ffdfe5','ff94b7','ffdad5']),out)
            if kind in ('mandarin','apple','pear') and j==2 and k%2==1:
                fruit(m,v-out*.046,kind,.135*size.x)

def fruit(m,p,key,r):
    c = {'mandarin':'ff9924','apple':'d94b3e','pear':'d7c444'}[key]
    if key=='pear':
        m.lathe(p,[(-r,.4*r),(-.2*r,r),(.55*r,.644*r),(r,.371*r)],c,FLOWER,n=8,lod=1)
    else:
        m.egg(p,(r,r*.934,r),c,FLOWER,n=10,rings=6,lod=1,gradient=.216)
    m.rod(p+Y*r*.82,p+Y*r*1.41+X*r*.104,r*.084,WALNUT,WOOD,5,2)
    leaf(m,p+Y*r*1.121,p+(X+Y)*r*1.134,r*.327,FERN)

def roots(m,w,c):
    for j in range(7):
        direction = circle(j*2.39996)
        m.tube([Y*w*1.825,Y*w*.48+direction*w*.669,direction*w*1.62,
                direction*w*2.259-Y*w*.115],[w*.36,w*.63,w*.32,w*.102],
               tone(c,1.+.079*sin(j)),WOOD,n=7,lod=1)
        for k in range(3):
            p = direction*w*(2.+k*.297)
            leaf(m,p,p+Y*(.121+.064*k)+direction*.084,.061,FERN,direction,lod=2)

def deciduous(key,label,h,width,branches,c0,c1,bark):
    m = Model(key,label,'trees')
    w = .244 if h>5 else .177
    roots(m,w,bark)
    bend = -.38 if key in ('willow','sakura') else .127
    path = [-Y*.14,Y*h*.145,Y*h*.331+X*bend*.36,Y*h*.457+X*bend,Y*h*.711+X*bend*.56,
            Y*h*.869+X*.277]
    m.tube(path,[w*1.49,w,w*.914,w*.78,w*.5,w*.143],bark,WOOD,11)
    for i in range(8):
        a = tau*i/8
        y0 = .065+(.107*cos(i*2.5))**2
        y1 = h*(.33+.037*sin(i*2.33))
        stem = []
        for k in range(5):
            y = y0+(y1-y0)*k/4
            width0 = w*(1.354-y/(.145*h)*.366) if y/h<.145 else w*(1.-.54*(y/h-.145))
            bend0 = bend*max(0.,y/h-.145)*1.966
            stem.append(Y*y+X*bend0+circle(a+.093*sin(k+i))*width0)
        m.tube(stem,[.033,.031,.021,.013,.006],tone(bark,.693 if i%2 else 1.173),WOOD,6,lod=2)
    if key=='aspen':
        for j in range(27):
            x = j%3-1
            y = h*(.03+.017*j)
            axis = circle(j*2.376)
            p = axis*w*(1.01-y/h*.47)+Y*y+X*bend*y/h
            m.egg(p,(.113+.031*x,.043,.031),'604b43',WOOD,rot(-j*2.376+pi/2),6,3,2)
    for i in range(branches):
        a = tau*i/branches+(i%2)*.254
        axis = circle(a)
        lift = .26 if key=='aspen' else .12 if key in ('pear','gingko') else .036
        dy = h*(.533+.204*i/branches+.054*sin(a)+lift*.34)
        p = axis*width*(.855-.117*(i%3))+Y*dy+X*bend*.534
        start = path[2]+Y*i*h*.028
        q = start.lerp(p,.54)-Y*.064*h
        m.tube([start,q,p,p+axis*.18],[w*.764,w*.471,w*.235,w*.061],tone(bark,.957),WOOD,8)
        m.rod(q,q+Y*.152*h-axis*.044,w*.3,bark,WOOD,lod=1,end=w*.047)
        shade = lerp(c0,c1,m.rng.uniform(.115,.654))
        crown(m,p,(width*.743,h*(.157+lift*.247),width*.829),shade,key)
        if key=='willow':
            for j in range(11):
                b = p+circle(a+(j-5)*.324)*width*.598
                v = b-Y*h*m.rng.uniform(.139,.365)+axis*.353
                m.rod(b,v,.019,shade,LEAF,5,1,end=.008)
                for k in range(6):
                    t = b.lerp(v,k/6)
                    leaf(m,t,t-Y*.466+circle(k*2.4)*.162,.084,tone(c1,1.-k*.041),axis,1)
    crown(m,Y*h*.795+X*bend*.681,(width*.971,h*.206,width*.917),lerp(c0,c1,.745),key)
    return m

def conifer(key,label,h,r,tier,c0,c1):
    m = Model(key,label,'trees')
    w = .211 if h>6 else .178
    roots(m,w,BARK)
    m.cyl((0,h*.38,0),w,h*.798,BARK,WOOD,n=10,top=w*.38)
    for i in range(tier):
        f = i/tier
        y = h*(.179+.68*f)
        radius = r*(1.-.681*f)
        height = h*(.43-f*.15)
        c = lerp(c0,c1,f)
        m.lathe((0,y,0),[(0,radius*.728,tone(c,.645)),(height*.122,radius,c),
                         (height*.36,radius*.769),(height*.76,radius*.287),
                         (height,.053,tone(c,1.226))],c,LEAF,n=9)
        for j in range(11):
            d = circle(tau*j/11+i*2.34)
            a = Y*(y+height*.381)
            b = Y*(y+height*.201)+radius*.715*d
            t = b+d*radius*.437-Y*(.306+.196*cos(j))
            m.tube([a,b,t],[radius*.23,radius*.287,.03],tone(c,1.+.129*sin(j)),LEAF,6,1)
            for k in range(3):
                s = b.lerp(t,k/3)
                spray(m,s,d-Y*.69,.356*radius,tone(c,1.159),2)
    return m

def palms():
    m = Model('palm','야자나무','trees')
    for i in range(16):
        y = .235*i+.117
        m.cyl((i*i*.00161,y,0),.27-.0053*i,.287,lerp(TIMBER,WALNUT,i/23.),WOOD,
              rz(-i*.014),12,0,.023,.237-.0053*i)
    p = Vector((.416,3.694,0))
    for j in range(13):
        d = circle(2.4*j)
        w = d.cross(Y)
        l = 2.3 if j<8 else 1.667
        path = []
        for k in range(10):
            f = k/9
            v = p+d*l*f+Y*(1.245*sin(f*2.96)+f*(-.693 if j<8 else .587))
            path.append(v)
        m.tube(path,[.071-.005*k for k in range(10)],SPRUCE,LEAF,6)
        color = [FERN,'65aa76','52974f',MOSS][j%4]
        leaf(m,p,path[-1],.372,color,d+Y,0,bend=.517)
        for k in range(1,10):
            for side in (-1,1):
                a = path[k]
                b = a+d*.32+w*side*(.156+.371*sin(k*.31))-Y*.346
                leaf(m,a,b,.195,tone(color,1.218-.046*k),Y+w*side*.29,1)
    for j in range(4):
        m.bead(p+circle(j*pi/2)*.282-Y*.219,.22,TIMBER,WOOD,1,9)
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
