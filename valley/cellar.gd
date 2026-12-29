extends RefCounted
## Replace only the floor under a home that has an actual stairwell or
## lift shaft. The annex remains its own open volume west of x = -14.
const K = preload("res://valley/build_kit.gd")
const S = preload("res://valley/shape.gd")
const PIT := -4.25
const MAIN := Rect2(-14,-25,41.5,50)
var below: Node3D
var upper: Node3D
var bridge: StaticBody3D
var platform: StaticBody3D
var cutouts := []
var limits := Rect2()
var stamp := ""
var on := false

static func split(p: Rect2,hole: Rect2) -> Array:
	if not p.intersects(hole): return [p]
	var v := p.intersection(hole)
	var pieces := []
	if v.position.x-p.position.x>.003: pieces.append(Rect2(p.position.x,p.position.y,v.position.x-p.position.x,p.size.y))
	if p.end.x-v.end.x>.003: pieces.append(Rect2(v.end.x,p.position.y,p.end.x-v.end.x,p.size.y))
	if v.position.y-p.position.y>.003: pieces.append(Rect2(v.position.x,p.position.y,v.size.x,v.position.y-p.position.y))
	if p.end.y-v.end.y>.003: pieces.append(Rect2(v.position.x,v.end.y,v.size.x,p.end.y-v.end.y))
	return pieces

func patches(rect: Rect2) -> Array:
	var a := [rect]
	for cut in cutouts:
		var b := []
		for slab in a: b.append_array(split(slab,cut))
		a = b
	return a

func center(r: Rect2,y: float) -> Vector3:
	var p := r.get_center()
	return Vector3(p.x,y,p.y)

func material(g,rect: Rect2,y: float,tone: String,style: int):
	for p in patches(rect):
		g.field_art.pave(g.box(upper,center(p,y-.017),Vector3(p.size.x,.034,p.size.y),tone,0),style,tone)

func close(space):
	if is_instance_valid(space):
		space.floor_shape.disabled = false
		space.ground_surface.show()
	if is_instance_valid(bridge): bridge.collision_layer = 0
	if is_instance_valid(platform): platform.collision_layer = 0
	S.drop(below)
	S.drop(upper)
	stamp = ""
	on = false
	cutouts.clear()

func update(g,where: Node3D,space,rows: Array):
	var plan := []
	var exists := false
	for r in rows:
		if K.shaft(r): plan.append(K.cover(r))
		if r[K.FLOOR]<0: exists = true
	if not exists and plan.is_empty():
		if on: close(space)
		return
	var signature := str([space.wings,plan])
	if stamp==signature and is_instance_valid(below): return
	close(space)
	stamp = signature
	cutouts = plan
	on = true
	limits = K.L.land(space.wings).grow(.681)
	below = g.group(where)
	upper = g.group(where)
	bridge = S.fixed(upper)
	platform = S.fixed(below)
	space.floor_shape.disabled = true
	space.ground_surface.hide()
	for slab in patches(MAIN):
		S.shape(bridge,center(slab,-.11),Vector3(slab.size.x,.221,slab.size.y))
	for plot in [Rect2(-14,-65,87,130),Rect2(-73,-65,43,130),Rect2(-30,-65,16,57),Rect2(-30,8,16,57)]:
		material(g,plot,.003,"82ae6d",g.field_art.MEADOW)
	material(g,Rect2(-11.589,-8.832,16.27,6.64),.039,"c28c59",g.field_art.BOARDS)
	material(g,Rect2(-3.417,-8.79,8.014,6.67),.052,"ab704b",g.field_art.BOARDS)
	material(g,Rect2(-6.967,-2.25,3.71,.627),.064,"946341",g.field_art.BOARDS)
	material(g,Rect2(-55,9.732,105,4.362),.021,"b68863",g.field_art.DIRT)
	material(g,Rect2(5.,-.489,6.,15.497),.042,"c19971",g.field_art.BRICK)
	material(g,Rect2(4.631,-8.844,6.837,8.831),.061,"8e9a99",g.field_art.SLAB)
	if space.wings&K.L.NORTH: material(g,Rect2(-11.991,-15.938,23.922,5.918),.04,"b38964",g.field_art.BRICK)
	if space.wings&K.L.EAST: material(g,Rect2(12.05,-9.916,7.894,9.909),.04,"9ca7a1",g.field_art.SLAB)
	# Keep the cutaway embedded in the landscape when viewed downstairs.
	for slab in split(Rect2(-46,-37,98,78),limits.grow(.238)):
		for part in split(slab,Rect2(-30,-8,16,16)):
			g.field_art.pave(g.box(below,center(part,-.199),Vector3(part.size.x,.311,part.size.y),"739561",0),g.field_art.MEADOW,"77915a")
	var foot := center(limits,PIT-.136)
	var span := limits.size
	S.shape(platform,foot,Vector3(span.x,.272,span.y))
	g.field_art.pave(g.box(below,foot,Vector3(span.x,.284,span.y),"757b7b",0),g.field_art.SLAB,"777a76")
	for axis in [0,2]:
		for side in [-1.,1.]:
			var wall := center(limits,PIT*.5)
			wall[axis] += side*((span.x if axis==0 else span.y)*.5+.126)
			var size := Vector3(.26,-PIT,span.y+.47) if axis==0 else Vector3(span.x,-PIT,.257)
			S.part(g,platform,wall,size,"929592")
			var front := wall
			front[axis] -= side*.157
			for i in 2: g.box(below,front-Vector3.UP*(.52+.391*i),size*Vector3(1.,.044,1.),"dda33c" if i else "4d5f5e")
	for x in [limits.position.x+4.108,limits.get_center().x,limits.end.x-4.108]:
		for z in [limits.position.y+4.984,limits.end.y-4.984]:
			var v := Vector3(x,-.518,z)
			var keep := true
			for r in plan:
				if r.grow(1.166).has_point(Vector2(x,z)): keep = false
			if not keep: continue
			g.box(below,v,Vector3(2.211,.162,.437),"43565c")
			for i in [-1.,1.]: g.box(below,v+Vector3(0,-.086,i*.126),Vector3(1.984,.083,.117),"fff5d9")
			S.light(below,v-Vector3.UP*.261,9.161,"ffebc5",2.146)
	for i in 7:
		var v := foot+Vector3(-7.456+i*2.52,.17,span.y*.265)
		g.box(below,v,Vector3(1.42,.031,.079),"dfbc6b",.012)
	g.batch_props(below)
	g.batch_props(upper)

func reveal(hidden: bool):
	if not on or not is_instance_valid(upper): return
	upper.visible = not hidden
