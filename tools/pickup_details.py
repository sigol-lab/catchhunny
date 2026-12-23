"""Pickup trim and hardware. Imported after prepare_pickup repairs the source GLB."""
from math import cos, sin, pi, tau
import bpy
import build_fleet as kit
from build_fleet import (box, cyl, pipe, group, stripe, bolt, ring, fender, cheek, dash_cluster,
                         work_latch, AX, AZ, D, G, H, M, W, C, L, R, A, B, X)

def fit(objects):
    kit.k=1
    kit.parts={}
    group("brightwork")
    # Original coachwork, cab glass, cargo deck and working pivots stay intact.
    dash_cluster(-.496,1.916,-.691)
    for s in [-1,1]:
        for z in [-1.554,1.554]:
            fender(1.123*s,.638,z,.636,.157,'iron')
            box(s*1.082,.522,z+.694,.296,.436,.056,D,.021,.079)
            stripe(s*1.082,.371,z+.739,.239,.047,.017,'iron')
        # Cast chrome headlight bezels and corner flashers.
        x=.696*s
        ring(x,1.508,-2.457,.163,.031,M,AZ,36)
        ring(x,1.508,-2.47,.146,.012,G,AZ,32)
        cyl(.944*s,1.447,-2.427,.068,.075,'seal',AZ,16)
        cyl(.944*s,1.447,-2.474,.051,.044,A,AZ,16)
        box(.741*s,1.153,-2.589,.153,.286,.141,'tread',.054)
        box(.677*s,1.149,2.563,.136,.254,.139,'tread',.052)
        # Cab marker, corner trim, metal running boards, grab handles.
        box(.797*s,2.924,-.903,.168,.093,.248,G,.042)
        box(.797*s,2.945,-.985,.111,.062,.111,A,.028)
        box(1.151*s,2.837,-.243,.069,.077,1.796,M,.031)
        box(1.182*s,.885,-.192,.158,.043,1.175,'iron',.02)
        for j in range(9):
            stripe(1.183*s,.912,-.713+j*.13,.127,.023,.042,D)
        line_x=1.089*s
        pipe((line_x,1.805,-.926),(1.252*s,1.943,-1.018),.026,G)
        box(1.235*s,1.94,-1.003,.239,.249,.071,D,.033)
        box(1.235*s,1.94,-.963,.211,.211,.021,M,.01)
        # Ribbed tail lamps clear the new steel corner straps.
        for j in [-1,1]:
            box(.766*s+j*.093,1.657,2.439,.029,.293,.046,'seal',.012)
            box(.766*s,1.651+j*.143,2.439,.213,.033,.046,'seal',.012)
        box(.766*s,1.475,2.447,.177,.047,.028,A,.013)
        for j in range(2):
            z=1.01+j*1.159
            work_latch(1.119*s,1.909,z,s)
            ring(.927*s,1.879,z,.075,.014,M,AX,18)
        box(.912*s,1.992,1.529,.052,.061,1.488,M,.025)
        box(.885*s,1.263,2.375,.158,.066,.089,R,.029)
        box(.409*s,1.73,.493,.593,.423,.17,L,.078,.121)
        box(.409*s,2.047,.464,.463,.192,.152,L,.072,.121)
    # Bed slats sit just above the existing collision plane. Keep the side rails clear.
    for i in range(11):
        x=(i-5)*.163
        box(x,1.51,1.551,.159,.015,1.493,W if i%3 else L,.005)
        for zz in [.879,2.257]:cyl(x,1.519,zz,.017,.007,M,n=8)
    for x in [-.426,.426]:
        box(x,1.523,1.551,.059,.017,1.507,'silver',.006)
    box(0,1.161,-2.609,.504,.157,.041,'seal',.02)
    box(0,1.161,-2.637,.452,.124,.019,A,.009)
    box(0,1.161,2.579,.456,.126,.035,A,.017)
    for j in range(5):
        for z in [-2.649,2.599]:stripe(.068*(j-2),1.162,z,.032,.054,.009,H)
    cyl(0,1.506,-2.498,.117,.042,H,AZ,6)
    cyl(0,1.506,-2.53,.086,.041,'brass',AZ,6)
    cyl(0,1.506,-2.557,.049,.013,C,AZ,6)
    for s in [-1,1]:
        group('door_trim'+str(int(s>0)))
        x=1.116*s
        for z in [-.751,.438]:box(x,1.366,z,.017,.741,.023,'seal',.006)
        for h in [1.132,1.558]:cyl(1.126*s,h,-.772,.033,.146,'iron',n=12)
        box(x,1.602,.254,.029,.114,.276,'seal',.014)
        box(x+.023*s,1.622,.254,.059,.056,.218,M,.025)
        box(x,1.757,-.162,.046,.042,1.239,'seal',.019)
        # Stitch line follows the swinging door rather than the stationary sill.
        box(x,1.085,-.163,.022,.048,1.142,'iron',.009)
    group("bonnet_trim")
    for s in [-1,1]:
        box(.671*s,1.74,-1.736,.068,.032,.832,'iron',.014)
        for j in range(4):box(.442*s,1.744,-1.314-j*.087,.248,.031,.039,G,.013)
    group("gate_trim")
    box(0,1.83,2.443,.424,.126,.037,H,.018)
    box(0,1.875,2.471,.337,.061,.048,M,.023)
    box(0,1.536,2.441,1.778,.036,.026,M,.011)
    for s in [-1,1]:
        cyl(.53*s,1.457,2.438,.039,.286,M,AX,12)
        for j in range(3):box(s*(.314+j*.094),1.795,2.445,.056,.154,.032,G,.011,.18,'Y')
    group("axle_trim")
    # One linked tread and wheel-face mesh on all four axles.
    for j in range(36):
        t=j*tau/36
        for s in [-1,1]:
            a=t+s*.027
            box(.107*s,.627*cos(a),.627*sin(a),.189,.03,.067,'tread',0,a)
    for s in [-1,1]:
        ring(.236*s,0,0,.485,.013,G,AX,40)
        ring(.319*s,0,0,.368,.016,M,AX,36)
        cyl(.306*s,0,0,.117,.056,'iron',AX,20)
        cyl(.339*s,0,0,.074,.032,M,AX,8)
        for j in range(5):
            a=j*tau/5
            bolt(.285*s,.222*cos(a),.222*sin(a),s,.034)
    extras=kit.assemble()
    for name,primary in [('gate_trim','tailgate'),('bonnet_trim','hood'),
                        ('door_trim0','door_L'),('door_trim1','door_R')]:
        obj=extras[name]
        origin=objects[primary]
        obj.parent=origin
        obj.location=-origin.location
    for i in range(4):
        rim=extras['axle_trim']
        if i:
            rim=rim.copy()
            rim.name='rim_detail_'+str(i)
            bpy.context.collection.objects.link(rim)
        rim.parent=objects['wheel_'+str(i)]
        rim.location=(0,0,0)
    for name in ['paint_teal','hub_paint']:
        paint=bpy.data.materials[name].node_tree.nodes['Principled BSDF']
        paint.inputs['Metallic'].default_value=.245
        paint.inputs['Roughness'].default_value=.274
        paint.inputs['Coat Weight'].default_value=.327
    bpy.context.view_layer.update()
