extends SceneTree
const Room = preload("res://net/session.gd")
var g := Room.new()
var errors := 0
var baseline := {}

func _initialize():
	call_deferred("run")

func step(count: int):
	for i in count:
		g.tick(1./60.)
		await physics_frame

func check(ok: bool,label: String) -> bool:
	if not ok:
		errors += 1
		print("FAIL ",label)
	return ok

## Cover the two halves of an indoor visit: nothing outside participates
## in the physics world, yet the same crew and parked bodies return.
var checks := 0

func swap(to: int):
	g.round_id += 1
	g.configure_work(to,false)
	await physics_frame
	await physics_frame
	check(g.job==to,"transition")

func bodies(town,active: bool):
	var all := {}
	var world: RID = g.get_world_3d().space
	for n in town.find_children("*","PhysicsBody3D",true,false):
		var space: RID = PhysicsServer3D.body_get_space(n.get_rid())
		if active and space!=world or not active and space.is_valid():
			check(false,"physics retained "+str([active,n.get_path(),space,world,n.disable_mode]))
			return
		all[n.get_instance_id()] = true
	if baseline.is_empty(): baseline = all
	var count := all.size()
	check(all==baseline and all.has(town.rigs[3].get_instance_id()) and all.has(town.goods[0].get_instance_id()) and count>town.rigs.size()+town.goods.size(),"same vehicle, cargo and street bodies")
	print("bodies ",count," active ",active)
	checks += count

func run():
	root.add_child(g)
	g.create_game(false)
	g.setup_work()
	g.book.memory_only = true
	g.online = true
	g.started = true
	await swap(g.Job.VILLAGE)
	var town = g.site
	var truck = town.rigs[3]
	var left := Vector3(-61,0,-14)
	truck.transform = Transform3D(Basis.IDENTITY,left)
	truck.target_pose = truck.transform
	truck.update_gear()
	truck.contacts.sync_guard()
	g.Space.place_vehicle(truck)
	town.mount_item(truck,0,0)
	town.settling.clear()
	town.follow_cargo()
	var original = town.goods[0]
	var pos: Vector3 = original.position
	g.elapsed = 637.82
	await step(6)
	var before := g.elapsed
	bodies(town,true)
	for k in 2:
		await swap(g.Job.HOME)
		if not check(g.visit.resting_town==town and not g.street() and not town.visible,"retained while home"): break
		bodies(town,false)
		await step(18)
		g.animate(.016)
		check(g.home.space.visible and g.home.space.base.collision_layer!=0 and not g.street(),"home only")
		check(truck.position.distance_to(left)<.1 and original.position.distance_to(pos)<.15,"inactive load stable")
		await swap(g.Job.VILLAGE)
		check(g.site==town and g.street()==town and town.visible and not g.home.space.visible,"same village")
		bodies(town,true)
		check(g.site.goods[0]==original and town.state[0]==town.CARGO and town.owner_id[0]==3,"exact cargo")
		check(not g.seat.has(true) and truck.pilot==-1 and truck.rider==-1,"crew on foot")
		check(absf(g.elapsed-before)<.05 and g.book.data.rows.is_empty(),"town clock and ledger")
		if errors: break
	if errors:
		quit(1)
		return
	await swap(g.Job.HOME)
	g.village.layout.rev += 1
	await swap(g.Job.VILLAGE)
	check(not is_instance_valid(town) and g.site!=null and g.site.visible,"changed village rebuilt")
	town = g.site
	g.site.rigs[3].speed = 4.
	await swap(g.Job.HOME)
	check(not g.visit.resting_town and not is_instance_valid(town),"moving truck fallback")
	await swap(g.Job.VILLAGE)
	town = g.site
	await swap(g.Job.HOME)
	check(g.visit.resting_town==town,"last parked visit")
	g.leave_room()
	await physics_frame
	check(not is_instance_valid(town) and not g.visit.resting_town and not g.online,"release on leave")
	g.free()
	await process_frame
	if not errors: print("PASS home visibility, ",checks," physics memberships, locked cargo, layout invalidation, moving fallback and room teardown")
	quit(int(errors>0))
