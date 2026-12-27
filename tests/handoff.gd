extends "res://tests/road.gd"
## Put the actors near a real wedding pedal; after the setup all steps
## must use ordinary input. An unreachable pad never changes its state.
var peak := .0
var barrier: StaticBody3D
var moves := 0

func step(axis:=Vector2.ZERO):
	var p := 1-g.my
	var old: Vector3 = g.players[p].position
	await physics_frame
	g.motion[g.my] = axis.limit_length()
	g.simulate(DT)
	if moves%3==0:
		g.animate(DT*3.)
		g.solo.refresh(g)
	peak = maxf(peak,old.distance_to(g.players[p].position))
	moves += 1
	check(not g.solo.coupled and g.book.data.rows.is_empty() and g.book.data.cash==100000,"no unwanted payment or lift")

func pose(p: int,pos: Vector3):
	var actor = g.players[p]
	actor.position = pos+Vector3.UP*.03
	actor.velocity = Vector3.ZERO
	actor.reset_physics_interpolation()
	actor.force_update_transform()
	g.impulses[p] = Vector3.ZERO

func walk(at: Vector3):
	for i in 195:
		var delta: Vector2 = g.site.flat(at-g.players[g.my].position)
		if delta.length()<.13: return
		await step(delta*3.)
	check(false,"leader did not leave pedal")

func post(p: int,closed: bool):
	switch(p)
	if g.solo.follow: key(KEY_F3)
	var pad: Vector3 = g.site.FEET[p]
	var inward := Vector3.RIGHT*(1. if not p else -1.)
	pose(p,pad)
	pose(1-p,pad+inward*4.5)
	if closed:
		barrier = StaticBody3D.new()
		g.add_child(barrier)
		var centre := pad+inward*4.5+Vector3.UP
		for sign0 in [-1,1]:
			g.solid(barrier,centre+inward*(sign0*1.3),Vector3(.21,2.,3.02))
			g.solid(barrier,centre+Vector3.FORWARD*(sign0*1.3),Vector3(2.61,2.,.21))
	for n in 9: await step()
	check(g.site.pressed_on(pad),"leader initially on the pedal")
	if p==0:
		key(KEY_F5)
		g.update_partner_tag(g)
		g.solo.refresh(g)
		check(not g.solo.strip.visible,"hide helper through F5 menu")
		check(not g.tags[0].visible and not g.tags[1].visible,"no names through menu")
		key(KEY_F3,true)
		check(not g.solo.post.is_finite(),"modal blocked marker")
		key(KEY_ESCAPE)
		target_width()
	key(KEY_F3,true)
	var target: Vector3 = g.solo.post
	check(target.is_finite() and target.distance_to(pad)<.21 and not g.solo.follow and g.solo.post_ring and g.solo.post_ring.is_visible_in_tree(),"shift f3 records leader")
	await walk(pad+Vector3.BACK*3.77)
	if closed:
		for n in 120: await step()
		check(not g.site.pressed_on(pad) and g.players[1-p].position.distance_to(target)>2.4,"no ghost switch")
		barrier.free()
	for n in 350:
		await step()
		if g.players[1-p].position.distance_to(target)<.149: break
	for n in 46: await step()
	check(g.site.pressed_on(pad) and g.players[1-p].position.distance_to(target)<.19 and g.solo.state=="자리 지키는 중","helper stands on real pedal "+str([target,g.players[1-p].position,g.solo.state]))
	target_width()
	if p==0 and "--pictures" in OS.get_cmdline_user_args():
		g.cam.global_position = pad+Vector3(4.,3.85,6.2)
		g.cam.look_at(pad+Vector3(0.,.65,1.6))
		g.cam.reset_physics_interpolation()
		g.update_partner_tag(g)
		await shot("handoff20")
	var hoop = g.solo.post_ring
	key(KEY_F3 if p==0 else KEY_F2)
	for n in 4: await step()
	check(not g.solo.post.is_finite() and not is_instance_valid(hoop) and (g.solo.follow if p==0 else g.my==0),"resume or role change clears post")

func target_width():
	var l: Label = g.solo.banner
	var w := g.font.get_string_size(l.text,HORIZONTAL_ALIGNMENT_LEFT,-1,l.get_theme_font_size("font_size")).x
	check(w<=l.get_parent().size.x-20,"banner overflow "+str([w,l.text]))

func start():
	await town(52)
	await post(0,false)
	await post(1,true)
	check(peak<.13 and g.solo and not g.cloud and not g.link.active and g.work_done==0,"physical steps only "+str(peak))
	await end("Shift+F3 with both leaders, menu, obstacle, late handoff, F2 and F3 release, peak %.3f m over %d ticks"%[peak,moves])
