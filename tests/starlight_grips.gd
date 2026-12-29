extends "res://tests/contract_play.gd"
## NPC offer -> onsite movement -> radial grip, delayed handoff, invalid recovery.
func wheel(delta: Vector2):
	mouse(true,CENTER,MOUSE_BUTTON_MIDDLE)
	await frames(22)
	var motion := InputEventMouseMotion.new()
	motion.position = CENTER+delta
	motion.global_position = motion.position
	root.push_input(motion,true)
	mouse(false,CENTER+delta,MOUSE_BUTTON_MIDDLE)
	await frames(2)

func by_item(p: int,i: int,k: int):
	var at: Vector3 = g.grip_world(i,k)+g.loads[i].basis.x*.64*k
	g.players[p].position = Vector3(at.x,.04,at.z)
	g.players[p].velocity = Vector3.ZERO
	g.players[p].reset_physics_interpolation()

func start():
	await town()
	if not await arrive(3): return await end("")
	# Regular contracts use the original wall even though the street
	# house can also host the scaffold variant on another day.
	var slot: int = g.route.courtyard_index
	check(slot==5 and not g.route.panel_active(slot) and not g.route.courtyard_open,"no extra ordinary exit")
	if errors: return await end("")
	check(not g.route.panels[slot].visible and not g.route.panels[slot].collision_layer and g.route.courtyard_face.visible and not g.route.courtyard_wall.disabled,"original room geometry")
	check(not g.route.hit_glass(g.route.panels[slot].position,.9) and not g.joinery.panel(g,slot,false),"ordinary wall cannot be unbolted")
	var r = g.life.radio
	by_item(0,0,-1)
	by_item(1,0,1)
	await frames(4)
	click()
	await frames(2)
	check(g.grabbing[0]==0,"sofa")
	await wheel(Vector2(0,-95))
	check(r.active(0) and r.calls[0].get("item")==0 and r.calls[0].get("end")==1,"call with opposite end "+str(r.calls))
	if errors: return await end("")
	var wire: Array = r.rows()
	await wheel(Vector2(144,0))
	check(g.handle_shift[0]==1 and g.live_frame().size()<=1076,"new leverage without extra bytes")
	switch(1)
	await frames(5)
	check(r.card.visible and r.marker.is_finite(),"grip marker")
	click()
	await frames(4)
	check(g.grabbing==[0,0],"cooperative pickup")
	var before: Transform3D = g.loads[0].transform
	g.recover(1)
	check(g.grabbing==[0,0] and before==g.loads[0].transform,"no stealing from partner")
	click(r.later.get_global_rect().get_center())
	await frames(2)
	var peer = preload("res://village/team_call.gd").new()
	peer.g = g
	peer.receive(wire)
	peer.receive(r.rows())
	peer.receive(wire)
	check(not r.active(0) and not peer.active(0),"cancel tombstone")
	peer.free()
	g.unhold(0)
	g.unhold(1)
	await frames(38)
	by_item(1,3,-1)
	await frames(3)
	click()
	await frames(6)
	check(g.grabbing[1]==3,"take lamp")
	by_item(0,3,1)
	await wheel(Vector2(0,-95))
	switch(0)
	await frames(6)
	if not r.active(1): check(false,"missing lamp offer"); return await end("")
	var id: int = r.calls[1].id
	click(r.answer.get_global_rect().get_center())
	await frames(2)
	g.life.ask("call/take/"+str(id))
	check(g.grabbing==[3,-1] and not r.active(1),"idempotent direct exchange "+str(g.grabbing))
	g.unhold(0)
	g.loads[3].linear_velocity = Vector3(2,1,2)
	g.recover(0)
	check(g.loads[3].linear_velocity.x==2,"no reset in motion")
	await frames(90)
	check(g.rests.size()>0 and g.book.data.cash==start_cash,"safe cache isolated from settlements")
	await end("4.1 NPC, radial opposite grip, leverage, handoff, stale requests and shared item recovery")
