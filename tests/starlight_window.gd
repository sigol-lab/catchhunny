extends "res://tests/starlight_changes.gd"
## Start at the resident. Stage actors next to the window. Move a full sofa
## from its original place through the opening and across town. Drop the
## other eleven over their marks to check settlement. Never set the score.
const Gear = preload("res://village/gear_target.gd")
const Art = preload("res://village/gear_art.gd")

func clear_path(at: Vector3) -> bool:
	var a := g.to_global(at+Vector3(1.1,1.,.0))
	var b := g.to_global(at+Vector3(-1.1,1.,.0))
	return g.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1)).is_empty()

func land(i: int):
	var b: RigidBody3D = g.loads[i]
	var dest: Vector3 = g.route.target_map[i]
	b.transform = Transform3D(Basis(Vector3.UP,PI),dest+Vector3.UP*(g.Catalog.DATA[i][2].y*.5+.18))
	b.linear_velocity = Vector3.DOWN*.17
	b.angular_velocity = Vector3.ZERO
	b.sleeping = false

var seen := false
func image_of_window(tag: String):
	g.ui.hide()
	await shot(tag,g.to_global(Vector3(-6.36,1.08,5.78)),g.to_global(Vector3(-.09,3.59,9.82)))
	g.ui.show()

func both_to(v: Vector2,width:=1.86) -> bool:
	for k in 1150:
		if g.grabbing!=[0,0]: break
		var ready := true
		var pads := [Vector2.ZERO,Vector2.ZERO]
		for p in 2:
			var a: Vector3 = g.players[p].position
			var delta := v+Vector2.RIGHT*width*(2*p-1)-Vector2(a.x,a.z)
			pads[p] = (delta*4.5).limit_length()
			if delta.length()>.21: ready = false
		var pos: Vector3 = g.loads[0].position
		if images and not seen and pos.x> -6.39:
			seen = true
			await image_of_window("courtyard_exit")
		if ready and Vector2(pos.x,pos.z).distance_to(v)<.36: return true
		await step(pads[0],pads[1])
	check(false,"sofa way to "+str([v,g.loads[0].position,g.players[0].position,g.players[1].position,g.grabbing]))
	return false

func start():
	await town()
	g.solo.assist = false
	var old: int = g.book.data.rows.size()
	var money: int = g.book.data.cash
	await accept_change(3,true)
	if errors: return await end("")
	for k in 42: await step(Vector2.UP,Vector2.UP)
	var r = g.route
	var h = g.life.heirloom
	var slot: int = r.courtyard_index
	check(r.courtyard_open and slot==5 and r.courtyard_wall.disabled and r.courtyard_trim.collision_layer==1,"dedicated window "+str([slot,r.panels.size(),r.courtyard_open]))
	if errors: return await end("")
	var pane: StaticBody3D = r.panels[slot]
	var at := pane.position
	here(0,at+Vector3(1.28,.07,0))
	here(1,at+Vector3(2.06,.07,1.91))
	await run_for(9)
	if images: await image_of_window("courtyard_before")
	var kit = g.life.rigging
	var dismantle := "--spanner" in OS.get_cmdline_user_args()
	check(not clear_path(at) and pane.collision_layer==1 and pane.visible and not r.courtyard_face.visible,"closed before interaction")
	switch(0)
	if dismantle:
		kit.choose(Art.SPANNER)
		g.players[0].rotation.y = -PI*.5
		check(kit.select_target(0,Art.SPANNER,4)==Gear.PANE+slot,"point at courtyard pane "+kit.cue(0))
		click()
		await run_for(6)
		kit.choose(0)
		check(g.joinery.panes==1<<slot and r.shattered==0,"pane safely unbolted "+str(g.joinery.panes))
		here(1,at+Vector3.UP*.08)
		await run_for(4)
		check(not g.joinery.panel(g,slot,false),"do not reinstall onto partner")
	else:
		g.decide(0,"punch")
		await run_for(6)
		check(r.shattered==1<<slot and not g.joinery.panes,"pane broken once")
	check(not pane.collision_layer and not pane.visible and clear_path(at),"open crossing "+str([r.shattered,r.removed,pane.visible]))
	check(not clear_path(at+Vector3.BACK*1.68) and not clear_path(at-Vector3.BACK*1.68),"both jambs remain")
	if errors: return await end("")
	var b: RigidBody3D = g.loads[0]
	# Clear the small armchair before attempting the side exit.
	if g.move_required(2): land(2)
	await run_for(110)
	var first: int = g.work_done
	var start0 := b.position
	check(absf(start0.x+8.86)<.1 and absf(start0.z-2.19)<.1 and first==int(g.move_required(2)),"initial positions "+str([start0,first]))
	for p in 2:
		here(p,Vector3(start0.x+1.82*(2*p-1),.09,start0.z))
	await run_for(21)
	for p in 2:
		switch(p)
		click()
		await step()
	await run_for(35)
	check(g.grabbing==[0,0],"two opposite sofa handles "+str([g.grabbing,g.bay,g.players[0].position,g.players[1].position,b.position]))
	if errors: return await end("")
	var stamp0 := clock_ticks
	if not await both_to(Vector2(start0.x,at.z)): return await end("")
	if not await both_to(Vector2(0.,at.z)): return await end("")
	var carry := clock_ticks-stamp0
	print("Courtyard ",at," ticks ",carry," sofa ",b.position," from ",start0," actors ",g.players[0].position," ",g.players[1].position," window ",r.shattered," panels ",r.removed)
	check(g.grabbing==[0,0] and b.position.x>at.x+2.5 and absi(g.grip_side[0]-g.grip_side[1])==2 and not g.joinery.compact(0),"full-size sofa through window")
	check(g.work_done==first and g.book.data.rows.size()==old and g.live_frame().size()<=1076,"exit is not a delivery")
	if errors: return await end("")
	var path := [Vector2(0,-10)]
	for z in [-21,-32,-41]:
		var x := 3. if z==-32 else -3.
		path.append(Vector2(x,z+3.7))
		path.append(Vector2(x,z-3.7))
	var gate: Vector3 = r.gates[4]
	var dest: Vector3 = r.target_map[0]
	path.append_array([Vector2(0,-48),Vector2(0,gate.z),Vector2(dest.x,gate.z),Vector2(dest.x,dest.z)])
	for pt in path:
		if not await both_to(pt): return await end("")
	await run_for(13)
	for p in 2:
		switch(p)
		click()
		await step()
	await run_for(115)
	print("Sofa arrived ",b.position," in ",clock_ticks-stamp0," ticks")
	check(g.bay[0]==g.DONE and g.work_done==first+1,"hand to mark "+str([g.bay,b.position]))
	if errors: return await end("")
	# Clear actors at both ends. The spanner can now reinstall the glass.
	here(1,at+Vector3(2.04,.08,1.64))
	here(0,at+Vector3(1.3,.08,0))
	await run_for(9)
	if dismantle:
		check(g.joinery.panel(g,slot,false),"safe to reinstall")
		await run_for(3)
		check(not clear_path(at) and pane.visible and not r.removed,"closed again")
	for i in range(19,0,-1):
		if g.move_required(i) and i not in [1,2]: land(i)
	await run_for(127)
	check(g.work_done==11 and not g.finished and g.book.data.rows.size()==old,"eleven before tv stand "+str([g.work_done,g.bay]))
	land(1)
	await run_for(138)
	check(g.work_done==12 and g.finished and g.book.data.rows.size()==old+1 and g.book.data.cash>money,"one payout "+str([g.work_done,g.bay]))
	for p in 2: here(p,g.street().check_in()-g.road_origin()+Vector3(p*2.,0.,23.))
	await run_for(110)
	check(g.job==41 and not h.variants.live.has(3) and h.sheet().variant==0,"clear variant")
	if is_instance_valid(r):
		check(not r.courtyard_open and not r.courtyard_trim.collision_layer and r.courtyard_face.visible and not r.courtyard_wall.disabled and not r.panel_active(slot),"original cached wall")
	await end("4.2 scaffold, "+("spanner" if dismantle else "punch")+", two players carried full sofa through opening and into new house, twelve settled, single payout and exit")
