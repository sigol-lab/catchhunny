"""Blender background finishing pass for the released fleet GLBs.

Build from unmodified models into an empty destination. All previous GLB
buffer views (including the graphic printed on the shopping cart handle),
UVs, material names and pivots are kept byte-for-byte. Never bake lighting
from a neighbouring articulated part into a door, arm or tire.
"""
from pathlib import Path
import struct
import json
import argparse
import re
import sys
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0,str(Path(__file__).resolve().parent))
sys.path.insert(0,str(ROOT/'tools'))
from verify_models import audit, EXPECTED
from mesh import *

CODECS = {5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}
WIDTH = {'VEC2':2,'VEC3':3,'VEC4':4,'SCALAR':1}
DENIM, ZINC, RIM, DUST = '292d39','b3bfcc','ece4d1','505b60'


def vertices(data,doc,index):
    a = doc['accessors'][index]
    buf = doc['bufferViews'][a['bufferView']]
    c = WIDTH[a['type']]
    dtype = np.dtype(CODECS[a['componentType']])
    assert buf.get('byteStride',c*dtype.itemsize)==c*dtype.itemsize
    offset = a.get('byteOffset',0)+buf.get('byteOffset',0)
    return np.frombuffer(data,dtype,count=a['count']*c,offset=offset).reshape(-1,c)


def wheel(m,lo,hi,x,kind):
    # Chevron blocks conform to the actual tire cylinders in wheel-local
    # space. They turn with the axles and leave the animated steering intact.
    r = min(hi.y-lo.y,hi.z-lo.z)/2
    w = (hi.x-lo.x)*.5
    if r<.1 or abs(lo.y+hi.y)>.02 or w>.61:
        return
    heavy = kind in ('tractor','loader','roller','mower','fork')
    count = 32 if heavy else 26 if r>.26 else 18
    if kind!='pickup':
        for j in range(count):
            a = j*tau/count
            for s in (-1,1):
                with m.at(O,rx(a)):
                    # Crown tapers by 1.5% at 68% of half-width.
                    p = (s*w*.419,r*.994,0)
                    m.box(p,(w*.716,.025*r,.091*r),('444754' if j%2 else '393e4a'),
                          0,RUBBER,rot(s*.207 if heavy else s*.117))
    for s in ((-1,1) if abs(x)<.016 else (1,) if x>0 else (-1,)):
        q = s*w
        m.ring((q,0,0),r*.697,r*.009,DUST,RUBBER,rz(pi/2),30,wire=4)
        # Raised rubber markings in four small arcs, independent of hub bolts.
        for j in range(24):
            if j%6==5: continue
            with m.at(O,rx(j*tau/24.)):
                m.box((q*1.008,r*.732,0),(r*.017,r*.057,r*.084),'667078',0,RUBBER)
        if kind!='pickup':
            m.ring((s*(w*1.04+.062),0,0),r*.165,r*.019,ZINC,STEEL,rz(pi/2),20,wire=5)
            # Valve and polished edge bead.
            m.rod((q*1.009,r*.473,0),(s*(w+.045),r*.473,0),r*.028,DENIM,RUBBER,7)
            m.ring((q*1.045,0,0),r*.594,r*.012,ZINC,STEEL,rz(pi/2),26,wire=4)


def optics(m,p,lo,hi,back):
    sign = 1 if back else -1
    sx,sy = (hi.x-lo.x)*.5,(hi.y-lo.y)*.5
    if min(sx,sy)<.036: return
    with m.at(Vector(p)+Vector(((lo.x+hi.x)/2,(lo.y+hi.y)/2,hi.z if back else lo.z))):
        color = 'b92f25' if back else 'dfebdf'
        if .81<sx/sy<1.19:
            r = min(sx,sy)
            m.ring(Z*(.002*sign),r*.924,r*.049,'912b29' if back else ZINC,STEEL,rx(pi/2),24,wire=5)
            for i in range(-3,4):
                y = i*.206*r
                width = sqrt((r*.809)**2-y*y)
                m.rod((-width,y,sign*.005),(width,y,sign*.005),r*.027,color,STEEL,5)
            m.ring(Z*(.008*sign),r*.537,r*.027,'ff9b55' if back else 'a4becb',STEEL,rx(pi/2),20,wire=4)
        else:
            for i in (-1,0,1):
                m.box((0,sy*i*.426,sign*.004),(sx*1.61,sy*.084,.012),color,0,STEEL)


def panel_detail(m,lo,hi,side):
    h,l = hi.y-lo.y,hi.z-lo.z
    if l<.746 or h<.42: return
    x = (hi.x+.0045 if side>0 else lo.x-.0045)
    y = lo.y+h*.626
    z = lo.z+l*.387
    with m.at((x,y,z)):
        # Thin shield and embossed wings below the window belt.
        m.cyl(O,.108,.014,RIM,STEEL,rz(pi/2),6)
        m.cyl((side*.009,0,0),.084,.012,'b77231',BRASS,rz(pi/2),6)
        m.cyl((side*.017,0,0),.052,.009,'ffd47c',BRASS,rz(pi/2),6)
        for sign in (-1,1):
            for j in range(2):
                m.box((0,.014-.038*j,sign*(.163-.016*j)),(.013,.023,.146-.034*j),ZINC,.004,STEEL)
    for j in (-1,1):
        m.cyl((x,lo.y+.103,lo.z+l*.5+j*(l*.39)),.014,.014,ZINC,STEEL,rz(pi/2),7)


def equipment(m,key,kind):
    if key=='mast' and kind=='fork':
        # The chain return guides stay on the fixed uprights.
        for s in (-1,1):
            x = s*.548
            m.tube([(x,.168,.09),(x,2.73,.091),(x,2.848,0),(x,2.739,-.109),(x,.25,-.11)],
                   .019,DENIM,RUBBER,n=7)
            m.cyl((x,2.752,-.009),.087,.094,IRON,STEEL,rz(pi/2),12)
            for j in range(16):
                m.box((x,.451+j*.135,.091),(.061,.059,.049),ZINC,.006,STEEL)
    if key.startswith('rail') and kind=='ladder':
        w = [.582,.497,.409][int(key[-1])]
        for s in (-1,1):
            m.rod((s*w,.029,.126),(s*w,.029,3.746),.022,BRONZE,BRASS,7)
            for k in range(9):
                m.cyl((s*w,-.003,.189+k*.447),.032,.049,IRON,STEEL,rz(pi/2),8)
    if kind=='digger' and key in ('boom','stick'):
        # Side service plate, reflective chevrons and fasteners.
        boom = key=='boom'
        edge = .226 if boom else .176
        for s in (-1,1):
            for j in range(4):
                m.box((s*edge,.129 if boom else .023,-1.725-.11*j),(.025,.23,.056),
                      IVORY if j%2==0 else DENIM,.004,STEEL,rx(.41))
            m.ring((s*edge,0,0),.13,.012,BRONZE,BRASS,rz(pi/2),14,wire=5)
    if kind in ('digger','dozer') and key in ('shoe0','shoe1'):
        for s in (-1,1):
            m.cyl((.221*s,.059,0),.023,.02,ZINC,STEEL,n=6)
    if kind=='boat' and key=='coach':
        for s in (-1,1):
            # Kept inside the deck outline. The rope follows the gunwale.
            m.lathe((s*1.093,.704,.981),[(0,.057),(.146,.036),(.167,.076)],ZINC,STEEL,n=10)
            m.rod((s*1.093,.853,.836),(s*1.093,.853,1.123),.027,ZINC,STEEL)
            for k in range(4):
                m.ring((s*1.093,.736+.02*k,.981),.08,.012,CREAM,WOOD,n=16,wire=4)

def model_ao(doc,data,primitives,directions):
    items=[]
    verts, tris = [], []
    for prim in primitives:
        attr = prim['attributes']
        name = doc['materials'][prim['material']]['name']
        ps = vertices(data,doc,attr['POSITION'])
        ns = vertices(data,doc,attr['NORMAL'])
        inds = vertices(data,doc,prim['indices']).reshape(-1,3)
        if name in ('glass','handle_hunnymart','lamp_lens','lamp_red','reflector') or 'COLOR_0' in attr:
            continue
        tris.extend((inds.astype(np.int32)+len(verts)).tolist())
        verts.extend(ps.tolist())
        items.append((prim,ps,ns,name))
    if not items: return
    bvh = BVHTree.FromPolygons(verts,tris,all_triangles=True)
    memo={}
    for prim,ps,ns,name in items:
        bias = .31 if name in ('enamel','paint_teal','vanilla','canopy_cream','chrome') else .41
        rgba = np.full((len(ps),4),255,dtype='u1')
        for i,(v,n) in enumerate(zip(ps.tolist(),ns.tolist())):
            k = tuple(v+n)
            if k not in memo:
                ray = Vector(n).normalized()
                point = Vector(v)+ray*.0023
                tilt = Y.rotation_difference(ray)
                shade = .0
                for d in directions:
                    distance = bvh.ray_cast(point,tilt@d,.386)[3]
                    if distance is not None: shade += (1.-distance/.386)**1.73
                memo[k] = shade/len(directions)
            factor = 1.-bias*memo[k]
            rgba[i,:3] = [round(255*factor**2.31),round(255*factor**2.18),round(255*factor**1.94)]
        yield prim,rgba

class Coatwork:
    def __init__(self,source):
        self.source = source
        self.kind = source.stem
        raw = source.read_bytes()
        length = struct.unpack_from('<I',raw,12)[0]
        self.doc = json.loads(raw[20:20+length])
        self.buffer = bytearray(raw[28+length:])
        self.base = len(self.buffer)
        self.trims = {}
        self.glass = self.ao = self.added = 0
        assert not any(p['name']=='OrchardTrim' for p in self.doc['materials']), 'Use the unbaked sources'

    def attr(self,values,kind,codec=5126,index=False):
        arr = np.asarray(values,dtype=CODECS[codec]).reshape(-1,WIDTH[kind])
        assert np.isfinite(arr).all()
        chunk = arr.tobytes()
        i = len(self.doc['bufferViews'])
        buf = dict(buffer=0,byteOffset=len(self.buffer),byteLength=len(chunk),
                   target=34963 if index else 34962)
        self.doc['bufferViews'].append(buf)
        self.buffer.extend(chunk)
        self.buffer.extend(bytes(-len(self.buffer)%4))
        a = dict(bufferView=i,count=len(arr),type=kind,componentType=codec)
        if kind=='VEC3':
            a.update(min=arr.min(axis=0).tolist(),max=arr.max(axis=0).tolist())
        if codec==5121: a['normalized']=True
        self.doc['accessors'].append(a)
        return len(self.doc['accessors'])-1

    def details(self):
        doc = self.doc
        parents = {ch:i for i,n in enumerate(doc['nodes']) for ch in n.get('children',[])}
        roots = {n['name']:n for n in doc['nodes'] if 'mesh' in n}
        main = roots.get('coach',roots.get('body'))
        for i,node in enumerate(doc['nodes']):
            if 'mesh' not in node: continue
            key = node['name']
            meshid = node['mesh']
            prims = doc['meshes'][meshid]['primitives']
            def base(index):
                return doc['materials'][prims[index]['material']]['name']
            def bounds(j):
                a = doc['accessors'][prims[j]['attributes']['POSITION']]
                return Vector(a['min']),Vector(a['max'])
            def trim(k):
                if k not in self.trims: self.trims[k]=Model('Precision','금속 장식','vehicles')
                return self.trims[k]
            loc = Vector(node.get('translation',(0,0,0)))
            if re.fullmatch('(wheel_|axle|front)[0-9]+',key):
                j = next((n for n in range(len(prims)) if base(n) in ('rubber','tire_rubber')),None)
                if j is not None and meshid not in self.trims:
                    wheel(trim(meshid),*bounds(j),loc.x,self.kind)
            elif key.startswith(('light','stop','headlamp_','taillamp_')):
                parent = doc['nodes'][parents[i]] if i in parents else main
                if 'mesh' in parent and 'rotation' not in node:
                    optics(trim(parent['mesh']),loc,*bounds(0),key.startswith(('stop','taillamp')))
            elif key.startswith('door') and base(0) in ('enamel','paint_teal'):
                panel_detail(trim(meshid),*bounds(0),1 if loc.x>0 else -1)
            elif key=='tailgate' and self.kind=='pickup':
                m = trim(meshid)
                for s in (-1,1):
                    for j in range(3):
                        m.box((s*(.563+j*.11),.249,.065),(.086,.114,.019),
                              'ee6a32' if j%2==0 else IVORY,.006,STEEL,rz(-s*.315))
                m.box((0,.232,.061),(.523,.102,.018),ZINC,.007,STEEL)
                m.cyl((0,.234,.084),.102,.038,GOLD,BRASS,rx(pi/2),6)
            if key=='body' and self.kind=='pickup':
                # Lower intake and fog lamps sit behind the moving bumper line.
                m = trim(meshid)
                m.box((0,.835,-2.442),(1.063,.276,.049),ZINC,.021,STEEL)
                m.box((0,.835,-2.467),(.995,.225,.036),DENIM,.015,RUBBER)
                for j in (-1,1):
                    m.box((0,.835+j*.038,-2.487),(.973,.017,.014),'8b99a5',.004,STEEL)
                for j in (-5,-3,-1,1,3,5):
                    m.box((j*.082,.835,-2.486),(.018,.206,.011),'424859',.003,STEEL)
                m.box((0,.608,-2.426),(1.826,.062,.084),DENIM,.018,RUBBER)
                for s in (-1,1):
                    x = .771*s
                    m.cyl((x,.848,-2.45),.121,.068,IRON,STEEL,rx(pi/2),18,rim=.019)
                    m.cyl((x,.848,-2.483),.083,.032,'ffb859',BRASS,rx(pi/2),18,rim=.011)
                    m.ring((x,.848,-2.488),.095,.012,ZINC,STEEL,rx(pi/2),18,wire=5)
                    for j in (-1,1):
                        m.rod((x-.065,.848+j*.021,-2.5),(x+.065,.848+j*.021,-2.5),.005,'ffeeb2',BRASS,5)
                    m.cyl((s*.596,.835,-2.443),.017,.027,ZINC,STEEL,rx(pi/2),6)
            if key in ('mast','rail0','rail1','rail2','boom','stick','shoe0','shoe1','coach'):
                equipment(trim(meshid),key,self.kind)

    def write(self,dest,samples):
        doc = self.doc
        directions = []
        for i in range(samples):
            r = sqrt((i+.5)/samples)
            directions.append(circle(i*2.399963)*r+Y*sqrt(1.-r*r))
        for mat in doc['materials']:
            pbr = mat.get('pbrMetallicRoughness',{})
            name = mat['name']
            if name in ('glass',):
                pbr.update(metallicFactor=.087,roughnessFactor=.154)
                self.glass += 1
            if name in ('enamel','paint_teal','hub_paint','canopy_cream','rim_cream'):
                pbr.update(metallicFactor=.245,roughnessFactor=.228 if name!='canopy_cream' else .311)
                mat.setdefault('extensions',{})['KHR_materials_clearcoat'] = dict(clearcoatFactor=.57,
                    clearcoatRoughnessFactor=.176)
                used = doc.setdefault('extensionsUsed',[])
                if 'KHR_materials_clearcoat' not in used: used.append('KHR_materials_clearcoat')
            if name in ('tire_rubber','rubber','tread'): pbr['roughnessFactor']=.765
            if name in ('chrome','nickel','silver'): pbr.update(metallicFactor=.78,roughnessFactor=.205)
        self.details()
        original = bytes(self.buffer)
        for mesh in doc['meshes']:
            # Copy the source once. New colour accessors always point beyond it.
            for primitive,rgba in model_ao(doc,original,mesh['primitives'],directions):
                primitive['attributes']['COLOR_0'] = self.attr(rgba,'VEC4',5121)
                self.ao += len(rgba)
        slot = len(doc['materials'])
        doc['materials'].append(dict(name='OrchardTrim',doubleSided=True,
            pbrMetallicRoughness=dict(metallicFactor=.365,roughnessFactor=.396)))
        for meshid,m in self.trims.items():
            if not m.xyz: continue
            faces = m.faces[0]+m.faces[1]+m.faces[2]
            assert len(m.xyz)<65535
            # Planar projections only on added machined detail. Imported UVs
            # on wheels, enamel panels, seat fabric etc. are never replaced.
            uv = [[(p.x+p.z*.39)*.537,(p.y+p.z*.841)*.537] for p in m.xyz]
            col = [[round(linear(v)*255) for v in color]+[255] for color in m.clr]
            attr = dict(POSITION=self.attr(m.xyz,'VEC3'),NORMAL=self.attr(m.norm,'VEC3'),
                TEXCOORD_0=self.attr(uv,'VEC2'),COLOR_0=self.attr(col,'VEC4',5121))
            doc['meshes'][meshid]['primitives'].append(dict(attributes=attr,
                indices=self.attr(faces,'SCALAR',5123,True),material=slot))
            self.added += len(faces)
        doc['buffers'][0]['byteLength'] = len(self.buffer)
        packet = json.dumps(doc,separators=(',',':')).encode('utf8')
        packet += b' '*(-len(packet)%4)
        raw = (struct.pack('<4sIII4s',b'glTF',2,28+len(packet)+len(self.buffer),len(packet),b'JSON')
               +packet+struct.pack('<I4s',len(self.buffer),b'BIN\0')+self.buffer)
        assert self.buffer[:self.base]==original and self.added and self.ao
        dest.parent.mkdir(parents=True,exist_ok=True)
        dest.write_bytes(raw)
        audit(dest)
        print(self.kind,'AO',self.ao,'detail',self.added,'tris, original',self.base,'bytes OK', flush=True)


def main():
    args = argparse.ArgumentParser()
    args.add_argument('--source',type=Path,required=True,help='Original vehicle directory')
    args.add_argument('--out',type=Path,required=True)
    args.add_argument('--samples',type=int,default=16)
    args.add_argument('--only',nargs='+')
    opt = args.parse_args(sys.argv[sys.argv.index('--')+1:])
    assert opt.source.resolve()!=opt.out.resolve() and opt.samples>0
    for name in opt.only or EXPECTED:
        path = Path('pickup.glb') if name=='pickup' else Path('fleet',name+'.glb')
        Coatwork(opt.source/path).write(opt.out/path,opt.samples)
    print('PASS fleet detailing', len(opt.only or EXPECTED))


if __name__=='__main__':
    main()
