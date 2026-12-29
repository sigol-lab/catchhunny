extends "res://tests/starlight_carriage.gd"
## Render at a non-integral multiple of the physics frequency. Same end of
## a carriage at rest, in motion, on changing the controlled player and
## through personalised camera poses. No network substitute for the pair run.
func start():
	await build()
	await prepare_luggage()
	if errors: return await end("")
	for p in 2:
		at(p,Vector3(.0,.0,-4.38 if p else -3.24))
		await controls(p,"ride")
	check(c.seats==[0,1],"both window seats")
	switch(0)
	c.request("ring/"+str(rail.stamp))
	await run_for(165)
	check(rail.running and rail.speed>2.,"moving")
	if errors: return await end("")
	var bag: RigidBody3D = c.bag()
	var floor0: Node3D = c.deck
	var rack: Vector3 = c.Art.STOW+Vector3.UP*.565
	var album_n: int = g.album.file_list.size()
	g.set_process(true)
	g.set_physics_process(true)
	var real := 0
	var clocks := 0
	var hits := [0,0]
	var peak := Vector3.ZERO
	var raw := [0.,0.]
	var display := [0.,0.]
	var by_player := [0,0]
	var rapid := "--rapid-switch" in OS.get_cmdline_user_args()
	var swaps := 0
	for i in 720:
		await process_frame
		if i==15 or i==386: key(KEY_Q)
		if i==193 or i==531: g.life.journey.prints.pose(g)
		if i==348 or (rapid and i in [357,359,363,364,365,374,379,385]):
			var old: int = g.my
			key(KEY_F2)
			if g.my!=old: swaps += 1
			check(c.seats==[0,1] and h.units[55].rig==63,"switch does not unseat or untie")
		var tr: Transform3D = floor0.get_global_transform_interpolated()
		var rider: Node3D = g.players[g.my]
		var body := rider.get_global_transform_interpolated()
		var fitted := bag.get_global_transform_interpolated()
		if i<10: continue
		if not (floor0.is_physics_interpolated_and_enabled() and bag.is_physics_interpolated_and_enabled() and rider.is_physics_interpolated_and_enabled()): continue
		clocks += 1
		if tr.origin.distance_to(floor0.global_position)>.0007: real += 1
		peak.x = maxf(peak.x,(tr*c.Art.SEAT[g.my]).distance_to(body.origin))
		peak.y = maxf(peak.y,(tr*rack).distance_to(fitted.origin))
		# F2 only swaps local controls. Even on a frame with no physics tick,
		# visual playback must leave the authoritative baggage pose untouched.
		by_player[g.my] += 1
		raw[g.my] = maxf(raw[g.my],(floor0.global_transform*rack).distance_to(bag.global_position))
		display[g.my] = maxf(display[g.my],(tr*rack).distance_to(fitted.origin))
		if not c.window_pose(g.my,g.cam): continue
		var photo: bool = g.life.journey.prints.matching(c,g.my)
		var camera_local: Vector3 = Vector3(-4.513,1.647,-3.78) if photo else c.Art.SEAT[g.my]+Vector3.UP*1.537+Vector3.LEFT*.619
		hits[int(photo)] += 1
		peak.z = maxf(peak.z,(tr*camera_local).distance_to(g.cam.global_position))
	print("Blend clocks ",clocks," in-between ",real," windows/portrait ",hits," peak m passenger/bag/camera ",peak)
	print("F2 before/after samples ",by_player," bag peak m simulation ",raw," presentation ",display)
	check(swaps==(9 if rapid else 1),"registered F2 presses")
	check(by_player.min()>300 and raw.max()<.004 and display.max()<.004,"local F2 remains authoritative for strapped luggage")
	check(g.my==1 and clocks==710 and real>120 and hits.min()>130 and peak.length()<.004,"same fractional tick on deck")
	check(g.album.file_list.size()==album_n and not g.album.busy,"view changes do not shoot")
	g.clear_actors()
	check(not bag.is_physics_interpolated() and not floor0.is_physics_interpolated(),"release deck clock")
	g.set_physics_process(false)
	g.set_process(false)
	await end("4.9 + 5.0 passenger, secured bag, F2 x"+str(swaps)+", window and portrait cameras, release interpolation")
