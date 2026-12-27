extends RefCounted
## A genuine empty aisle between A and B. Only the static service lift
## is part of the fixture. Leave both dispatch pads at full width.
const Guide = preload("res://village/motor_book.gd")
const Fleet = preload("res://jobs/fleet_model.gd")
const Chapter = Guide.Chapter
const INK := "394553"
const GOLD := "fab550"
const TEAL := "2b8b86"
const MILK := "fff4d3"
const BENCH := Vector2(-108.52,109.17)
var bench: Node3D
var lift: Node3D
var rig: Node3D
var shown := -1
var damage := -1
var marks := []
var flat: Node3D
var glass: Node3D
var door: Node3D
var steam: Node3D
var markers := []
var cases := [null,null]
var binder := [-1,-1]
var shape: StaticBody3D
var hitbox: CollisionShape3D

static func spot(model: int,k: int) -> Vector2:
	var length: float = Guide.Car.DATA[model][1]
	var width: float = Guide.Car.DATA[model][0]*.5+.655
	match k:
		0: return Guide.WORK+Vector2(.0,length*.5+.637)
		1: return Guide.WORK+Vector2(width,.327*length)
		2: return Guide.WORK+Vector2(-width,.398*length)
		3: return Guide.WORK+Vector2(-width,-.156*length)
		4: return Guide.WORK+Vector2(.681,length*.5+.432)
		5: return Guide.WORK+Vector2(.21,-length*.5-.551)
		6: return Guide.WORK+Vector2(width,.114*length)
	return Guide.WORK+Vector2(width,-.266*length)

func mount(g,s,area):
	shown = -1
	damage = -1
	markers.clear()
	lift = g.group(area,Chapter.point(Guide.WORK,.044))
	var posts: Node3D = g.group(lift)
	g.box(posts,Vector3(0,.011,0),Vector3(4.29,.051,7.98),"536574")
	for d in [-1.,1.]:
		g.box(posts,Vector3(d*1.107,.089,0),Vector3(.704,.133,7.65),"798e97")
		for j in 13:
			g.box(posts,Vector3(d*2.022,.064,-3.552+.582*j),Vector3(.15,.023,.41),GOLD)
		g.box(posts,Vector3(d*1.835,.311,-3.576),Vector3(.225,.581,.239),TEAL)
		g.box(posts,Vector3(d*1.835,.646,-3.576),Vector3(.254,.092,.265),GOLD)
	g.batch_props(posts)
	shape = StaticBody3D.new()
	lift.add_child(shape)
	shape.collision_layer = 0
	g.solid(shape,Vector3(0,.986,0),Vector3(1.,1.,1.))
	hitbox = shape.get_child(0)
	bench = g.group(area,Chapter.point(BENCH))
	g.box(bench,Vector3(0,.478,0),Vector3(2.66,.916,.724),TEAL)
	g.box(bench,Vector3(0,.951,0),Vector3(2.756,.108,.839),MILK)
	for i in 6:
		g.box(bench,Vector3(-1.078+i*.429,1.128,.038),Vector3(.352,.245,.468),[GOLD,"c6825b",INK][i%3])
		g.box(bench,Vector3(-1.078+i*.429,1.179,.269),Vector3(.18,.088,.021),MILK)
	g.batch_props(bench)
	s.sign_at(bench,Vector3.UP*1.66,"경매 · 정비 선반",TEAL,.006)
	for p in 2:
		var marker: Node3D = g.group(area)
		g.ball(marker,Vector3.ZERO,Vector3(.231,.231,.231),g.COATS[p],12)
		marker.hide()
		markers.append(marker)

func vacant(g,s,kind: int) -> bool:
	var zone := Rect2(Guide.WORK-Vector2(1.947,3.89),Vector2(3.894,7.78))
	for p in 2:
		if zone.has_point(g.life.workshop.here(p)): return false
	for r in s.rigs:
		if r.available and r.visible:
			var probe: Vector3 = r.to_local(s.scenery.to_global(Chapter.point(Guide.WORK)))
			var ex := Vector2(absf(r.basis.x.x),absf(r.basis.x.z))
			var ez := Vector2(absf(r.basis.z.x),absf(r.basis.z.z))
			var pad := Vector2(Guide.Car.DATA[kind][0]*.5+.122,Guide.Car.DATA[kind][1]*.5+.129)
			if absf(probe.x)<r.spec[0]*.5+ex.dot(pad) and absf(probe.z)<r.spec[1]*.5+ez.dot(pad): return false
	for j in s.goods.size():
		if s.state[j] in [s.LOOSE,s.RACK,s.RESTING] and zone.grow(.32).has_point(s.flat(s.goods[j].position+s.datum)): return false
	return true

func show_car(g,lot: int):
	if is_instance_valid(rig): rig.queue_free()
	rig = null
	shape.collision_layer = 0
	shown = lot
	damage = -1
	marks.clear()
	flat = null
	glass = null
	door = null
	if lot<0: return
	var kind := Guide.kind(lot)
	var span: Array = Guide.Car.DATA[kind]
	var depth: float = span[1]
	var width: float = span[0]
	rig = g.group(lift,Vector3.UP*.155)
	rig.rotation.y = PI
	var car := Fleet.new()
	if not car.load_model(kind,rig): return
	car.set_finish(Color(Guide.Fleet.COLORS[lot%10+1]))
	door = car.part("door0")
	glass = car.part("pane0")
	if not glass: glass = car.part("window0")
	if not car.wheels.is_empty(): flat = car.wheels[0]
	var height: float = span[6]+1.269
	var size := Vector3(width,.84*height,depth*.966)
	hitbox.shape.size = size
	hitbox.position = Vector3.UP*(size.y*.5+.064)
	shape.collision_layer = 1
	var offset := float(span[6])
	for i in 8:
		var root: Node3D = g.group(rig)
		marks.append(root)
		match i:
			0:
				steam = root
				for k in 4:
					g.ball(root,Vector3(-.274+.079*k,height-.469+.256*k,-depth*.455),Vector3.ONE*(.192+.102*k),"6d6a67",12)
			1:
				for k in 3: g.box(root,Vector3(-width*.501,.262+.072*k,-depth*.31),Vector3(.096,.045,.32),"d77946")
			2:
				g.box(root,Vector3(0,offset+.073,-depth*.5),Vector3(.587,.19,.045),"633839")
				for k in [-1.,1.]: g.box(root,Vector3(k*.166,offset+.08,-depth*.5-.027),Vector3(.073,.091,.039),GOLD)
			3:
				for k in 4: g.ball(root,Vector3(width*.477,.68+.03*k,.13*depth),Vector3(.167,.364,.632),INK,12)
			4:
				for k in [-1,1]: g.box(root,Vector3(.0,height-.711,-depth*.454),Vector3(.043,.699,.053),MILK).rotation.z = .46*k
			5:
				for side in [-1.,1.]:
					for k in 6:
						g.ball(root,Vector3(width*.489*side,.76+.083*sin(k*1.3),(.228+.036*cos(k))*depth),Vector3(.145,.342,.481),"9c5333" if k%2 else "aa652f",12)
			6:
				if not door: g.box(root,Vector3(-width*.502,1.106,-depth*.264),Vector3(.06,.933,.79),INK)
			7:
				for side in [-1,1]:
					g.box(root,Vector3(width*.489*side,.64,.02),Vector3(.095,.194,depth*.839),"8f7858")
		g.batch_props(root)

func defects(mask: int):
	if damage==mask: return
	damage = mask
	for i in marks.size(): marks[i].visible = bool(mask&(1<<i))
	if is_instance_valid(flat): flat.scale.y = .61 if mask&2 else 1.
	if is_instance_valid(glass): glass.visible = not bool(mask&16)
	if is_instance_valid(door): door.visible = not bool(mask&64)

func hands(g,p: int,id: int):
	if id<0 and binder[p]==id: return
	var u = g.current(p)
	var holder = u.dolls[p].root
	if binder[p]==id and (id<0 or (is_instance_valid(cases[p]) and cases[p].get_parent()==holder)): return
	if is_instance_valid(cases[p]): cases[p].queue_free()
	cases[p] = null
	binder[p] = id
	if id<0: return
	var n: Node3D = g.group(holder,Vector3(0,.347,.624))
	cases[p] = n
	if id==1:
		g.cylinder(n,Vector3.ZERO,.341,.213,INK).rotation.x = PI*.5
		g.cylinder(n,Vector3.ZERO,.196,.231,MILK).rotation.x = PI*.5
	else:
		g.box(n,Vector3.ZERO,Vector3(.787,.361,.377),GOLD if id%2 else TEAL,.062)
		for d in [-1,1]: g.box(n,Vector3(.219*d,0,0),Vector3(.077,.366,.386),MILK)

func update(g,s,b,dt: float):
	if not is_instance_valid(lift) or not s: return
	var w: Array = b.data().w
	var lot := int(w[0]) if w else -1
	if shown!=lot: show_car(g,lot)
	if lot>=0:
		defects(int(w[2]))
		if damage&1 and is_instance_valid(steam):
			steam.position.y = .109*sin(g.life.pulse*4.)
			steam.scale.x = .913+.116*sin(g.life.pulse*3.71)
	var near: bool = b.near(g.my,Guide.WORK,115.)
	if lift.visible!=near:
		lift.visible = near
		bench.visible = near
	# Empty hands and no pending diagnosis are the normal driving case.
	# Avoid inspecting both skeletons or dirtying hidden markers each tick.
	if lot<0 and binder[0]<0 and binder[1]<0 and b.held[0]<0 and b.held[1]<0:
		for m in markers:
			if m.visible: m.hide()
		return
	for p in 2:
		hands(g,p,b.held[p])
		var k := int(b.requested[p])
		markers[p].visible = near and k>=0 and lot>=0
		if not markers[p].visible: continue
		var destination := BENCH if b.held[p]<0 else spot(Guide.kind(lot),k)
		markers[p].position = Chapter.point(destination,1.536+.132*cos(g.life.pulse*3.+p))
		markers[p].rotation.z += dt*1.56

func close():
	for p in 2:
		if is_instance_valid(cases[p]): cases[p].queue_free()
		cases[p] = null
		binder[p] = -1
