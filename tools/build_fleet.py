"""Run in Blender 4.5 with --background --factory-startup --python tools/build_fleet.py.
Each part is built about its real pivot. Coordinates below use the game's X,Y-up,Z frame.
Optional arguments after -- are numeric vehicle IDs. The supplied pickup has its own preparation script.
"""
import ast, math, sys, bpy, bmesh
from mathutils import Matrix, Vector
from math import sin, cos, pi, tau
from pathlib import Path

root=Path(__file__).resolve().parents[1]
out=root/'assets/vehicles/fleet'
edit=root.parent/'Catch-hunny-0.20-Blender'
for folder in [out,edit]: folder.mkdir(parents=True,exist_ok=True)
text=(root/'jobs/vehicle_art.gd').read_text(encoding='utf8')
data=ast.literal_eval(text.split('const DATA := ')[1].split('const CREAM')[0])
tones=ast.literal_eval(text.split('const TONES := ')[1].split('var site')[0])
data.append([2.82,5.18,0,0,0,-1.18,.82,2])
tones.append('298d83')
names='mini pickup van fork digger crane tow cart tractor scooter trolley mower boat ladder skylift loader tipper mixer fire sweeper roller dozer logger auger refuse moving'.split()
P='enamel'; C='vanilla'; D='rubber'; G='graphite'; M='nickel'; L='leather'; A='amber'; R='coral'; W='ash'; B='glass'; X='reflector'; H='deep'
palette={C:'f4e7cd',D:'2a2b31',G:'485564',M:'c9d1d2',L:'a76543',A:'ffae29',R:'dc5145',W:'de9d5f',B:'9bdde8',X:'fff6d3',H:'202734','aqua':'58c4b9','silver':'81949c','red':'a73030'}
def v(p):return Vector((p[0],-p[2],p[1]))
def linear(i):
    f=i/255
    return f/12.92 if f<=.04045 else ((f+.055)/1.055)**2.4
def material(name,hexval):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    bs=m.node_tree.nodes.get('Principled BSDF')
    m.diffuse_color=tuple(map(linear,bytes.fromhex(hexval)))+(1,)
    bs.inputs['Base Color'].default_value=m.diffuse_color
    bs.inputs['Metallic'].default_value=.71 if name in [M,'silver'] else .09 if name==P else 0
    bs.inputs['Roughness'].default_value=.28 if name in [C,P,M] else .58
    if name==P:
        bs.inputs['Metallic'].default_value=.24
        bs.inputs['Roughness'].default_value=.265
        bs.inputs['Coat Weight'].default_value=.3
        bs.inputs['Coat Roughness'].default_value=.18
    if name in [G,H,'iron']:
        bs.inputs['Metallic'].default_value=.55
        bs.inputs['Roughness'].default_value=.39
    if name in [D,'tread']:bs.inputs['Roughness'].default_value=.84
    if name==B:
        bs.inputs['Alpha'].default_value=.23
        bs.inputs['Roughness'].default_value=.1
        m.surface_render_method='BLENDED'
    return m

# Accumulate geometry directly into one mesh per articulated part, grouped by material.
def group(name,p=(0,0,0),parent=None):
    global cur
    cur=name
    if name not in parts:parts[name]=[v(p),parent,[],[],[],[],[]]
def add(verts,faces,mat,smooth=False):
    center,parent,points,polys,idx,sm,slots=parts[cur]
    if mat not in slots:slots.append(mat)
    mi=slots.index(mat);base=len(points)
    points.extend(a-center for a in verts)
    for face in faces:
        polys.append(tuple(base+j for j in face));idx.append(mi);sm.append(smooth)
def box(x,y,z,w,h,l,m=P,r=.06,angle=0,axis='X'):
    dims=(w,l,h)
    r=min(r,min(dims)*.485)
    key=(dims,r)
    if key not in cubes:
        bm=bmesh.new()
        bmesh.ops.create_cube(bm,size=1,matrix=Matrix.Diagonal((*dims,1)))
        if r>0:
            bmesh.ops.bevel(bm,geom=list(bm.edges),offset=r,segments=5 if r>.12 else 3 if r>.03 else 2,affect='EDGES',profile=.5)
        bm.verts.index_update()
        cubes[key]=([a.co.copy() for a in bm.verts],[[a.index for a in f.verts] for f in bm.faces])
        bm.free()
    points,faces=cubes[key];pos=v((x,y,z))
    rot=Matrix.Rotation(angle,3,axis)
    add([pos+rot@a for a in points],faces,m,r>0)
def revolved(p,axis,profile,m,n=24,closed=False):
    # profile pairs (axial offset, radius)
    base=v(p);direction=v(axis).normalized()
    u=direction.orthogonal().normalized();t=direction.cross(u)
    verts=[base+direction*z+rad*(u*cos(tau*j/n)+t*sin(tau*j/n)) for z,rad in profile for j in range(n)]
    faces=[];count=len(profile)
    for i in range(count if closed else count-1):
        a=i*n;b=((i+1)%count)*n
        faces.extend((a+j,a+(j+1)%n,b+(j+1)%n,b+j) for j in range(n))
    if not closed:faces.extend([tuple(reversed(range(n))),tuple(range(n*(count-1),n*count))])
    add(verts,faces,m,True)
def cyl(x,y,z,r,l,m,axis=(0,1,0),n=20):
    b=min(.026,r*.21,l*.29)
    revolved((x,y,z),axis,[(-l/2,r-b),(-l/2+b,r),(l/2-b,r),(l/2,r-b)],m,n)
def pipe(a,b,r,m,n=10):
    t=Vector(b)-Vector(a);p=(Vector(b)+Vector(a))*.5
    cyl(*p,r,t.length,m,t,n)
def ring(x,y,z,r,b,m,axis=(0,0,1),n=32):
    revolved((x,y,z),axis,[(b*sin(tau*i/10),r+b*cos(tau*i/10)) for i in range(10)],m,n,True)
def bolt(x,y,z,s=1,r=.026):
    cyl(x,y,z,r,.027,M,(s,0,0),8)
def stripe(x,y,z,w,h,l,m=C):
    box(x,y,z,w,h,l,m,.012)
def rubber(x,z,r,w,steer=False,parent=None):
    name=('front' if steer else 'axle')+str(len([a for a in parts if a.startswith(('axle','front'))]))
    group(name,(x,r,z),parent)
    axis=(1,0,0)
    def tire(profile,m,n=36):
        revolved((x,r,z),axis,[(a*w,b*r) for a,b in profile],m,n,True)
    tire([(-.5,.57),(-.5,.8),(-.46,.91),(-.34,.985),(-.2,1),(.2,1),(.34,.985),(.46,.91),(.5,.8),(.5,.57)],D)
    for j in [-1,1]:ring(x+j*w*.501,r,z,r*.76,r*.012,G,axis,28)
    cyl(x,r,z,r*.59,w*1.04,C,axis,28)
    for s in ([-1,1] if not x else [-1 if x<0 else 1]):
        q=x+s*w*.52
        ring(q,r,z,.526*r,.05*r,M if k in [20,21] else C,axis)
        cyl(q,r,z,r*.427,.057,P,axis,24)
        cyl(q+s*.029,r,z,r*.206,.061,M,axis,16)
        for j in range(5):
            a=j*tau/5
            bolt(q+s*.036,r+cos(a)*r*.316,z+sin(a)*r*.316,s,r*.054)
    if k in [8,11,15,20] and r>.3:
        for j in range(20):
            a=tau*j/20
            box(x,r+r*cos(a),z+r*sin(a),w*.83,.055,.091,G,.014,a)
    wheel_details(x,z,r,w)
    group('coach')
def lamp(x,y,z,index,back=False,size=.17):
    sign=1 if back else -1
    axis=(0,0,sign)
    cyl(x,y,z,size*1.17,.09,G,axis)
    ring(x,y,z+sign*.048,size,.026,M,axis)
    group(('stop' if back else 'light')+str(index),(x,y,z+sign*.052))
    cyl(x,y,z+sign*.05,size*.89,.052,R if back else X,axis,24)
    group('coach')
def nose(w,z,h,farm=False):
    group('coach')
    box(0,h+.01,z+.08,w*.95,.61,.452,P,.175)
    box(0,h-.294,z-.111,w*.98,.156,.202,M,.065)
    box(0,h-.266,z-.226,.417,.137,.039,A,.013)
    box(0,h+.005,z-.145,w*.437,.302,.045,H,.022)
    for j in [-1,0,1]:stripe(0,h+.005+.091*j,z-.174,w*.386,.029,.027,M)
    for i,s in enumerate([-1,1]):
        lamp(s*w*.344,h+.044,z-.132,i,False,min(.177,w*.079))
        box(s*w*.435,h-.127,z-.121,.112,.067,.042,A,.016)
        box(s*w*.285,h-.286,z-.224,.116,.184,.07,G,.024)
def seats(w,y,z,duo=True,roof=True,doors=True,depth=1.78):
    group('coach')
    for s in ([-1,1] if duo else [0]):
        x=s*(.59 if k==25 else min(.54,Wd*.213))
        box(x,y+.14,z,.765,.238,.689,L,.107)
        box(x,y+.46,z+.319,.76,.818,.233,L,.115,.12)
        box(x,y+.56,z+.22,.627,.49,.13,W,.06,.12)
        if s<=0:
            q=z-.475
            pipe((x,y+.29,q-.22),(x,y+.69,q),.062,G)
            group('steering',(x,y+.684,q))
            ring(x,y+.684,q,.218,.033,D,(0,.42,1))
            cyl(x,y+.684,q,.076,.084,C,(0,.42,1))
            for a in range(3):
                t=a*tau/3
                pipe((x,y+.684,q),(x+.215*sin(t),y+.684+.2*cos(t),q-.084*cos(t)),.022,M)
            group('coach')
    if not roof:return
    front=z-depth*.5;rear=z+depth*.5
    for s in [-1,1]:
        for end in [front,rear]:
            rake=.139 if end==front and doors else 0
            box(s*(w/2-.078),y+.956,end+.047*(rake>0),.122,1.134,.126,C if end==front else P,.043,rake)
        stripe(s*(w/2-.081),y+1.427,z,.11,.082,depth,C)
    box(0,y+1.526,z,w+.07,.211,depth+.21,C,.103)
    box(0,y+1.609,z,w-.149,.113,depth-.03,C,.055)
    box(0,y+.542,front+.057,w*.84,.164,.28,G,.077)
    if not doors:return
    for j,s in enumerate([-1,1]):
        x=s*(w*.5-.036)
        group('door'+str(j),(x,y,front))
        box(x,y+.307,z,.126,.57,depth-.072,P,.058)
        stripe(x+s*.069,y+.156,z,.024,.09,depth-.09)
        box(x+s*.077,y+.465,z+.277,.065,.075,.289,M,.03)
        box(x,y+.572,z,.142,.062,depth-.082,D,.026)
        pipe((x,y+.71,front+.2),(x+s*.211,y+.884,front+.21),.033,G)
        box(x+s*.224,y+.931,front+.205,.153,.249,.111,D,.048)
        box(x+s*.224,y+.931,front+.26,.125,.192,.025,M,.012)
        group('window'+str(j),(x,y+.997,z),'door'+str(j))
        box(x,y+.997,z,.023,.809,depth-.147,B,.01)
        end=front if j==0 else rear
        group('pane'+str(j),(0,y+1,end))
        box(0,y+1,end+.057 if j==0 else end,w-.192,.86,.033,B,.014,.139 if not j else 0)
        group('wiper'+str(j),(w*.219*s,y+.602,front-.054))
        box(w*.219*s-.108,y+.65,front-.054,w*.279,.036,.032,D,.012,.13,'Y')
        group('coach')
    group('hood',(0,y+.614,front-.019))
    extension=max(.27,front+length*.5-.026)
    box(0,y+.62,front-extension*.5,w*.802,.079,extension,P,.039)
    for j in range(3):
        stripe(-w*.21,y+.662,front-.098-.064*j,.304,.018,.029,G)
    group('coach')

def road():
    w=Wd;l=length;y=height;z=seat
    mini=k==0;cart=k==7;starter=k==25
    d=1.34 if starter else 1.515 if mini or cart else 1.785
    front=-l/2
    radius=.346 if mini or cart else .468
    axles=[-1.68,1.73] if starter else [-l*.32,l*.32]
    for s in [-1,1]:
        for a in axles:
            rubber(s*(w/2-.133),a,radius,.363 if radius>.4 else .267,a<0)
        if k in (13,16,17,18,24):
            rubber(s*(w/2-.133),l*.32-1.014,radius,.363)
    box(0,y*.613,0,w*.75,.32,l*.966,G,.117)
    box(0,y*.811,0,w*.956,.24,l*.971,P,.11)
    box(0,y+.257,(front+z+d*.5)/2,w*.95,.565,z+d*.5-front,P,.156)
    box(0,y*.528,l/2-.076,w*.969,.159,.228,M,.068)
    for i,s in enumerate([-1,1]):
        lamp(s*w*.373,y*.74,l*.5-.047,i,True,.102)
        box(s*w*.492,y*.654,z+.403,.174,.115,1.042,M,.041)
        for a in axles:
            fender(s*(w/2-.106),radius,a,radius,.362 if radius>.4 else .319,P,dual=k in (13,16,17,18,24) and a>0)
        if k not in [0,7,25]:
            box(s*w*.371,.53,.38,.47,.509,1.22,'silver',.155)
            for q in [-.03,.79]:box(s*w*.371,.53,q,.493,.532,.069,D,.032)
        stripe(s*w*.47,y+.16,front+.267,.054,.087,.461)
    nose(w,front+.041,y+.223)
    seats(w*.973,y,z,True,True,not cart,d)
    if k in (0,2,6,7,25):bed()
    if k in (5,6,2):
        for s in [-1,1]:
            cyl(.566*s,y+1.655,z,.16,.082,G)
            cyl(.566*s,y+1.771,z,.13,.181,A)
    if k>=13 or k in [5,6]:
        for s in [-1,1]:
            box(s*w*.431,.978,l/2-.28,.336,.245,.42,P,.049)
            for j in [-1,1]:stripe(s*w*.431+j*.084,.981,l/2-.061,.072,.128,.026,A)

def bed():
    w=Wd;y=height;l=length
    span={0:1.11,2:3.63,6:4.06,7:.92,25:3.015}[k]
    mid=l*.5-span*.5
    if k==25:mid=1.04
    group('tray',(0,y,mid))
    box(0,y,mid,w*.97,.158,span,'silver' if k==6 else W,.044)
    for j in range(9):
        box((j-4)*w*.103,y+.092,mid,w*.099,.036,span-.034,M if k==6 else W if j%2 else 'leather',.015)
    if k==2:
        for s in [-1,1]:
            box((w/2-.069)*s,y+1.358,mid,.139,2.717,span,C,.068)
            box((w/2)*s,y+.613,mid,.063,.592,span-.06,P,.026)
            for j in range(6):box(w*.5*s,y+1.207+.193*j,mid,.044,.023,span-.196,M,.01)
            for a in [-1,1]:box(w*.5*s,y+1.39,mid+a*(span*.5-.13),.085,2.609,.114,P,.039)
        box(0,y+2.669,mid,w,.151,span,C,.07)
        box(0,y+1.31,mid-span*.5,w,2.62,.142,P)
    else:
        for s in [-1,1]:
            box(s*(w/2-.08),y+.224,mid,.147,.424,span,P)
            box(s*(w/2-.08),y+.436,mid,.175,.081,span,C,.036)
            for j in [-1,1]:box(s*(w/2-.011),y+.232,mid+j*(span*.5-.129),.049,.329,.121,M,.021)
    if k==25:
        group('coach');return
    end=mid+span/2
    group('gate',(0,y+.04,end),'tray')
    if k in [6,2]:
        box(0,y+.035,end+.674,w*.97,.14,1.43,G)
        for j in range(12):stripe(w*.078*(j-5.5),y+.118,end+.68,.096,.036,1.376,A if j%3==0 else M)
        if k==6:
            group('tray')
            box(0,y+.24,mid-1.79,.96,.43,.48,G)
            cyl(0,y+.4,mid-1.79,.234,.693,R,(1,0,0))
    else:
        box(0,y+.24,end,w-.14,.426,.126,P)
        box(0,y+.324,end+.066,.428,.089,.062,M,.026)
        if k==0:
            group('hatch',(0,y+.462,mid-.526),'tray')
            box(0,y+.462,mid,w*.959,.098,1.067,P,.046)
            box(0,y+.513,mid,w*.83,.039,.87,C,.019)
            box(0,y+.533,mid+.386,.359,.051,.089,M,.024)
    group('coach')

def machinery():
    w=Wd;l=length;y=height;z=seat
    if k in (8,11):
        big=k==8
        for s in [-1,1]:
            for a,r,b in ([(-1.17,.42,.36),(1.02,.736,.54)] if big else [(-.83,.224,.218),(.69,.387,.302)]):
                rubber(s*(w*.5-.16),a,r,b,a<0)
            box(s*(w/2-.214),1.572 if big else .854,1.01 if big else .692,.66 if big else .425,.146,1.22 if big else .924,P,.07)
        box(0,y*.698,0,w*.65,.366,l*.9,G,.153)
        box(0,y+.19,front:=-l*.217,w*.571,.873 if big else .58,l*.453,P,.186)
        box(0,y+.589 if big else y+.447,front,w*.515,.092,l*.393,C,.043)
        nose(w*.6,-l*.435,y+.135,True)
        seats(1.677,y,z,False,big,False,1.579)
        if big:
            cyl(.415,1.782,-1.036,.082,1.32,G)
            cyl(.415,2.462,-1.036,.12,.104,M)
            for s in [-1,1]:
                for j in range(5):
                    stripe(s*.72,1.167,-.64-j*.131,.032,.289,.042,G)
            group('plow',(0,.49,-2.19))
            box(0,.49,-2.19,3.24,.921,.31,A,.145)
            box(0,.121,-2.366,3.268,.139,.176,G)
            for j in range(12):
                box((j-5.5)*.252,.744,-2.35,.11,.255,.052,C,.018,.48,'Y')
            group('trailer',(0,0,3.89))
            box(0,.715,3.89,2.134,.221,2.352,W)
            pipe((0,.56,1.65),(0,.62,2.89),.103,G)
            for s in [-1,1]:
                for rise in [.935,1.2]:
                    box(s, rise,3.89,.114,.167,2.359,W)
                    box(0,rise,3.89+1.119*s,2.108,.164,.109,W)
                for j in [-1,1]:box(s,1.05,3.89+j*1.14,.122,.684,.106,P)
            for s in [-1,1]:rubber(s*1.09,4.05,.43,.33,False,'trailer')
        else:
            box(0,.89,1.129,1.178,.52,.598,G,.163)
            for j in range(5):stripe(0,.846+.049*j,1.435,.857,.021,.021,D)
            group('plow',(0,.21,-.12))
            box(0,.21,-.12,2.1,.222,.978,A,.108)
            for s in [-1,1]:cyl(s*.81,.213,-.12,.482,.235,A)
            group('cutter',(0,.094,-.12),'plow')
            box(0,.094,-.12,1.599,.067,.163,M,.026)
            group('gauge',(0,.965,1.452))
            box(0,.965,1.452,.927,.141,.041,'aqua',.02)
        return
    if k==21:
        group('track')
        for s in [-1,1]:
            box(s*1.044,.486,.035,.662,.914,l-.25,D,.311)
            for j in range(5):
                a=.782*(j-2)
                cyl(s*1.392,.464,a,.361,.084,P,(1,0,0))
                cyl(s*1.441,.464,a,.222,.062,G,(1,0,0))
                bolt(s*1.48,.464,a,s,.097)
        group('coach')
    else:
        for s in [-1,1]:
            rubber(s*(w*.5-.165),l*.298,.544 if k==15 else .398,.453,True)
            if k!=20:rubber(s*(w*.5-.165),-l*.298,.544 if k==15 else .398,.453,False)
    box(0,y*.723,.398 if k==20 else 0,w*.795,.479,l*(.692 if k==20 else .908),P,.155)
    if k!=14:
        box(0,y+.234,1.278,w*.744,.742,1.213,P,.173)
        box(0,y+.597,1.288,w*.655,.087,1.035,C,.04)
        for i in range(7):box((i-3)*.199,y+.288,1.883,.104,.369,.074,G,.033)
        cyl(-.744,y+.818,1.66,.085,1.519,G)
        cyl(-.744,y+1.59,1.66,.109,.071,M)
    else:box(0,.832,-1.369,2,.44,1.176,P,.156)
    seats(1.94 if k==14 else 1.556,y,z,k==14,True,False,1.564)
    for i,s in enumerate([-1,1]):
        lamp(w*.36*s,y,-1.19 if k!=14 else -1.92,i,False,.135)
        lamp(w*.284*s,y+.09,1.89,i,True,.093)

def light():
    if k==9:
        for s in [-1,1]:rubber(0,s*.65,.23,.133,s<0)
        box(0,.225,.06,.457,.134,1.316,P)
        box(0,.299,.056,.347,.038,1.036,D,.016)
        for j in range(8):stripe(0,.318,j*.106-.33,.267,.016,.027,G)
        pipe((0,.231,-.666),(0,1.255,-.491),.061,G)
        pipe((0,.304,-.641),(0,.638,-.594),.086,P)
        group('steering',(0,1.27,-.49))
        box(0,1.27,-.49,.936,.106,.091,P)
        for s in [-1,1]:box(s*.355,1.27,-.49,.264,.119,.137,D)
        box(0,1.308,-.49,.218,.129,.129,G)
        group('light0',(0,1.28,-.59),'steering')
        cyl(0,1.28,-.59,.077,.062,X,(0,0,1))
        group('stop0',(0,.372,.79))
        box(0,.372,.79,.177,.135,.127,R)
    elif k==10:
        for s in [-1,1]:
            for a in [-.677,.677]:
                rubber(s*.439,a,.163,.113,a<0)
                pipe((s*.435,.202,a),(s*.475,.488,a),.045,G)
        box(0,.442,0,1.112,.119,1.71,P,.058)
        for s in [-1,1]:
            for j in range(5):
                y=.532+j*.149
                m=M if j<4 else P
                box(s*.527,y,0,.052,.055,1.584,m,.025)
                box(0,y,s*.79,1.105,.055,.055,m,.026)
            for j in range(9):box(s*.527,.78,(j-4)*.18,.029,.697,.045,M,.013)
            for j in range(5):box((j-2)*.227,.78,.79*s,.036,.69,.033,M,.012)
            pipe((s*.501,.343,.65),(s*.501,1.27,.953),.049,P)
        box(0,1.27,.97,1.26,.126,.138,R)
        box(0,.886,-.828,.71,.269,.055,P,.023)
        for j in [-1,1]:box(j*.14,.885,-.868,.179,.093,.031,C,.014,.57*j,'Y')
    else:
        # Keel and bowed gunwales lofted through curved cross sections.
        stations=[(-2.71,.038),(-2.52,.46),(-2.28,.772),(-1.82,1.028),(-1.319,1.18),(-.72,1.237),(1.977,1.237),(2.422,1.11)]
        for j,(y0,y1,m) in enumerate([(-.149,.259,P),(.259,.396,R),(.396,.618,C),(.618,.717,W)]):
            verts=[];fs=[]
            for z,w in stations:
                rise=max(0,-z-1.11)**2*.089
                for s,h in [(-1,y0),(1,y0),(1,y1),(-1,y1)]:
                    verts.append(v((s*w*min(1,.877+h*.397),h+rise,z)))
            for i in range(len(stations)-1):
                for a in range(4):
                    b=(a+1)%4
                    fs.append((4*i+a,4*i+b,4*i+b+4,4*i+a+4))
            fs.extend([(3,2,1,0),(28,29,30,31)])
            add(verts,fs,m)
        for s in [-1,1]:
            for a,b in zip(stations,stations[1:]):
                def gun(st,h):return (s*st[1],h+max(0,-st[0]-1.11)**2*.089,st[0])
                pipe(gun(a,.793),gun(b,.793),.088,C)
                pipe(gun(a,.91),gun(b,.91),.049,P)
            for z in [-1.32,.28,1.52]:
                cyl(s*1.244,.587,z,.139,.582,C)
                cyl(s*1.244,.636,z,.15,.137,P)
        box(0,.844,2.424,.639,.821,.576,G,.139)
        ring(0,1.2,2.363,.369,.113,R,(0,1,0))
        seats(1.96,.54,.41,True,False)
        group('light0',(0,1.18,-2.274))
        cyl(0,1.18,-2.274,.131,.118,X,(0,0,1))

def tools():
    group('coach')
    if k==5:
        group('boom',(0,1.77,.68))
        box(0,1.77,-1.05,.531,.587,3.797,P,.099)
        stripe(0,2.069,-1,.39,.037,3.12)
        for s in [-1,1]:
            for j in range(6):
                box(.268*s,1.787,-.12-j*.328,.035,.326,.126,D,.016,.417)
        for z in [.673,-2.69]:
            cyl(0,1.77,z,.253,.652,G,(1,0,0))
            for s in [-1,1]:bolt(.333*s,1.77,z,s,.123)
    if k==13:
        for j in range(3):
            group('rail'+str(j),(0,1.893+.067*j,-.39))
            w=1.05-j*.167
            for s in [-1,1]:
                x=s*w*.5
                for y in [1.893,2.276]:
                    box(x,y+.067*j,1.531,.112,.112,4.039,C if y<2 else P,.036)
                for t in range(7):
                    pipe((x,1.92+.067*j,.577*t-.357),(x,2.247+.067*j,.577*t-.094),.04,M)
                    bolt(x+s*.071,1.92+.067*j,.577*t-.357,s,.035)
            for t in range(11):box(0,1.893+.067*j,.362*t-.199,w,.083,.116,M,.026)
    if k in [13,14]:
        w,l=(1.831,1.396) if k==13 else (1.995,1.774)
        y,z=(1.993,3.769) if k==13 else (1.17,.86)
        group('basket',(0,y,z))
        box(0,y,z,w,.152,l,G)
        for s in [-1,1]:
            for a in [-1,1]:
                cyl(s*w*.47,y+.467,z+a*l*.45,.058,.979,A)
            for h in [.216,.643,.943]:
                box(s*w*.47,y+h,z,.09,.25 if h<.3 else .079,l,C if h<.3 else A,.039)
                box(0,y+h,z+s*l*.45,w,.25 if h<.3 else .079,.078,P if h<.3 else A,.038)
        box(.41,y+.9,z-.617,.496,.233,.211,G)
        for x in [.3,.433,.564]:cyl(x,y+1.055,z-.617,.036,.085,R if x<.4 else A)
    if k==15:
        y=.475;z=-3.805
        group('scoop',(0,y,z))
        box(0,y+.251,z,2.617,.916,.258,P,.099)
        box(0,y-.171,z-.416,2.677,.147,1.177,G)
        for s in [-1,1]:
            box(s*1.27,y+.128,z-.49,.159,.668,1.066,P,.07,-.201)
            bolt(s*1.36,y+.216,z-.29,s,.119)
        for j in range(9):
            box((j-4)*.287,y-.173,z-1.091,.135,.156,.335,'silver',.044)
            box((j-4)*.287,y+.291,z-.131,.077,.653,.083,A,.037)
    if k==16:
        group('tip',(0,1.045,2.927))
        box(0,1.045,1.128,2.824,.269,3.835,G,.068)
        for s in [-1,1]:
            box(s*1.289,1.766,1.129,.188,1.451,3.715,P,.078)
            for j in range(5):
                box(s*1.39,1.775,-.293+j*.712,.145,1.429,.145,A,.055,-.139)
                bolt(s*1.475,1.252,-.35+j*.712,s,.044)
            box(s*1.299,2.475,1.129,.248,.116,3.835,C,.047)
        box(0,1.821,-.692,2.691,1.557,.19,P)
    if k==17:
        group('barrel',(0,2.228,1.043))
        profile=[(-1.89,.62),(-1.82,.734),(-1.32,1.023),(-.41,1.26),(.36,1.26),(1.31,1.022),(1.86,.716)]
        revolved((0,2.228,1.043),(0,0,1),profile,C,44)
        for a,radius in [(-1.757,.77),(-.374,1.252),(.374,1.251),(1.718,.811)]:
            ring(0,2.228,1.043+a,radius,.058,G if abs(a)>1 else P)
        for j in range(2):
            points=[]
            for i in range(61):
                a=i*.12+pi*j;t=-1.78+3.55*i/60
                for (z1,r1),(z2,r2) in zip(profile,profile[1:]):
                    if z1<=t<=z2:rad=r1+(r2-r1)*(t-z1)/(z2-z1)+.015
                for off in [0,.27]:points.append(v((sin(a+off)*rad,2.228+cos(a+off)*rad,1.043+t)))
            add(points,[(i,i+2,i+3,i+1) for i in range(0,120,2)],P if not j else A,True)
    if k==18:
        group('monitor',(0,3.046,.661))
        for a,r,l,m in [(0,.264,.45,G),(-.572,.177,1.107,P),(-1.204,.231,.368,D),(-1.363,.238,.077,M)]:
            cyl(0,3.046,.661+a,r,l,m,(0,0,1))
        for j in range(5):ring(0,3.046,-.264+j*.116,.181,.023,M)
        group('coach')
        for s in [-1,1]:
            ring(.691*s,1.661,3.149,.438,.073,R)
            cyl(1.137*s,2.584,2.237,.114,.305,M)
            for j in range(4):
                cyl(s*1.448,1.169,.25+j*.329,.071,.053,A if j==0 else G,(1,0,0))
    if k==19:
        for i,s in enumerate([-1,1]):
            x=s*1.375;z=-2.416
            group('brush'+str(i),(x,.31,z))
            cyl(x,.31,z,.626,.185,C, n=32)
            cyl(x,.437,z,.326,.107,P)
            for j in range(24):
                a=tau*j/24
                box(x+.577*cos(a),.159,z+.577*sin(a),.409,.236,.102,D if j%3 else G,.036,-a+.327,'Z')
    if k==20:
        group('drum',(0,.706,-1.219))
        cyl(0,.706,-1.219,.708,2.115,'silver',(1,0,0),48)
        for s in [-1,1]:
            cyl(s*1.077,.706,-1.219,.589,.105,P,(1,0,0),32)
            ring(s*1.134,.706,-1.219,.508,.035,C,(1,0,0))
            cyl(s*1.136,.706,-1.219,.239,.088,G,(1,0,0))
            for j in range(8):bolt(s*1.145,.706+.392*cos(j*pi/4),-1.219+.392*sin(j*pi/4),s,.065)
    if k==21:
        group('blade',(0,1.166,-2.429))
        for j in range(-3,4):
            a=j*.162
            box(0,1.166+1.259*sin(a),-2.429+1.251*(cos(a)-1),3.472,.244,.19,P,.062,-a)
        box(0,.496,-2.619,3.53,.173,.263,G)
        for s in [-1,1]:
            box(s*1.682,1.166,-2.604,.149,1.438,.624,P)
        for j in range(12):cyl((j-5.5)*.271,.492,-2.763,.042,.059,M,(0,0,1),8)
    if k==22:
        for i,s in enumerate([-1,1]):
            x=s*.138;y=1.55;z=3.78
            group('jaw'+str(i),(x,y,z))
            box(x+s*.349,y-.187,z,.923,.222,.372,P,.081,-s*.414,'Y')
            for j in [-1,1]:
                box(x+s*.672,y-.69,z+.246*j,.157,.778,.179,G,.067)
                box(x+s*.492,y-1.032,z+.246*j,.54,.162,.179,D,.047,s*.239,'Y')
                cyl(x+s*.648,y-.351,z+.301*j,.093,.167,M,(0,0,1))
    if k==23:
        y=.078;z=3.445
        group('bit',(0,y,z))
        cyl(0,y+1.194,z,.143,2.388,D)
        points=[];fs=[]
        for i in range(181):
            a=i*tau*3/180
            for radius,off in [(.131,0),(.448,0),(.448,.061),(.131,.061)]:
                points.append(v((radius*cos(a),y+.061+i*.0115+off,z+radius*sin(a))))
            if i:
                for j in range(4):
                    h=4*i+j;b=4*i+(j+1)%4;fs.append((h-4,b-4,b,h))
        fs.extend([(0,3,2,1),(720,721,722,723)])
        add(points,fs,'silver',True)
    if k==24:
        group('crusher',(0,2.592,3.029))
        box(0,2.592,3.029,1.82,.348,.542,G,.108)
        for j in range(11):
            box((j-5)*.153,2.6,3.303,.083,.277,.069,A,.028,-.234,'Y')
        group('coach')
        for s in [-1,1]:
            for j in range(3):
                stripe(1.41*s,2.694,.233+j*.716,.058,.074,.615)
            ring(s*1.413,1.739,1.975,.328,.045,C,(1,0,0))
            for j in range(3):
                a=j*tau/3
                box(s*1.418,1.739+.16*cos(a),1.975+.16*sin(a),.056,.078,.227,C,.016,a+.433)

def assemble():
    objects={}
    mats={label:material(label,c) for label,c in dict(palette,**{P:tones[k]}).items()}
    for name,(pos,parent,verts,fs,idx,smooth,slots) in parts.items():
        if not verts:continue
        mesh=bpy.data.meshes.new(name+'Model')
        mesh.from_pydata(verts,[],fs)
        mesh.update()
        for m in slots:mesh.materials.append(mats[m])
        for poly,i,s in zip(mesh.polygons,idx,smooth):
            poly.material_index=i
            poly.use_smooth=s
        obj=bpy.data.objects.new(name,mesh)
        bpy.context.collection.objects.link(obj)
        if parent:obj.parent=objects[parent]
        obj.location=pos-(parts[parent][0] if parent else Vector())
        objects[name]=obj
        # A local UV atlas per moving component. Weight face normals after charting.
        bpy.context.view_layer.objects.active=obj
        obj.select_set(True)
        bpy.ops.object.mode_set(mode='EDIT')
        bpy.ops.mesh.select_all(action='SELECT')
        bpy.ops.mesh.normals_make_consistent(inside=False)
        bpy.ops.uv.smart_project(angle_limit=math.radians(64),island_margin=.002,scale_to_bounds=True)
        bpy.ops.object.mode_set(mode='OBJECT')
        obj.select_set(False)
        mod=obj.modifiers.new('Panel normals','WEIGHTED_NORMAL')
        mod.weight=44
        mod.keep_sharp=True
        bpy.ops.object.modifier_apply(modifier=mod.name)
        if any(len(p.vertices)>4 for p in mesh.polygons):
            mod=obj.modifiers.new('Export triangles','TRIANGULATE')
            mod.min_vertices=5
            bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.context.view_layer.update()
    bpy.context.preferences.filepaths.save_version=0
    return objects

def finish():
    objects=assemble()
    bpy.ops.export_scene.gltf(filepath=str(out/(names[k]+'.glb')),export_format='GLB',export_yup=True,export_normals=True,export_texcoords=True,export_tangents=True,export_materials='EXPORT',export_extras=False)
    dress_blend(objects)
    bpy.ops.wm.save_as_mainfile(filepath=str(edit/(names[k]+'.blend')))
    print('FLEET_READY',names[k],len(objects),flush=True)

for script in ['industrial.py','fleet_details.py']:
    path=root/'tools'/script
    exec(compile(path.read_text(encoding='utf8'),str(path),'exec'))

cubes={}
if __name__=='__main__':
    ids=list(map(int,sys.argv[sys.argv.index('--')+1:])) if '--' in sys.argv else []
    for k in ids or range(26):
        if k==1:continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        parts={}
        Wd,length,_,_,_,seat,height,_=data[k]
        group('coach')
        if k==3:forklift()
        elif k==4:excavator()
        elif k in [9,10,12]:light()
        elif k in [8,11,14,15,20,21]:machinery()
        else:road()
        tools()
        detail_pass()
        finish()
