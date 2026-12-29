extends RefCounted
## The existing furniture body, stable index, mass and delivery ticket never
## change. The folded boards use a smaller *actual* box. Retain the same
## inventory and CG through saves, truck slots and a guest reconnect.
const F = preload("res://furniture.gd")
const FLAT := [0,1,4,5,6,10,14,15,16,17]
var packed_mask := 0
var panes := 0
var leaves := 0
var kits := {}
var offcuts := {}

func compact(i: int) -> bool:
	return bool(packed_mask&(1<<i))

func dimensions(i: int) -> Vector3:
	var full: Vector3 = F.DATA[i][2]
	if not compact(i): return full
	return Vector3(clampf(full.x*.51,.74,1.204),minf(full.y*.56,.71),minf(full.z*.88,.76))

func create(g,i: int):
	var display: Node3D = g.cargo_draw.roots[i]
	var list := []
	for child in display.get_children():
		if child!=g.cargo_name[i] and child!=g.cargo_bands[i]: list.append([child,child.visible])
	var box: Node3D = g.group(display)
	var sz := dimensions(i)
	var hue: String = F.DATA[i][3]
	for j in 5:
		g.box(box,Vector3.UP*(j-2)*sz.y/5.,Vector3(sz.x-.02,.181*sz.y,sz.z-.02),hue if j%2 else "ce9964",.023)
	for sign0 in [-1,1]:
		g.box(box,Vector3(sign0*sz.x*.295,0,0),Vector3(.054,sz.y+.023,sz.z+.017),"535363",.023)
		g.box(box,Vector3(sign0*sz.x*.295,.016,sz.z*.5),Vector3(.113,.101,.045),"d6ad5a",.018)
	g.box(box,Vector3(.086,sz.y*.5+.005,.04),Vector3(.264,.019,.173),"f9efd7")
	g.batch_props(box)
	kits[i] = [list,box]

func shape(g,i: int,fold: bool,raise_body: bool):
	if i<0 or i>=g.loads.size() or i not in FLAT or fold==compact(i): return
	var old := dimensions(i)
	packed_mask ^= 1<<i
	var dim := dimensions(i)
	var b: RigidBody3D = g.loads[i]
	if not kits.has(i): create(g,i)
	for saved in kits[i][0]: saved[0].visible = not fold and saved[1]
	kits[i][1].visible = fold
	g.cargo_name[i].position.y = dim.y*.5+.33
	g.cargo_name[i].text = "%02d"%(i+1)+("  분해" if fold else "")
	var box: BoxShape3D = b.get_child(0).shape
	box.size = dim
	if raise_body:
		b.position.y += (dim.y-old.y)*.5+.037
		b.linear_velocity = Vector3.ZERO
		b.angular_velocity = Vector3.ZERO
		b.sleeping = false
		b.reset_physics_interpolation()
	g.cargo_bands[i].scale = dim/F.DATA[i][2]
	b.force_update_transform()

func free_place(g,body: Node3D,center: Vector3,size: Vector3) -> bool:
	var shape0 := BoxShape3D.new()
	shape0.size = size*Vector3(.982,.96,.981)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape0
	q.transform = Transform3D(body.global_basis,center)
	q.collision_mask = 1|2|8|32
	var exclusions: Array[RID] = [body.get_rid()]
	# An existing window or door shares a jamb with the house's own walls.
	# Exclude only that footprint. People, cargo and adjacent leaves still count.
	if body is StaticBody3D or (g.route.ivy and body in g.route.screens.leaves): exclusions.append(g.route.ground.get_rid())
	q.exclude = exclusions
	return g.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()

func fold(g,i: int) -> bool:
	if not g.moving_job() or i not in FLAT or g.bay[i]!=g.FREE or g.grabbing.has(i) or g.spare_grip.has(i): return false
	var b: RigidBody3D = g.loads[i]
	if b.basis.y.y<.87 or b.linear_velocity.length()>1.25: return false
	var full: Vector3 = F.DATA[i][2]
	if compact(i) and not free_place(g,b,b.global_position+Vector3.UP*((full.y-dimensions(i).y)*.5+.061),full): return false
	shape(g,i,not compact(i),true)
	return true

func panel(g,i: int,door: bool) -> bool:
	if not g.moving_job() or i<0 or i>9: return false
	var site = g.route
	var targets = site.screens.leaves if door and site.ivy else ([] if door else site.panels)
	if i>=targets.size() or not door and (not site.panel_active(i) or (site.shattered&(1<<i))): return false
	var body = targets[i]
	var exists: bool = (leaves if door else panes)&(1<<i)!=0
	var dim: Vector3 = body.get_child(0).shape.size
	var center: Vector3 = body.get_child(0).global_position
	if exists and not free_place(g,body,center,dim): return false
	panels(g,panes^(0 if door else 1<<i),leaves^(1<<i if door else 0))
	return true

func panels(g,windows: int,doors: int):
	var site = g.route
	panes = windows&((1<<site.panels.size())-1)
	leaves = doors&63 if site.ivy else 0
	site.removed = panes
	site.set_glass(site.shattered,false)
	if site.ivy:
		for i in site.screens.leaves.size():
			var b: RigidBody3D = site.screens.leaves[i]
			var take := bool(leaves&(1<<i))
			b.visible = not take
			b.collision_layer = 0 if take or not site.visible else 1
			b.freeze = take or g.guest_view or not site.visible
			if take: b.linear_velocity = Vector3.ZERO
	# A board and the brass hinges remain at the edge of the opening.
	# They identify the reassembly point without blocking either path.
	for token in offcuts:
		if is_instance_valid(offcuts[token]): offcuts[token].hide()
	for i in 16:
		if ((panes|(leaves<<10))&(1<<i))==0: continue
		if not offcuts.has(i) or not is_instance_valid(offcuts[i]):
			var body: Node3D = site.panels[i] if i<10 else site.screens.leaves[i-10]
			var pile = g.group(site,body.position+body.basis.z*1.52)
			pile.basis = body.basis
			for j in 3:
				g.box(pile,Vector3(.092*j,.83,-.04*j),Vector3(.063,1.66,.599),"7eb2c4" if i<10 else "a8724a").rotation.z = .07
			for h in [.22,1.11]: g.box(pile,Vector3(.133,h,-.04),Vector3(.364,.074,.681),"e4be6e")
			offcuts[i] = pile
		offcuts[i].show()

func restore(g,folded: int,windows: int,doors: int):
	if folded!=packed_mask:
		for i in FLAT: shape(g,i,bool(folded&(1<<i)),false)
	if g.route and (panes!=windows or leaves!=doors): panels(g,windows,doors)

func reset(g):
	if packed_mask or panes or leaves: restore(g,0,0,0)
	for a in offcuts.values():
		if is_instance_valid(a): a.queue_free()
	offcuts.clear()

func append(f: PackedFloat32Array):
	if not packed_mask and not panes and not leaves: return
	# The legacy snapshot has no tail. Accept it as all pieces assembled.
	f.append_array([packed_mask&1023,packed_mask>>10,panes|(leaves<<10)])
