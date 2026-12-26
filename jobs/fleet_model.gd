extends RefCounted

const FILES = ["mini","","van","fork","digger","crane","tow","cart","tractor","scooter","trolley","mower","boat","ladder","skylift","loader","tipper","mixer","fire","sweeper","roller","dozer","logger","auger","refuse","moving"]
static var cache := {}
var model: Node3D
var wheels := []
var panels := []
var belts: Array[MultiMesh] = []
var travel := [0.0,0.0]
var centers := 2.36
var radius := 0.355
var track_y := 0.42
var half_gauge := 0.998
var links := 40

func part(id: String):
	return model.find_child(id,true,false)

# A source belongs to one loading job. Only publish a fully packed scene,
# even if two errands ask for the same model on the same frame.
static func read_source(k: int) -> Array:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file("res://assets/vehicles/fleet/"+FILES[k]+".glb",state)!=OK:
		return []
	return [doc,state]

static func pack_source(k: int,source: Array) -> bool:
	if cache.has(k): return true
	if source.is_empty(): return false
	var scene: Node = source[0].generate_scene(source[1])
	if not scene: return false
	var packed := PackedScene.new()
	var err := packed.pack(scene)
	scene.free()
	if err!=OK: return false
	cache[k] = packed
	return true

func load_model(k,parent):
	if not cache.has(k) and not pack_source(k,read_source(k)): return false
	model = cache[k].instantiate()
	parent.add_child(model)
	for m in model.find_children("*","MeshInstance3D",true,false):
		if m.name.begins_with("front") or m.name.begins_with("axle"):
			wheels.append(m)
		for i in m.mesh.get_surface_count():
			var mat = m.mesh.surface_get_material(i)
			if mat and mat.resource_name=="enamel":
				panels.append([m,i])
	return true

func repaint(mat: BaseMaterial3D):
	# The garage palette is shared. Keep the GLB's texture maps and UV
	# settings on reskinned panels without modifying a cached source.
	var colors := {}
	for panel in panels:
		var source: BaseMaterial3D = panel[0].mesh.surface_get_material(panel[1])
		if not colors.has(source):
			colors[source] = mat
			for channel in BaseMaterial3D.TEXTURE_MAX:
				if source.get_texture(channel):
					var tinted: BaseMaterial3D = source.duplicate()
					tinted.albedo_color = Color(mat.albedo_color,source.albedo_color.a)
					colors[source] = tinted
					break
		panel[0].set_surface_override_material(panel[1],colors[source])

func set_finish(color: Color):
	# Tint only the painted metal. Leave wheels, glass, branding and lamps
	# on their own materials. Removing the override restores the exact GLB.
	var shades := {}
	for panel in panels:
		if color.a<=0:
			panel[0].set_surface_override_material(panel[1],null)
			continue
		var source: BaseMaterial3D = panel[0].mesh.surface_get_material(panel[1])
		if not shades.has(source):
			var coating: BaseMaterial3D = source.duplicate()
			coating.albedo_color = Color(color,source.albedo_color.a)
			shades[source] = coating
		panel[0].set_surface_override_material(panel[1],shades[source])

func bind_cab(cab,glass,lights,stops):
	for pair in [["door",cab.doors],["window",cab.windows],["wiper",cab.wipers],["window",glass],["pane",glass],["light",lights],["stop",stops]]:
		for i in 2:
			var m = part(pair[0]+str(i))
			if m:
				pair[1].append(m)
	if part("hood"):
		cab.hood = part("hood")

func build(r):
	if not load_model(r.kind,r.shell):
		return false
	bind_cab(r.controls_cab,r.glass,r.lights,r.blinkers)
	r.steering = part("steering")
	var trailer = part("trailer")
	for wheel in wheels:
		var parent = trailer if wheel.get_parent()==trailer else r.under
		var axis = r.site.game.group(parent,wheel.position)
		wheel.reparent(axis,false)
		wheel.position = Vector3.ZERO
		r.wheels.append([axis,wheel,axis.position.y,wheel.name.begins_with("front")])
	if part("tray"):
		r.plate = part("tray")
		r.tail = part("gate")
	if part("hatch"):
		r.head = part("hatch")
	match r.kind:
		r.FORK:
			r.column = part("mast")
			r.plate = part("carriage")
			r.bucket = r.site.group(Vector3(0,0.13,-0.77),r.plate)
		r.DIGGER:
			r.head = part("turret")
			r.column = part("boom")
			r.beam = part("stick")
			r.bucket = part("scoop")
			set_tracks(r,"tracks")
		r.DOZER:
			centers = 3.076
			radius = 0.413
			track_y = 0.486
			half_gauge = 1.044
			links = 48
			set_tracks(r,"track")
		r.TOW:
			r.bucket = r.site.group(Vector3.ZERO)
			r.wire = r.site.cord(r.site,r.INK,0.06)
			r.dot(r.bucket,Vector3.ZERO,Vector3.ONE*0.25,r.GOLD)
		r.TRACTOR:
			r.blade = part("plow")
			r.trail = trailer
			trailer.reparent(r.site,false)
		r.MOWER:
			r.blade = part("plow")
			r.bucket = part("cutter")
			r.plate = part("gauge")
	return true

# Keep the live joints, pistons and their child pivots.
func swap(id,anchor):
	var obj = part(id)
	for old in anchor.get_children():
		if old is MeshInstance3D:
			old.free()
	obj.reparent(anchor,false)
	obj.transform = Transform3D.IDENTITY

func tools(r):
	match r.kind:
		r.CRANE: swap("boom",r.column)
		r.LADDER:
			swap("rail0",r.column)
			swap("rail1",r.beam)
			swap("rail2",r.tool.shaft)
			swap("basket",r.bucket)
		r.SKYLIFT: swap("basket",r.bucket)
		r.LOADER: swap("scoop",r.bucket)
		r.TIPPER: swap("tip",r.plate)
		r.MIXER: swap("barrel",r.beam)
		r.FIRE: swap("monitor",r.column)
		r.SWEEPER:
			for i in 2:
				swap("brush"+str(i),r.tool.drums[i])
		r.ROLLER: swap("drum",r.bucket)
		r.DOZER: swap("blade",r.bucket)
		r.LOGGER:
			for i in 2:
				swap("jaw"+str(i),r.tool.arms[i][0])
		r.AUGER: swap("bit",r.bucket)
		r.REFUSE: swap("crusher",r.tail)

func set_tracks(r,body: String):
	for i in 2:
		var shoe: MeshInstance3D = part("shoe"+str(i))
		var chain := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = shoe.mesh
		mm.instance_count = links
		chain.multimesh = mm
		chain.position.x = shoe.position.x
		shoe.get_parent().add_child(chain)
		shoe.free()
		belts.append(mm)
		move_belt(i,0.0)
	part(body).reparent(r.under,false)

# One repeated tread mesh per side follows the two idlers and straight runs.
# Opposite velocities allow a zero-radius turn, even when the cab faces backwards.
func move_belt(side: int,metres: float):
	var pitch := (centers*2+TAU*radius)/links
	travel[side] = fposmod(travel[side]+metres,pitch)
	var mm := belts[side]
	for j in links:
		var d: float = travel[side]+j*pitch
		var a := 0.0
		var z := 0.0
		if d<centers:
			z = centers*0.5-d
		elif d<centers+PI*radius:
			a = (d-centers)/radius
			z = -centers*0.5-sin(a)*radius
		elif d<2*centers+PI*radius:
			a = PI
			z = d-1.5*centers-PI*radius
		else:
			a = PI+(d-2*centers-PI*radius)/radius
			z = centers*0.5-sin(a)*radius
		mm.set_instance_transform(j,Transform3D(Basis(Vector3.RIGHT,-a),Vector3(0,track_y+radius*cos(a),z)))
