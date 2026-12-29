extends "res://tests/cliff_stride.gd"
## A second 4.158m jump appeared in a long run on the first bridge plank.
## Build the live surface with ordinary settling, replay the observed
## endpoints and then walk two players across the flexing bridge.
const INBOUND := Vector3(.734599,3.360651,14.93754)
const OUTBOUND := Vector3(.734565,3.380605,10.77956)

func prepare_bridge():
	g.configure_work(62,false)
	yard = g.site
	g.round_id += 1
	g.start_play()
	peer.start_play()
	peer.target.clear()
	for who in [g,peer]:
		who.motion.fill(Vector2.ZERO)
		who.sprinting.fill(false)
		who.acting.fill(false)
	for p in 2:
		g.players[p].position = Vector3(.735 if p else -.735,.075,32.82)
		g.players[p].velocity = Vector3.ZERO
		g.players[p].force_update_transform()
	for j in 15:
		if j in yard.onsite:
			check(yard.state[j]==yard.FIXED and yard.occupant[j]==j,"resident panel installed")
			continue
		yard.pin(j,yard.LOOSE,Transform3D(Basis.IDENTITY,yard.center(j)+Vector3.UP*.44))
		yard.goods[j].linear_velocity = Vector3(.26,.126,.34)
	for t in 95:
		await physics_frame
		g.tick(DT)
	check(yard.ready_for_test() and yard.checked==0 and yard.placements==15,"working surface with no prior loading")
	peer.on_packet("F",g.live_frame())
	peer.view.render(peer,DT)
	await physics_frame
	check(peer.site.ready_for_test() and peer.site.checked==0 and peer.site.placements==15 and peer.site.occupant==yard.occupant and peer.site.carried()==yard.needed(),"working replica with ten panels, three ropes and two weights")

func grade_preview():
	var min_preview := INF
	var blocked := 0
	var checked := 0
	for z in [-15.,15.]:
		for direction in [-1.,1.]:
			for i in range(1,36):
				var base := Vector3(.735,0.,z-.1*i*direction)
				base.y = g.floor_at(base)-.017
				g.players[1].position = base
				peer.on_packet("F",g.live_frame())
				var offset: Vector3 = peer.view.preview_walk(peer,Vector3.BACK*3.6*direction)
				min_preview = minf(min_preview,offset.z*direction)
				if offset.z*direction<1.: blocked += 1
				checked += 1
	print("Bridge predictions ",checked," min ",min_preview," blocked ",blocked)
	check(min_preview>3.45 and blocked==0 and checked==140,"no false barrier at either end")

func across(delay: int):
	reset_network(delay)
	await prepare_bridge()
	if errors: return
	var highest := 0.
	var worst := 0.
	var last := Vector3.INF
	var crossed := 0
	var idle := 0
	var seen := 0
	var on_board := 0
	var entered := [false,false]
	var entries := [0,0]
	var rest: float = -yard.deflect[5]
	var flex := 0.
	var forward := -INF
	var reverse := 0.
	var reverse_age := 0
	var advance_frame := 0
	var time_on_deck := 0
	for t in 3000:
		frames += 1
		await physics_frame
		pump_network()
		# As in Session.simulate and Yard._process, consume the new ACK
		# and update the local preview before rendering the next frame.
		report("M",peer.view.motion_frame(peer,DT))
		if not peer.target.is_empty():
			peer.view.render(peer,DT)
			var point: Vector3 = peer.players[1].position
			if last.is_finite():
				worst = maxf(worst,last.distance_to(point))
				if (last.z>=15. and point.z<15.) or (last.z<=-15. and point.z> -15.):
					entries[crossed%2] += 1
					print("Enter ",crossed," frame ",frames," from ",last," to ",point," host ",g.players[1].position)
			# The elastic lip can be crossed repeatedly by small local input
			# corrections. Count a real traversal only inside the central span.
			if absf(point.z)<.4 and crossed<2: entered[crossed] = true
			last = point
			highest = maxf(highest,point.y)
			# Bursty loss can make the correction briefly move against the
			# stick. Measure the worst backwards distance inside the grade.
			if absf(point.z)<26. and crossed<2:
				var travelled := point.z*(2.*crossed-1.)
				if travelled>forward:
					advance_frame = frames
					forward = travelled
				else:
					reverse = maxf(reverse,forward-travelled)
					reverse_age = maxi(reverse_age,frames-advance_frame)
			else: forward = -INF
			if absf(point.z)<15.:
				time_on_deck += 1
				check(point.y>2.8,"guest above water")
				seen |= 1<<clampi(floori((point.z+15.)/3.),0,9)
			var goal := -32.82 if crossed==0 else 32.82
			if absf(point.z-goal)<.17 and absf(g.players[0].position.z-goal)<.17:
				crossed = mini(crossed+1,2)
			if crossed==2: idle += 1
			peer.motion[1] = Vector2(0.,clampf((goal-point.z)*1.4,-1.,1.)) if crossed<2 else Vector2.ZERO
			g.motion[0] = Vector2(0.,clampf((goal-g.players[0].position.z)*1.4,-1.,1.)) if crossed<2 else Vector2.ZERO
		g.tick(DT)
		on_board += int(yard.in_contact)
		flex = maxf(flex,-yard.deflect[5]-rest)
		if t%2==0: report("F",g.live_frame())
		if idle>150: break
	var end_gap: float = peer.players[1].position.distance_to(g.players[1].position)
	print("Bridge reverse ",roundi(delay*2000./60.)," ms ",reverse," m max time ",reverse_age," ticks")
	print("Bridge rtt ",roundi(delay*2000./60.)," ms passes ",crossed," entries ",entries," mid ",entered," rest ",rest," extra center flex ",flex," seen ",seen," checked ",yard.checked," deck ticks ",time_on_deck," loaded ",on_board," high ",highest," sag ",yard.sag_max," dropped ",dropped," max step ",worst," end gap ",end_gap," guest ",last," host ",g.players[0].position)
	check(reverse<.16 and reverse_age<24,"avoid virtual backwards steps under burst loss")
	check(crossed==2 and idle>150 and not entered.has(false) and entries.min()>=1 and time_on_deck>500,"two complete crossings")
	check(seen==1023 and yard.checked==1023 and peer.site.checked==1023 and on_board>500 and flex>.012,"ten live panels under load")
	check(worst<.22 and end_gap<.02 and dropped>180 and absf(last.z-32.82)<2.,"continuous crossing and settle")

func pace_safety():
	# Start with a real row of local unconfirmed steps. Insert an obstacle
	# inside this old forecast while the ACK catches up. It must override
	# pacing, even without a turn or a break in the walking input.
	var view1 = peer.view
	view1.reset()
	var player: CharacterBody3D = g.players[1]
	player.position = Vector3(.735,-.017,34.26)
	peer.target.clear()
	peer.on_packet("F",g.live_frame())
	peer.motion[1] = Vector2.UP
	for t in 34:
		view1.motion_frame(peer,DT)
		view1.render(peer,DT)
	var lead: float = -view1.offset.z
	check(lead>2.42 and lead<3.61,"prediction advanced")
	var fence := StaticBody3D.new()
	var fixture := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(4.,2.4,.21)
	fixture.shape = shape
	fence.add_child(fixture)
	fence.position = Vector3(.735,1.,32.83)
	peer.add_child(fence)
	await physics_frame
	view1.confirm(view1.sequence-13)
	view1.motion_frame(peer,DT)
	var halted: float = -view1.offset.z
	check(halted>.6 and halted<1.09,"new collision supersedes forecast")
	fence.free()
	await physics_frame
	# A turn, release, strike or arbitrary displacement is authoritative.
	view1.confirm(view1.sequence)
	peer.motion[1] = Vector2.DOWN
	view1.motion_frame(peer,DT)
	var turn: float = view1.offset.z
	check(turn>.05 and turn<.12,"immediate input reversal")
	view1.confirm(view1.sequence)
	peer.motion[1] = Vector2.ZERO
	view1.motion_frame(peer,DT)
	check(view1.offset.is_zero_approx() and not view1.preview_tip.is_finite(),"no drift at rest")
	peer.motion[1] = Vector2.UP
	for t in 23:
		view1.motion_frame(peer,DT)
		view1.render(peer,DT)
	g.last_input_ack = view1.sequence
	player.position.z += .8
	peer.on_packet("F",g.live_frame())
	check(peer.target[1].origin.distance_to(player.position)<.001 and view1.ack_seen==g.last_input_ack,"new host frame accepted")
	view1.motion_frame(peer,DT)
	var pushed: float = -view1.offset.z
	check(pushed>.04 and pushed<.1,"host pushed backwards")
	peer.hit[1] = .21
	view1.motion_frame(peer,DT)
	check(view1.offset.is_zero_approx() and not view1.preview_tip.is_finite(),"impact clears preview immediately")
	peer.hit[1] = 0.
	peer.motion[1] = Vector2.ZERO
	g.last_input_ack = 0
	view1.new_session()
	print("Paced approach m ",lead," blocked m ",halted," turned m ",turn," pushed m ",pushed)

func start():
	setup_pair()
	g.book.memory_only = true
	peer.book.memory_only = true
	await prepare_bridge()
	if errors:
		quit(1)
		return
	grade_preview()
	for hz in [30,60,75,120,144,165,240]:
		replay(hz,INBOUND,OUTBOUND)
	await pace_safety()
	if "--only-replay" not in OS.get_cmdline_user_args() and not errors:
		for delay in [15,18,21,30]:
			await across(delay)
			if errors: break
	if not errors: print("PASS flexible bridge at both crests, reconnect, true warps and guest stride")
	quit(int(errors>0))
