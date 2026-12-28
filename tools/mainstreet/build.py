"""Regenerate the editable Honey Valley collection and the game's GLB packs.

blender --background --factory-startup --python-exit-code 1 --python tools/mainstreet/build.py -- --blend D:/Art/HoneyValley.blend
Use --only houses --refresh to update an existing collection and catalogue together.
"""
import sys
import argparse
from pathlib import Path
import json
import struct
import hashlib
import bpy
import numpy as np
from mathutils import Vector
from math import ceil, sqrt

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(HERE))


class Library:
    """glTF 2, one material/primitive per model, continuous triangle tiers.

    The extra metadata is optional in other apps. Blender and glTF viewers
    show all fine geometry. The runtime can take progressively shorter
    prefixes of the same index stream without retaining a second scene.
    """
    def __init__(self, group):
        self.group = group
        self.data = bytearray()
        self.doc = dict(asset={'version':'2.0','generator':'Catch hunny / mainstreet 1'},
                        scene=0, scenes=[dict(nodes=[],name=group)], nodes=[], meshes=[],
                        materials=[dict(name='Orchard',doubleSided=True,
                            pbrMetallicRoughness={'metallicFactor':0,'roughnessFactor':.73})],
                        bufferViews=[], accessors=[])
        self.entries = []

    def accessor(self, values, kind, index=False, bounds=False):
        arr = np.array(values,dtype='<u4' if index else '<f4')
        assert np.isfinite(arr).all()
        chunk = arr.tobytes()
        k = len(self.doc['bufferViews'])
        self.doc['bufferViews'].append(dict(buffer=0, byteOffset=len(self.data),
                  byteLength=len(chunk),target=34963 if index else 34962))
        self.data += chunk
        info = dict(bufferView=k,componentType=5125 if index else 5126,
                    count=arr.size if index else len(arr),type=kind)
        if bounds:
            info['min'] = arr.min(axis=0).tolist()
            info['max'] = arr.max(axis=0).tolist()
        self.doc['accessors'].append(info)
        return k

    def insert(self, obj):
        doc = self.doc
        faces = obj.faces[0]+obj.faces[1]+obj.faces[2]
        # Small accessories may be composed only of near/mid tier geometry.
        far = len(obj.faces[0])
        middle = far+len(obj.faces[1])
        key = obj.key
        i = len(self.entries)
        xyz = np.asarray(obj.xyz, dtype='<f4')
        idx = np.asarray(faces,dtype='<u4')
        assert idx.max()<len(xyz)
        a,b,c = xyz[idx[:,0]],xyz[idx[:,1]],xyz[idx[:,2]]
        area2 = np.linalg.norm(np.cross(b-a,c-a),axis=1)
        assert area2.min()>1e-10, (key,'collapsed triangle',faces[area2.argmin()])
        cols = np.ones((len(obj.clr),4),dtype='<f4')
        cols[:,:3] = obj.clr
        attr = dict(POSITION=self.accessor(xyz,'VEC3',bounds=True),
                    NORMAL=self.accessor(obj.norm,'VEC3'),
                    COLOR_0=self.accessor(cols,'VEC4'),
                    TEXCOORD_0=self.accessor(obj.uv,'VEC2'))
        if obj.panes:
            coords = np.zeros((len(xyz),2),dtype='<f4')
            for index,uv in obj.panes.items(): coords[index]=uv
            attr['TEXCOORD_1']=self.accessor(coords,'VEC2')
        prim = dict(material=0, attributes=attr,indices=self.accessor(faces,'SCALAR',True))
        meta = dict(label=obj.label,category=self.group, distant=3*far, middle=3*middle)
        doc['meshes'].append(dict(name=key,primitives=[prim],extras=meta))
        # Regular shelf layout in standalone 3D viewers. The runtime supplies
        # exact world transforms at the same local origins as the source.
        gap = 12 if self.group in ('houses','trees','public','lanes','shore','commons','avenue','fair') else 5.
        doc['nodes'].append(dict(name=key,mesh=i,translation=[gap*(i%5),0,gap*(i//5)]))
        doc['scenes'][0]['nodes'].append(i)
        sig = hashlib.sha256(xyz.tobytes()+idx.tobytes()).hexdigest()
        self.entries.append(dict(key=key, label=obj.label,group=self.group,
                    vertices=len(obj.xyz),triangles=len(faces),mid=middle,far=far,
                    extent=[round(float(x),4) for x in xyz.max(axis=0)-xyz.min(axis=0)],
                    shape=sig))

    def finish(self, file):
        self.doc['buffers'] = [dict(byteLength=len(self.data))]
        body = json.dumps(self.doc,ensure_ascii=False,separators=(',',':')).encode('utf8')
        body += b' '*((-len(body))%4)
        content = struct.pack('<4sIII4s',b'glTF',2,28+len(body)+len(self.data),len(body),b'JSON')
        content += body+struct.pack('<I4s',len(self.data),b'BIN\0')+self.data
        if not file.exists() or file.read_bytes()!=content:
            tmp = file.with_suffix('.tmp')
            tmp.write_bytes(content)
            tmp.replace(file)
        print('PACK',file.name,len(self.entries),sum(x['triangles'] for x in self.entries),
              'tris',len(content),'bytes',flush=True)


def editable(obj, parent, slot, material):
    me = bpy.data.meshes.new(obj.key)
    v = [(p.x,-p.z,p.y) for p in obj.xyz]
    me.from_pydata(v,[],obj.faces[0]+obj.faces[1]+obj.faces[2])
    me.update()
    me.polygons.foreach_set('use_smooth',np.ones(len(me.polygons),dtype=bool))
    me.normals_split_custom_set_from_vertices([(p.x,-p.z,p.y) for p in obj.norm])
    attr = me.color_attributes.new(name='Orchard',type='FLOAT_COLOR',domain='POINT')
    col = np.ones((len(v),4),dtype=np.float32)
    col[:,:3] = obj.clr
    attr.data.foreach_set('color',col.ravel())
    if obj.panes:
        coords = np.zeros((len(v),2),dtype=np.float32)
        for index,(u,t) in obj.panes.items(): coords[index]=(u,1.-t)
        window = me.uv_layers.new(name='Window')
        window.data.foreach_set('uv',coords[[loop.vertex_index for loop in me.loops]].ravel())
    if any(tag[1] for tag in obj.uv):
        phase = me.attributes.new(name='surface_parameter',type='FLOAT',domain='POINT')
        phase.data.foreach_set('value',np.array([k[1] for k in obj.uv],dtype=np.float32))
    variants = me.attributes.new(name='surface',type='INT',domain='POINT')
    variants.data.foreach_set('value',np.array([int(k[0]) for k in obj.uv],dtype=np.int32))
    if obj.group in ("moving","homestead","outfits"):
        tint = me.attributes.new(name="paint_mask",type="INT",domain="POINT")
        tint.data.foreach_set("value",np.array([2 if v<-.104 else int(v<-.08) for _,v in obj.uv],dtype=np.int32))
    tiers = me.attributes.new(name='tier',type='INT',domain='FACE')
    tiers.data.foreach_set('value',np.repeat(np.arange(3,dtype=np.int32),[len(t) for t in obj.faces]))
    ob = bpy.data.objects.new(obj.key,me)
    ob['title'] = obj.label
    ob['collection'] = obj.group
    ob.location = slot
    me.materials.append(material)
    parent.objects.link(ob)


def main():
    opts = argparse.ArgumentParser()
    opts.add_argument('--only',nargs='+')
    opts.add_argument('--blend',type=Path)
    opts.add_argument('--refresh',action='store_true',
                      help='Update the rebuilt groups inside an existing complete catalogue')
    opts.add_argument('--ao',type=int,
                      help='Override the original bake settings (14 samples for traffic, 12 elsewhere)')
    opts.add_argument('--out',type=Path,default=ROOT/'assets'/'village')
    args = opts.parse_args(sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [])
    standalone = args.only in (["moving"],["homestead"],["outfits"],["neighbours"],["living"])
    if standalone and args.out.resolve()==(ROOT/"assets"/"village").resolve():
        args.out = ROOT/"assets"/args.only[0]
    args.out.mkdir(parents=True,exist_ok=True)
    if args.blend:
        if not bpy.app.background:
            raise RuntimeError('Create an editable library in a new background process')
        bpy.ops.wm.read_factory_settings(use_empty=True)
        mat = bpy.data.materials.new('Orchard')
        mat.use_nodes = True
        nodes = mat.node_tree.nodes
        rgb = nodes.new('ShaderNodeVertexColor')
        rgb.layer_name = 'Orchard'
        rgb.location = (-540,160)
        mat.node_tree.links.new(rgb.outputs['Color'],nodes.get('Principled BSDF').inputs['Base Color'])
    names,shapes,rows = set(),set(),[]
    pending = []
    y = 0.
    for cat in (args.only or ('houses','trees','garden','public','merchants','workshop','lanes','shore','commons','avenue','fair','traffic')):
        lib = Library(cat)
        if args.blend:
            parent = bpy.data.collections.new(cat)
            bpy.context.scene.collection.children.link(parent)
        gap = 12 if cat in ('houses','trees','public','lanes','shore','commons','avenue','fair') else 5.
        if cat in ('workshop','lanes'): gap = 16.
        if cat=='merchants': gap = 7.
        if cat=='homestead': gap = 10.
        if cat=='outfits': gap = 1.65
        samples = args.ao if args.ao is not None else (14 if cat=='traffic' else 12)
        for k,model in enumerate(__import__(cat).models()):
            assert model.group==cat and model.key not in names,model.key
            names.add(model.key)
            model.bake(samples)
            lib.insert(model)
            row = lib.entries[-1]
            if cat=='outfits': row['ink'] = model.ink
            assert row['shape'] not in shapes,model.key
            shapes.add(row['shape'])
            rows.append(row)
            if args.blend:
                base = row["extent"][1]*.5 if cat=="moving" else 0
                if cat=="homestead": base = -min(p[1] for p in model.xyz)
                editable(model,parent,(gap*(k%8),y-gap*(k//8),base),mat)
        if args.refresh and args.only and not standalone:
            pending.append(lib)
        else:
            lib.finish(args.out/(cat+'.glb'))
        y -= gap*ceil(len(lib.entries)/8)+8.
    # A separate traffic preview needs the six new rows for review.
    # Never replace the complete village catalogue with the six-row subset.
    traffic_preview = args.only==['traffic'] and args.out.resolve()!=(ROOT/'assets'/'village').resolve()
    if args.refresh and args.only and not standalone:
        current = json.loads((args.out/'catalog.json').read_text('utf8'))['models']
        replaced={row['key']:row for row in rows}
        if set(replaced)!={row['key'] for row in current if row['group'] in args.only}:
            raise ValueError('Mesh list changed. Run the full village build to regenerate the catalogue.')
        rows=[replaced.get(row['key'],row) for row in current]
        if len({r['shape'] for r in rows})!=len(rows):
            raise ValueError('Duplicate geometry across village collections')
        for lib in pending:
            lib.finish(args.out/(lib.group+'.glb'))
    if not args.only or standalone or traffic_preview or args.refresh:
        manifest = {'format':1,'count':len(rows),'models':rows}
        (args.out/'catalog.json').write_text(json.dumps(manifest,indent=2,ensure_ascii=False)+'\n',
                                             encoding='utf8',newline='\n')
    if args.blend:
        for area in bpy.context.screen.areas if bpy.context.screen else ():
            if area.type=='VIEW_3D':
                view = area.spaces.active
                view.shading.color_type = 'VERTEX'
                view.shading.light = 'STUDIO'
                if args.only==["outfits"]:
                    view.region_3d.view_distance = 10.
                    view.region_3d.view_location = (5.8,-4.,.25)
                    continue
                if args.only==["homestead"]:
                    view.region_3d.view_distance = 58.
                    view.region_3d.view_location = (35,-16,1.6)
                    continue
                view.region_3d.view_distance = 31. if args.only==["moving"] else 38.
                view.region_3d.view_location = (17,-5,.7) if args.only==["moving"] else (25,-8,1.6)
                view.clip_end = 2000.
        args.blend.parent.mkdir(parents=True,exist_ok=True)
        bpy.ops.wm.save_as_mainfile(filepath=str(args.blend.resolve()),compress=True)
    print('DONE',len(rows),'unique shapes',sum(r['triangles'] for r in rows),'triangles')


if __name__=='__main__':
    main()
