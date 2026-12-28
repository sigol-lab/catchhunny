"""Make editable Blender copies of the game parts, with embedded images.
Run separately from build.py so Blender also validates the glTF round trip.
The editor files are not required by Godot.
"""
from pathlib import Path
from math import pi, tau, sin, cos
from mathutils import Vector
import argparse
import bpy
import json
import sys

TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS))
from verify_models import EXPECTED


def editor_copy(source, folder, k):
    name = EXPECTED[k] if k < len(EXPECTED) else 'fittings'
    src = source / ('' if name in ('pickup', 'fittings') else 'fleet') / (name+'.glb')
    raw = src.read_bytes()
    doc = json.loads(raw[20:20+int.from_bytes(raw[12:16], 'little')])
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if 'FINISHED' not in bpy.ops.import_scene.gltf(filepath=str(src.resolve()), merge_vertices=False,
                                                    import_pack_images=True, import_shading='NORMALS'):
        raise RuntimeError(src)
    objects = {obj.name:obj for obj in bpy.context.scene.objects}
    missing = set(n['name'] for n in doc['nodes']) - set(objects)
    assert not missing, (name, missing)
    if k in (4, 21):
        # Use the existing game's display pose and linked track shoes.
        ns = dict(pi=pi,tau=tau,sin=sin,cos=cos,bpy=bpy,k=k,palette={},
                  v=lambda p:Vector((p[0],-p[2],p[1])))
        src_py = TOOLS/'industrial.py'
        exec(compile(src_py.read_text(encoding='utf8'), str(src_py), 'exec'), ns)
        for ob in objects.values():
            ob.rotation_mode = 'XYZ'
        ns['dress_blend'](objects)
    if name == 'crane':
        objects['boom'].rotation_mode = 'XYZ'
        objects['boom'].rotation_euler = (.68,0,pi)
    if name == 'fittings':
        for j, obj in enumerate(objects.values()):
            obj.location += Vector((4.*(j%5),-6.*(j//5),0.))
            obj['preview_layout'] = True
    for img in bpy.data.images:
        if img.source=='FILE' and img.has_data and not img.packed_file:
            img.pack()
        if img.packed_file:
            img.filepath_raw = '//embedded/' + bpy.path.clean_name(img.name) + '.png'
    # glTF textures can share an image. All images must be self contained.
    assert all(img.source!='FILE' or img.packed_file for img in bpy.data.images)
    text = bpy.data.texts.new('Catch hunny')
    text.write('Catch hunny   /   '+name+'\n\n')
    text.write('This is a modelling copy. Original GLB pivots and the Blender build scripts are in the game project.\n')
    text.write('View in Material Preview for vertex shading, paint and tiled maps.\n')
    text.write('The game adds equipment, lamps and the articulated pistons at runtime. See fittings.blend.\n')
    if k in (4,21):
        text.write('The editor shows a complete linked track. The game builds this from shoe0 and shoe1.\n')
    if name=='fittings':
        text.write('Parts are spread out for inspection. Their game offsets are relative to the local object origin.\n')
    bpy.context.view_layer.update()
    vertices=[o.matrix_world @ Vector(p) for o in bpy.context.scene.objects if o.type=='MESH' for p in o.bound_box]
    lo=Vector([min(p[a] for p in vertices) for a in range(3)])
    hi=Vector([max(p[a] for p in vertices) for a in range(3)])
    bpy.ops.object.select_all(action='DESELECT')
    for area in bpy.context.screen.areas if bpy.context.screen else ():
        if area.type!='VIEW_3D':
            continue
        v = area.spaces.active
        v.shading.type='MATERIAL'
        v.overlay.show_extras=False
        v.overlay.show_relationship_lines=False
        v.region_3d.view_location=(hi+lo)/2
        v.region_3d.view_distance=max(2.4,(hi-lo).length*1.05)
        v.region_3d.view_rotation=Vector((.81,-1.,-.53)).to_track_quat('-Z','Y')
        v.clip_start=.01
        v.clip_end=1000
    dst = folder/(name+'.blend')
    bpy.context.preferences.filepaths.save_version=0
    assert 'FINISHED' in bpy.ops.wm.save_as_mainfile(filepath=str(dst.resolve()),compress=True)
    print('EDITABLE', name, len(objects), 'nodes',len(bpy.data.images),'packed images',flush=True)


def main():
    p=argparse.ArgumentParser()
    p.add_argument('--source', type=Path, default=TOOLS.parent/'assets'/'vehicles')
    p.add_argument('--out', type=Path, required=True)
    p.add_argument('ids', type=int, nargs='*')
    a=p.parse_args(sys.argv[sys.argv.index('--')+1:])
    assert bpy.app.background
    a.out.mkdir(exist_ok=True, parents=True)
    for k in a.ids or list(range(len(EXPECTED)+1)):
        editor_copy(a.source, a.out, k)


if __name__=='__main__':
    main()
