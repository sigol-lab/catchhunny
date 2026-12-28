extends RefCounted
const B = preload("res://home/blueprint.gd")
const WHITE := "fff1da"
const SKY := "88ccdb"
const WOOD := "a97853"
const DECK := "e1b47e"
const INK := "49506a"
const GREEN := "67945e"
const CLAY := "db7656"
var game
var parent: Node3D
var nodes := {}
var low := []
var upper := []
var dark := []
var contents := {}
var pools := []
var stairs := []
var camera_level := 5
var live := false
var bodies := []

func clear():
	if is_instance_valid(parent):
		for item in bodies:
			if is_instance_valid(item): item.collision_layer = 0
		parent.hide()
		parent.queue_free()
	parent = null
	nodes.clear()
	contents.clear()
	bodies.clear()
	pools.clear()
	stairs.clear()
	dark.clear()
	upper.clear()
	low.clear()
	camera_level = 5
	live = false

func solid(n,pos: Vector3,size: Vector3,color: String,rad:=.02,mask:=true):
	var mesh = game.box(n,pos,size,color,rad)
	if mask: game.solid(n,pos,size)
	return mesh

func floor_block(n,where: Vector3,shape: Vector3,color: String,stone:=false):
	var obj = solid(n,where,shape,color,.01)
	if game.field_art.enabled:
		game.field_art.pave(obj,game.field_art.SLAB if stone else game.field_art.BOARDS,color)
	return obj

func body(anchor: Vector3,band: int,turn:=0) -> StaticBody3D:
	var n := StaticBody3D.new()
	parent.add_child(n)
	n.position = anchor
	n.rotation.y = turn*PI*.5
	# Independent of ray layers 1/2 so a ceiling can be cut away when the
	# player is below it. Player and vehicle solid masks still include 4.
	n.collision_layer = 4 if live else 0
	bodies.append(n)
	if band==1: upper.append(n)
	elif band==0: low.append(n)
	elif band== -1: dark.append(n)
	return n

func mount(g):
	clear()
	game = g
	parent = game.group(game.home.space if game.home.space else game.home.standby)
	parent.name = "FamilyWing"
	live = game.job==game.Job.HOME
	var room := body(B.CENTER,-1)
	floor_block(room,Vector3(0,-B.STORY-.077,0),Vector3(16.22,.154,16.22),"b09c89",true)
	for side in [-1,1]:
		solid(room,Vector3(side*8.11,-1.64,0),Vector3(.222,3.26,16.32),"9e978d")
		solid(room,Vector3(0,-1.64,side*8.11),Vector3(16.32,3.26,.222),"9e978d")
	for i in 4:
		var light := OmniLight3D.new()
		room.add_child(light)
		light.position = Vector3((i%2*2-1)*4,-1.09,(i/2*2-1)*4)
		light.light_color = Color("ffe3ab")
		light.light_energy = .913
		light.omni_range = 9.7
	var rim := body(B.CENTER,0)
	for side in [-1,1]:
		solid(rim,Vector3(0,.486,side*8.08),Vector3(16.2,.963,.153),WOOD,.028,false)
		game.solid(rim,Vector3(0,2.9,side*8.21),Vector3(16.3,11.,.321))
		game.box(rim,Vector3(0,1.04,side*8.08),Vector3(16.21,.163,.274),WHITE)
	game.solid(rim,Vector3(-8.22,2.9,0),Vector3(.392,11.,16.4))
	solid(rim,Vector3(-8.06,.485,0),Vector3(.172,.981,16.24),WOOD,.028,false)
	game.box(rim,Vector3(-8.06,1.038,0),Vector3(.284,.156,16.32),WHITE)
	for k in 17:
		game.box(rim,Vector3(-8.03,.613,k-8.),Vector3(.27,1.224,.114),DECK)
	for z in [1.,6.99]:
		game.cylinder(rim,Vector3(7.94,1.21,z),.121,2.437,WOOD)
		game.ball(rim,Vector3(7.94,2.439,z),Vector3.ONE*.36,"ffe099")
	game.batch_props(rim)

func enable(on: bool):
	if live==on: return
	live = on
	if not is_instance_valid(parent): return
	parent.visible = live
	for item in bodies:
		if is_instance_valid(item): item.collision_layer = 4 if live else 0

func visibility(layer: int,editing: bool):
	var next := layer+5*int(editing)
	if camera_level==next: return
	camera_level = next
	for item in upper:
		if is_instance_valid(item): item.visible = layer==1 or layer>1
	for item in low:
		if is_instance_valid(item): item.visible = layer>=0 and (not editing or layer==0)
	for item in dark:
		if is_instance_valid(item): item.visible = layer<0 or not editing
	for node in stairs:
		if is_instance_valid(node): node.visible = layer in [node.get_meta("start"),node.get_meta("start")+1] or layer>1
	for node in nodes.values():
		if is_instance_valid(node) and node.has_meta("roof"):
			node.visible = layer>1 and not editing or editing and node.get_meta("roof")==layer

func update(g,rows: Array):
	if not is_instance_valid(parent): mount(g)
	var desired := {}
	var openings := {}
	pools.clear()
	var old_steps := stairs.duplicate()
	stairs.clear()
	for r in rows:
		if r[B.KIND]==B.STAIR:
			for hole in B.sides(r):
				openings[Vector3i(hole.x,r[B.LEVEL]+1,hole.y)] = true
		elif r[B.KIND]==B.POOL: pools.append(B.pos(r[B.X],r[B.Z]))
		desired[B.key(r)] = r
	for x in 8:
		for z in 8:
			var tile := [0,x,z,B.GRASS,0,0]
			var id := B.key(tile)
			if openings.has(Vector3i(x,0,z)):
				desired.erase(id)
			elif not desired.has(id): desired[id] = tile
	for id in nodes.keys():
		if desired.has(id) and contents[id]==desired[id]: continue
		var n: StaticBody3D = nodes[id]
		n.collision_layer = 0
		n.hide()
		n.queue_free()
		nodes.erase(id)
		bodies.erase(n)
		upper.erase(n)
		low.erase(n)
		dark.erase(n)
		old_steps.erase(n)
	for id in desired:
		var r: Array = desired[id]
		if not nodes.has(id):
			var n := body(B.pos(r[B.X],r[B.Z],r[B.LEVEL]),r[B.LEVEL],r[B.FACE])
			furnish(n,r[B.KIND],r[B.TONE],r[B.LEVEL])
			nodes[id] = n
		if r[B.KIND]==B.STAIR: stairs.append(nodes[id])
	contents = desired
	camera_level = 333

func furnish(n: StaticBody3D,k: int,dye: int,h: int):
	var color: String = B.COLORS[dye]
	var wood := color if dye else WOOD
	match k:
		B.BOARDS,B.TILES,B.GRASS:
			var thick := .158
			var p := Vector3(0,-thick*.5,0)
			var span := Vector3(2.,thick,2.)
			if k==B.GRASS:
				var lawn = solid(n,p,span,color if dye else "9bb974",.0)
				game.field_art.pave(lawn,game.field_art.MEADOW,"9bb974" if not dye else color)
			elif k==B.TILES:
				floor_block(n,p,span,color if dye else "c4d2cb",true)
				for j in 2: game.box(n,Vector3(0,.002,.0),Vector3(.027,.011,2.),WHITE,.0).rotation.y = j*PI*.5
			else:
				floor_block(n,p,span,color if dye else DECK)
				for x in 4: game.box(n,Vector3(.5*x-.993,.002,0),Vector3(.016,.007,1.98),wood,.0)
		B.SOLID,B.DOOR,B.WINDOW,B.RAIL:
			var head := .992 if k==B.RAIL else B.STORY-.145
			if k in [B.SOLID,B.RAIL]:
				solid(n,Vector3(0,head*.5,-.994),Vector3(1.986,head,.151),color)
			else:
				var opening := 1.24 if k==B.DOOR else 1.48
				for side in [-1,1]:
					solid(n,Vector3(side*(1.+opening*.5)*.5,head*.5,-1.),Vector3(1.-opening*.5,head,.159),color)
				solid(n,Vector3(0,head-.262,-1.),Vector3(opening,.524,.159),color)
				if k==B.WINDOW:
					solid(n,Vector3(0,.416,-1.),Vector3(opening,.821,.159),color)
					game.box(n,Vector3(0,.837,-1.),Vector3(1.68,.119,.328),WOOD)
					solid(n,Vector3(0,1.614,-1.),Vector3(.071,1.71,.142),WOOD)
					game.box(n,Vector3(0,1.74,-1.),Vector3(1.592,.073,.151),WOOD)
			game.box(n,Vector3(0,head-.057,-1.),Vector3(1.996,.115,.217),wood)
			if k!=B.DOOR: game.box(n,Vector3(0,.079,-1.),Vector3(1.996,.153,.179),wood)
		B.STAIR:
			n.set_meta("start",h)
			for j in 16:
				var up := (j+1)*B.STORY/16.
				game.box(n,Vector3(0,up-.115,.878-j*.25),Vector3(1.953,.22,.253),wood if j%2 else DECK,.018)
			var angle := atan(B.STORY/4.)
			var slant := Vector3(1.98,.172,sqrt(16.+B.STORY*B.STORY))
			game.solid(n,Vector3(0,B.STORY*.5-.091,-1.),slant).rotation.x = angle
			for side in [-1.,1.]:
				for j in 5:
					var x: float = .926*side
					game.cylinder(n,Vector3(x,.486+.798*j,.949-j),.039,.92,WHITE)
				solid(n,Vector3(side*.926,2.508,-1.),Vector3(.102,.121,slant.z),DECK).rotation.x = angle
				n.get_child(n.get_child_count()-1).rotation.x = angle
		B.POOL:
			floor_block(n,Vector3(0,-.69,0),Vector3(2.,.17,2.),"42749a",true)
			# Four sloping sides let a player walk out without a jump.
			for j in 4:
				var angle := j*PI*.5
				var transform := Transform3D(Basis(Vector3.UP,angle)*Basis(Vector3.RIGHT,.686),Vector3(0,-.31,-.653).rotated(Vector3.UP,angle))
				game.solid(n,Vector3.ZERO,Vector3(1.962,.077,1.071)).transform = transform
				game.box(n,Vector3.ZERO,Vector3(1.99,.064,.935),"4b909c").transform = transform
				game.box(n,Vector3(0,-.002,-.949).rotated(Vector3.UP,angle),Vector3(1.989,.091,.103),WHITE).rotation.y = angle
			var surf = game.box(n,Vector3(0,-.086,0),Vector3(1.86,.019,1.86),SKY)
			var m := StandardMaterial3D.new()
			m.albedo_color = Color("57cde398")
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.roughness = .128
			surf.material_override = m
			surf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		B.COLUMN:
			solid(n,Vector3(0,1.588,0),Vector3(.424,3.176,.424),wood,.058)
			for y in [.12,2.97]: solid(n,Vector3(0,y,0),Vector3(.576,.227,.576),color)
		B.SOFA:
			solid(n,Vector3(0,.225,0),Vector3(1.715,.44,.748),color,.173)
			solid(n,Vector3(0,.698,-.324),Vector3(1.71,.786,.23),wood,.094)
			for side in [-1.,1.]:
				game.box(n,Vector3(side*.431,.457,.051),Vector3(.823,.233,.71),color,.113)
				game.ball(n,Vector3(side*.661,.697,.109),Vector3(.348,.414,.338),WHITE)
		B.TABLE:
			solid(n,Vector3(0,.783,0),Vector3(1.65,.135,1.056),wood,.047)
			for x in [-.701,.701]:
				for z in [-.426,.426]: solid(n,Vector3(x,.385,z),Vector3(.091,.74,.103),INK)
			game.cylinder(n,Vector3(0,.894,.17),.197,.081,WHITE)
		B.PLANT:
			solid(n,Vector3(0,.283,0),Vector3(.6,.558,.6),color,.171)
			for j in 9:
				var leaf = game.ball(n,Vector3(.33*sin(2.1*j),.778+j*.094,.255*cos(j*2.1)),Vector3(.432,.625,.34),GREEN if j%2 else "9fbc52")
				leaf.rotation.z = sin(j*2.1)
		B.LIGHT,B.FIREPLACE:
			if k==B.LIGHT:
				solid(n,Vector3(0,.079,0),Vector3(.539,.122,.562),WOOD)
				game.cylinder(n,Vector3(0,.823,0),.07,1.692,INK)
				game.cylinder(n,Vector3(0,1.636,0),.362,.602,color)
			else:
				solid(n,Vector3(0,.68,-.47),Vector3(1.524,1.32,.812),wood,.056)
				game.box(n,Vector3(0,.636,-.014),Vector3(1.225,.935,.124),INK)
				for l in 5: game.ball(n,Vector3((l-2)*.186,.482,.128),Vector3(.349,.52+.26*sin(l),.27),CLAY if l%2 else "ffc45a")
			var lamp := OmniLight3D.new()
			n.add_child(lamp)
			lamp.position = Vector3(0,1.421,.541)
			lamp.light_color = Color("ffd699")
			lamp.omni_range = 4.55
			lamp.light_energy = 1.33
		B.CANOPY:
			n.set_meta("roof",h)
			for j in 8: game.box(n,Vector3(0,3.081,-.882+j*.25),Vector3(2.,.078,.295),wood).rotation.x = .209
		B.BOOKS:
			solid(n,Vector3(0,1.093,-.42),Vector3(1.768,2.185,.455),WOOD)
			for y in 4:
				for x in 8: game.box(n,Vector3((x-3.5)*.19,.332+y*.507,-.175),Vector3(.155,.418,.289),B.COLORS[(x+y)%8])
	game.batch_props(n)
