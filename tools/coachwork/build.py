"""Blender 4.5 background rebuild, starting at the unmodified 2.0 GLBs.

Read the previous rig rather than replacing it with a flattened export. Each
triangle belongs to a single existing joint. There are no new physics bodies.
See docs/fleet.md for commands and the source revision.
"""
import sys
import ast
import struct
import argparse
import json
import re
import copy
from pathlib import Path
from collections import defaultdict
import numpy as np

HERE=Path(__file__).resolve().parent
ROOT=HERE.parents[1]
sys.path[:0]=[str(HERE),str(HERE.parent/'mainstreet'),str(HERE.parent)]
from shapes import *
import finishes
from verify_models import audit, EXPECTED
from finish_fleet import vertices, CODECS, WIDTH
from running import wheel
from coach import coachwork, remap
from equipment import equip

ROAD=(0,2,5,6,7,13,16,17,18,19,22,23,24,25)
source=(ROOT/'jobs'/'vehicle_art.gd').read_text(encoding='utf8')
DATA=ast.literal_eval(source.split('const DATA := ')[1].split('const CREAM')[0])
DATA.append([2.82,5.18,0,0,0,-1.18,.82,2])

def read_glb(path):
    raw=path.read_bytes()
    n=struct.unpack_from('<I',raw,12)[0]
    return json.loads(raw[20:20+n]),raw[28+n:]

def normalize(a):
    return a/np.maximum(np.linalg.norm(a,axis=1,keepdims=True),1e-9)

class Vehicle:
    def __init__(self,src,k,samples):
        self.k=k
        self.name=EXPECTED[k]
        self.w,self.l,_,_,_,self.z,self.h,_=DATA[k]
        self.road=k in ROAD
        self.d=1.34 if k==25 else 1.515 if k in (0,7) else 1.785
        self.wind=self.z-self.d*.5
        self.main='body' if k==1 else 'coach'
        self.paint='paint_teal' if k==1 else PAINTED
        self.samples=samples
        old,self.raw=read_glb(src)
        assert not any(m['name']==ALLOY for m in old['materials']), 'Start with v2.0.0 GLBs'
        self.old=old
        self.doc=copy.deepcopy(old)
        self.buf=bytearray()
        self.doc.update(buffers=[{'byteLength':0}],accessors=[],bufferViews=[],meshes=[])
        self.nodes={n['name']:n for n in self.doc['nodes']}
        self.parents={self.doc['nodes'][i]['name']:n['name'] for n in self.nodes.values() for i in n.get('children',[])}
        self.additions={}
        self.cleared=set()
        self.dropped=defaultdict(set)
        self.wheel_keys={}
        self.mats={m['name']:i for i,m in enumerate(self.doc['materials'])}
        for mat in self.doc['materials']:
            finishes.setup(mat,mat['name'])
        for image in self.doc.get('images',[]):
            oldview=old['bufferViews'][image['bufferView']]
            offset=oldview.get('byteOffset',0)
            image['bufferView']=self.view(self.raw[offset:offset+oldview['byteLength']])
        self.doc.setdefault('asset',{})['generator']='Catch hunny / Coachwork  ·  Blender 4.5'
        self.doc['asset']['extras']={'coachwork':1}
        self.pos={n:self.world(n) for n in self.nodes}
        self.stats=[0,0]

    def world(self,n):
        pos=Vector((0,0,0))
        while n:
            node=self.nodes[n]
            assert not node.get('rotation') and not node.get('scale') and not node.get('matrix'), n
            pos+=Vector(node.get('translation',(0,0,0)))
            n=self.parents.get(n)
        return pos

    def add(self,part=None,replace=False):
        part=part or self.main
        assert 'mesh' in self.nodes[part], (self.name,part)
        if replace:self.cleared.add(part)
        if part not in self.additions:self.additions[part]=Part(part,self.name,'vehicles')
        return self.additions[part]

    def prims(self,name):
        node=self.old['nodes'][self.index[name]]
        return self.old['meshes'][node['mesh']]['primitives']

    def edges(self,name,material=None):
        for face in self.prims(name):
            if material and self.old['materials'][face['material']]['name']!=material:continue
            a=self.old['accessors'][face['attributes']['POSITION']]
            return Vector(a['min']),Vector(a['max'])
        raise KeyError(name)

    def view(self,data,target=None):
        i=len(self.doc['bufferViews'])
        a={'buffer':0,'byteOffset':len(self.buf),'byteLength':len(data)}
        if target:a['target']=target
        self.doc['bufferViews'].append(a)
        self.buf.extend(data)
        self.buf.extend(b'\0'*(-len(data)%4))
        return i

    def attr(self,values,kind,codec=5126):
        arr=np.asarray(values,dtype=CODECS[codec]).reshape(-1,WIDTH[kind])
        assert np.isfinite(arr).all() and len(arr)
        buf=self.view(arr.tobytes(),34963 if kind=='SCALAR' else 34962)
        desc=dict(bufferView=buf,count=len(arr),type=kind,componentType=codec)
        if kind=='VEC3':
            desc.update(min=arr.min(axis=0).tolist(),max=arr.max(axis=0).tolist())
        if codec==5121:desc['normalized']=True
        self.doc['accessors'].append(desc)
        return len(self.doc['accessors'])-1

    def material(self,key):
        if key in self.mats:return self.mats[key]
        assert key in finishes.MATERIALS,key
        m={'name':key,'doubleSided':False}
        finishes.setup(m,key)
        p=m['pbrMetallicRoughness']
        for channel,payload in finishes.maps(key).items():
            tex=self.doc.setdefault('textures',[])
            images=self.doc.setdefault('images',[])
            slot={'index':len(tex)}
            if channel=='normalTexture':m[channel]=slot
            else:p[channel]=slot
            if channel=='metallicRoughnessTexture':p['roughnessFactor']=1.
            tex.append({'source':len(images)})
            images.append({'mimeType':'image/png','bufferView':self.view(payload),'name':key+'_'+channel})
        if key in ('signal','porcelain','machined'):
            m['extensions']={'KHR_materials_clearcoat':dict(clearcoatFactor=.52,clearcoatRoughnessFactor=.207)}
        self.mats[key]=len(self.doc['materials'])
        self.doc['materials'].append(m)
        return self.mats[key]

    def old_mesh(self,name,batches):
        if name in self.cleared:return
        def raw(i):return vertices(self.raw,self.old,i)
        for p in self.prims(name):
            mat=self.old['materials'][p['material']]['name']
            if mat in self.dropped[name]:continue
            attr=p['attributes']
            pos=raw(attr['POSITION']).copy()
            normal=raw(attr['NORMAL']).copy()
            uv=raw(attr['TEXCOORD_0'])
            tangent=raw(attr['TANGENT']) if 'TANGENT' in attr else None
            color=np.ones((len(pos),4),dtype=np.float32)
            if 'COLOR_0' in attr:
                a=raw(attr['COLOR_0'])
                color=a.astype(np.float32)/(np.iinfo(a.dtype).max if a.dtype.kind=='u' else 1.)
            ind=raw(p['indices']).reshape(-1,3).astype(np.int32)
            if mat!='handle_hunnymart':
                ind=remap(self,name,mat,pos,normal,color,ind)
                if not len(ind): continue
            keep,ids=np.unique(ind.ravel(),return_inverse=True)
            batches[mat].append((pos[keep],normal[keep],uv[keep],color[keep],
                                tangent[keep] if tangent is not None else None,ids.reshape(-1,3)))

    def added(self,name,batches):
        m=self.additions.get(name)
        if m is None:return
        assert m.xyz,(self.name,name,'empty')
        xyz=np.asarray(m.xyz,dtype=np.float32)
        norm=normalize(np.asarray(m.norm,dtype=np.float32))
        colors=np.array(m.clr,dtype=np.float32)
        colors=np.where(colors<=.04045,colors/12.92,((colors+.055)/1.055)**2.4)
        colors=np.column_stack((colors,np.ones(len(colors))))
        grouped=defaultdict(list)
        for tier in m.faces:
            for face in tier:
                mat=m.uv[face[0]][0]
                grouped[mat].append(face)
        for key,faces in grouped.items():
            key=MAT_ALIASES.get(key,key)
            if key==PAINTED:key=self.paint
            vert,ids,uv,tangent=finishes.planar(xyz,norm,key,faces)
            batches[key].append((xyz[vert],norm[vert],uv,colors[vert],tangent,ids))

    def shade(self,name,packed):
        # Only geometry in the same rigid piece contributes to creases.
        # E.g. a tilted bucket must not bake a fixed shadow into the boom.
        if not self.samples or name in self.wheel_keys:return
        hidden=('glass','handle_hunnymart','lamp_red','lamp_lens','reflector')
        points,faces=[],[]
        for key,(xyz,ns,uv,color,tan,ids) in packed.items():
            if key in hidden:continue
            faces.extend((ids+len(points)).tolist())
            points.extend(xyz.tolist())
        if not faces:return
        bvh=BVHTree.FromPolygons(points,faces,all_triangles=True)
        rays=[circle(j*2.39996)*sqrt((j+.5)/self.samples)+Y*sqrt(1-(j+.5)/self.samples)
              for j in range(self.samples)]
        memo={}
        for key,(xyz,ns,uv,color,tan,ids) in packed.items():
            if key in hidden:continue
            ao=[]
            for p,n in zip(xyz.tolist(),ns.tolist()):
                sig=tuple(p+n)
                if sig not in memo:
                    u=Vector(n).normalized()
                    v=Vector(p)+u*.003
                    q=Y.rotation_difference(u)
                    s=0.
                    for d in rays:
                        dis=bvh.ray_cast(v,q@d,.473)[3]
                        if dis is not None:s+=(1.-dis/.473)**1.43
                    memo[sig]=s/self.samples
                ao.append(memo[sig])
            factor=1.-np.array(ao)*(.37 if key in (ALLOY,SHEET,STRIP,PATINA) else .55)
            color[:,:3]*=factor[:,None]**1.57

    @staticmethod
    def bevel_normals(ps,ns,uv,colors,tan,ids):
        # Some very thin bevels on the original tracked machinery have a
        # correct closed winding but averaged vertex normals facing into the
        # part. Split just those corners. No changes to topology, UV or pose.
        a,b,c=ids.T
        area=np.cross(ps[b]-ps[a],ps[c]-ps[a])
        lens=np.linalg.norm(area,axis=1)
        assert np.all(lens>1e-11), 'collapsed face'
        face=area/lens[:,None]
        back=((ns[a]+ns[b]+ns[c])*face).sum(axis=1)<-1e-5
        if not back.any():return ps,ns,uv,colors,tan,ids
        indices=ids[back].ravel()
        normal=np.repeat(face[back],3,axis=0)
        ids[back]=np.arange(len(indices)).reshape(-1,3)+len(ps)
        if tan is not None:
            new=tan[indices].copy()
            t=new[:,:3]
            t-=normal*(t*normal).sum(axis=1)[:,None]
            rare=np.linalg.norm(t,axis=1)<1e-6
            base=np.eye(3)[np.argmin(abs(normal[rare]),axis=1)]
            t[rare]=np.cross(normal[rare],base)
            new[:,:3]=normalize(t)
            tan=np.vstack([tan,new])
        return (np.vstack([ps,ps[indices]]),np.vstack([ns,normal]),np.vstack([uv,uv[indices]]),
                np.vstack([colors,colors[indices]]),tan,ids)

    def mesh(self,name,mesh_id):
        batches=defaultdict(list)
        self.old_mesh(name,batches)
        self.added(name,batches)
        packed={}
        for key,pieces in batches.items():
            xyz,ns,uv,col,tan,ids=zip(*pieces)
            offsets=np.cumsum([0]+[len(v) for v in xyz])
            tris=np.vstack([face+offsets[i] for i,face in enumerate(ids)])
            packed[key]=self.bevel_normals(np.vstack(xyz),normalize(np.vstack(ns)),np.vstack(uv),np.vstack(col),
                        None if any(t is None for t in tan) else np.vstack(tan),tris)
        assert packed,(name,'missing mesh')
        if self.paint in packed:
            packed={self.paint:packed[self.paint],**packed}
        self.shade(name,packed)
        out=[]
        for mat,(ps,ns,uv,col,tan,ids) in packed.items():
            assert len(ps)>0 and len(ids) and np.isfinite(col).all()
            if mat in finishes.MATERIALS and 'normalTexture' in finishes.maps(mat):
                a,b,c=ids.T
                u=uv.astype(np.float32)
                ab,ac=u[b]-u[a],u[c]-u[a]
                assert np.all(abs(ab[:,0]*ac[:,1]-ab[:,1]*ac[:,0])>1e-11),(name,mat,'flat UV')
            attr=dict(POSITION=self.attr(ps,'VEC3'),NORMAL=self.attr(ns,'VEC3'),
                      TEXCOORD_0=self.attr(uv,'VEC2'))
            # Store the normalized height on each pane for the shaded strip.
            # UV0 remains unchanged for creator-supplied liveries.
            if mat=='glass':
                y=(ps[:,1]-ps[:,1].min())/max(float(np.ptp(ps[:,1])),.001)
                attr['TEXCOORD_1']=self.attr(np.column_stack([y*0,y]),'VEC2')
            if tan is not None:attr['TANGENT']=self.attr(tan,'VEC4')
            if np.min(col)<.999:
                attr['COLOR_0']=self.attr(finishes.u8(col*255),'VEC4',5121)
            codec=5123 if len(ps)<65535 else 5125
            face=dict(material=self.material(mat),attributes=attr,indices=self.attr(ids,'SCALAR',codec))
            self.stats[0]+=len(ids)
            self.stats[1]+=1
            out.append(face)
        new=self.doc['meshes']
        new.append({'name':self.old['meshes'][mesh_id]['name']+'_'+name,'primitives':out})
        return len(new)-1

    def build(self):
        self.index={n['name']:i for i,n in enumerate(self.old['nodes'])}
        cache={}
        for name,node in self.nodes.items():
            if re.fullmatch(r'(wheel_|axle|front)\d+',name):
                low,high=self.edges(name,'tire_rubber' if self.k==1 else 'rubber')
                side=0 if abs(self.pos[name].x)<.02 else 1 if self.pos[name].x>0 else -1
                radius=round(node['translation'][1],4)
                width=round(high.x-low.x,4)
                signature=('wheel',radius,width,side)
                self.wheel_keys[name]=signature
                if signature not in cache:
                    wheel(self.add(name,True),self.k,radius,width,side)
                    cache[signature]=name
        coachwork(self)
        equip(self)
        done={}
        for name,node in self.nodes.items():
            if 'mesh' not in node: continue
            mesh_id=node['mesh']
            signature=self.wheel_keys.get(name,('part',mesh_id,name if name in self.additions else ''))
            if signature not in done:done[signature]=self.mesh(name,mesh_id)
            node['mesh']=done[signature]
        extensions=self.doc.setdefault('extensionsUsed',[])
        if 'KHR_materials_clearcoat' not in extensions:extensions.append('KHR_materials_clearcoat')
        self.doc['buffers'][0]['byteLength']=len(self.buf)

    def export(self,dest):
        for a,b in zip(self.old['nodes'],self.doc['nodes']):
            assert {k:v for k,v in a.items() if k!='mesh'}=={k:v for k,v in b.items() if k!='mesh'}
        packet=json.dumps(self.doc,ensure_ascii=False,separators=(',',':')).encode('utf8')
        packet+=b' '*(-len(packet)%4)
        raw=(struct.pack('<4sIII4s',b'glTF',2,28+len(packet)+len(self.buf),len(packet),b'JSON')
              +packet+struct.pack('<I4s',len(self.buf),b'BIN\0')+self.buf)
        dest.parent.mkdir(parents=True,exist_ok=True)
        dest.write_bytes(raw)
        audit(dest)
        print(f'{self.name:9} {self.stats[0]:6} triangles / {self.stats[1]:3} surfaces / {len(raw):8} bytes  OK',flush=True)

# Aliases for shapes that use the shared Blender primitive library's defaults.
MAT_ALIASES={float(PAINT):ALLOY,float(STEEL):ALLOY,float(BRASS):ALLOY,float(RUBBER):SEAM,float(WOOD):BED}

class Fixtures(Vehicle):
    def __init__(self,samples):
        from fittings import hardware
        self.additions=hardware()
        self.wheel_keys={}
        self.samples=samples
        self.paint=PAINTED
        self.name='fittings'
        self.stats=[0,0]
        self.buf=bytearray()
        self.mats={}
        self.cleared=set(self.additions)
        nodes=[{'name':name,'mesh':i} for i,name in enumerate(self.additions)]
        self.old={'nodes':nodes,'meshes':[{'name':n['name']} for n in nodes]}
        self.doc=dict(asset={'version':'2.0','generator':'Catch hunny / Hydraulic fittings'},
                      nodes=nodes,meshes=[],buffers=[{}],accessors=[],bufferViews=[],materials=[],
                      extensionsUsed=['KHR_materials_clearcoat'],scene=0,scenes=[{'nodes':list(range(len(nodes)))}])
        for i,key in enumerate(self.additions):self.mesh(key,i)
        self.doc['buffers'][0]['byteLength']=len(self.buf)

def main():
    p=argparse.ArgumentParser()
    p.add_argument('--source',required=True,type=Path)
    p.add_argument('--out',required=True,type=Path)
    p.add_argument('--samples',type=int,default=12)
    p.add_argument('ids',type=int,nargs='*')
    a=p.parse_args(sys.argv[sys.argv.index('--')+1:])
    assert a.source.resolve()!=a.out.resolve()
    if not a.ids or any(k in (3,4,5,13,14,15,16,17,21,22,23,24) for k in a.ids):
        Fixtures(a.samples).export(a.out/'fittings.glb')
    for k in a.ids or range(len(EXPECTED)):
        name=EXPECTED[k]+'.glb'
        rel=Path(name) if k==1 else Path('fleet')/name
        v=Vehicle(a.source/rel,k,a.samples)
        v.build()
        v.export(a.out/rel)
if __name__=='__main__':main()
