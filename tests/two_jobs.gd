extends SceneTree
## One village, separate local origins and two rendering peers. Walking fixture
## points shorten only the long roads. All leases, equipment transfers, work
## actions, host restarts and network snapshots use the production path.
const D = preload("res://tests/drive_steps.gd")
const Game = preload("res://net/session.gd")
const DT := 1.0/60
var g := Game.new()
var b
var peer := Game.new()
var view := SubViewport.new()
var file := "res://.tests/jobs_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
var errors := 0

func _initialize():
	call_deferred("run")

func check(ok: bool,label: String) -> bool:
	if not ok:
		print("FAIL ",label," A ",g.job," B ",b.job if b else -1," hands ",g.roster.side," at ",g.players[0].position," / ",g.players[1].position)
		errors += 1
	return ok

func boot():
	root.add_child(g)
	g.create_game(false)
	g.setup_work()
	g.book.path = file
	g.book.load_book()
	g.started = true
	g.configure_work(41,true)
	g.shifts.restore_outbound(g)
	g.on_packet("+",PackedByteArray())
	b = g.roster.second
	await physics_frame

func step(n: int):
	for i in n:
		g.tick(DT)
		if i%5==0:
			g.animate(5*DT)
		await physics_frame

func stand(p: int,room,where: Vector3):
	var pos: Vector3 = room.global_position+where
	for unit in [g,b]:
		if unit:
			D.stand(unit,p,pos-unit.global_position)
			unit.players[p].velocity = Vector3.ZERO
			unit.players[p].force_update_transform()

func take(p: int,job: int):
	var npc = g.street().residents[D.D.resident(job%100)]
	stand(p,g,npc.global_position+Vector3.BACK*1.69)
	g.decide(p,"take/"+str(job))
	b = g.roster.second

func arrive(p: int,room):
	stand(p,room,room.street().check_in()-Vector3.BACK*0.48)
	await step(32)
	g.motion[p] = Vector2.UP
	await step(68)
	g.motion[p] = Vector2.ZERO
	check(room.street_plot and not room.on_road(p),"open by walking through the entrance")

func join():
	view.own_world_3d = true
	root.add_child(view)
	view.add_child(peer)
	peer.my = 1
	peer.create_game(false)
	peer.setup_work()
	peer.started = true
	peer.on_packet("+",PackedByteArray())

func sync():
	# Reordering across streams must also work for a late joiner.
	if b.parked_town:
		peer.on_packet("S",b.visit.live_packet(b))
	peer.on_packet("B",g.roster.packet())
	peer.on_packet("F",g.live_frame())
	if g.parked_town:
		peer.on_packet("T",g.visit.live_packet(g))
	peer.on_packet("Y",g.street().traffic.packet())
	check(peer.street().traffic.received and g.street().traffic.centre[0].distance_to(peer.street().traffic.centre[0])<.003,"shared traffic through a rebase")
	peer.view.render(peer,0.8)
	peer.animate(0.8)
	var side = peer.roster.second
	if not check(side and peer.job==g.job and side.job==b.job,"guest has both origins"):
		return
	check(g.street().ticket==peer.street().ticket and side.street().ticket==b.street().ticket,"guest tickets")
	check(g.roster.side==peer.roster.side,"guest bodies")
	for p in 2:
		check(g.current(p).players[p].global_position.distance_to(peer.current(p).players[p].global_position)<0.4,"guest location "+str(p))
		check(g.current(p).players[p].visible and not g.roster.opposite(g.current(p)).players[p].visible,"no duplicate")
	if b.job==4:
		check(is_equal_approx(b.spots[0].value,side.spots[0].value) and side.nozzle==b.nozzle,"foam")
	if g.job==3:
		check(g.grabbing==peer.grabbing,"guest grips")

func sofa(p: int):
	var point: Vector3 = g.grip_world(0,2*p-1)+g.loads[0].basis.x*0.63*(2*p-1)
	point.y = g.floor_at(point)
	stand(p,g,point)
	g.decide(p,"grab")

func handover(room):
	# Only the bookkeeping fixture marks the cases directly. parallel_all
	# tests each actual loading and handover, including two-vehicle jobs.
	var s = room.street()
	for k in s.kits().size():
		var j: int = s.FIRST_KIT+k
		s.issued[k] = true
		s.amount[j] = 95.0
		s.drivers[k] = s.HIRES
		s.state[j] = s.FIXED
	room.visit.advance(room,DT)

func settlement():
	g.decide(0,"grab")
	var base: int = g.book.data.cash
	var clock: float = g.elapsed
	g.pay_work(0)
	await step(5)
	check(g.finished and g.book.data.cash==base+2625 and g.elapsed==clock and not g.street().supplied(),"pay immediately and freeze timer without equipment")
	handover(g)
	g.pay_work(0)
	check(g.finished and not b.finished and g.book.data.cash==base+2625 and g.book.data.rows.size()==1,"first exact payment")
	check(not g.book.data.has("visit") and g.book.data.side.visit.job==4 and not g.shifts.cards.has(3),"other visit retained")
	stand(0,g,g.street().check_in()+Vector3.BACK*23)
	await step(22)
	check(g.job==41 and b.job==4 and g.roster.count(g)==1,"completed first slot retires independently")
	g.shifts.save_current(g)
	g.started = false
	g.free()
	g = Game.new()
	await boot()
	if not check(b and g.job==41 and g.street().ticket<0 and b.job==4 and b.spots[0].value>0.9,"reopen with just the second job"):
		return
	check(g.book.data.cash==base+2625,"first retained through restart")
	take(0,9)
	check(g.street().job_id()==9 and b.job==4,"refill first slot")
	var third := D.D.resident(5)
	stand(0,g,g.street().residents[third].global_position+Vector3.BACK*1.66)
	g.decide(0,"take/5")
	check(g.street().job_id()==9 and g.roster.count(g)==2 and b.job==4,"third job refused")
	g.decide(0,"vote41")
	g.decide(1,"vote41")
	check(g.street().ticket<0 and b.job==4,"cancel only new trip")
	b.elapsed = 370
	b.pay_work(1)
	check(b.finished and not b.street().supplied() and g.book.data.rows.size()==2,"secondary pays without equipment")
	handover(b)
	b.pay_work(1)
	var expected: int = base+2625+g.Atlas.payment(4,370)
	check(b.finished and g.book.data.cash==expected and g.book.data.rows.size()==2 and g.book.data.rows[0][1]==1,"independent bonus posted once")
	g.shifts.save_current(g)
	check(not g.book.data.has("side") and not g.book.data.has("outbound") and not g.book.data.has("visit") and not g.book.data.has("crew"),"no orphan trip")

func run():
	join()
	await boot()
	take(0,3)
	take(1,4)
	if not check(b!=null and g.street().ticket==3 and b.street().ticket==4,"two independent contracts"):
		quit(1)
		return
	print("Accepted A and B")
	stand(0,g,g.street().counter()-Vector3.BACK*0.76)
	stand(1,b,b.street().counter()-Vector3.BACK*0.76)
	g.decide(0,"grab")
	g.decide(1,"grab")
	if not check(g.site.rigs.size()==11 and b.site.rigs.size()==1,"two hires "+b.site.clear_for_rental()):
		quit(1)
		return
	await step(3)
	print("Rented both pickups")
	sync()
	await arrive(0,g)
	print("A opened ",g.job," ",g.players[0].position)
	sync()
	await arrive(1,b)
	print("B opened ",b.job," ",b.players[1].position," ",b.global_position)
	check(g.job==3 and b.job==4 and g.roster.side==[false,true],"split work")
	var first: float = g.elapsed
	var second: float = b.elapsed
	var serial: int = g.street().traffic.serial
	await step(30)
	check(g.street().traffic.serial-serial in [2,3] and b.street().traffic.serial==0,"one traffic clock for two sites")
	check(g.elapsed>first+0.46 and b.elapsed>second+0.46,"both clocks")
	check(g.players[1].global_position.distance_to(b.players[1].global_position)<0.01,"one physical world")
	sync()
	sofa(0)
	b.truck.position = b.PAD
	b.truck.force_update_transform()
	var spot: Dictionary = b.spots[0]
	var point: Vector3 = b.truck.transform*(spot.p+spot.normal*1.06)
	point.y = 0
	stand(1,b,point)
	g.decide(1,"strap")
	g.acting[1] = true
	await step(74)
	g.acting[1] = false
	check(g.grabbing[0]==0 and b.nozzle[1]==0 and spot.value>=0.95,"lifting and foaming together "+str(spot.value))
	sync()
	check(g.shifts.save_current(g) and "visit" in g.book.data and "visit" in g.book.data.get("side",{}),"persist both")
	first = g.elapsed
	second = b.elapsed
	g.started = false
	g.free()
	g = Game.new()
	view.free()
	peer = Game.new()
	view = SubViewport.new()
	join()
	await boot()
	if not check(b and b.job==4 and g.job==3,"both active on restart"):
		quit(1)
		return
	check(g.grabbing[0]==0 and b.spots[0].value>=0.95 and b.nozzle[1]==0,"tools restored")
	check(is_equal_approx(g.elapsed,first) and is_equal_approx(b.elapsed,second),"times restored")
	await step(3)
	sync()
	sofa(1)
	await step(35)
	check(g.grabbing==[0,0] and g.grip_side[0]*g.grip_side[1]==-1,"come help at opposite handle")
	check(not g.roster.side[1] and b.elapsed<second+0.075,"vacant site clock pauses")
	sync()
	g.decide(1,"grab")
	stand(1,b,point)
	await step(10)
	check(g.roster.side[1] and b.elapsed>second+0.14,"walk back to work")
	sync()
	await settlement()
	g.started = false
	g.free()
	peer.free()
	view.free()
	if not errors:
		print("PASS parallel work, help, independent clocks, guest, restart, slot reuse and two payouts")
	quit(int(errors>0))
