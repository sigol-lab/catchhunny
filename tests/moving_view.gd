extends "res://tests/rig_dynamics.gd"
## Keep gameplay on the exact network transform while drawing the furniture
## between 30 Hz updates. Cases use synthetic paths to isolate visual drift.
const DT := 1./120.

func submit():
	peer.on_packet("F",g.live_frame())
	check(g.job==peer.job and g.round_id==peer.round_id and peer.guest_view,"remote copy")

func draw(n:=1):
	for i in n:
		peer.view.render(peer,DT)
		peer.animate(DT)

func pose(i: int) -> Transform3D:
	return peer.cargo_draw.roots[i].global_transform

func grip():
	g.grabbing = [0,0]
	g.grip_side = [-1,1]
	var start: Vector3 = g.loads[0].position
	var peak := 0.
	var stalled := 0
	var last := start
	for j in 180:
		if j%4==0 and j not in [36,40,44,128]:
			g.loads[0].position = start+Vector3(j*.027,0.,0.)
			g.loads[0].rotation.y = j*.003
			submit()
		draw()
		var visible := pose(0)
		var delta: float = visible.origin.distance_to(peer.loads[0].position)
		peak = maxf(peak,delta)
		if j>12 and visible.origin.distance_to(last)<.00001: stalled += 1
		last = visible.origin
		for p in 2:
			var palm: Vector3 = (peer.hand_task(p,0)+peer.hand_task(p,1))*.5
			check(palm.distance_to(visible*Vector3((p*2-1)*g.Catalog.DATA[0][2].x*.49,0,0))<.0001,"both sofa hands")
		check(g.loads[0].position.is_equal_approx(peer.loads[0].position),"no collision drift")
	print("grip lag max ",peak," still frames ",stalled)
	check(peak>.05 and peak<.1902 and stalled<3,"held limit")
	draw(95)
	check(pose(0).origin.distance_to(g.loads[0].position)<.001,"final rest")
	var second := 9 if g.move_required(9) else 3
	g.grabbing = [-1,8]
	g.spare_grip = [-1,second]
	submit()
	for j in 30:
		g.loads[8].position.z -= .11
		g.loads[second].position.z -= .104
		submit()
		draw(2)
		for side in 2:
			var piece := second if not side else 8
			var where: Vector3 = peer.hand_task(1,side)+peer.players[1].basis.x*peer.SIDES[side]*.19
			check(where.distance_to(pose(piece).origin)<.0001,"two independent parcels")
		draw(2)
	g.grabbing = [-1,-1]
	g.spare_grip = [-1,-1]
	g.bay[8] = g.DONE
	submit()
	draw()
	check(not peer.cargo_draw.moving.has(8) and pose(8).origin.distance_to(g.loads[8].position)<.001,"delivery snaps immediately")
	peer.start_play()
	check(peer.cargo_draw.moving.is_empty() and peer.cargo_draw.roots[second].transform==Transform3D.IDENTITY,"rejoin clears traces")
	g.loads[second].position.x += .34
	submit()
	draw()
	check(pose(second).origin.distance_to(g.loads[second].position)<.0001,"no interpolation from old connection")

func bed():
	var truck: Transform3D = g.truck.transform
	var slot: Vector3 = g.BAY_CENTERS[0]+Vector3.UP*1.48
	g.bay[7] = 0
	g.loads[7].transform = truck.translated_local(slot)
	g.straps_on = true
	submit()
	var prior := 0.
	var shift := 0.
	var largest := 0.
	var largest_secured := 0.
	for tick in 194:
		if tick%4==0:
			g.truck.transform = truck.translated_local(Vector3(0,0,-tick*.057))
			g.truck.rotation.y += tick*.003
			g.straps_on = tick<52 or tick>=160
			shift = 0. if g.straps_on else (tick-52)*.002
			g.loads[7].transform = g.truck.transform.translated_local(slot+Vector3(shift,0,0))
			submit()
		draw()
		var local := peer.truck.global_transform.affine_inverse()*pose(7)
		var slip: float = local.origin.x-slot.x
		if g.straps_on: largest_secured = maxf(largest_secured,local.origin.distance_to(slot))
		elif tick>64: largest = maxf(largest,absf(slip-prior))
		prior = slip
		check(absf(slip-shift)<.026,"relative slip only")
	print("bed travel ",truck.origin.distance_to(g.truck.position)," strapped drift ",largest_secured," free max step ",largest)
	check(largest_secured<.0001 and largest>.0005 and largest<.004,"one bed clock")
	g.straps_on = false
	g.bay[7] = g.FREE
	g.loads[7].position += Vector3(0,0,.38)
	submit()
	draw()
	check(not peer.view.cargo.has(7),"detached")
	draw(84)
	check(pose(7).origin.distance_to(g.loads[7].position)<.001 and peer.cargo_draw.moving.is_empty(),"no leftover track")

func start():
	setup_pair()
	g.book.memory_only = true
	peer.book.memory_only = true
	g.started = true
	g.online = true
	g.configure_work(g.Job.BIG_MOVE,false)
	g.round_id += 1
	submit()
	draw(3)
	grip()
	bed()
	check(g.book.data.rows.is_empty(),"visuals cannot settle")
	if not errors: print("PASS sofa grips with burst loss, two hands full, delivery, rejoin, secure, rolling, release")
	quit(int(errors>0))
