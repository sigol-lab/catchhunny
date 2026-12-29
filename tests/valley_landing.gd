extends "res://tests/contract_play.gd"
## Repeat a sideways pickup unload opposed to both sides of the cargo box.
## Position each parked fixture, then use normal button events and forces.
const F = preload("res://valley/finds.gd")
var h
var f
var r
var peak := .0
var tilt := .0
var rise := .0
var retained := 0
var trials := 0
var gap := .0
var sleeve_gap := .0
var samples := 0

func setup():
	await town()
	s = g.street()
	g.solo.follow = false
	g.solo.assist = false
	h = g.life.haul
	f = g.life.finds
	for q in s.rigs:
		if q.pickup and q.visible and q.available:
			r = q
			break
	var d = f.initial()
	d.seen = 1
	check(f.save(0,d),"inventory")
	r.position = Vector3(-81.66,.0,-24.398)
	r.rotation = Vector3(0.,-PI*.5,.0)
	r.force_update_transform()
	r.update_gear()
	h.make(0,0,0,r.to_global(Vector3(0,2.13,r.plate.position.z)),r.rotation)
	await run_for(2)

func side_pull(order: int,wait: int,offset: float,side: int):
	var b: RigidBody3D = h.body(0)
	var d: Dictionary = h.units[0]
	if not b:
		check(false,"missing safe")
		return
	for p in 2: h.leave(p)
	h.latch(0,-1)
	b.global_transform = h.hook(r,d).translated_local(Vector3(offset,0.,-.047))
	h.latch(0,r.machine_id)
	var start := F.flat(b.global_position)
	for p in 2:
		place(p,start+Vector2(1.117-p*2.234,-1.598*side))
		g.players[p].rotation.y = PI if side==1 else .0
		g.impulses[p] = Vector3.ZERO
		g.footing[p].reset()
	await run_for(14)
	switch(order)
	click()
	await run_for(wait)
	if "--trace" in OS.get_cmdline_user_args():
		print("STAGED ",trials," ",[r.position,b.position,b.rotation,b.linear_velocity,h.locate(1-order,1.96),h.grip,h.delays,f.here(0),f.here(1),h.hands])
	switch(1-order)
	click()
	await run_for(4)
	var dx := Vector2(0.,-side)
	var max_y := .0
	var arc := .0
	var speed := .0
	var above := .0
	for j in 205:
		await step(dx,dx)
		if "--trace" in OS.get_cmdline_user_args() and (j%12==0 or b.linear_velocity.y>2. or h.grip!=[0,0]):
			print("TRACE ",trials," ",j," ",[b.position,b.linear_velocity,b.rotation,h.grip,h.hands,h.delays,f.here(0),f.here(1),h.lift_floor])
		max_y = maxf(max_y,b.position.y)
		speed = maxf(speed,b.linear_velocity.y)
		arc = maxf(arc,rad_to_deg(acos(clampf(b.basis.y.y,-1.,1.))))
		above = maxf(above,b.position.y-absf(b.basis.x.y)*.74-absf(b.basis.y.y)*.76-absf(b.basis.z.y)*.585)
		if h.grip!=[0,0]: break
		if b.position.y>2.8 and clock_ticks%8==0:
			for p in 2:
				var near := INF
				var touch := INF
				for k in 2:
					var at: Vector3 = b.to_local(h.hand_target(p,k))
					var half: Vector3 = d.size*.5
					near = minf(near,at.distance_to(at.clamp(-half,half)))
					var rig: Node3D = g.dolls[p].sleeves[k]
					check(rig.visible and not g.dolls[p].hands[k].visible,"elastic sleeves")
					var palm: Vector3 = b.to_local(rig.get_child(8).global_position)
					touch = minf(touch,palm.distance_to(palm.clamp(-half,half)))
				gap = maxf(gap,near)
				sleeve_gap = maxf(sleeve_gap,touch)
				samples += 1
	trials += 1
	var length := (F.flat(b.global_position)-start).dot(dx)
	var ok: bool = h.grip==[0,0] and length>4.7
	retained += int(ok)
	print("CHECK side ",[side,order,wait,offset]," metres %.3f top %.3f tilt %.2f up %.3f bottom %.3f grips "%[length,max_y,arc,speed,above],h.grip)
	peak = maxf(max_y,peak)
	tilt = maxf(arc,tilt)
	rise = maxf(speed,rise)

func start():
	await setup()
	if errors: return await end("")
	for side in [1,-1]:
		for i in 2:
			for lag in [4,61]:
				for shift in [.0,.153*side]:
					await side_pull(i,lag,shift,side)
	check(trials==16 and trials==retained,"both people retained grips "+str(retained))
	print("CHECK worst reach ",gap," actual ",sleeve_gap," hands ",samples)
	check(samples>=112 and gap<.03 and sleeve_gap<.044,"raised fingertips against real mesh")
	check(peak<3.24 and tilt<23. and rise<2.06,"reaction "+str([peak,tilt,rise]))
	await end("stable across both rails, 16 carrier/offset/lag combinations, centre %.3fm, pitch %.2f degrees, rise %.3fm/s"%[peak,tilt,rise])
