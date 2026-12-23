"""Blender 4.5 background conversion. Pass original GLB, .blend and runtime GLB after --."""
import sys, math, bpy, bmesh
from mathutils import Vector, Matrix
from pathlib import Path
src, editable, runtime = [str(Path(p).resolve()) for p in sys.argv[sys.argv.index('--')+1:]]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
S=1.16
R=Matrix.Rotation(math.pi/2,4,'Z')
objects={}
def select(o):
    bpy.ops.object.select_all(action='DESELECT')
    bpy.context.view_layer.objects.active=o
    o.select_set(True)
def make(name,mesh):
    o=bpy.data.objects.new(name,mesh)
    bpy.context.scene.collection.objects.link(o)
    objects[name]=o
    return o
def weld(o):
    m=bmesh.new()
    m.from_mesh(o.data)
    bmesh.ops.remove_doubles(m,verts=list(m.verts),dist=0.000001)
    bmesh.ops.recalc_face_normals(m,faces=list(m.faces))
    m.to_mesh(o.data)
    m.free()
for o in list(bpy.context.scene.objects):
    if o.type!='MESH':continue
    mat=R@o.matrix_world
    o.parent=None
    o.matrix_world=Matrix.Identity(4)
    o.data=o.data.copy()
    o.data.transform(mat)
    weld(o)
    objects[o.name]=o
for o in list(bpy.context.scene.objects):
    if o.type=='EMPTY':bpy.data.objects.remove(o,do_unlink=True)
print("source",list(objects))
def part(name,func):
    o=objects.pop(name)
    me=o.data
    bm=bmesh.new()
    bm.from_mesh(me)
    bm.verts.ensure_lookup_table()
    pending=set(bm.verts)
    groups={}
    while pending:
        q=[pending.pop()]
        group=set(q)
        while q:
            for edge in q.pop().link_edges:
                for v in edge.verts:
                    if v in pending:
                        pending.remove(v);group.add(v);q.append(v)
        co=[v.co for v in group]
        x,y,z=[(min(a)+max(a))/2 for a in zip(*co)]
        label=func(x,y,z)
        if label:groups.setdefault(label,set()).update(v.index for v in group)
    bm.free()
    bpy.data.objects.remove(o,do_unlink=True)
    for label,indices in groups.items():
        m=me.copy()
        bm=bmesh.new();bm.from_mesh(m)
        bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.index not in indices],context='VERTS')
        bm.to_mesh(m);bm.free()
        make(label,m)
def lr(x):return '_L' if x<0 else '_R'
for label in ['headlamp','taillamp','reflector']:
    part(label,lambda x,y,z:label+lr(x))
part('chrome',lambda x,y,z:'bumper_rear' if y<0 else 'bumper_front' if z<1.12 else 'grille')
part('smalls',lambda x,y,z:('mirror' if z>1.4 else 'step' if z<.9 else 'handle')+lr(x))
part('trim',lambda x,y,z:'rail' if z>1.5 else 'stripe')
def block(name,center,size,material,rounding=0):
    bpy.ops.mesh.primitive_cube_add(size=1,location=(0,0,0))
    o=bpy.context.object;o.name=name
    o.data.transform(Matrix.Translation(center)@Matrix.Diagonal((*size,1.0)))
    if material:o.data.materials.append(bpy.data.materials[material])
    if rounding:
        mod=o.modifiers.new('soft edges','BEVEL')
        mod.width=rounding;mod.segments=3
        bpy.ops.object.modifier_apply(modifier=mod.name)
    objects[name]=o
    return o
def cut(names,lo,hi):
    b=block('cutter',(Vector(lo)+Vector(hi))*.5,Vector(hi)-Vector(lo),None)
    for name in names:
        o=objects[name];select(o)
        mod=o.modifiers.new('panel opening','BOOLEAN')
        mod.operation='DIFFERENCE';mod.solver='EXACT';mod.object=b
        bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.data.objects.remove(objects.pop('cutter'),do_unlink=True)
def pivot(name,pt,parent=None):
    o=objects[name]
    o.data.transform(Matrix.Translation(-Vector(pt)))
    o.location=pt
    if parent:
        o.parent=objects[parent]
        o.location-=o.parent.location
    return o
def socket(name,loc):
    o=make(name,None)
    o.empty_display_size=.08;o.location=loc
    return o
cut(['body','rail','stripe'],(-.82,-2.3,1.234),(.82,-1.988,1.94))
block('tailgate',(0,-2.055,1.49),(1.624,.09,.505),'paint_teal',.026)
pivot('tailgate',(0,-2.055,1.235))
block('tail_cap',(0,-2.055,1.78),(1.624,.13,.084),'trim_tan',.019)
pivot('tail_cap',(0,-2.055,1.78),'tailgate')
block('tail_latch',(0,-2.115,1.606),(.28,.044,.061),'dark_trim',.017)
pivot('tail_latch',(0,-2.115,1.606),'tailgate')
cut(['body'],(-.748,1.026,1.337),(.748,1.962,1.71))
block('hood',(0,1.494,1.463),(1.485,.916,.074),'paint_teal',.028)
pivot('hood',(0,1.036,1.46))
block('engine',(0,1.48,1.372),(1.38,.823,.067),'liner',.028)
for i in range(5):
    block('fin_'+str(i),(0,1.25+i*.11,1.414),(.85,.055,.021),'chrome',.008)
for label in ['canopy','glass','ws_frame','ws_seal']:
    for v in objects[label].data.vertices:
        v.co.z+=.36*max(0,min(1,(v.co.z-1.51)/.54))
for v in objects['seats'].data.vertices:
    v.co.z-=.174
    v.co.x*=1.14
cut(['cockpit'],(-.77,.15,1.36),(-.11,.639,2.1))
block('instrument',(-.44,.68,1.633),(.56,.142,.215),'dark_trim',.03)
bpy.ops.mesh.primitive_torus_add(major_radius=.184,minor_radius=.023,major_segments=32,minor_segments=10)
steer=bpy.context.object;steer.name='steering'
steer.data.materials.append(bpy.data.materials['dark_trim'])
steer.data.transform(Matrix.Rotation(math.pi/2,4,'X'))
objects['steering']=steer
steer.location=(-.428,.32,1.619)
block('spoke',(-.428,.32,1.619),(.34,.045,.036),'chrome',.014)
pivot('spoke',steer.location,'steering')
block('horn',(-.428,.31,1.619),(.113,.075,.114),'trim_tan',.029)
pivot('horn',steer.location,'steering')
block('column',(-.428,.509,1.619),(.062,.377,.062),'dark_trim',.022)
for side in [-1,1]:
    suffix=lr(side)
    x=.911*side
    cut(['body','stripe'],(min(.78*side,1.09*side),-.414,.816),(max(.78*side,1.09*side),.69,1.55))
    block('pillar'+suffix,(x,.785,1.345),(.094,.193,.36),'paint_teal',.016)
    block('post'+suffix,(x,-.477,1.345),(.094,.12,.36),'paint_teal',.016)
    name='door'+suffix
    block(name,(x,.138,1.169),(.095,1.082,.687),'paint_teal',.027)
    pivot(name,(x,.68,.827))
    block('belt'+suffix,(.963*side,.138,1.07),(.03,1.079,.073),'trim_tan',.012)
    pivot('belt'+suffix,(.963*side,.138,1.07),name)
    for v in objects['handle'+suffix].data.vertices:
        v.co.y-=.68;v.co.z+=.341
    pivot('handle'+suffix,(.963*side,-.24,1.381),name)
    block('window'+suffix,(x,.138,1.969),(.019,1.075,.903),'glass',.007)
    pivot('window'+suffix,(x,.138,1.517),name)
    pivot('mirror'+suffix,(.96*side,.86,1.66))
    socket('seat'+suffix,(.435*side,-.123,1.132))
    socket('exit'+suffix,(1.68*side,0,.04))
socket('pet_seat',(.435,-.08,1.272))
socket('bed',(0,-1.312,1.302))
for i in range(4):
    socket('cargo_'+str(i),((i%2-.5)*.74,-.986-.649*(i//2),1.302))
wheelpaint=bpy.data.materials['paint_teal'].copy()
wheelpaint.name='hub_paint'
for i in range(4):
    w=pivot('wheel_'+str(i),(-.79 if i%2==0 else .79,1.34 if i<2 else -1.34,.55))
    w.data.materials[2]=wheelpaint
    if i:w.data=objects['wheel_0'].data
for label in ['bumper_front','bumper_rear','taillamp_L','taillamp_R','headlamp_L','headlamp_R']:
    o=objects[label];pivot(label,sum((Vector(p) for p in o.bound_box),Vector())/8)
seen=set()
for name,o in objects.items():
    o.location*=S
    if o.type!='MESH' or o.data in seen:continue
    seen.add(o.data)
    o.data.transform(Matrix.Scale(S,4))
    if name.startswith('wheel_'):continue
    select(o)
    if name in ('body','rail','stripe','cockpit'):
        bm=bmesh.new();bm.from_mesh(o.data)
        bmesh.ops.dissolve_limit(bm,angle_limit=0.001,verts=list(bm.verts),edges=list(bm.edges))
        bmesh.ops.triangulate(bm,faces=list(bm.faces),ngon_method='BEAUTY')
        bmesh.ops.dissolve_degenerate(bm,dist=.00001,edges=list(bm.edges))
        bm.to_mesh(o.data);bm.free()
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.uv.smart_project(angle_limit=math.radians(55),island_margin=.002,scale_to_bounds=True)
    if name=='body':
        bpy.ops.uv.select_all(action='SELECT')
        bpy.ops.uv.pack_islands(rotate=True,rotate_method='ANY',margin_method='FRACTION',margin=.0016,shape_method='CONVEX')
    bpy.ops.object.mode_set(mode='OBJECT')
    if name in ('body','canopy','stripe','rail','cockpit','seats'):
        bpy.ops.object.shade_auto_smooth(angle=math.radians(46))
        for mod in list(o.modifiers):bpy.ops.object.modifier_apply(modifier=mod.name)
    if any(len(p.vertices)>4 for p in o.data.polygons):
        mod=o.modifiers.new('export normals','TRIANGULATE')
        mod.min_vertices=5
        bpy.ops.object.modifier_apply(modifier=mod.name)
    print("unwrap",name,len(o.data.polygons))
bpy.ops.object.select_all(action='DESELECT')
for block_data in list(bpy.data.meshes):
    if not block_data.users:bpy.data.meshes.remove(block_data)
sys.path.insert(0,str(Path(__file__).resolve().parent))
from pickup_details import fit
fit(objects)
bpy.context.scene.render.engine='BLENDER_EEVEE_NEXT'
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=editable)
bpy.ops.export_scene.gltf(filepath=runtime,export_format='GLB',export_yup=True,export_extras=False,export_texcoords=True,export_normals=True,export_tangents=True)
