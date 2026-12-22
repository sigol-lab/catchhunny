extends SceneTree
const Game = preload("res://yard.gd")
const Fleet = preload("res://village/fleet.gd")
const Rig = preload("res://jobs/rig.gd")
var g := Game.new()
var guest := Game.new()
var second := SubViewport.new()
var errors := 0
var s
var save := "res://.tests/motors_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]

func _initialize():
	call_deferred("run")

func check(ok: bool,why: String):
	if not ok:
		print("FAIL ",why)
		errors += 1

func order(pn: int,bay: int,k: int,price: int,version: int):
	g.decide(pn,"garage/%d/%d/%d/%d/%d"%[g.round_id,bay,k,price,version])

func sync():
	var f := g.live_frame()
	check(f.size()==1076,"village packet size")
	guest.on_packet("F",f)
	check(guest.job==41 and guest.site.rigs.size()==10,"guest has two garage slots")
	for r in s.rigs:
		var copy = guest.site.rigs[r.machine_id]
		check(copy.kind==r.kind and copy.pilot==r.pilot and copy.rider==r.rider,"wrong guest vehicle")
	check(s.purchases==guest.site.purchases and s.revisions==guest.site.revisions,"fleet revisions")
	for i in s.residents.size():
		check(s.residents[i].position.distance_to(guest.site.residents[i].position)<0.003,"resident offset")

func run():
	second.own_world_3d = true
	root.add_child(second)
	root.add_child(g)
	second.add_child(guest)
	for a in [g,guest]:
		a.set_process(false)
		a.set_physics_process(false)
		a.online = true
		a.started = true
		a.book.path = save+str(a.get_instance_id())
		a.enter()
	g.book.path = save
	guest.my = 1
	g.configure_work(41,false)
	s = g.site
	g.book.data.cash = 4000
	await physics_frame
	sync()
	order(1,0,4,1400,0)
	check(s.purchases==Fleet.BONUS and g.book.data.cash==4000,"remote orders refused")
	for p in 2:
		g.players[p].position = Vector3(-109.45+p*1.53,0.03,105.7)
		check(s.near_desk(p),"within desk area")
	order(1,0,12,-1,0)
	order(1,0,4,0,0)
	check(s.purchases==Fleet.BONUS and g.book.data.rows.is_empty(),"no boat on land and server prices")
	check(g.talk_here() and g.motor_desk.menu.visible and not g.hand_available(),"desk modal")
	g.motor_desk.select(Rig.DIGGER)
	g.motor_desk.submit()
	check(g.book.data.cash==2600 and s.rigs[8].kind==4,"order via desk")
	order(1,1,4,1400,0)
	order(1,0,13,1950,0)
	check(g.book.data.rows.size()==1 and s.rigs[9].kind==1 and s.rigs[8].kind==4,"no double purchase or stale swap")
	g.motor_desk.close()
	order(1,1,13,1950,0)
	check(g.book.data.cash==650 and g.book.data.rows.front()[1]==1 and g.book.data.rows.size()==2,"guest buys ladder")
	sync()
	await physics_frame
	g.elapsed += 1.0
	order(1,0,16,1280,1)
	check(g.book.data.cash==650 and s.rigs[8].kind==4,"insufficient funds")
	var machine: Rig = s.rigs[8]
	g.players[1].position = machine.to_global(Vector3(1.937,0.03,0))
	g.act(1,"ride")
	g.act(1,"strap")
	g.act(1,"punch")
	check(machine.pilot==1 and machine.operating and machine.magnetic,"2P can operate a new vehicle")
	g.motion[1] = Vector2(0.25,-0.84)
	g.acting[1] = true
	for tick in 42:
		await physics_frame
		g.tick(1.0/60)
		if tick%7==0:
			sync()
	g.acting[1] = false
	g.motion[1] = Vector2.ZERO
	sync()
	check(guest.site.rigs[8].reach>4.5 and guest.site.rigs[8].tilt>0.2,"guest hydraulic motion")
	order(0,0,3,0,1)
	check(s.rigs[8]==machine,"passenger in bay")
	g.act(1,"strap")
	g.act(1,"ride")
	g.players[1].position = machine.position+Vector3(0,0.02,3.31)
	order(0,0,3,0,1)
	check(s.rigs[8]==machine,"blocked pad")
	g.players[1].position = Vector3(-108,0.04,105.7)
	s.mount_item(s.rigs[8],4,0,true)
	order(0,0,3,0,1)
	check(s.rigs[8]==machine,"cargo lock")
	s.spill(machine)
	s.pin(4,s.RACK,s.start_pose[4])
	await physics_frame
	order(1,0,3,0,1)
	check(s.rigs[8].kind==3 and g.book.data.cash==650,"free recall")
	g.book.data.cash = 60000
	var both := 0
	for k in g.motor_desk.ORDER:
		g.elapsed += 1.1
		var bay: int = k%2
		var bill: int = s.quote(k)
		var old: int = g.book.data.cash
		order(1,bay,k,bill,s.revisions[bay])
		check(s.rigs[8+bay].kind==k and old-g.book.data.cash==bill,"all models deliver "+str(k))
		sync()
		g.tick(1.0/60)
		g.animate(1.0/60)
		guest.animate(1.0/60)
		await physics_frame
		both += bill
	check(s.purchases==Fleet.MAXIMUM and g.book.data.rows.size()==22,"every paid key once")
	check(g.book.data.cash==60000-both and g.book.data.cash>0,"matching price ledger")
	var record = g.Wallet.new()
	record.path = save
	record.load_book()
	check(record.data.garage==[Fleet.MAXIMUM,10,11] and record.data.rows.size()==22,"all keys and both pads reload")
	check(Fleet.clean([Fleet.BONUS,3,4]).is_empty() and Fleet.clean([Fleet.BONUS|(1<<12),1,3]).is_empty(),"invalid fleet rejected")
	g.configure_work(6,false)
	g.configure_work(41,false)
	s = g.site
	check(s.rigs[8].kind==10 and s.rigs[9].kind==11,"returning to town")
	sync()
	for a in [g,guest]:
		a.online = false
		a.started = false
		a.configure_work(0,false)
	await process_frame
	if not errors:
		print("PASS 24 shared vehicles, live hydraulic input, all 22 payments, free recalls, revisions, clearance, saves and 1076-byte guest snapshots")
	quit(int(errors>0))
