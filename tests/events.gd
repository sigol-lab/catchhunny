extends "res://tests/contract_play.gd"
## Same order taken through actual NPC menus and ledger as a normal day.
## --full-walk uses both grips for every carry instead of landing fixtures.
var options := OS.get_cmdline_user_args()
var walked := 0

func start():
	await town()
	g.album.folder = "res://.tests/road20/cues_%s"%OS.get_process_id()
	g.album.enabled = false
	for n in range(52,55):
		if "--one" in options and not ("--job"+str(n)) in options: continue
		clock_ticks = 0
		if not await arrive(n,n%2): break
		if n==52: await wedding()
		if n==53: await film()
		if n==54: await bakery()
		if errors>0: break
		await verify_reward()
		await leave_site()
	if full_walk: print("Walked complete legs ",walked)
	if images:
		g.sound.stop_all()
		g.queue_free()
		await process_frame
		await process_frame
		if not errors: print("PASS rendered event locations")
		quit(int(errors>0))
		return
	await end("three event crews, interchangeable seats, weighted switches, stage timing, shape rescue and four cakes, single payments")

func haul(j: int,dest: int,via: Array) -> bool:
	if not await stage_hand(j): return false
	if not s.heavy(j): here(1,s.at(17.81,45.33))
	for v in via:
		if not await walk_leg(j,v): return false
	if not await walk_leg(j,s.flat(s.goals[dest])): return false
	await lay_down()
	if active_id==54 and s.state[j]!=s.FIXED: await run_for(370)
	walked += 1
	print("Transport ",j," -> ",dest," pos=",s.goods[j].position," result=",s.state[j]," condition=",snappedf(s.amount[j],.01))
	check(s.state[j]==s.FIXED,"full carry "+str(j))
	return s.state[j]==s.FIXED

func snapshot_check():
	# Use a separate peer for headless E2E. On the renderer run the
	# real input and visual checks in a single active viewport.
	if DisplayServer.get_name()!="headless": return
	var f: PackedByteArray = g.encode_state()
	check(f.size()<=1072,"frame budget")
	# Rehydrate into a separate physics world. Comparing only the source
	# would miss custom tails and a decoded frame erasing the machine state.
	var other = preload("res://net/session.gd").new()
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	root.add_child(viewport)
	viewport.add_child(other)
	other.my = 1
	other.create_game(false)
	other.setup_work()
	other.online = true
	other.started = true
	other.configure_work(active_id,true)
	check(other.receive_state(f),"resume packed state")
	check(other.site.state==s.state and other.site.completed==s.completed,"resume objectives")
	match active_id:
		52: check(other.site.allocated==s.allocated and other.site.circuit==s.circuit,"seat remapping")
		53: check(other.site.exposed==s.exposed and is_equal_approx(other.site.cycle[1],s.cycle[1]),"shot rejoin")
		54: check(other.site.complete_bits==s.complete_bits and is_equal_approx(other.site.covered[1],s.covered[1]),"cake turntable")
	viewport.queue_free()

func wedding():
	var targets := [1,0,2,3,6,7,4,5,9,8,10,11,12,13]
	if not full_walk:
		drop_near(12,s.center(7)+Vector3.UP*.11)
		drop_near(2,s.center(2)+Vector3.UP*.13)
		await run_for(91)
		check(s.count_fixed()==1 and s.state[12]!=s.FIXED and s.top_y<.1,"arch first, misplaced cake")
		s.return_item(12)
	for j in ([2,0,4,3,1,7,9,5,8,6,10,11,12] if full_walk else [2,10,11,5,0,1,4,7,6,3,8,9,12]):
		if s.state[j]==s.FIXED: continue
		if full_walk:
			var src: Vector2 = s.flat(s.source(j))
			var a: Array = [Vector2(src.x,15.8),Vector2(-7.2,15.8),Vector2(-7.2,.77),Vector2(7.2,.77),Vector2(7.2,-14.),Vector2(s.goals[targets[j]].x,-14.)]
			if not await haul(j,targets[j],a): return
		else:
			drop_near(j,s.center(targets[j])+Vector3.UP*.18,Vector3(.49,0,.18))
	await run_for(171)
	check(s.count_fixed()==13 and s.top_y>3. and s.allocated[5]==7 and s.allocated[4]==6,"swap bench / auto arch %s %s"%[s.allocated,s.top_y])
	if not full_walk:
		drop_near(13,s.FEET[1]+Vector3.UP*.76)
		here(0,s.FEET[0])
		await run_for(85)
		check(s.circuit==3 and not g.finished,"package and worker power, not complete early %d"%s.circuit)
		snapshot_check()
		drop_near(13,s.center(13)+Vector3.UP*.22)
	else:
		var src: Vector2 = s.flat(s.source(13))
		if not await haul(13,13,[Vector2(src.x,15.),Vector2(-7.2,15.),Vector2(-7.2,0),Vector2(7.2,0),Vector2(7.2,-14.),Vector2(-6.,-14.)]): return
		here(0,s.FEET[0])
		here(1,s.FEET[1])
		await run_for(80)
	await run_for(81)
	s.refresh()
	await picture("wedding15",s.at(0,-34.,1.4),s.at(5.3,-24.,4.3))
	check(s.circuit==3 and s.runner.visible and s.dancers[0].visible,"celebration")
	check(g.live_frame().size()<=1076,"wedding packet")

func film():
	var photo_count := photo_storage()
	here(0,s.switch_at(0,true))
	key(KEY_Q)
	await run_for(37)
	check(s.exposed==0,"no scene photographed early")
	for j in ([0,9,6,3,4,1,10,7,8,5,2,11] if full_walk else [7,9,1,11,2,3,0,4,10,8,6,5]):
		if full_walk:
			var src: Vector2 = s.flat(s.source(j))
			if not await haul(j,j,[Vector2(src.x,15.22),Vector2(4.,15.22),Vector2(4.,-1.65),Vector2(-4.,-1.65),Vector2(-4.,-17.),Vector2(s.goals[j].x,-17.)]): return
		else:
			var bad: bool = j==0
			drop_near(j,s.center(j)+Vector3.UP*.167,Vector3(.21,0,0),Basis(Vector3.FORWARD,PI) if bad else Basis.IDENTITY)
	await run_for(104)
	if not full_walk:
		check(s.count_fixed()==11 and not s.ready_set(0),"upside-down background rejected %s"%s.state)
		drop_near(0,s.center(0)+Vector3.UP*.16)
		await run_for(51)
	check(s.count_fixed()==12 and s.exposed==0,"all three sets")
	here(0,s.switch_at(1,false))
	await run_for(19)
	here(0,s.at(3.,-11.))
	await run_for(492)
	here(1,s.switch_at(1,true))
	await run_for(44)
	check(s.exposed==0 and s.cycle[1]<=0.,"missed cue")
	here(0,s.switch_at(1,false))
	await run_for(26)
	snapshot_check()
	await run_for(49)
	check(s.exposed==2 and not g.finished,"cooperative exposure")
	here(1,s.switch_at(0,false))
	here(0,s.switch_at(2,false))
	await run_for(78)
	s.refresh()
	await picture("studio15",s.at(-14.25,-35.,1.74),s.at(-8.96,-27.3,3.93))
	await picture("snowstudio15",s.at(14.25,-35.,1.74),s.at(19.54,-27.3,3.93))
	# A single operator walks across in the effect window.
	for t in 167:
		var x0: float = s.switch_at(2,true).x-g.players[0].position.x
		var x1: float = s.switch_at(0,true).x-g.players[1].position.x
		await step(Vector2.RIGHT if x0>.25 else Vector2.ZERO,Vector2.RIGHT if x1>.25 else Vector2.ZERO)
		if s.exposed==7: break
	check(s.exposed==7 and photo_storage()==photo_count,"live shoot or unrequested album write")

func photo_storage() -> int:
	var folder := DirAccess.open(g.album.folder)
	return folder.get_files().size() if folder else 0

func bakery():
	if not full_walk:
		drop_near(2,s.at(3.,26.2,5.33),Vector3(.21,-5.,1.1),Basis(Vector3.FORWARD,PI))
		await run_for(116)
		check(s.amount[2]<.53,"topping loss")
		var value: float = s.amount[2]
		drop_near(2,s.COLD[0]+Vector3.UP*.651)
		await run_for(64)
		check(s.amount[2]>value+.28,"chiller restored")
		s.return_item(2)
		drop_near(3,s.center(8)+Vector3.UP*.17)
		await run_for(47)
		check(s.count_fixed()==0,"wrong flavour")
		s.return_item(3)
	for j in ([0,3,6,9,1,4,7,10,2,5,8,11] if full_walk else [11,2,7,9,10,0,3,4,5,8,1,6]):
		if full_walk:
			var a: Vector2 = s.flat(s.source(j))
			var x: float = 8.8 if a.x>0 else -8.8
			if not await haul(j,j,[Vector2(a.x,25.),Vector2(0.,25.),Vector2(0.,7.),Vector2(x,7.),Vector2(x,-7.),Vector2(0.,-7.),Vector2(0.,-21.),Vector2(s.goals[j].x,-21.)]): return
		else: drop_near(j,s.center(j)+Vector3.UP*.16,Vector3(.36,0,-.24))
	await run_for(83)
	check(s.count_fixed()==12 and not g.finished,"need four frosted cakes %s"%s.state)
	here(0,s.booth(0)+Vector3.BACK*3.9)
	here(1,s.booth(1)+Vector3.BACK*3.9)
	await run_for(99)
	check(s.covered[1]>.13 and s.covered[1]<.98,"partial stacking")
	snapshot_check()
	await run_for(164)
	check(s.complete_bits==3,"both foot turns")
	here(0,s.booth(2)+Vector3.BACK*1.42)
	here(1,s.booth(3)+Vector3.BACK*3.9)
	for k in 6:
		key(KEY_Q)
		await run_for(44)
	s.refresh()
	await picture("cake15",s.booth(2)+Vector3.UP*1.31,s.booth(2)+Vector3(3.28,2.72,4.91))
	check(s.complete_bits==15 and s.tops[0].visible,"four candles")
