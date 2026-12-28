extends "res://tests/cliff_stride.gd"
## A 30 Hz guest showed the OTHER worker moving 1.048 m on one
## frame. Replay the observed locations, then a lost-report burst
## with both ends of load 10 held, using the same game packet path.
const RUN_FROM := Vector3(9.124114,2.111814,19.53069)
const RUN_TO := Vector3(9.122327,1.857169,20.54751)
const CARRY_FROM := Vector3(-5.977209,3.025316,15.88432)
const CARRY_TO := Vector3(-5.977159,2.877037,16.47646)
const BOX := Vector3(-7.500356,4.380154,14.9577)
const CASE_ID := 10

func send_positions(again:=false):
	if again:
		peer.target.clear()
		if peer.job==JOB: peer.site.snap = true
	var packet := g.live_frame()
	check(packet.size()<=1076,"unchanged frame size")
	peer.on_packet("F",packet)

func paint(dt: float):
	peer.view.render(peer,dt)
	peer.site.display_loads.draw(peer.site,dt)

func visible_box() -> Vector3:
	return peer.site.to_local(peer.site.skin[CASE_ID].global_position)

func positions() -> Array:
	return [peer.players[0].position,peer.players[1].position,visible_box()]

func replay_side(hz: int):
	var dt := 1./hz
	var max_step := 0.
	g.players[0].position = RUN_FROM
	send_positions(true)
	paint(dt)
	for gap in [RUN_TO-RUN_FROM,RUN_FROM-RUN_TO,(RUN_TO-RUN_FROM)*1.41]:
		g.players[0].position += gap
		send_positions()
		for frame in hz:
			var before: Vector3 = peer.players[0].position
			paint(dt)
			max_step = maxf(max_step,peer.players[0].position.distance_to(before))
		check(peer.players[0].position.distance_to(g.players[0].position)<.001,"settled on slope")
	print("Peer at ",hz," Hz largest stride ",max_step," speed ",max_step*hz)
	check(max_step<=9.01*dt,"remote worker step at "+str(hz))
	g.players[0].position += Vector3.RIGHT*4.3
	send_positions()
	paint(dt)
	check(peer.players[0].position.distance_to(g.players[0].position)<.001,"physical relocation")
	g.players[0].position += Vector3.RIGHT*1.16
	g.hit[0] = .31
	send_positions()
	var impulse := 0.
	for frame in ceili(.2*hz):
		var before: Vector3 = peer.players[0].position
		paint(dt)
		impulse = maxf(impulse,before.distance_to(peer.players[0].position))
	check(impulse>9.01*dt,"impulse bypass")
	g.hit[0] = 0.

func replay_grip(hz: int):
	var dt := 1./hz
	var most := [0.,0.,0.]
	var error_max := 0.
	var relative_max := 0.
	var lag_max := 0.
	g.players[1].position = CARRY_FROM
	g.players[0].position = CARRY_FROM-Vector3.RIGHT*3.046
	yard.pin(CASE_ID,yard.LOOSE,Transform3D(Basis.IDENTITY,BOX))
	for p in 2:
		yard.grip_side[p] = 2*p-1
		yard.take(p,CASE_ID)
	send_positions(true)
	paint(dt)
	check(peer.site.hand==[CASE_ID,CASE_ID] and visible_box().distance_to(BOX)<.001,"rejoin two-ended grip")
	var rest: Vector3 = BOX-g.players[0].position
	var delta := CARRY_TO-CARRY_FROM
	for gap in [delta,-delta,delta*1.285,-delta*1.285]:
		for p in 2: g.players[p].position += gap
		yard.goods[CASE_ID].position += gap
		# The mesh parent moves when the packet arrives. Only compare
		# presentations after the compensating local offset is applied.
		var before := positions()
		send_positions()
		var real: Transform3D = peer.site.goods[CASE_ID].transform
		var elapsed := 0.
		for frame in hz:
			paint(dt)
			var after := positions()
			for j in 3:
				most[j] = maxf(most[j],before[j].distance_to(after[j]))
			before = after
			error_max = maxf(error_max,after[2].distance_to(real.origin))
			relative_max = maxf(relative_max,(after[2]-after[0]).distance_to(rest))
			if after[2].distance_to(real.origin)>.19: elapsed += dt
			check(real==peer.site.goods[CASE_ID].transform,"physics unchanged")
			check(peer.site.display_loads.hand_pose(peer.site,CASE_ID).origin.distance_to(after[2])<.001,"visual handles")
		lag_max = maxf(lag_max,elapsed)
		check(visible_box().distance_to(real.origin)<.001,"stop settles")
	for p in 2: yard.unhold(p)
	g.players[0].position += Vector3.FORWARD*.8
	yard.goods[CASE_ID].position += Vector3.FORWARD*.71
	send_positions()
	paint(dt)
	check(visible_box().distance_to(yard.goods[CASE_ID].position)<.421,"release returns to normal smoothing")
	yard.pin(CASE_ID,yard.FIXED,Transform3D(Basis.IDENTITY,yard.goal(CASE_ID)))
	send_positions()
	paint(dt)
	check(visible_box().distance_to(yard.goods[CASE_ID].position)<.001,"delivery fixed immediately")
	print("Joint at ",hz," Hz max ",most," gap ",error_max," relative ",relative_max," transient ",lag_max)
	check(most.max()<=6.61*dt,"paired pace at "+str(hz))
	check(error_max<.851 and relative_max<.1901 and lag_max<.118,"short correction in moving frame")

func long_burst(hz: int):
	var dt := 1./hz
	g.players[1].position = CARRY_FROM
	g.players[0].position = CARRY_FROM-Vector3.RIGHT*3.046
	yard.pin(CASE_ID,yard.LOOSE,Transform3D(Basis.IDENTITY,BOX))
	for p in 2:
		yard.grip_side[p] = 2*p-1
		yard.take(p,CASE_ID)
	send_positions(true)
	paint(dt)
	var error_max := 0.
	var still: Vector3 = BOX-CARRY_FROM
	var ahead := 0.
	# Up to 1.5 s of missing reports at two-hand speed. Keep
	# the grips together even if the load exceeds its snap distance.
	for gap in [1.16,-1.295,3.58,-3.58]:
		var travel: Vector3 = Vector3.BACK*gap
		g.players[1].position += travel
		g.players[0].position += travel
		yard.goods[CASE_ID].position += travel
		send_positions()
		for n in ceili(.6*hz):
			paint(dt)
			var here: Vector3 = visible_box()
			for k in 2:
				var offset: Vector3 = still if k else still+Vector3.RIGHT*3.046
				error_max = maxf(error_max,(here-peer.players[k].position).distance_to(offset))
			ahead = maxf(ahead,here.distance_to(yard.goods[CASE_ID].position))
		check(visible_box().distance_to(yard.goods[CASE_ID].position)<.001,"burst stop")
	print("Freeze ",hz," worker to carried item error ",error_max," model gap ",ahead)
	check(error_max<.191 and ahead<.851,"both ends still in contact after loss "+str(hz))
	# Tangential movement by the load alone never gains extra slack.
	yard.goods[CASE_ID].position += Vector3.RIGHT*.77
	send_positions()
	paint(dt)
	check(visible_box().distance_to(yard.goods[CASE_ID].position)<.1901,"lateral correction on a stationary team")
	yard.unhold(0)
	yard.goods[CASE_ID].position += Vector3.LEFT*.75
	g.players[0].position += Vector3.LEFT*.8
	send_positions()
	paint(dt)
	check(visible_box().distance_to(yard.goods[CASE_ID].position)<.1901,"single active hand")
	yard.unhold(1)

# A missed presentation can be much longer than a normal physics tick.
# Replay a short stall with both actors and the load moving, then another
# stall while the stream keeps advancing. Compare actual displayed poses.
func missed_draw(hz: int):
	var dt := 1./hz
	var size := .0
	var slip := .0
	var lag := .0
	var settle := 0.
	var rest := [CARRY_FROM-Vector3.RIGHT*3.046-BOX,CARRY_FROM-BOX]
	yard.pin(CASE_ID,yard.LOOSE,Transform3D(Basis.IDENTITY,BOX))
	for p in 2:
		g.players[p].position = BOX+rest[p]
		yard.grip_side[p] = 2*p-1
		yard.take(p,CASE_ID)
	send_positions(true)
	paint(dt)
	var seen := positions()
	# Measured pauses in two real windows on the way back from load 13.
	# Exercise both directions and a short slope, then keep walking.
	for sample in [[.135408,.344723],[.434880,-.716351],[.164705,.431],[.26,-.651]]:
		var sign_z := signf(float(sample[1]))
		var axis := Vector3(.14,.21,1.).normalized()
		var elapsed := 0.
		for frame in range(hz):
			var travel := axis*(float(sample[1]) if frame==0 else sign_z*2.66*dt if frame<=hz/3 else 0.)
			if not travel.is_zero_approx():
				for p in 2: g.players[p].position += travel
				yard.goods[CASE_ID].position += travel
				send_positions()
			var actual: Vector3 = peer.site.goods[CASE_ID].position
			paint(float(sample[0]) if frame==0 else dt)
			var next := positions()
			for i in 3:
				size = maxf(size,seen[i].distance_to(next[i]))
			for p in 2:
				slip = maxf(slip,(next[p]-next[2]).distance_to(rest[p]))
			lag = maxf(lag,actual.distance_to(next[2]))
			if actual.distance_to(next[2])>.19: elapsed += dt
			seen = next
			check(peer.site.hand==[CASE_ID,CASE_ID] and actual==peer.site.goods[CASE_ID].position,"presentation keeps same authority and hands")
		settle = maxf(settle,elapsed)
		check(visible_box().distance_to(yard.goods[CASE_ID].position)<.001,"catch up and stop after missed draws")
	print("Missed draw ",hz," largest ",size," relative ",slip," load error ",lag," catch up ",settle)
	check(size<=.265 and slip<.1901 and lag<.851 and settle<.20,"recover a shared load after frame stalls at "+str(hz))
	# A reset over the cut-off is authoritative, even on a very slow frame.
	for p in 2: g.players[p].position += Vector3.RIGHT*4.55
	yard.goods[CASE_ID].position += Vector3.RIGHT*4.55
	send_positions()
	paint(.38)
	for p in 2:
		check(g.players[p].position.distance_to(peer.players[p].position)<.001,"real reset moves worker now")
		yard.unhold(p)
	check(visible_box().distance_to(yard.goods[CASE_ID].position)<.001,"real reset moves load now")

func public_pallet():
	g.round_id += 1
	g.configure_work(g.Job.VILLAGE,false)
	yard = g.street()
	var centre := Vector3(-114,1.31,120.76)
	yard.pin(3,yard.LOOSE,Transform3D(Basis.IDENTITY,centre))
	for p in 2:
		g.players[p].position = centre+Vector3(1.47*(2*p-1),-1.25,0)
		yard.grip_side[p] = 2*p-1
		yard.take(p,3)
	send_positions(true)
	paint(DT)
	check(peer.job==g.Job.VILLAGE and peer.site.hand==[3,3] and not peer.view.longer_approach(peer),"pallet shared in village")
	var first: Vector3 = peer.site.skin[3].global_position
	var left: Vector3 = peer.players[0].position
	var right: Vector3 = peer.players[1].position
	g.players[0].position += Vector3.FORWARD*.75
	g.players[1].position += Vector3.FORWARD*.75
	yard.goods[3].position += Vector3.FORWARD*.75
	send_positions()
	paint(DT)
	var moved := [left.distance_to(peer.players[0].position),right.distance_to(peer.players[1].position),first.distance_to(peer.site.skin[3].global_position)]
	print("Pallet forward ",moved)
	check(moved.max()<.1101 and moved.min()>.108,"same pace in yard")
	yard.unhold(0)
	send_positions()
	paint(DT)
	check(peer.view.longer_approach(peer) and peer.site.hand==[-1,3],"resume normal prediction with a single worker")

func start():
	setup_pair()
	g.book.memory_only = true
	peer.book.memory_only = true
	start_cliff()
	await physics_frame
	for hz in [30,60,75,120,144,165,240]:
		replay_side(hz)
		replay_grip(hz)
		long_burst(hz)
		missed_draw(hz)
	public_pallet()
	if not errors: print("PASS remote empty-handed stride, both arms, sloped loads, seven refresh rates, no physics edits, hit, warp, release, dock, lost bursts, long frames and village pallet")
	quit(int(errors>0))
