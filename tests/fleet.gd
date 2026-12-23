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
		var local := r.head.to_local(r.seat_frame(r.pilot).origin)
		check(local.is_equal_approx(Vector3(-0.5,0.06,-0.08)),"turret seat")
	if r.kind in [Rig.DIGGER,Rig.DOZER]:
		var parts: int = 40 if r.kind==Rig.DIGGER else 48
		check(r.fleet_model.belts.size()==2,"two tracks")
		for belt in r.fleet_model.belts:
			check(belt.instance_count==parts and belt.mesh!=null,"track link meshes")

func check_tracks_moved(r: Rig):
	if r.kind in [Rig.DIGGER,Rig.DOZER] and r.fleet_model:
		for dist in r.fleet_model.travel:
			check(dist>0.000001,"track motion "+r.NAMES[r.kind])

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
