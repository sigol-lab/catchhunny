extends "res://tests/rig_dynamics.gd"
## Check idle optimizations against both moving visual parts and colliders.
const DT := 1./60.

func step(n: int):
	for j in n:
		await physics_frame
		g.tick(DT)
		if j%2==0: peer.on_packet("F",g.live_frame())
		g.animate(DT)
		peer.view.render(peer,DT)
		peer.animate(DT)

func idle_test():
	g.configure_work(g.Job.TEST_YARD,false)
	yard = g.site
	g.round_id += 1
	await step(180)
	var truck: Rig = yard.rigs[Rig.PICKUP]
	var other: Rig = peer.site.rigs[Rig.PICKUP]
	check(truck.parked_time>=1.5 and other.parked_time>=1.5,"both copies park")
	check(not peer.site.resting_packet.is_empty(),"idle cache")
	var cab = truck.controls_cab
	var exit_point := truck.to_global(Vector3(-1.94,.08,-.71))
	arrange(0,exit_point)
	var initial: Transform3D = truck.pickup.door_shapes[0].transform
	for op in ["door0","hood","tail"]:
		check(cab.command(g,0,op),"outside "+op)
	await step(1)
	check(truck.parked_time==0. and other.parked_time==0.,"next frame wake")
	await step(145)
	var gap: float = truck.pickup.door_shapes[0].transform.origin.distance_to(initial.origin)
	check(gap>.37 and truck.pickup.door_shapes[0].transform.is_equal_approx(other.pickup.door_shapes[0].transform),"real door volume")
	check(other.pickup.gate.transform.is_equal_approx(truck.pickup.gate.transform) and other.tail.rotation.x>1.4,"tail and gate")
	check(other.controls_cab.hood.rotation.x>1.1 and truck.parked_time>=1.5,"hood completes before resting")
	for op in ["door0","hood","tail"]: check(cab.command(g,0,op),"close "+op)
	await step(150)
	check(truck.pickup.door_shapes[0].transform.is_equal_approx(initial) and other.tail.rotation.x<.01,"gate and door closed")
	await board(truck,0)
	check(cab.command(g,0,"glass0"),"lower glass")
	check(cab.command(g,0,"wipe"),"start wipers")
	await step(75)
	check(other.controls_cab.windows[0].scale.y<.04 and truck.parked_time==0. and other.parked_time==0.,"glass and wipers")
	var before := truck.position
	g.motion[0] = Vector2.UP
	await step(44)
	g.motion[0] = Vector2.ZERO
	await step(115)
	check(before.distance_to(truck.position)>1. and truck.position.distance_to(other.position)<.08,"drive after rest")
	check(not truck.dynamics.engaged() and other.pilot==0,"crew survives wake")

func tool_test():
	g.configure_work(g.Job.MACHINES,false)
	yard = g.site
	g.round_id += 1
	await step(160)
	var r: Rig = yard.rigs[0]
	var other: Rig = peer.site.rigs[0]
	check(r.parked_time>=1.5 and other.parked_time>=1.5,"ladder sleeping")
	check(not peer.site.resting_packet.is_empty(),"parked machinery with one load")
	var other_mask = peer.site.dirt
	yard.dirt ^= 1
	await step(3)
	check(peer.site.dirt!=other_mask and peer.site.dirt==yard.dirt,"extra state still received")
	await board(r,1)
	await step(4)
	check(peer.site.resting_packet.is_empty(),"crew update invalidates cache")
	var command := peer.intent("strap")
	g.decide(1,command)
	g.decide(1,command)
	peer.motion[1] = Vector2.UP
	for j in 96:
		g.on_packet("M",peer.view.motion_frame(peer,DT))
		await step(1)
	peer.motion[1] = Vector2.ZERO
	g.on_packet("M",peer.view.motion_frame(peer,DT))
	await step(11)
	check(r.operating and other.operating and r.parked_time==0. and other.parked_time==0.,"operating, no duplicate Q")
	check(r.bucket.global_position.y>3.4 and other.bucket.global_position.distance_to(r.bucket.global_position)<.05,"basket and pilot")
	for rig in [r,other]:
		var found := false
		for part in rig.contacts.links:
			if not part[0].visible: continue
			if part[0]==rig.bucket: found = true
			check(part[4].global_position.distance_to(rig.contacts.pose(part).origin)<.025,"collision tracks "+str(part[0].name))
		check(found,"basket collision")

func start():
	setup_pair()
	g.online = true
	g.legacy_test = true
	await idle_test()
	await tool_test()
	if not errors: print("PASS resting pickup, gate and door colliders, hood, windows, wipers, movement, remote ladder and repeat toggle")
	quit(int(errors>0))
