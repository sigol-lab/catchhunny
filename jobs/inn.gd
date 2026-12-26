extends Node3D
const Space = preload("res://jobs/space.gd")
# A derelict inn with four rooms facing a shared builders' court.
const AREA := Rect2(-16,-16,32,32)
const PLACES := 28
const SKIP := Vector3.ZERO
const TABLES := [Vector3(0,0,-4.58),Vector3(0,0,4.58)]
const DIM := Vector3(2.66,2.28,0.19)
const PALETTE := ["ea956e","7cc6b7","efc657","ba95c3"]
const PAINTS := ["살구","비취","유자","라일락"]
const ROOM := ["해님방","별님방","구름방","달님방"]
const WOOD := "a76442"
const OAK := "d6975a"
const IVORY := "fff0cc"
const DARK := "543f49"
const PIPE := "679a9c"
const PATCH := "eee0bd"
var game
var ground := StaticBody3D.new()
var panel_bodies: Array[StaticBody3D] = []
var forms := []
var planks: Array[RigidBody3D] = []
var debris := []
var fresh := []
var valves := []
var wheels := []
var pools := []
var racks := []
var buckets := []
var shavings := []
var edges := []
var ink := SystemFont.new()
var rollers := []
var shades := []
var glints := []
var visual_state := []
var view_walls := []
var time := 0.0

func signboard(n: Node3D,at: Vector3,word: String,tint: String,px := 0.0066) -> Label3D:
	var s := Label3D.new()
	n.add_child(s)
	s.text = word
	s.font = ink
	s.font_size = 44
	s.pixel_size = px
	s.position = at
	s.modulate = Color(IVORY)
	s.outline_modulate = Color(tint)
	s.outline_size = 14
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.visibility_range_end = 15.0
	s.visibility_range_begin = 2.5
	return s

func edge(pos: Vector3,angle: float):
	var node: Node3D = game.group(self,pos)
	node.rotation.y = angle
	var solid := StaticBody3D.new()
	add_child(solid)
	solid.transform = node.transform
	game.solid(solid,Vector3(0,0.99,0),Vector3(2.68,1.98,0.2))
	game.box(node,Vector3(0,1,0),Vector3(2.71,2,0.22),"cd9b71",0.046)
	for s in [-1,1]:
		game.box(node,Vector3(1.27*s,1.11,0),Vector3(0.16,2.22,0.29),WOOD)
	game.box(node,Vector3(0,1.98,0),Vector3(2.8,0.14,0.33),IVORY)
	game.box(node,Vector3(0,0.36,0),Vector3(2.74,0.48,0.31),OAK)
	for j in 3:
		game.box(node,Vector3((j-1)*0.78,1.03,0),Vector3(0.27,0.27,0.25),IVORY).rotation.z = 0.785
	edges.append(solid)
	view_walls.append(node)

func tile(n: Node3D,i: int,area: Vector3,angle: float) -> void:
	var b := StaticBody3D.new()
	n.add_child(b)
	b.position = area
	b.rotation.y = angle
	game.solid(b,Vector3.UP*1.16,DIM)
	panel_bodies.append(b)
	var model: Node3D = game.group(b)
	view_walls.append(model)
	var old: Node3D = game.group(model)
	var repair: Node3D = game.group(model)
	var mark: Node3D = game.group(model)
	var nail: Node3D = game.group(model)
	var coat := []
	var window := i%7 in [3,5]
	for target in [old,repair]:
		var rotted: bool = target==old
		if window:
			for s in [-1,1]:
				var r: MeshInstance3D = game.box(target,Vector3(1.034*s,1.15,0),Vector3(0.58,2.25,0.2),WOOD if rotted else PATCH,0.045)
				if not rotted:
					coat.append(r)
			for j in 2:
				var lintel: MeshInstance3D = game.box(target,Vector3(0,0.34 if j==0 else 2.07,0),Vector3(1.64,0.69 if j==0 else 0.44,0.211),OAK if rotted else PATCH,0.044)
				if not rotted:
					coat.append(lintel)
			game.box(target,Vector3(0,1.26,0),Vector3(1.56,1.11,0.084),"6a7c76" if rotted else "89ccc5")
			for x in [-0.78,0,0.78]:
				game.box(target,Vector3(x,1.26,0),Vector3(0.091,1.26,0.18),DARK if rotted else IVORY)
			game.box(target,Vector3(0,1.32,0),Vector3(1.6,0.09,0.2),DARK if rotted else IVORY)
			game.box(target,Vector3(0,0.68,0),Vector3(1.77,0.12,0.36),WOOD if rotted else IVORY)
			if rotted:
				for sign_dir in [-1,1]:
					game.box(target,Vector3(0.01,1.27,0.152*sign_dir),Vector3(2.08,0.24,0.12),WOOD).rotation.z = sign_dir*0.41
			else:
				for x in [-0.4,0.35]:
					game.box(target,Vector3(x,1.48,0),Vector3(0.047,0.52,0.148),IVORY).rotation.z = -0.47
		else:
			for j in 5:
				var pos := Vector3((j-2)*0.536,1.14,0)
				var wood: MeshInstance3D = game.box(target,pos,Vector3(0.531,2.25,0.19),["976045","b87e51","ac694c"][(j+i)%3] if rotted else PATCH,0.032)
				if rotted:
					wood.rotation.z = sin(i+j*7.0)*0.035
				else:
					coat.append(wood)
			if rotted:
				for j in 4:
					var size := 0.1+(j%3)*0.07
					var p := Vector3(sin(j+i)*0.87,0.57+0.38*j,0)
					game.ball(target,p,Vector3(size*1.42,size,0.26),"7e5143")
				game.box(target,Vector3(0,1.02,0),Vector3(2.31,0.17,0.31),"885037").rotation.z = 0.24 if i%2==0 else -0.24
		for height in [0.12,2.25]:
			game.box(target,Vector3(0,height,0),Vector3(2.71,0.15,0.31),"734b39" if rotted else IVORY,0.041)
	for x in [-1.16,1.16]:
		game.box(mark,Vector3(x,0.19,0),Vector3(0.18,0.38,0.36),OAK)
		for s in [-1,1]:
			game.ball(nail,Vector3(x,1.16,0.153*s),Vector3(0.16,0.16,0.16),"edac25")
	game.box(mark,Vector3(0,0.075,0),Vector3(2.68,0.09,0.26),"83513c")
	forms.append([old,mark,repair,nail,coat])
	visual_state.append(-1)

func room(id: int):
	var side := -1 if id%2==0 else 1
	var row := -1 if id<2 else 1
	var mid := Vector3(8.44*side,0,7.36*row)
	game.box(self,mid+Vector3.UP*0.034,Vector3(8.38,0.058,8.38),"e5bd87")
	for k in range(-4,5):
		game.box(self,mid+Vector3(0,0.066,k*0.92),Vector3(8.34,0.014,0.027),"ae754e",0)
	var carpet: Node3D = game.group(self,mid)
	game.box(carpet,Vector3(0,0.081,0),Vector3(4.02,0.015,2.57),PALETTE[id],0)
	game.box(carpet,Vector3(0,0.092,0),Vector3(3.74,0.015,2.29),IVORY,0)
	game.box(carpet,Vector3(0,0.103,0),Vector3(3.6,0.015,2.16),PALETTE[id],0)
	for s in [-1,1]:
		tile(self,id*7+int(s>0),mid+Vector3(-4.12*side,0,2.75*s),PI*0.5)
		for d in [-1,1]:
			edge(mid+Vector3(2.75*d,0,4.12*s),0)
	for k in range(-1,2):
		tile(self,id*7+3+k,mid+Vector3(4.12*side,0,2.75*k),PI*0.5)
	for s in [-1,1]:
		tile(self,id*7+5+int(s>0),mid+Vector3(0,0,4.12*s),0)
	signboard(self,mid+Vector3(-4.12*side,2.95,0),ROOM[id],PALETTE[id])
	for s in [-1,1]:
		game.box(self,mid+Vector3(-4.12*side,1.34,1.31*s),Vector3(0.23,2.68,0.16),IVORY)
	var pipe: Node3D = game.group(self,mid+Vector3(1.85*side,0,1.69*row))
	valves.append(pipe)
	game.cylinder(pipe,Vector3(0,0.53,0),0.17,1.1,PIPE)
	game.cylinder(pipe,Vector3(0,0.96,0),0.22,0.18,DARK)
	var wheel: Node3D = game.group(pipe,Vector3.UP*1.13)
	wheels.append(wheel)
	var rim := TorusMesh.new()
	rim.inner_radius = 0.246
	rim.outer_radius = 0.339
	var hoop: MeshInstance3D = game.piece(wheel,rim,Vector3.ZERO,"ed5541")
	shades.append(hoop)
	for angle in [0,PI/2]:
		game.box(wheel,Vector3.ZERO,Vector3(0.61,0.075,0.075),IVORY).rotation.y = angle
	var wet: Node3D = game.group(pipe)
	pools.append(wet)
	for k in 6:
		game.ball(wet,Vector3(0.57*sin(k),0.133,0.73*cos(k)),Vector3(2.63,0.029,2.18),"6cb9c4" if k%2 else "81ced1")
	var spray := []
	for j in 10:
		spray.append(game.ball(wet,Vector3.ZERO,Vector3.ONE*0.12,"51b9d7"))
	glints.append(spray)

func build_courtyard(g):
	game = g
	ink.font_names = PackedStringArray(["Malgun Gothic","Noto Sans CJK KR"])
	add_child(ground)
	g.solid(ground,Vector3(0,-0.5,0),Vector3(32,1,32)).set_meta(&"base_floor",true)
	g.field_art.pave(g.box(self,Vector3(0,-0.54,0),Vector3(32,1.08,32) if g.street_plot else Vector3(165,1.08,165),"83b869",0),g.field_art.MEADOW,"749e5e")
	g.field_art.pave(g.box(self,Vector3(0,0,0),Vector3(31.98,0.016,31.98),"dab083",0),g.field_art.BRICK,"c29971")
	g.field_art.pave(g.box(self,Vector3(0,0.013,0),Vector3(7.71,0.017,31.98),"bb9277",0),g.field_art.DIRT,"aa8368")
	for s in [-1,1]:
		for v in [Vector3(1,0,0),Vector3(0,0,1)]:
			if s>0 and v.z>0 and g.street_plot:
				for wing in [-1,1]:
					var near := Vector3(wing*11.5,0.59,16.18)
					g.solid(ground,near,Vector3(9,2.8,0.39))
					g.box(self,near,Vector3(9,1.19,0.39),WOOD)
				continue
			var p: Vector3 = v*16.18*s
			var span: Vector3 = Vector3(32,0.84,32)-v*31.64
			g.solid(ground,p+Vector3.UP*1.62,span+Vector3.UP*2.4)
			g.box(self,p+Vector3.UP*0.59,span,WOOD)
			g.box(self,p+Vector3.UP*1.05,span*Vector3(1,0.19,1),IVORY)
			for j in range(-15,16,3):
				var direction := Vector3(v.z,0,v.x)
				g.box(self,p+direction*j+Vector3.UP*0.64,Vector3(0.44,1.31,0.44),OAK)
				g.tree(p*1.22+direction*j,self)
	if not g.street_plot and g.field_art.enabled: g.field_art.skyline(self,16.,16.,false,false)

func build_supplies(g):
	var bin: Node3D = g.group(self,SKIP)
	g.box(bin,Vector3(0,0.048,0),Vector3(5.8,0.058,3.81),"85533b")
	for s in [-1,1]:
		g.box(bin,Vector3(s*2.76,0.27,0),Vector3(0.21,0.54,3.69),PIPE)
		g.box(bin,Vector3(0,0.27,s*1.84),Vector3(5.73,0.54,0.16),PIPE)
		g.box(bin,Vector3(0,0.56,s*1.84),Vector3(5.81,0.1,0.22),IVORY)
		for j in range(-3,4):
			g.box(bin,Vector3(0.71*j,0.27,1.88*s),Vector3(0.35,0.29,0.12),IVORY).rotation.z = 0.38
	signboard(bin,Vector3.UP*1.51,"폐목재",PIPE)
	for k in 2:
		var rack: Node3D = g.group(self,TABLES[k])
		var stock := []
		for j in 5:
			var pack: Node3D = g.group(rack,Vector3(0,0.19*j+0.35,0))
			stock.append(pack)
			g.box(pack,Vector3.ZERO,Vector3(2.78,0.16,0.98),PATCH,0.064)
			for s in [-1,1]:
				g.box(pack,Vector3(0.98*s,0,0),Vector3(0.12,0.18,1.017),PIPE)
		racks.append(stock)
		g.box(rack,Vector3(0,0.16,0),Vector3(3.1,0.27,1.27),WOOD)
		signboard(rack,Vector3(0,1.69,0),"새 벽판",WOOD)
		var wand: Node3D = g.group(self)
		rollers.append(wand)
		g.box(wand,Vector3(0,0.03,0),Vector3(0.097,0.087,0.75),DARK)
		buckets.append(g.cylinder(wand,Vector3(0,0.15,0.46),0.18,0.67,PALETTE[k]))
		buckets[k].rotation.z = PI/2
	g.batch_props(self)

func build_boards(g,count: int):
	for i in range(planks.size(),mini(planks.size()+count,PLACES)):
		var b := RigidBody3D.new()
		add_child(b)
		planks.append(b)
		b.freeze = true
		b.collision_layer = 0
		b.collision_mask = 1|32
		b.angular_damp = 4.2
		b.linear_damp = 0.96
		b.continuous_cd = true
		var old: Node3D = g.group(b)
		debris.append(old)
		for k in range(-1,2):
			g.box(old,Vector3(0,0.14*k,k*0.043),Vector3(1.41+0.22*cos(i+k),0.14,0.48),WOOD if k!=0 else OAK).rotation.y = sin(i+k*1.43)*0.21
		for s in [-1,1]:
			g.box(old,Vector3(s*0.47,0,0),Vector3(0.094,0.47,0.71),DARK)
		var board: Node3D = g.group(b)
		fresh.append(board)
		g.box(board,Vector3.ZERO,Vector3(2.64,0.22,1.02),PATCH,0.094)
		for s in [-1,1]:
			g.box(board,Vector3(s*0.94,0,0),Vector3(0.12,0.24,1.048),PIPE)
		g.solid(b,Vector3.ZERO,Vector3(1.56,0.42,0.59))

func splinter(i: int):
	var node := panel_bodies[i]
	for k in 14:
		var v := Vector3(sin(k*3.75),0.77+(k%4)*0.31,0.0)
		var glass := i%7 in [3,5] and k%2==0
		var chip: Node3D = game.box(self,Space.point(self,node,v),Vector3(0.26,0.12,0.037) if glass else Vector3(0.63,0.076,0.11),"a8e2e4" if glass else WOOD)
		shavings.append([chip,Vector3(cos(k*1.61)*1.67,0.93+k%3,sin(k*3.53)*2.21),1.13])

func scatter(dt: float) -> void:
	for k in range(shavings.size()-1,-1,-1):
		var chip: Array = shavings[k]
		chip[1].y -= 11.53*dt
		chip[0].position += chip[1]*dt
		if chip[0].position.y<0.18:
			chip[1].y = 0.32*absf(chip[1].y)
			chip[0].position.y = 0.18
		chip[0].rotation += Vector3(13,2.1,3.4)*dt
		chip[2] -= dt
		chip[0].scale = Vector3.ONE*clampf(chip[2]*3.0,0.01,1)
		if chip[2]<0:
			chip[0].queue_free()
			shavings.remove_at(k)

func sightline(cam: Camera3D,dt: float):
	for n in view_walls:
		var blocked := false
		var from: Vector3 = n.to_local(cam.position)
		for actor in game.players:
			if actor.global_position.distance_squared_to(cam.position)>196:
				continue
			var to: Vector3 = n.to_local(actor.global_position+Vector3.UP*0.38)
			if to.z*from.z>=0:
				continue
			var cross := to.lerp(from,-to.z/(from.z-to.z))
			if absf(cross.x)<1.88 and cross.y*n.scale.y<2.8:
				blocked = true
				break
		n.scale.y = lerpf(n.scale.y,0.19 if blocked else 1.0,1-exp(-19.0*dt))
