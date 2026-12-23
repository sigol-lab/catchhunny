extends "res://tests/job_shuffle.gd"
## Mission-specific negative paths. Fixtures skip the walk, never advance
## a reward or set a piece to its completed state.
var s
var attempts := 0

func visit(id: int):
	g.shifts.agree(g,id)
	s = g.site
	for i in 4:
		await physics_frame
		g.tick(DT)

func position_at(p: int,at: Vector3):
	D.stand(g,p,at)
	g.players[p].velocity = Vector3.ZERO
	s.cooldown[p] = 0.

func present(p: int,j: int,at: Vector3,yaw:=0.):
	if s.hand[p]!=j:
		check(s.can_carry(p,j) and s.hand[p]<0,"grippable part "+str(j))
		s.take(p,j)
	s.goods[j].transform = Transform3D(Basis(Vector3.UP,yaw),at)
	s.goods[j].force_update_transform()
	position_at(p,at*Vector3(1,0,1)+Vector3.BACK*.86)
	press(p,"grab")
	attempts += 1

func restart():
	verify_state()
	resume()
	s = g.site
	verify_state()
	await physics_frame

func parcel():
	var p := int(s.alt)
	var j := 0 if s.alt else 1
	var right: Vector3 = s.doorstep(s.address(j))
	var wrong: Vector3 = s.doorstep((s.address(j)+1)%(2 if s.alt else 3))
	present(p,j,right+Vector3.UP*1.66)
	check(s.received==0 and not s.fits(j),"unsigned invoice refused")
	s.take(p,j)
	press(p,"punch")
	if s.alt:
		present(p,j,right+Vector3.UP*1.66)
		check(s.received==0 and not s.fits(j),"glass without wrap refused")
		s.take(p,j)
		press(p,"strap")
	present(p,j,wrong+Vector3.UP*1.7)
	check(s.received==0 and s.fits(j) and s.state[j]==s.LOOSE,"wrong door is recoverable")
	await restart()
	present(1-p,j,right+Vector3.UP*.58)
	check(s.received==0,"top shelf refuses low handover")
	present(1-p,j,right+Vector3.UP*1.64)
	for k in 3: s.step(DT)
	check(s.received==1 and g.work_done==1 and s.state[j]==s.STOWED,"only one receipt after retries")
	await restart()
	check(s.received==1 and s.state[j]==s.STOWED,"completed parcel stays delivered")

func joint():
	var j := 0
	var right: Vector3 = s.bench(j)+Vector3.UP*.96
	var angle: float = s.quarter(j)*PI*.5
	present(0,j,right,angle+PI*.5)
	check(s.fit==0 and s.state[j]==s.LOOSE,"wrong notch")
	present(0,j,right,angle)
	check(s.fit==1 and s.state[j]==s.RESTING,"part fitted")
	position_at(1,s.assembled(j)*Vector3(1,0,1)+Vector3.RIGHT*.6)
	press(1,"grab")
	check(s.hand[1]==j and s.fit==0,"lifting the loose joint removes its count")
	present(1,j,right,angle)
	check(s.fit==1 and s.state[j]==s.RESTING,"refitting the same joint counts once")
	await restart()
	check(s.fit==1,"no inflated joint count after restore")
	if s.alt:
		for k in 2:
			position_at(1,s.jacks[k].position)
			for t in 3:
				if s.shim(k)!=s.jack_level[k]: press(1,"strap")
	position_at(0,s.bench(j))
	position_at(1,Vector3.RIGHT*2.43)
	press(0,"punch")
	check(s.screwed==0,"unbraced screw")
	g.acting[1] = true
	press(0,"punch")
	press(0,"punch")
	g.acting[1] = false
	check(s.screwed==1 and g.work_done==1,"clamped, exactly once")
	press(0,"recover")
	check(s.screwed==0 and s.state[j]==s.RESTING and s.fit==1 and g.work_done==0,"safe undo")

func ranch_gate():
	var pen := 0
	position_at(1,s.hinge(pen)+Vector3.BACK*.82)
	position_at(0,s.gate(pen))
	if s.closed[pen]: press(1,"strap")
	press(1,"strap")
	check(not s.closed[pen] and s.gates[pen][0].collision_layer==0,"do not trap crew")
	position_at(0,Vector3.ZERO)
	var animal = s.critters[0]
	var old: Vector3 = animal.position
	animal.position = s.gate(pen)+Vector3.UP*.5
	press(1,"strap")
	check(not s.closed[pen],"do not close on herd")
	animal.position = old
	press(1,"strap")
	check(s.closed[pen] and s.gates[pen][0].collision_layer==1,"close after crossing")
	await restart()
	check(s.closed[pen] and s.gates[pen][0].collision_layer==1,"restored physical gate")
	var j: int = s.FOOD
	present(0,j,s.hole(pen)+Vector3.UP*.62,PI*.5)
	check(s.state[j]==s.LOOSE,"wrong fence yaw")
	present(1,j,s.hole(pen)+Vector3.UP*.62)
	check(s.state[j]==s.FIXED and s.gaps[pen][0].collision_layer==1,"partner repaired fence")

func pipe():
	var j: int = s.BAYS
	var dest: Vector3 = s.socket(0,s.damaged(0,0))+Vector3.UP*.58
	present(1,j,dest)
	check(s.mains[0] and s.state[j]==s.LOOSE,"cannot replace a pressurised joint")
	position_at(0,s.valve(0))
	press(0,"grab")
	check(not s.mains[0],"isolate circuit")
	var wrong: Vector3 = s.socket(0,s.damaged(0,1))+Vector3.UP*.58
	present(1,j,wrong)
	check(s.state[j]==s.LOOSE,"mismatched spare")
	present(0,j,dest)
	check(s.state[j]==s.STOWED,"right spare installed")
	s.step(DT)
	await restart()
	check(not s.mains[0] and s.state[j]==s.STOWED and not s.sound(0),"pipe repair persists, other joints unfinished")

func fire():
	var r = s.rigs[0]
	check(not s.can_refill(r),"inactive hydrant")
	for p in 2:
		position_at(p,s.pump(0)+Vector3.RIGHT*(p*2-1)*.71)
		press(p,"grab")
	s.step(DT)
	check(s.can_refill(r) and s.active_count==1 and g.work_done==1,"one supply, two users")
	# Last fractional tick before both jets finish the linked hotspot.
	for n in [6,6+s.FIRES]: s.spray_time[n] = .9996
	s.step(DT)
	check(s.finished_count==0,"no partial credit")
	await restart()
	s.step(DT)
	check(s.finished_count==0 and g.work_done==1 and s.spray_time[6]>.99 and s.spray_time[6]<1.,"save cannot complete a fire or rotor")
	check(s.state[0]==s.STOWED,"no crate before all fires")

func run():
	view.own_world_3d = true
	root.add_child(view)
	root.add_child(g)
	view.add_child(peer)
	peer.my = 1
	peer.online = true
	for node in [g,peer]:
		node.position = Vector3(249.,0,-302.)
		node.create_game(false)
		node.setup_work()
		node.book.path = "res://.tests/detour_%d_%d_%d.json"%[OS.get_process_id(),node.my,Time.get_ticks_usec()]
	g.started = true
	for k in 2:
		await visit(16+k)
		await parcel()
		await visit(18+k)
		await joint()
		await visit(28+k)
		await ranch_gate()
		await visit(38+k)
		await pipe()
		await visit(48+k)
		await fire()
	check(saves==12 and attempts>=24,"coverage")
	g.started = false
	g.free()
	view.free()
	await process_frame
	if not failures:
		print("PASS wrong door, wrap, shelf, fit twice, undo, blocked gates, fence, valve, wrong spare, hydrant, partial double fire, %d attempts and %d reloads"%[attempts,saves])
	quit(int(failures>0))
