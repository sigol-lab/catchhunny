"""Model four miniature room sets, then photograph the walls and the
objects nearest the window separately. One eight-tile RGBA atlas gives
houses two depths of parallax with no real-time interior draw calls.

blender -b --factory-startup --python-exit-code 1 -P tools/mainstreet/windows.py
"""
import sys
from pathlib import Path
import bpy

HERE = Path(__file__).resolve().parent
sys.path.insert(0,str(HERE))
from mesh import *
from build import editable
from trees import leaf, petals

WOOD_COLS=['995b3e','85462f','763923','a8633f']
SPINES=['203a42','e99a59','f8cc80','537f76','b84738','7e4853','f4d3a6','7a9686']
WALLS=['f8cc92','d39257','60817e','9cbe8e']
PANELS=['507472','4a574f','365061','2a5855']
GLOW='ffbd52'

def light(p,power,shade):
    data=bpy.data.lights.new('Reading light','POINT')
    data.energy=power
    data.color=shade
    data.shadow_soft_size=.265
    obj=bpy.data.objects.new('Reading light',data)
    bpy.context.collection.objects.link(obj)
    obj.location=p

def plant(m,x,y,z,s,hanging=False):
    with m.at((x,y,z)):
        if hanging:
            for i in range(3):
                m.rod(circle(i*tau/3)*.187*s+Y*.15*s,Y*1.466,.012,WALNUT)
        m.lathe(O,[(0,.107*s),(.213*s,.179*s),(.233*s,.191*s),(.251*s,.172*s)],
                m.rng.choice([RUST,CREAM,TEAL,IVORY,TIMBER]),WOOD,n=15)
        m.cyl(Y*.249*s,.145*s,.024*s,WALNUT)
        start=Y*s*.24
        for j in range(13):
            d=circle(j*2.4019)
            length=m.rng.uniform(.271,.68)
            end=start+s*(d*(.251+.153*cos(j))+Y*(length if not hanging else -.119-.04*j))
            mid=start.lerp(end,.37)+Y*s*.138
            m.tube([start,mid,end],[.011*s,.008*s,.003],PINE,n=5)
            for k in [-1,1]:
                t=mid.lerp(end,m.rng.uniform(.15,.69))
                v=t+s*(d*.206+d.cross(Y)*.169*k+Y*m.rng.uniform(-.17,.11))
                leaf(m,t,v,.083*s,m.rng.choice([MOSS,LIME,SPRUCE,FERN]),Z+Y*.36,2)
            if j%5==1 and not hanging:
                petals(m,end,.094*s,m.rng.choice([CREAM,BERRY,GOLD]),Z+Y*.2)

def lamp(m,x,y,z,s):
    with m.at((x,y,z)):
        m.cyl(Y*.57,.011,1.14,NAVY)
        m.cyl(O,.055,.168,BRONZE,n=12)
        m.lathe(O,[(-.344*s,.267*s),(-.31*s,.29*s),(-.065*s,.154*s),(0,.077*s)],GLOW,LAMP,24,caps=False)
        m.ring(-Y*.332*s,.277*s,.021*s,BRONZE,n=24)
        m.bead(-Y*.253*s,.148*s,'fff7ad',LAMP,1,12)

def volumes(m,x,y,z,n):
    for i in range(n):
        w=m.rng.uniform(.049,.11)
        h=m.rng.uniform(.217,.463)
        ink=m.rng.choice(SPINES)
        m.box((x+w*.5,y+h*.5,z),(w-.005,h,.17),ink,.011)
        for ty in (.084,.147,.822):
            m.box((x+w*.5,y+h*ty,z+.087),(w*.901,.009,.01),OAK,.001)
        x+=w

def painting(m,x,y,z,w,h):
    with m.at((x,y,z)):
        m.box(O,(w,h,.051),WALNUT,.013)
        m.box(Z*.031,(w-.061,h-.061,.027),CREAM,.006)
        m.box(Z*.057,(w*.831,h*.815,.021),'7098a1',.006)
        m.cyl((w*.153,h*.123,.066),h*.108,.022,GOLD,PAINT,rx(pi/2),24)
        for j in (0,1):
            base=-h*.401
            px=w*(-.153+.353*j)
            lo=w*(-.412+.223*j)
            hi=w*(.351+.057*j)
            level=.082+j*.018
            m.sheet([(lo,base,level),(px,h*(.217-.229*j),level),(hi,base,level)],
                    SPRUCE if j==0 else FERN,normal=Z)

def set_wall(m,i):
    color=WALLS[i]
    m.box((0,0,-.088),(4.043,4.042,.141),color,0)
    for j in range(22):
        x=(j-10.5)*.191
        m.box((x,-1.147,.027),(.184,1.566,.112),tone(PANELS[i],1.+.054*sin(j)),.012)
        m.box((x,.622,.0),(.011,1.933,.039),tone(color,.872),.002)
    m.box((0,-.346,.119),(4.02,.096,.148),OAK,.023)
    for j in [-1,0,1]:
        m.box((j*1.762,.13,.082),(.144,3.63,.182),WOOD_COLS[i],.013)
    for y in (-1.77,1.282):
        m.box((0,y,.173),(4.01,.152,.237),WALNUT,.03)
    m.box((0,-1.62,.442),(4.018,.14,.826),TIMBER,.02)
    if i==0:
        painting(m,-.55,.525,.03,.744,.595)
        painting(m,.573,.36,.03,.567,.669)
        m.box((-.278,-.783,.364),(2.514,.81,.549),'b3482c',.16)
        m.box((-.24,-.944,.617),(2.364,.331,.641),'df7042',.135)
        for j in (-1,1):
            m.box((j*.616-.24,-.53,.649),(.516,.475,.208),GOLD if j==1 else TEAL,.094,PAINT,rz(-.35*j))
        plant(m,1.18,-.374,.385,1.01)
        plant(m,-1.349,.722,.462,.737,True)
    elif i==1:
        for k in range(4):
            y=-1.044+k*.553
            m.box((0,y,.283),(3.32,.064,.319),WALNUT,.014)
            if k!=2:
                volumes(m,-1.36,y+.035,.284,13)
                volumes(m,.126,y+.035,.284,12)
            else:
                for j in range(4):
                    x=.491*(j-1.5)
                    m.box((x,y+.219,.307),(.468,.362,.348),tone(OAK,.846+.108*cos(j)),.016)
                    m.box((x,y+.198,.486),(.223,.108,.011),IVORY,.002)
                    m.box((x,y+.198,.497),(.127,.021,.012),WALNUT,.002)
    elif i==2:
        m.box((0,.113,.14),(2.75,1.479,.14),'8c633f',.019)
        for j in range(-11,12):
            for k in range(-5,6):
                m.cyl((j*.111,.122+k*.115,.212),.014,.019,WALNUT,PAINT,rx(pi/2),6)
        for j in range(-4,5):
            x=.263*j
            top=.489+.159*cos(3*j)
            m.rod((x,top,.243),(x-.081,top-.501,.31),.031,SILVER)
            m.cyl((x-.081,top-.46,.311),.059,.29,FERN if j%2 else RUST)
            if j%2:
                m.ring((x,top,.233),.088,.031,SILVER,angle=rx(pi/2))
            else:
                m.box((x,top,.29),(.297,.113,.089),IRON,.016)
        m.box((0,-.558,.326),(3.1,.11,.502),TIMBER,.025)
        m.box((0,-1.11,.274),(2.77,.943,.438),NAVY,.033)
        for k in range(4):
            m.box((0,-.72-k*.205,.508),(2.653,.189,.061),RUST,.015)
            m.box((0,-.69-k*.205,.558),(1.746,.031,.035),SILVER,.01)
    else:
        for k in range(10):
            m.box(((k-4.5)*.314,.256,.214),(.027,2.188,.056),SPRUCE,.006)
        for k in range(2):
            y=-.993+.841*k
            m.box((0,y,.396),(3.614,.069,.437),OAK,.015)
            for j in range(5):
                plant(m,(j-2)*.624,y+.035,.431,m.rng.uniform(.633,1.241))
        for x in (-.718,.846): plant(m,x,.896,.546,.658,True)
    lamp(m,-.071 if i!=1 else .09,1.129,.953,1.12 if i!=3 else .818)
    light((-6.+4*i,-.963,2.467),98.,(1.,.584,.281))

def set_front(m,i):
    x=-.483 if i%2 else .635
    if i==0:
        m.box((-.34,-.61,0),(1.01,.092,.623),OAK,.061)
        m.cyl((-.34,-1.016,0),.076,.801,TIMBER)
        m.lathe((-.524,-.577,0),[(0,.071),(.079,.116),(.164,.092),(.206,.061),(.277,.043)],TEAL)
        for j in range(5):
            v=Vector((-.524+.067*(j-2),-.043-.156*abs(cos(j/1.28)),.046))
            m.rod((-.523,-.372,0),v,.009,FERN)
            petals(m,v,.067,GOLD if j%2 else CREAM,Z)
        m.cyl((-.147,-.5,.05),.079,.143,CREAM)
        m.ring((-.064,-.493,.054),.048,.012,CREAM,angle=rx(pi/2))
    elif i==1:
        m.box((0,-.61,.02),(3.7,.102,.522),TIMBER,.023)
        volumes(m,.11,-.558,.081,10)
    elif i==2:
        for j in range(2):
            m.ring((-.629+j*.111,-.517,.31+j*.13),.376,.117,JET,angle=rx(pi/2))
        m.box((.573,-.497,0),(.72,.317,.258),RUST,.024)
        m.box((.561,-.271,0),(.317,.061,.052),IRON,.012)
    else:
        for j in range(3): plant(m,(j-.92)*.657,-.961,.144,1.162-.209*j)
    if i!=2: plant(m,x,.688,.011,.748,True)
    if i==0: plant(m,.826,-1.192,.0,1.197)
    for k in (-1,1): m.box((k*1.369,0,0),(.079,4,.16),WALNUT,.013)

def main():
    if not bpy.app.background: raise SystemExit('Use a new background instance')
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene=bpy.context.scene
    scene.render.engine='CYCLES'
    scene.cycles.device='CPU'
    scene.cycles.samples=12
    scene.cycles.max_bounces=3
    scene.cycles.use_denoising=True
    scene.render.threads_mode='FIXED'
    scene.render.threads=8
    scene.view_settings.view_transform='Standard'
    scene.world=bpy.data.worlds.new('Sky bounce')
    scene.world.color=(.365,.392,.416)
    mat=bpy.data.materials.new('Window finishes')
    mat.use_nodes=True
    nodes=mat.node_tree.nodes
    links=mat.node_tree.links
    shader=nodes.get('Principled BSDF')
    pigment=nodes.new('ShaderNodeVertexColor')
    pigment.layer_name='Orchard'
    links.new(pigment.outputs['Color'],shader.inputs['Base Color'])
    links.new(pigment.outputs['Color'],shader.inputs['Emission Color'])
    attr=nodes.new('ShaderNodeAttribute')
    attr.attribute_name='surface'
    compare=nodes.new('ShaderNodeMath')
    compare.operation='COMPARE'
    compare.inputs[1].default_value=LAMP
    compare.inputs[2].default_value=.1
    power=nodes.new('ShaderNodeMath')
    power.operation='MULTIPLY'
    power.inputs[1].default_value=4.
    links.new(attr.outputs['Fac'],compare.inputs[0])
    links.new(compare.outputs[0],power.inputs[0])
    links.new(power.outputs[0],shader.inputs['Emission Strength'])
    for layer in range(2):
        for i in range(4):
            model=Model('window_'+str(i+4*layer),'Room','rooms')
            (set_front if layer else set_wall)(model,i)
            model.bake(0)
            editable(model,bpy.context.collection,(-6+4*i,0,2-4*layer),mat)
            if layer: light((-6+4*i,-1.754,-.561),39.,(1.,.711,.483))
    bpy.ops.object.camera_add(location=(0,-22,0),rotation=(pi/2,0,0))
    scene.camera=bpy.context.object
    scene.camera.data.type='ORTHO'
    scene.camera.data.ortho_scale=16.
    scene.render.resolution_x=2048
    scene.render.resolution_y=1024
    scene.render.resolution_percentage=100
    scene.render.film_transparent=True
    scene.render.image_settings.file_format='WEBP'
    scene.render.image_settings.color_mode='RGBA'
    scene.render.image_settings.quality=96
    args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    out = Path(args[args.index('--out')+1]) if '--out' in args else HERE.parents[1]/'assets'/'village'
    out.mkdir(exist_ok=True,parents=True)
    if '--blend' in args:
        path=Path(args[args.index('--blend')+1])
        path.parent.mkdir(exist_ok=True,parents=True)
        bpy.ops.wm.save_as_mainfile(filepath=str(path.resolve()),compress=True)
    scene.render.filepath=str((out/'rooms.webp').resolve())
    bpy.ops.render.render(write_still=True)
    print('PASS four window scenes, two depths, 2048x1024')

if __name__=='__main__':
    main()
