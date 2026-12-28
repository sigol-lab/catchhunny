"""Body panels and fittings. Dimensions in metres. +Y up, grille toward -Z.
All details go onto a moving part's existing mesh, in that part's local space.
"""
from mesh import *

PAINTED = 'enamel'
ALLOY = 'machined'
SEAM = 'seam'
TIRE = 'radial'
STRIP = 'signal'
BED = 'oak'
MESH = 'perforation'
STEP = 'checker'
UPHOLSTERY = 'grain'
LENS = 'prism'
SHEET = 'brushed'
BONE = 'porcelain'
PATINA = 'working_edge'
RUB = '20242a'
INK = '101a23'
SEAL = '18212a'
GUN = '46515b'
ASH = '94a1ac'
POLISH = 'd3d9dc'
TOFFEE = 'd29b54'
WARM = 'ffedcd'
SUNSET = 'f99d29'
ICE = 'dcf2fb'
SIGNAL = 'e33524'
AB = rx(pi/2)
SIDE = rz(-pi/2)
S = (-1,1)

class Part(Model):
    def vert(self,p,normal,color,mat,index=0.):
        self.xyz.append(self.point(p))
        self.norm.append(self.frame @ Vector(normal).normalized())
        self.clr.append(rgb(color))
        self.uv.append((mat,index))
        return len(self.xyz)-1

def clamp(x):
    return min(1.,max(0.,x))

def turn(vectors, p, angle):
    return [Vector(p)+rot(angle)@Vector(v) for v in vectors]

def rounded_rect(w,d,r,q=5):
    """CCW as seen from below. Each fillet has a smooth, analytic normal."""
    r=min(w*.494,d*.494,r)
    for x,z,corner in ((1,1,0),(-1,1,1),(-1,-1,2),(1,-1,3)):
        for i in range(q+1):
            theta=pi*.5*(corner+i/q)
            u,v=cos(theta),sin(theta)
            yield Vector((x*(w*.5-r)+r*u,0,z*(d*.5-r)+r*v)),Vector((u,0,v))

def press(m,p,profile,c,mat=ALLOY,angle=0,q=5,cap=True):
    """Stamp a panel through a stack of changing sections (y, width, depth,
    radius, [z offset, tint]). Can also be rotated for bezels and bumpers."""
    with m.at(p,angle):
        prev=None
        for j,row in enumerate(profile):
            h,w,d,r=row[:4]
            lower,upper=profile[max(0,j-1)],profile[min(len(profile)-1,j+1)]
            dz=lambda sec:sec[4] if len(sec)>4 else 0.
            cc= row[5] if len(row)>5 else c
            points=list(rounded_rect(w,d,r,q))
            ring=[]
            for v,n in points:
                incline=((lower[1]-upper[1])*.5*abs(n.x)+(lower[2]-upper[2])*.5*abs(n.z)
                         +(dz(lower)-dz(upper))*n.z)/max(.00001,upper[0]-lower[0])
                pos=v+Vector((0,h,dz(row)))
                ring.append(m.vert(pos,n+Y*incline,cc,mat))
            if prev:
                for i in range(len(ring)):
                    m.face([prev[i-1],ring[i-1],ring[i],prev[i]])
            if cap and j in (0,len(profile)-1):
                m.face([m.vert(v+Vector((0,h,dz(row))),Y*(1 if j else -1),cc,mat) for v,_ in points])
            prev=ring

def plaque(m,p,w,h,t,r,c,mat=ALLOY,angle=AB,q=4):
    b=min(t*.38,min(w,h)*.105,r*.39)
    press(m,p,[(-t/2,w-b*2,h-b*2,r-b),(-t/2+b,w,h,r),(t/2-b,w,h,r),(t/2,w-b*2,h-b*2,r-b)],c,mat,angle,q)

def gasket(m,p,w,h,r,t,c=INK,mat=SEAM,angle=AB,n=4):
    pts=[v for v,_ in rounded_rect(w,h,r,n)]
    m.tube(turn(pts,p,angle),t,c,mat,6,closed=True)

def lip(m,p,r,wire,c,mat=ALLOY,angle=AB,n=32):
    m.ring(p,r,wire,c,mat,angle,n,wire=5)

def bolt(m,p,r,angle=SIDE,c=POLISH):
    m.cyl(p,r,r*.78,c,ALLOY,angle,6)

def fins(m,p,width,height,rows,angle=0):
    with m.at(p,angle):
        plaque(m,O,width,height,.029,.024,INK,MESH)
        for j in range(rows):
            y=(j-(rows-1)*.5)*height/(rows+.5)
            m.box((0,y,.017),(width*.932,height*.36/rows,.034),GUN,.004,ALLOY,rx(.36))
        gasket(m,(0,0,.013),width,height,.034,.009,ASH,ALLOY)

# Purpose drawn condensed stroke alphabet. It stays readable on little plates
# without a font, an external logo or a texture per vehicle.
GLYPHS = {
 '0':'01365420','1':'275 46','2':'0132456','3':'013654 23','4':'023 16','5':'1023654','6':'10245632',
 '7':'016','8':'01365420 23','9':'631023 654','A':'4016 23','B':'4013654 23','C':'102456',
 'D':'4013654','E':'102456 23','F':'1024 23','G':'10245632','H':'04 16 23','I':'01 75 46',
 'J':'01654','K':'04 12 26','L':'0456','M':'40816','N':'4061','O':'01365420',
 'P':'40132','R':'40132 86','S':'1023654','T':'01 75','U':'04561','V':'051','W':'04861',
 'X':'06 14','Y':'081 85','Z':'0146','-':'23','/':'41',' ':''
}
def lettering(m,p,text,h,c=WARM,mat=ALLOY,angle=0,weight=.108,spacing=.827):
    # +Z faces camera, +X reads to the right. Rotate through pi on the nose.
    t=h*weight
    with m.at(p,angle):
        for k,ch in enumerate(text):
            x=(k-(len(text)-1)*.5)*h*spacing
            pts=[Vector((x+j*.271*h,i*.49*h,0.)) for j,i in
                 [(-1,1),(1,1),(-1,0),(1,0),(-1,-1),(0,-1),(1,-1),(0,1),(0,0)]]
            for line in GLYPHS[ch].split():
                for a,b in zip(line,line[1:]):
                    A,B=pts[int(a)],pts[int(b)]
                    d=B-A
                    # Flat raised decal strokes, single-face for small lettering.
                    v=d.normalized()*t*.47
                    u=Vector((-v.y,v.x,0))
                    m.sheet([A-v-u,B+v-u,B+v+u,A-v+u],c,mat,normal=Z)

def plate(m,p,k,front=False,width=.51):
    with m.at(p,pi if front else 0):
        a=width/.51
        plaque(m,O,width,.156*a,.024,.023,SEAL,SEAM)
        plaque(m,(0,0,.016),.481*a,.127*a,.013,.013,'eee7c9',ALLOY,q=2)
        m.box((-.209*a,0,.024),(.048*a,.124*a,.005),'22567b',0,STRIP)
        lettering(m,(.026*a,0,.025),'CH-%03d'%(107+k),.079*a,INK,SEAM,weight=.127)
        for s in S: bolt(m,(s*.158*a,.045*a,.024),.006*a,AB,ASH)

def marker(m,p,angle=0,c=SUNSET,width=.164):
    with m.at(p,angle):
        m.box(O,(width+.016,.068,.034),SEAL,.015,SEAM)
        m.box((0,0,.018),(width,.048,.021),c,.009,STRIP)
        for s in (-1,0,1):
            m.box((width*.292*s,.009,.029),(.166*width,.014,.006),'ffe4a7',0,STRIP)

def chevrons(m,p,width,height,n,angle=0,colors=(WARM,SIGNAL),slope=.34):
    with m.at(p,angle):
        t=width/n
        for i in range(n):
            x=(i-n*.5)*t
            offset=slope*height*.5
            pts=[(x-offset,-height*.5,0.),(x+t-offset,-height*.5,0.),
                 (x+t+offset,height*.5,0.),(x+offset,height*.5,0.)]
            m.sheet(pts,colors[i%2],STRIP,normal=Z)

def hose(m,path,r=.025,c=RUB,n=8):
    # Corner bends are tangent to the straight runs rather than mitred elbows.
    pts=[Vector(v) for v in path]
    bends=[pts[0]]
    for a,b,d in zip(pts,pts[1:],pts[2:]):
        length=min(.135,(a-b).length*.41,(d-b).length*.41)
        A=b+(a-b).normalized()*length
        B=b+(d-b).normalized()*length
        for i in range(5):
            t=i*.25
            bends.append(A*(1-t)**2+2*t*(1-t)*b+B*t*t)
    bends.append(pts[-1])
    m.tube(bends,r,c,SEAM,n)
    for a,b in ((pts[0],pts[1]),(pts[-1],pts[-2])):
        d=(b-a).normalized()
        m.rod(a,a+d*.071,r*1.34,ASH,ALLOY,8)
        m.rod(a+.014*d,a+.044*d,r*1.62,TOFFEE,ALLOY,6)
