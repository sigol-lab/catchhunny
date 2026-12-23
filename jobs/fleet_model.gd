extends RefCounted

const FILES = ["mini","","van","","","crane","tow","cart","tractor","scooter","trolley","mower","boat","ladder","skylift","loader","tipper","mixer","fire","sweeper","roller","dozer","logger","auger","refuse","moving"]
static var cache := {}
var model: Node3D
var wheels := []
var panels := []

func part(id: String):
	return model.find_child(id,true,false)

func load_model(k,parent):
	if not cache.has(k):
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		if doc.append_from_file("res://assets/vehicles/fleet/"+FILES[k]+".glb",state)!=OK:
			return false
		var scene := doc.generate_scene(state)
		var packed := PackedScene.new()
		var err := packed.pack(scene)
		scene.free()
		if err!=OK:
			return false
		cache[k] = packed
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

func repaint(mat):
	for panel in panels:
		panel[0].set_surface_override_material(panel[1],mat)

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
