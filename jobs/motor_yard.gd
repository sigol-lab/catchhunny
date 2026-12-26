extends Node3D
const Space = preload("res://jobs/space.gd")
# Hinges, rails, and all workpieces share the same world coordinates.
const AREA := Rect2(-16,-25,32,40)
const RUBBER := 0
const METAL := 1
const MOTOR := 2
const TARGETS := [Vector3(-11.7,0,6.8),Vector3(11.7,0,6.8),Vector3(0,0,-17.6)]
const RACK_NAMES := ["고무","철판","동력 부품"]
const TINT := ["357f75","ba5b4e","427cad"]
const SWITCH := Vector3(3.8,0,3.9)
const POWER := 11
const CELL := 10
const LID := 6
const FLEET := ["e97253","52afae","edb043","81a259","9482bd","508ec4"]
const NAMES := ["귤빛","민트","꿀벌","녹차","라벤더","바다"]
# Name, attachment in the chassis reference frame, box extents, kg, stock room.
const SPEC := [
	["왼쪽 앞바퀴",Vector3(-1.4,0.51,-1.64),Vector3(0.34,0.99,0.99),9,RUBBER],
	["오른쪽 앞바퀴",Vector3(1.4,0.51,-1.64),Vector3(0.34,0.99,0.99),9,RUBBER],
	["왼쪽 뒷바퀴",Vector3(-1.4,0.51,1.64),Vector3(0.34,0.99,0.99),9,RUBBER],
	["오른쪽 뒷바퀴",Vector3(1.4,0.51,1.64),Vector3(0.34,0.99,0.99),9,RUBBER],
	["운전석 문",Vector3(-1.34,1.35,0),Vector3(0.19,1.57,1.76),17,METAL],
	["조수석 문",Vector3(1.34,1.35,0),Vector3(0.19,1.57,1.76),17,METAL],
	["보닛",Vector3(0,1.43,-1.8),Vector3(2.32,0.165,1.36),16,METAL],
	["트렁크 덮개",Vector3(0,1.41,1.8),Vector3(2.32,0.165,1.36),14,METAL],
	["앞 범퍼",Vector3(0,0.61,-2.63),Vector3(2.72,0.235,0.23),13,METAL],
	["뒤 범퍼",Vector3(0,0.61,2.63),Vector3(2.72,0.235,0.23),13,METAL],
	["배터리",Vector3(-0.81,1.11,-1.78),Vector3(0.43,0.38,0.75),12,MOTOR],
	["엔진",Vector3(0.3,1.04,-1.78),Vector3(1.29,0.56,0.94),44,MOTOR]]
const STOCK := [
	Vector3(-12.6,0,5.23),Vector3(-10.1,0,5.23),Vector3(-12.6,0,8.05),Vector3(-10.1,0,8.05),
	Vector3(9.32,0,5.83),Vector3(13.64,0,5.83),Vector3(9.53,0,9.1),Vector3(13.23,0,9.1),
	Vector3(11.6,0,4.27),Vector3(11.6,0,7.16),Vector3(-2.21,0,-17.6),Vector3(1.55,0,-17.6)]
const EXIT := Vector3(0,0,-22.06)
const PRIMER := "afbabd"
const IRON := "52495a"
const CREAM := "fff2d5"
const APRICOT := "f1a747"
var game
var ground := StaticBody3D.new()
var chassis: Node3D
var paint_nodes := [[],[],[],[]]
var ware: Array[RigidBody3D] = []
var signs := []
var bins := []
var press: Node3D
var press_head: Node3D
var crank: Node3D
var light: MeshInstance3D
var paint_rig: Node3D
var coats := [0.0,0.0,0.0,0.0]
var stage := 0
var pressed := 0.0
var restoring := false
var fasteners := []
var sockets := []
var wheels := []
var belts := []
var rust := []
var stamp: Label3D
var chips := []
var badge := SystemFont.new()
var repair_tools := []
var obstructors := []

func label(where: Node3D,at: Vector3,word: String,ink: String,scale_px := 0.006) -> Label3D:
	var t := Label3D.new()
	where.add_child(t)
	t.font = badge
	t.font_size = 46
	t.text = word
	t.position = at
	t.pixel_size = scale_px
	t.modulate = Color(CREAM)
	t.outline_size = 15
	t.outline_modulate = Color(ink)
	t.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	t.visibility_range_end = 25.0
	return t

func block(p: Vector3,s: Vector3,color: String,rad := 0.065):
	var hull: CollisionShape3D = game.solid(ground,p,s)
	game.box(self,p,s,color,rad)
	return hull

func build_yard(g):
	game = g
	if not g.street_plot and g.field_art.enabled: g.field_art.skyline(self,16.,20.,false,false,Vector3(0,0,-5))
	badge.font_names = PackedStringArray(["Malgun Gothic","Noto Sans CJK KR"])
	add_child(ground)
	block(Vector3(0,-0.56,-5),Vector3(32,1.12,40) if g.street_plot else Vector3(146,1.12,156),"90be68").set_meta(&"base_floor",true)
	g.field_art.pave(g.box(self,Vector3(0,0,-5),Vector3(32,0.02,40),"c99870",0),g.field_art.SLAB,"c09270")
	for k in range(-3,4):
		for l in range(-5,4):
			g.field_art.pave(g.box(self,Vector3(k*4.55,0.013,l*4.4-0.6),Vector3(4.525,0.016,4.368),"ccab8a" if (k+l)%2==0 else "d4b391",0),g.field_art.SLAB,"bc9e7f")
	g.field_art.pave(g.box(self,Vector3(0,0.029,-10.7),Vector3(8.16,0.016,28.61),"967569",0),g.field_art.TAR,"746766")
	for z in range(-23,-3,3):
		g.box(self,Vector3(0,0.048,z),Vector3(0.2,0.025,1.45),CREAM,0)
	for s in [-1,1]:
		block(Vector3(s*16.28,0.93,-5),Vector3(0.55,1.86,40.4),"8e5542")
		if s>0 and g.street_plot:
			for wing in [-1,1]:
				block(Vector3(wing*11.5,0.71,15.22),Vector3(9,1.42,0.45),"ad654b")
		else:
			block(Vector3(0,0.71,-5+s*20.22),Vector3(32,1.42,0.45),"ad654b")
		for k in range(-24,16,2):
			g.box(self,Vector3(16*s,1.08,k),Vector3(0.34,2.21,0.32),CREAM)
			if k%4==0:
				g.tree(Vector3(s*(18+k%3),0,k),self)
		for x in range(-15,17,3):
			if g.street_plot and s>0 and abs(x)<=9:
				continue
			g.tree(Vector3(x,0,-5+s*23),self)
		for z in [-12.8,-7.9]:
			var side: int = s if z==-12.8 else -s
			var x: float = s*7.65+0.89*side
			block(Vector3(x,0.51,z),Vector3(6.25,1.02,0.81),IRON)
			for k in range(-3,4):
				g.box(self,Vector3(x+0.84*k,0.86,z),Vector3(0.75,0.41,0.86),APRICOT,0.06).rotation.z = -0.16
		for z in [-20.7,-15.8,-10,-4]:
			var store: Node3D = g.group(self,Vector3(s*14.12,0,z))
			for k in 3:
				var bale: Node3D = g.group(store,Vector3(0,0.42+k*0.81,0))
				bale.rotation.y = sin(z*1.6+k)*0.25
				g.box(bale,Vector3.ZERO,Vector3(2.36,0.73,2.76),FLEET[(int(-z)+k)%6],0.15)
				g.box(bale,Vector3(0,0.12,0),Vector3(2.47,0.11,2.81),IRON)
				for x in [-0.68,0.68]:
					g.box(bale,Vector3(x,0,0),Vector3(0.1,0.78,2.86),CREAM)
			g.solid(ground,store.position+Vector3.UP*1.12,Vector3(2.42,2.24,2.81))
			g.batch_props(store)
		for z in [-19.4,13.94]:
			g.box(self,Vector3(s*8.24,3.4,z),Vector3(0.21,6.82,0.21),IRON)
			g.box(self,Vector3(s*7.45,6.78,z),Vector3(1.97,0.2,0.34),IRON)
			g.box(self,Vector3(s*6.81,6.63,z),Vector3(0.64,0.18,0.46),CREAM)

func build_stations(g):
	for i in TARGETS.size():
		var depot: Node3D = g.group(self,TARGETS[i])
		bins.append(depot)
		var base: String = TINT[i]
		g.box(depot,Vector3(0,0.054,0),Vector3(7.72,0.024,6.6),base,0)
		g.box(depot,Vector3(0,0.065,0),Vector3(7.38,0.022,6.19),CREAM,0)
		g.box(depot,Vector3(0,0.074,0),Vector3(7.15,0.023,5.95),base,0)
		for s in [-1,1]:
			g.box(depot,Vector3(s*3.51,0.38,0),Vector3(0.19,0.69,6.14),base)
			g.box(depot,Vector3(s*3.51,0.72,0),Vector3(0.21,0.12,6.14),CREAM)
			for k in 8:
				g.box(depot,Vector3(s*3.14,0.099,k*0.73-2.6),Vector3(0.49,0.027,0.29),CREAM).rotation.y = PI*0.24
		var sign := label(depot,Vector3(0,2.41,-2.9),RACK_NAMES[i],base,0.0088)
		signs.append(sign)
		g.box(depot,Vector3(0,1.15,-3.03),Vector3(0.19,2.35,0.16),IRON)
		g.box(depot,Vector3(0,2.42,-3.03),Vector3(3.7,0.9,0.19),base,0.095)
		g.batch_props(depot)
	paint_rig = g.group(self)
	g.box(paint_rig,EXIT+Vector3.UP*0.08,Vector3(7.47,0.02,5.09),TINT[0],0)
	for s in [-1,1]:
		var post := EXIT+Vector3(3.64*s,0,-1.82)
		g.box(paint_rig,post+Vector3.UP*1.87,Vector3(0.24,3.74,0.23),TINT[0])
		g.box(paint_rig,post+Vector3.UP*3.53,Vector3(1.62,0.95,0.18),TINT[0])
		label(paint_rig,post+Vector3.UP*3.54,"출고",TINT[0],0.009)
		for z in [0.0,0.92,1.84,2.76]:
			g.box(paint_rig,post+Vector3(-s*0.78,0.12,z),Vector3(0.8,0.03,0.43),CREAM)
	g.box(self,Vector3(0,0.057,0),Vector3(6.51,0.035,7.79),IRON)
	for side in [-1,1]:
		for j in 15:
			g.box(self,Vector3(side*3.08,0.09,j*0.49-3.43),Vector3(0.28,0.035,0.3),APRICOT).rotation.y = 0.55
		g.box(self,Vector3(side*1.39,0.088,0),Vector3(0.55,0.026,6.27),"716675",0)
		for k in range(-3,4):
			g.box(self,Vector3(k*0.86,0.086,3.64*side),Vector3(0.52,0.027,0.18),CREAM)

func build_press(g):
	press = g.group(self)
	press_head = g.group(press)
	for s in [-1,1]:
		g.box(press,Vector3(s*3.49,2.94,-3.14),Vector3(0.52,5.88,0.63),APRICOT,0.075)
		g.box(press,Vector3(s*3.49,1.49,-3.14),Vector3(0.64,2.98,0.75),IRON)
		g.box(press,Vector3(s*3.49,4.97,0),Vector3(0.32,0.36,6.72),IRON)
		var hook: Node3D = g.group(press,Vector3(s*3.49,4.7,2.77))
		g.box(hook,Vector3(0,-0.38,0),Vector3(0.08,0.84,0.08),IRON)
		g.cylinder(hook,Vector3(0,-0.84,0),0.18,0.28,"bf5e36")
	g.box(press,Vector3(0,5.82,-3.12),Vector3(7.71,0.58,0.78),APRICOT)
	g.box(press_head,Vector3.ZERO,Vector3(3.69,0.34,5.94),IRON)
	g.box(press_head,Vector3(0,0.23,0),Vector3(3.83,0.24,6.07),APRICOT)
	for k in range(-3,4):
		g.box(press_head,Vector3(k*0.51,0.09,2.99),Vector3(0.32,0.29,0.1),CREAM).rotation.z = 0.24
	g.box(press,SWITCH+Vector3.UP*0.52,Vector3(0.72,1.04,0.66),IRON)
	g.box(press,SWITCH+Vector3.UP*1.07,Vector3(0.84,0.37,0.78),APRICOT)
	light = g.ball(press,SWITCH+Vector3(0.19,1.23,0),Vector3(0.22,0.24,0.22),TINT[1])
	crank = g.group(press,SWITCH+Vector3(-0.18,1.18,0))
	g.cylinder(crank,Vector3(0,0.26,0),0.055,0.61,IRON)
	g.ball(crank,Vector3(0,0.56,0),Vector3.ONE*0.27,"fb604b")
	label(press,SWITCH+Vector3.UP*2.05,"압축",IRON,0.0059)
	for part in press.get_children():
		if part is MeshInstance3D and part.position.y>=1.47:
			var material: StandardMaterial3D = part.material_override
			var soft: StandardMaterial3D = material.duplicate()
			soft.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			soft.albedo_color.a = 0.12
			var limit: AABB = part.transform*part.get_aabb()
			obstructors.append([part,limit.grow(0.44),material,soft])
	g.batch_props(self)

func build_tools(g):
	for p in 2:
		var tool: Node3D = g.group(self)
		repair_tools.append(tool)
		g.box(tool,Vector3(0,0.09,0),Vector3(0.14,0.42,0.14),IRON)
		g.box(tool,Vector3(0,0.24,0.16),Vector3(0.25,0.23,0.59),APRICOT,0.082)
		g.cylinder(tool,Vector3(0,0.53,0.12),0.14,0.36,CREAM)
		var drops := []
		chips.append(drops)
		for k in 11:
			drops.append(g.ball(self,Vector3.ZERO,Vector3.ONE*0.113,CREAM))
	chassis = g.group(self)
	build_shell(g)

func build_parts(g,count: int):
	for j in range(ware.size(),mini(ware.size()+count,SPEC.size())):
		var part := RigidBody3D.new()
		add_child(part)
		part.mass = SPEC[j][3]
		part.angular_damp = 2.6 if j<4 else 5.1
		part.linear_damp = 0.31 if j<4 else 0.88
		part.continuous_cd = true
		part.collision_layer = 0
		part.collision_mask = 1|32
		part.freeze = true
		var mat := PhysicsMaterial.new()
		mat.bounce = 0.19 if j<4 else 0.047
		mat.friction = 0.66
		part.physics_material_override = mat
		ware.append(part)
		build_part(g,part,j)
		var socket: Node3D = g.group(chassis,SPEC[j][1])
		sockets.append(socket)
		var post: Vector3 = socket.position.normalized()*0.13
		g.box(socket,post,Vector3(0.44,0.29,0.36),IRON,0.074)
		g.ball(socket,post*1.55,Vector3.ONE*0.22,APRICOT)
		var note := label(socket,Vector3.UP*0.29,"%02d"%[1+j],IRON,0.0043)
		note.visibility_range_end = 5.6

func panel(owner: Node3D,pos: Vector3,dims: Vector3,k: int,r := 0.09) -> MeshInstance3D:
	var shape: MeshInstance3D = game.box(owner,pos,dims,PRIMER,r)
	paint_nodes[k].append(shape)
	return shape

func build_shell(g) -> void:
	var pane := StandardMaterial3D.new()
	pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pane.albedo_color = Color("45738662")
	pane.roughness = 0.15
	g.box(chassis,Vector3(0,0.58,0),Vector3(2.44,0.47,4.94),IRON,0.17)
	g.box(chassis,Vector3(0,0.89,0),Vector3(2.41,0.36,2.2),"7c4c41",0.15)
	g.box(chassis,Vector3(0,1.09,1.76),Vector3(2.32,0.51,1.26),"86553a",0.14)
	for s in [-1,1]:
		var k: int = 0 if s<0 else 1
		for z in [-1.67,1.67]:
			panel(chassis,Vector3(1.22*s,1.19,z),Vector3(0.39,0.53,1.76),k,0.165)
			g.cylinder(chassis,Vector3(s*1.28,0.53,z),0.17,0.34,IRON).rotation.z = PI/2
			panel(chassis,Vector3(s*1.13,1.79,0.54*z),Vector3(0.22,0.99,0.21),k,0.08)
		panel(chassis,Vector3(0,1.04,s*2.41),Vector3(2.67,0.73,0.34),k+2,0.14)
		var window: MeshInstance3D = g.box(chassis,Vector3(0,1.69,s*0.96),Vector3(2.29,0.83,0.09),"416179")
		window.rotation.x = -0.19*s
		window.material_override = pane
		window.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.box(chassis,Vector3(-0.81,1.82,s*1.016),Vector3(0.095,0.42,0.11),"9ecbd2").rotation.z = -0.57
		for side in [-1,1]:
			g.box(chassis,Vector3(0.94*side,1.11,s*2.59),Vector3(0.42,0.32,0.12),CREAM if s<0 else "dd5844",0.06)
		g.box(chassis,Vector3(0.62*s,1.38,0.54),Vector3(0.74,0.81,0.28),"653e3f",0.12)
		g.box(chassis,Vector3(1.22*s,0.6,0),Vector3(0.2,0.16,2),IRON)
	g.box(chassis,Vector3(0,1,-2.58),Vector3(1.16,0.41,0.11),IRON)
	for i in range(-3,4):
		g.box(chassis,Vector3(i*0.14,1,-2.64),Vector3(0.041,0.33,0.032),"b6b8ac")
	g.box(chassis,Vector3(0,2.25,0),Vector3(2.63,0.23,2.15),CREAM,0.113)
	var steering := TorusMesh.new()
	steering.inner_radius = 0.22
	steering.outer_radius = 0.268
	g.piece(chassis,steering,Vector3(-0.57,1.42,-0.54),IRON).rotation.x = 1.35
	g.box(chassis,Vector3(-0.57,1.42,-0.54),Vector3(0.48,0.062,0.081),IRON)
	g.ball(chassis,Vector3(-0.57,1.42,-0.54),Vector3.ONE*0.136,APRICOT)
	g.box(chassis,Vector3(0,1.04,2.62),Vector3(0.91,0.32,0.07),APRICOT)
	stamp = label(chassis,Vector3(0,1.04,2.685),"CH 01",IRON,0.0041)
	stamp.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	for i in 28:
		var side := -1 if i%2==0 else 1
		var z := -1 if i%4<2 else 1
		var x := -0.89+(i%9)*0.25
		var v := Vector3(side*1.41,1.11+sin(i)*0.09,z*(1.27+0.82*fposmod(i*0.61,1.0)))
		var blot: MeshInstance3D = g.ball(chassis,v,Vector3(0.048,0.125+(i%4)*0.044,0.218),"8e5032" if i%3 else "ac673c")
		rust.append(blot)
		if i%3==0:
			rust.append(g.ball(chassis,Vector3(x,0.88+cos(i)*0.081,2.56),Vector3(0.27,0.15,0.07),"945031"))

func build_part(g,b: RigidBody3D,i: int):
	var size: Vector3 = SPEC[i][2]
	var s := -1 if i%2==0 else 1
	var mark: Node3D = g.group(b)
	fasteners.append(mark)
	var handle := Vector3.ZERO
	if i<4:
		var cylinder := CylinderShape3D.new()
		cylinder.height = size.x
		cylinder.radius = size.y*0.5
		var hitbox := CollisionShape3D.new()
		hitbox.shape = cylinder
		hitbox.rotation.z = PI/2
		b.add_child(hitbox)
		var tire: Node3D = g.group(b)
		wheels.append(tire)
		var hoop := TorusMesh.new()
		hoop.inner_radius = 0.207
		hoop.outer_radius = 0.495
		hoop.ring_segments = 14
		hoop.rings = 32
		g.piece(tire,hoop,Vector3.ZERO,"363242").rotation.z = PI/2
		g.cylinder(tire,Vector3.ZERO,0.29,0.308,"aab6b7").rotation.z = PI/2
		g.cylinder(tire,Vector3(0.15*s,0,0),0.216,0.052,CREAM).rotation.z = PI/2
		for k in 6:
			var angle := TAU*k/6
			g.ball(tire,Vector3(s*0.19,0.155*cos(angle),0.155*sin(angle)),Vector3.ONE*0.061,IRON)
		handle = Vector3(0.205*s,0,0)
	else:
		g.solid(b,Vector3.ZERO,size)
		match i:
			4,5:
				var section := 0 if s<0 else 1
				panel(b,Vector3(0,-0.34,0),Vector3(0.195,0.92,1.78),section,0.094)
				g.box(b,Vector3(0,0.091,0),Vector3(0.211,0.081,1.78),CREAM)
				for k in [-1,1]:
					panel(b,Vector3(0,0.43,k*0.846),Vector3(0.11,0.73,0.1),section,0.046)
				panel(b,Vector3(0,0.75,0),Vector3(0.121,0.1,1.79),section,0.043)
				g.box(b,Vector3(0.136*s,-0.067,0.46),Vector3(0.13,0.09,0.43),IRON)
				g.box(b,Vector3(0.18*s,0.21,-0.684),Vector3(0.335,0.18,0.19),IRON,0.072)
				handle = Vector3(0.141*s,-0.25,-0.42)
			6,7:
				panel(b,Vector3.ZERO,size,i-4,0.08)
				for x in [-0.74,0.74]:
					g.box(b,Vector3(x,0.067,0),Vector3(0.064,0.051,0.92),CREAM)
				handle = Vector3(0.01,0.16,0.52*s)
			8,9:
				g.box(b,Vector3.ZERO,size,"c2cdcc",0.113)
				for k in [-1,1]:
					g.box(b,Vector3(k*1.03,0,0),Vector3(0.29,0.271,0.251),IRON,0.077)
				handle = Vector3(-0.63,0,0.13*s)
			10:
				g.box(b,Vector3.ZERO,size,IRON,0.062)
				g.box(b,Vector3(0,0.15,0),Vector3(0.45,0.12,0.77),"4c8985")
				for k in [-1,1]:
					g.cylinder(b,Vector3(0,0.22,0.22*k),0.067,0.09,"f14948" if k<0 else CREAM)
				handle = Vector3(0,0.22,0)
			11:
				g.box(b,Vector3.ZERO,size,IRON,0.09)
				g.box(b,Vector3(0,0.19,0),Vector3(1.29,0.21,0.91),"d8654f",0.084)
				for k in range(-2,3):
					g.box(b,Vector3(k*0.23,0.289,0),Vector3(0.083,0.072,0.79),"bfcac4")
					g.cylinder(b,Vector3(k*0.23,0,-0.45),0.092,0.35,"86888a")
				for k in [-1,1]:
					g.box(b,Vector3(0.73*k,0.13,0),Vector3(0.25,0.095,0.54),APRICOT)
				handle = Vector3(0,0.34,-0.13)
	mark.position = handle
	g.ball(mark,Vector3.ZERO,Vector3.ONE*0.16,"ffc549")
	g.box(mark,Vector3.ZERO,Vector3(0.048,0.185,0.135),IRON)
	var tag := label(b,Vector3.UP*(size.y*0.5+0.34),"%02d"%[i+1],TINT[SPEC[i][4]],0.0041)
	tag.visibility_range_end = 6.0
	belts.append(tag)

func car_style(i: int) -> int:
	return (i+int(game.second_fleet)*3)%FLEET.size()

func appearance() -> void:
	stamp.text = "CH %02d"%[stage+1]
	for i in 4:
		var tint: Color = Color(PRIMER).lerp(Color(FLEET[car_style(stage)]),clampf(coats[i],0,1)) if restoring else Color(FLEET[car_style(stage)]).lerp(Color("a3764f"),0.39)
		var ink: StandardMaterial3D = game.paint(tint.to_html(false))
		for shape in paint_nodes[i]:
			if is_instance_valid(shape):
				shape.material_override = ink
	for m in rust:
		if is_instance_valid(m):
			m.visible = not restoring

func sightline(cam: Camera3D,_dt: float) -> void:
	if restoring:
		return
	for entry in obstructors:
		var cover := false
		for person in game.players:
			var p: Vector3 = person.position
			if (cam.position-global_position).distance_squared_to(p)>190.0:
				continue
			if entry[1].intersects_segment((cam.position-global_position),p+Vector3.UP)!=null or entry[1].has_point((cam.position-global_position)):
				cover = true
				break
		entry[0].material_override = entry[3] if cover else entry[2]
