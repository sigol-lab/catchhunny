extends "res://tests/starlight_grips.gd"
const FreightCall = preload("res://village/cargo_call.gd")

func start():
	await town()
	g.solo.assist = false
	var h = g.life.haul
	var r = g.life.radio
	var npc = g.life.heirloom
	place(0,npc.flat(npc.patron(0))+Vector2(0,-1.))
	await frames(5)
	click()
	await frames(9)
	var b: RigidBody3D = h.body(50)
	if not b: check(false,"clock"); return await end("")
	var p0 := b.position
	place(0,h.flat(p0)+Vector2(-1.71,0))
	place(1,h.flat(p0)+Vector2(1.71,0))
	g.players[0].rotation.y = PI*.5
	g.players[1].rotation.y = -PI*.5
	await frames(7)
	click()
	await frames(6)
	check(h.grip==[50,-1],"hold left")
	await wheel(Vector2(0,-95))
	check(r.active(0) and r.calls[0].get("job")==-1 and r.calls[0].get("item")==50 and r.calls[0].get("end")==1,"opposite clock end "+str([r.calls,h.grip,h.hands]))
	if errors: return await end("")
	var rows: Array = r.rows()
	var peer = preload("res://village/team_call.gd").new()
	peer.g = g
	peer.receive(rows)
	check(peer.focus_unit(peer.calls[0])==b and not peer.calls[0].has("source"),"guest resolves the load without instance IDs")
	for bad in [[5,41],[6,256],[7,58],[8,0]]:
		var message := rows.duplicate(true)
		message[0][3] += 3
		message[0][bad[0]] = bad[1]
		peer.receive(message)
		check(peer.nonce[0]==rows[0][3],"bogus contact "+str(bad))
	peer.free()
	click()
	await frames(8)
	switch(1)
	await frames(8)
	check(r.card.visible and r.marker.is_finite() and r.title.text.contains("역 시계"),"clock shown to partner "+str([r.title.text,r.marker,r.calls]))
	# The compact status strip used to obscure the second button in Solo
	# and the fault was invisible to input-only tests (mouse filter IGNORE).
	var controls: Control = g.solo.strip
	var prior: String = g.solo.state
	var fps_was_on: bool = g.day_badge.fps_on
	if not fps_was_on: key(KEY_F8)
	for message in ["","손잡이 쪽이 막혔어요","Shift+F3 자리 맡기기","함께 운반",""]:
		g.solo.state = message
		g.solo.refresh(g)
		var bounds := controls.get_global_rect()
		var right_edge: float = g.day_badge.get_global_rect().position.x-106.
		check(controls.visible and g.day_badge.fps_on and r.card.visible,"request plus F8")
		check(r.card.get_global_rect().end.x+10.<=bounds.position.x and bounds.end.x+10.<=right_edge,"space for request and FPS "+str([bounds,right_edge]))
		check(not bounds.intersects(r.answer.get_global_rect()) and not bounds.intersects(r.later.get_global_rect()),"two unobstructed replies")
		check(bounds.encloses(g.solo.banner.get_global_rect()) and g.solo.banner.get_theme_font_size("font_size")>=12,"complete solo hint "+message)
	g.solo.state = prior
	if not fps_was_on: key(KEY_F8)
	g.street().goal = Vector3(31.,0.,-66.)
	click(r.answer.get_global_rect().get_center())
	await frames(6)
	var goal: Vector3 = g.street().goal
	check(r.followed==0 and goal.distance_to(Vector3(31.,0.,-66.))>9.,"detour")
	# A long trip can exceed the duration of an unanswered call.
	if not r.active(0): return await end("")
	r.calls[0].expires = g.life.pulse-.001
	await frames(7)
	check(r.active(0) and r.calls[0].get("answered",false) and r.followed==0,"accepted call does not time out")
	var center: Vector3 = npc.world(npc.LOTS[npc.site]+Vector2(0,-10.5),1.13)
	b.transform = Transform3D(Basis(Vector3.UP,PI*.5),center)
	b.linear_velocity = Vector3.ZERO
	b.angular_velocity = Vector3.ZERO
	b.reset_physics_interpolation()
	await frames(22)
	var at: Vector3 = g.street().goal
	check(r.followed==0 and h.flat(at).distance_to(h.flat(b.position))<1.2 and at.distance_to(goal)>8.,"load moved, route updated "+str([at,goal,b.position,r.followed]))
	place(1,h.flat(center)+Vector2(1.75,1.12))
	await frames(8)
	var edge: Vector3 = FreightCall.point(h,50,1)
	check(r.marker.is_finite() and edge.z<b.global_position.z-.8,"contact rotated with cargo")
	# Re-select the current coordinate from the map. Identical coordinates
	# must not be mistaken for a pin still owned by the assist.
	place(1,h.flat(center)+Vector2(20.,1.12))
	await frames(6)
	var guide := at
	g.street().goal = guide
	await frames(11)
	check(g.street().goal==guide and r.followed<0,"hand-set route wins")
	switch(0)
	await frames(120)
	place(0,h.flat(center)+Vector2(-1.52,-.45))
	await frames(6)
	click()
	await frames(3)
	await wheel(Vector2(0,-95))
	check(r.active(0) and r.calls[0].get("item")==50,"second call")
	if h.busy(0): click()
	await frames(8)
	var old: Dictionary = r.calls[0].duplicate()
	npc.request("return/%d/0"%npc.rev())
	await frames(20)
	check(not r.active(0) and not h.body(50),"withdrawn request")
	place(0,npc.flat(npc.patron(0))+Vector2(0,-1.))
	await frames(6)
	click()
	await frames(9)
	check(h.body(50)!=null and not r.focus_unit(old) and not r.active(0),"old request cannot target replacement")
	await end("4.1 / 4.2 public load, moving route, turn, manual override, slot reuse and peer validation")
