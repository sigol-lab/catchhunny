"""Small, deterministic modelling library. Y up, +Z storefront, dimensions in metres.
Faces in the source and GLB use glTF's CCW winding. Mesh tiers are cumulative.
"""
from contextlib import contextmanager
from functools import lru_cache
from itertools import product
from math import pi, sin, cos, tau, sqrt, atan2, radians
from random import Random

from mathutils import Matrix, Vector, Euler
from mathutils.bvhtree import BVHTree

X, Y, Z = (Vector(p) for p in ((1, 0, 0), (0, 1, 0), (0, 0, 1)))
O = Vector((0, 0, 0))
I = Matrix.Identity(3)
# Primary surface type. UV0 is reserved for these two scalar material controls.
PAINT, WOOD, BRASS, GLASS, ROOF, WALL, LEAF, LAMP, STEEL, STONE, RUBBER, FLOWER, FABRIC, DARK_GLASS, WATER, BODY = range(16)
# Village-only finishes. The four consecutive room IDs select one atlas column.
LOUNGE, POST, SERVICE, NURSERY, TRUNK, CANOPY, NEEDLE, BRICK, UPRIGHT, LAP, ZINC, SKYLIGHT, FLAGSTONE = range(16,29)
CREAM, IVORY, NAVY, HONEY = 'fff0cb', 'fff7de', '274055', 'efaa42'
RUST, BERRY, PINK, JADE, TEAL = 'c75838', 'be4143', 'ef9491', '508a72', '277c79'
BARK, TIMBER, OAK, WALNUT = '684234', 'bc7d50', 'daa365', '704534'
BRONZE, GOLD, SILVER, IRON = 'af7041', 'f8bf5a', 'b6c6c3', '405361'
LIME, FERN, MOSS, SPRUCE, PINE, LAKE = '98bc46', '60a254', '497949', '326751', '204940', '6fabb6'
JET, WHITE = '24323a', 'fffdf2'

def rot(a=0, axis='Y'):
    if isinstance(a, Matrix):
        return a
    if isinstance(a, (list, tuple)):
        return Euler(a, 'XYZ').to_matrix()
    return Matrix.Rotation(a, 3, axis) if a else I

def rx(a):
    return rot(a, 'X')

def rz(a):
    return rot(a, 'Z')

def circle(t):
    return Vector((cos(t), 0, sin(t)))

def rgb(c):
    return base(c) if isinstance(c, str) else c

@lru_cache(None)
def base(c):
    return tuple(int(c[i:i+2], 16)/255 for i in (0, 2, 4))

def tone(c, value):
    return tuple(min(1., value*x) for x in rgb(c))

def lerp(a, b, t):
    return tuple((1-t)*x+t*y for x,y in zip(rgb(a),rgb(b)))

def linear(x):
    return x/12.92 if x <= .04045 else ((x+.055)/1.055)**2.4

class Model:
    def __init__(self, key, label, group):
        self.key, self.label, self.group = key, label, group
        self.xyz, self.norm, self.clr, self.uv = [], [], [], []
        self.faces = [[],[],[]]
        self.panes = {}
        self.origin, self.frame, self.detail = O, I, 0
        self.rng = Random('honey-' + key)

    @contextmanager
    def at(self, p=O, rot_y=0, lod=0):
        old = self.origin, self.frame, self.detail
        self.origin = self.point(p)
        self.frame = self.frame @ rot(rot_y)
        self.detail = max(lod, self.detail)
        try:
            yield self
        finally:
            self.origin, self.frame, self.detail = old

    def point(self, p):
        return self.origin + self.frame @ Vector(p)

    def vert(self, p, normal, color, mat, index=0.):
        self.xyz.append(self.point(p))
        self.norm.append(self.frame @ Vector(normal).normalized())
        self.clr.append(rgb(color))
        self.uv.append((float(mat),float(index)))
        return len(self.xyz)-1

    def face(self, ids, lod=0):
        a,b,c = ids[:3]
        if (self.xyz[b]-self.xyz[a]).cross(self.xyz[c]-self.xyz[a]).dot(self.norm[a]+self.norm[b]+self.norm[c])<0:
            ids = ids[::-1]
        arr = self.faces[max(lod,self.detail)]
        for i in range(2,len(ids)):
            arr.append((ids[0],ids[i-1],ids[i]))

    def sheet(self, points, c, mat=PAINT, lod=0, normal=None, twist=0.):
        p = [Vector(v) for v in points]
        n = (p[1]-p[0]).cross(p[2]-p[0]).normalized() if normal is None else Vector(normal).normalized()
        self.face([self.vert(v, n, c, mat, twist) for v in p], lod)

    def pane(self, p, w, h, room, lod=0, offset=0., crop=None):
        """A recessed single quad with local room coordinates. Muntins,
        hardware and the sill are real geometry, in front of this plane."""
        assert LOUNGE<=room<=NURSERY
        indices=[]
        with self.at(p):
            for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]:
                k=self.vert((i*w*.5,j*h*.5,0),Z,'335664',room)
                if crop is None:
                    self.panes[k]=(.5+i*min(.37,.106+w*.112)+offset,.5-j*min(.408,.095+h*.136))
                else:
                    u,v,sx,sy=crop
                    self.panes[k]=(u+i*sx,v-j*sy)
                indices.append(k)
        self.face(indices,lod)

    def box(self, p, dims, c, r=.016, mat=PAINT, angle=0, lod=0):
        """Bevel using continuous normals across the fillets, with planar centres."""
        size = Vector(dims)*.5
        r = min(r, min(size)*.86)
        start = len(self.xyz)
        topology, pos = bevel(bool(r))
        with self.at(p, angle, lod):
            for signs, dim, n in pos:
                v = [signs[k]*(size[k]-(0 if k==dim else r)) for k in range(3)]
                self.vert(v,n,c,mat)
            for f in topology:
                self.face([start+i for i in f])

    def lathe(self, p, profile, c, mat=PAINT, angle=0, n=12, lod=0, depth=1., caps=True):
        """Profile consists of (y,radius[,tint]); ascending, with rounded lips."""
        with self.at(p, angle, lod):
            prev = []
            for j,v in enumerate(profile):
                a,b = profile[max(j-1,0)],profile[min(j+1,len(profile)-1)]
                dy, dr = b[0]-a[0], b[1]-a[1]
                ring = []
                for i in range(n):
                    x,z = cos(tau*i/n),sin(tau*i/n)
                    ring.append(self.vert((v[1]*x,v[0],v[1]*z*depth),
                        (x*dy,-dr,z*dy/depth),v[2] if len(v)>2 else c,mat))
                if prev:
                    for i in range(n):
                        self.face([prev[i-1],prev[i],ring[i],ring[i-1]])
                prev = ring
            if caps:
                for k,sign in ((0,-1),(-1,1)):
                    a = profile[k]
                    self.face([self.vert((a[1]*cos(tau*i/n),a[0],depth*a[1]*sin(tau*i/n)),Y*sign,a[2] if len(a)>2 else c,mat)
                               for i in range(n)],lod)

    def cyl(self, p, radius, height, c, mat=PAINT, angle=0, n=12, lod=0, rim=0., top=0.):
        half = height*.5
        rt = top or radius
        rim = min(rim, min(half,rt,radius)*.78)
        profile = [(-half,radius),(half,rt)] if not rim else [
            (-half,radius-rim),(-half+rim,radius),(half-rim,rt),(half,rt-rim)]
        self.lathe(p,profile,c,mat,angle,n,lod)

    def rod(self, a, b, r, c, mat=PAINT, n=8, lod=0, end=0.):
        v = Vector(b)-Vector(a)
        self.cyl(Vector(a)+v*.5,r,v.length,c,mat,Y.rotation_difference(v).to_matrix(),n,lod,top=end)

    def rail(self, a, b, width, depth, c, mat=WOOD, lod=0, r=.012):
        v = Vector(b)-Vector(a)
        self.box(Vector(a)+v*.5,(width,v.length,depth),c,r,mat,Y.rotation_difference(v).to_matrix(),lod)

    def tube(self, path, radius, c, mat=PAINT, n=8, lod=0, closed=False):
        path = [Vector(v) for v in path]
        prev = start = first = None
        for j,p in enumerate(path):
            a = path[j-1] if j or closed else p
            b = path[(j+1)%len(path)] if j+1<len(path) or closed else p
            d = (b-a).normalized()
            right = (d.cross(Z if abs(d.z)<.82 else Y) if start is None else start - d*d.dot(start)).normalized()
            start = right
            up = d.cross(right).normalized()
            ring = []
            for i in range(n):
                axis = right*cos(tau*i/n)+up*sin(tau*i/n)
                r = radius[j] if isinstance(radius,(list,tuple)) else radius
                ring.append(self.vert(p+axis*r,axis,c,mat))
            if first is None:
                first = ring
            else:
                for i in range(n):
                    self.face([prev[i-1],prev[i],ring[i],ring[i-1]],lod)
            prev = ring
        if closed:
            for i in range(n):
                self.face([prev[i-1],prev[i],first[i],first[i-1]],lod)

    def ring(self, p, radius, tube, c, mat=STEEL, angle=0, n=18, lod=0, wire=6):
        with self.at(p, angle, lod):
            self.tube([circle(tau*i/n)*radius for i in range(n)],tube,c,mat,wire,closed=True)

    def egg(self, p, size, c, mat=PAINT, angle=0, n=9, rings=5, lod=0, bumps=0., gradient=.0):
        """Rounded form with a single vertex at each pole, size = radii."""
        with self.at(p, angle, lod):
            sx,sy,sz = size
            prev = [self.vert(-Y*sy,-Y,tone(c,1.-gradient),mat)]
            for j in range(1,rings+1):
                t = pi*(j/rings-.5)
                f = sin(t)
                if j==rings:
                    row = [self.vert(Y*sy,Y,tone(c,1.+gradient*.34),mat)]
                else:
                    row = []
                    for i in range(n):
                        a = tau*i/n
                        x,z = cos(a)*cos(t),sin(a)*cos(t)
                        lump = 1.+bumps*(.6*sin(3*a+j*1.1)+.36*cos(5*a-j*.35))
                        shade = 1.+gradient*(f*.67-.33)+(lump-1.)*.37
                        row.append(self.vert((sx*x*lump,sy*(f+(lump-1.)*.34),sz*z*lump),(x/sx,f/sy,z/sz),tone(c,shade),mat))
                for i in range(n):
                    self.face((prev if j==1 else [prev[i-1],prev[i]])+(row if j==rings else [row[i],row[i-1]]))
                prev = row

    def bead(self, p, r, c, mat=PAINT, lod=1, n=7):
        self.egg(p,(r,r,r),c,mat,n=n,rings=4,lod=lod)

    def bake(self, samples):
        """Contact colour only, actual directional lighting stays dynamic in-game."""
        tri = self.faces[0]+self.faces[1]+self.faces[2]
        assert tri and self.xyz and self.key.isidentifier(), self.key
        if samples:
            bvh = BVHTree.FromPolygons(self.xyz,tri,all_triangles=True)
            # Fixed, stratified cosine-weighted hemisphere, no frame-to-frame noise.
            rays = []
            for i in range(samples):
                r = sqrt((i+.5)/samples)
                rays.append(circle(i*2.39996)*r + Y*sqrt(1.-r*r))
            reach = .5 if self.group in ('houses','trees','public') else .23
        for i,(p,n,c,uv) in enumerate(zip(self.xyz,self.norm,self.clr,self.uv)):
            assert n.length_squared>.92 and n.length_squared<1.1, (self.key,i,p,n)
            k = 1.
            if samples and uv[0] != LAMP:
                q = Y.rotation_difference(n)
                orig = p + n*.0025
                shade = 0.
                for ray in rays:
                    dist = bvh.ray_cast(orig,q@ray,reach)[3]
                    if dist is not None:
                        shade += (1.-dist/reach)**1.5
                k -= (.23 if uv[0] in (LEAF,FLOWER,CANOPY,NEEDLE) else .36)*shade/samples
            if self.group in ('trees','public','houses','garden','merchants'):
                k *= .79+.21*min(1.,max(0.,p.y*3.8))
            self.clr[i] = tuple(linear(min(1.,max(0.,v*k))) for v in c)
        return self

@lru_cache(None)
def bevel(rounding):
    topology, pos = [], []
    lookup = {}
    for a in range(3):
        b,c = (a+1)%3,(a+2)%3
        for sign in (-1,1):
            corners = []
            for u,v in ((-1,-1),(-1,1),(1,1),(1,-1)):
                signs = [0,0,0]
                signs[a],signs[b],signs[c] = sign,u,v
                n = [0,0,0]
                n[a] = sign
                corners.append(len(pos))
                lookup[tuple(signs),a] = len(pos)
                pos.append((signs,a,n))
            topology.append(corners)
    if rounding:
        for signs in product((-1,1),repeat=3):
            topology.append([lookup[signs,k] for k in range(3)])
        for a in range(3):
            b,c = (a+1)%3,(a+2)%3
            for s,t in product((-1,1),repeat=2):
                edge = []
                for u,k in ((-1,b),(-1,c),(1,c),(1,b)):
                    v = [0,0,0]
                    v[a],v[b],v[c] = u,s,t
                    edge.append(lookup[tuple(v),k])
                topology.append(edge)
    return topology, pos
