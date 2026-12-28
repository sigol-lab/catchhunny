extends SceneTree
const Game = preload("res://net/session.gd")
const Rig = preload("res://jobs/rig.gd")
var g := Game.new()
var peer := Game.new()
var view := SubViewport.new()
var errors := 0
var frames := 0
var yard

func _initialize():
	call_deferred("start")

func check(ok: bool,reason: String):
	if not ok:
		errors += 1
		print("FAIL ",reason)

func sync():
	var msg := g.live_frame()
	check(msg.size()<1080,"over limit "+str(msg.size()))
	peer.on_packet("F",msg)
	check(peer.job==g.job and peer.seat==g.seat,"seat snapshot")
	if g.job in [40,42] and peer.site:
		for i in yard.rigs.size():
			var r: Rig = yard.rigs[i]
			var other: Rig = peer.site.rigs[i]
			check(other.pilot==r.pilot and other.rider==r.rider and other.target_pose.origin.distance_to(r.position)<0.001,"vehicle state "+str(i))
			check(absf(other.reach-r.reach)<0.01 and absf(other.height-r.height)<0.01 and r.open==other.open,"attachment drift")
		check(peer.site.hand==yard.hand,"grips")
		check(peer.site.state==yard.state and peer.site.owner_id==yard.owner_id,"cargo owners")

func advance(n: int):
	for j in n:
		await physics_frame
		frames += 1
		g.tick(1.0/60)
		if frames%15==0:
			sync()
			g.animate(1.0/60)
			peer.animate(1.0/60)

func check_model(r: Rig):
	if r.kind==Rig.PICKUP:
		check(r.pickup!=null,"pickup GLB")
		return
	check(r.fleet_model!=null,"requires GLB for "+r.NAMES[r.kind])
	if not r.fleet_model:
		return
	if r.kind==Rig.FORK:
		check(r.column.name=="mast" and r.plate.name=="carriage" and r.plate.get_parent()==r.column and r.bucket.get_parent()==r.plate,"fork carriage and grab point")
	if r.kind==Rig.DIGGER:
		check(r.head.name=="turret" and r.column.get_parent()==r.head and r.beam.get_parent()==r.column and r.bucket.get_parent()==r.beam,"hydraulic arm")
		check_scoop(r)
		var local := r.head.to_local(r.seat_frame(r.pilot).origin)
		check(local.is_equal_approx(Vector3(-0.5,0.06,-0.08)),"turret seat")
	if r.kind in [Rig.DIGGER,Rig.DOZER]:
		var parts: int = 40 if r.kind==Rig.DIGGER else 48
		check(r.fleet_model.belts.size()==2,"two tracks")
		for belt in r.fleet_model.belts:
			check(belt.instance_count==parts and belt.mesh!=null,"track link meshes")

func check_scoop(r: Rig):
	# Measure the shipped mesh in wrist coordinates, including the actual
	# teeth. A correctly oriented invisible grab marker alone is insufficient.
	var parts: Array = r.bucket.find_children("*","MeshInstance3D",true,false)
	if r.bucket is MeshInstance3D:
		parts.append(r.bucket)
	var vertices := PackedVector3Array()
	var edge := -INF
	var heel := INF
	for part in parts:
		var xf: Transform3D = r.bucket.global_transform.affine_inverse()*part.global_transform
		for n in part.mesh.get_surface_count():
			for v in part.mesh.surface_get_arrays(n)[Mesh.ARRAY_VERTEX]:
				var point: Vector3 = xf*v
				edge = maxf(edge,point.z)
				heel = minf(heel,point.z)
				vertices.append(point)
	check(edge>0.90 and heel> -0.52,"cutting edge faces the operator "+str(Vector2(heel,edge)))
	var saved := Vector3(r.reach,r.height,r.tilt)
	var minimum := INF
	for arm in [2.039,4.0,5.277]:
		r.reach = arm
		r.height = 0.349
		for curl in [-1.228,-0.81,-0.39,0.0,0.42,0.83,1.19]:
			r.tilt = curl
			r.update_gear()
			var pose := r.global_transform.affine_inverse()*r.bucket.global_transform
			for vertex in vertices:
				minimum = minf(minimum,(pose*vertex).y)
			var tip := r.bucket.to_local(r.tool.tip_position())
			check(absf(tip.z-edge)<0.08 and absf(tip.y+0.31)<0.01,"tip follows teeth")
	# At intermediate curls a wear plate can be lower than both the
	# heel and the teeth. Project the mesh into the hinge plane; a lowest
	# point under any rotation is on this convex hull. Keep all of the
	# original full-mesh and grab-point checks above.
	var section := PackedVector2Array()
	for point in vertices:
		section.append(Vector2(point.y,point.z))
	var outline := Geometry2D.convex_hull(section)
	check(outline.size()>=3,"bucket profile")
	for arm in [2.039,4.0,5.277]:
		r.reach = arm
		for millirad in range(-1228,1191):
			r.tilt = millirad*.001
			r.update_gear()
			var pose := r.global_transform.affine_inverse()*r.bucket.global_transform
			for yz in outline:
				minimum = minf(minimum,pose.origin.y+pose.basis.y.y*yz.x+pose.basis.z.y*yz.y)
	check(minimum>=0.,"bucket below ground "+str(minimum))
	r.reach = saved.x
	r.height = saved.y
	r.tilt = saved.z
	r.update_gear()
	print("Bucket range ",heel," / ",edge," ground clearance ",minimum)

func check_tracks_moved(r: Rig):
	if r.kind in [Rig.DIGGER,Rig.DOZER] and r.fleet_model:
		for dist in r.fleet_model.travel:
			check(dist>0.000001,"track motion "+r.NAMES[r.kind])

func check_repaint():
	# A paint upgrade should tint a replacement texture without erasing
	# the artwork, or affecting another vehicle using the same cached mesh.
	var model := preload("res://jobs/fleet_model.gd").new()
	var panel := MeshInstance3D.new()
	panel.mesh = BoxMesh.new()
	var original := StandardMaterial3D.new()
	original.resource_name = "enamel"
	original.vertex_color_use_as_albedo = true
	original.roughness = .389
	original.albedo_texture = GradientTexture1D.new()
	original.normal_texture = GradientTexture1D.new()
	original.albedo_color = Color(1,1,1,0.85)
	panel.mesh.material = original
	model.panels.append([panel,0])
	var factory := g.paint("256a69")
	var apricot := g.paint("f78c61")
	model.repaint(factory)
	var first = panel.get_active_material(0)
	model.repaint(apricot)
	var next = panel.get_active_material(0)
	check(first.albedo_texture==original.albedo_texture and next.albedo_texture==original.albedo_texture,"replacement image survives truck paint")
	check(next.normal_texture==original.normal_texture and next.albedo_color.a==original.albedo_color.a,"keep surface details")
	check(original.albedo_color.r==1 and next.albedo_color.r==apricot.albedo_color.r and not apricot.albedo_texture,"independent paint and untouched source")
	check(next.vertex_color_use_as_albedo and next.roughness==original.roughness,"preserve baked occlusion")
	for i in 160:
		model.repaint(factory if i%2==0 else apricot)
		check(panel.get_active_material(0)==(first if i%2==0 else next),"reuse shared finish")
	model.set_finish(Color.TRANSPARENT)
	check(panel.get_active_material(0)==original,"remove paint restores the supplied panel")
	panel.free()

func start():
	view.own_world_3d = true
	root.add_child(view)
	root.add_child(g)
	view.add_child(peer)
	peer.my = 1
	peer.online = true
	for node in [g,peer]:
		node.create_game(false)
		node.setup_work()
	check_repaint()
	g.configure_work(g.Job.TEST_YARD,false)
	yard = g.site
	await advance(4)
	sync()
	var count := 0
	for r in yard.rigs:
		var pn: int = r.kind%2
		var other := 1-pn
		var pos: Vector3 = r.position
		g.players[other].position = Vector3(0,0.05,0)
		g.players[pn].position = r.to_global(Vector3(r.spec[0]*0.5+0.76,0.08,r.spec[5]))
		await advance(4)
		g.act(pn,"ride")
		check(g.seat[pn] and r.mounted(pn),"board "+str(r.kind))
		check_model(r)
		if r.kind==Rig.TROLLEY:
			g.players[other].position = r.to_global(Vector3(0,0.08,1.49))
			g.act(other,"grab")
			check(r.pusher==other,"push")
			g.motion[other] = Vector2.UP
		elif r.two_seats():
			g.players[other].position = r.to_global(Vector3(-r.spec[0]*0.5-0.7,0.04,r.spec[5]))
			g.act(other,"ride")
			check(r.rider==other,"passenger")
			g.act(pn,"pull")
			check(r.pilot==other,"switch")
			g.act(other,"pull")
			g.act(other,"ride")
			check(not g.seat[other],"passenger exit")
		g.motion[pn] = Vector2.UP
		await advance(47)
		g.motion[pn] = Vector2(0.74,-0.64)
		await advance(13)
		check_tracks_moved(r)
		var moved := pos.distance_to(r.position)
		check(moved>0.62,"road "+str(r.kind)+" "+str(moved))
		g.motion = [Vector2.ZERO,Vector2.ZERO]
		if r.kind==Rig.TROLLEY:
			g.act(other,"grab")
			await advance(318)
		else:
			await advance(78)
		check(absf(r.speed)<0.45,"stop")
		var ht: float = r.height
		g.act(pn,"strap")
		if r.kind in [Rig.CRANE,Rig.DIGGER,Rig.FORK,Rig.TOW]:
			check(r.operating,"enter tool")
			g.motion[pn] = Vector2(-0.64,-0.74)
			await advance(36)
			g.motion[pn] = Vector2.ZERO
			check(absf(r.height-ht)>0.01 or absf(r.tilt)>0.03 or r.reach>4.2,"adjust gear")
		if r.kind==Rig.MOWER:
			check(r.blade_down,"mower")
		if r.kind==Rig.TRACTOR:
			check(not r.attached,"hitch")
		if r.kind==Rig.SKATE:
			g.act(pn,"grab")
			check(yard.flags[pn].is_finite(),"mark road")
		if r.kind==Rig.TROLLEY:
			check(r.speed>1.9,"air blower")
			await advance(190)
		g.act(pn,"recover")
		g.act(pn,"ride")
		await advance(5)
		check(not g.seat[pn] and not r.pinned,"recover and dismount "+str(r.kind))
		print("Tested ",r.NAMES[r.kind]," ",snappedf(moved,0.01)," m")
		count += 1
	check(count==12,"vehicle count")
	g.configure_work(g.Job.BIG_MOVE,false)
	await advance(18)
	check(g.truck.visible and g.truck.collision_layer==2,"truck after yard")
	if errors==0:
		print("PASS all 12 rigs, handovers, steering, tools, helper on trolley, snapshots, recovery")
	quit(int(errors!=0))
