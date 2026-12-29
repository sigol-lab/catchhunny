extends SceneTree
const Game = preload("res://net/session.gd")
var g := Game.new()
var errors := 0
var path := "res://.tests/shifts_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]

func _initialize():
	call_deferred("start")

func check(ok: bool, msg: String):
	if not ok:
		errors += 1
		print("FAIL ",msg)

func choose(id: int):
	var before := g.round_id
	for p in [1,0]:
		g.decide(p,"vote"+str(id))
		if p==1:
			check(g.round_id==before,"need two votes")
	check(g.round_id==before+1 and g.job==id%100,"change to %d"%id)
	check(g.votes==[-1,-1],"clear votes")

func reload_save():
	g.book = g.Wallet.new()
	g.book.path = path
	g.book.load_book()
	g.shifts = g.Shifts.new()
	g.shifts.refresh(g)
	check(g.book.writable,"farm missing")

func start():
	root.add_child(g)
	g.create_game(true)
	g.setup_work()
	g.started = true
	g.book.path = path
	choose(3)
	for j in 6:
		await physics_frame
		g.tick(1.0/60)
	for p in 2:
		g.act(p,"grab")
	check(g.grabbing==[0,0],"held sofa")
	g.route.set_glass(3,false)
	g.elapsed = 31.5
	g.shifts.advance(g,21)
	check(g.book.data.has("shifts") and g.book.data.shifts.has("3"),"20 second save")
	choose(4)
	g.next_van(2)
	g.spots[4].value = 2.4
	g.spots[3].value = 3.0
	g.water_level = [0.74,0.23]
	g.work_done = 49
	g.nozzle = [1,0]
	g.elapsed = 148.4
	g.act(0,"ride")
	choose(5)
	var held := 52 if g.light_order else 53
	var spill := 4 if g.light_order else 3
	check(g.need_scrap(held) and g.need_spill(spill),"active cleanup slots")
	g.gone[41] = true
	g.held[1] = held
	g.erased[6] = 1.0
	g.erased[spill] = 0.343
	g.work_done = 2
	g.elapsed = 39.3
	g.route.set_glass(2,false)
	choose(6)
	reload_save()
	check(g.shifts.cards.size()==3,"3 separate cards")
	var copy := g.Shifts.new()
	copy.receive(JSON.parse_string(JSON.stringify({"cards":g.shifts.cards})))
	check(copy.cards==g.shifts.cards,"guest summary")
	choose(103)
	check(g.grabbing==[0,0] and g.held_exceptions==[0,0] and not g.loads[0].freeze and g.route.shattered==3,"restored hold and broken windows")
	check(g.elapsed==31.5 and not g.guest_view,"host authority")
	for frame in 70:
		await physics_frame
		g.tick(1.0/60)
	check(g.grabbing==[0,0] and g.loads[0].position.y>0.95,"real load after reload")
	choose(104)
	check(g.fleet_index==2 and g.nozzle==[1,0] and is_equal_approx(g.spots[4].value,2.4) and g.work_done==49,"fleet, modes, progress")
	check(is_equal_approx(g.water_level[1],0.23) and g.seat[0] and g.players[0].collision_layer==0 and g.driver==0,"tank and seat")
	choose(105)
	check(g.work_done==2 and g.held[1]==held and g.swept==1 and g.binned==1 and g.route.shattered==2,"recycle stats")
	check(absf(g.erased[spill]-0.343)<0.005 and g.litter[41].collision_layer==0 and g.litter[held].freeze,"spills and collision restoration")
	if g.light_order: check(g.erased[3]==1. and g.gone[53] and not g.litter[53].collision_layer,"omitted remain inert")
	g.act(1,"ride")
	check(g.held[1]==-1 and not g.litter[held].freeze,"can throw after loading")
	choose(6)
	g.decide(1,"vote3")
	g.decide(0,"vote103")
	check(g.job==6,"distinct fresh/resume votes")
	g.decide(1,"vote103")
	check(g.job==3,"matched resume vote")
	g.pay_work(0)
	g.pay_work(1)
	choose(6)
	reload_save()
	check(g.book.data.cash==2625 and g.book.data.rows.size()==1 and not g.shifts.cards.has(3),"exactly one payment, no completed shift")
	choose(4)
	check(g.fleet_index==0 and g.work_done==0 and not g.shifts.cards.has(4),"fresh start")
	choose(6)
	var draft: Dictionary = g.book.data.duplicate(true)
	draft.shifts["5"].frame = "00".repeat(300)
	g.book.save(draft)
	reload_save()
	check(not g.shifts.cards.has(5) and g.book.data.cash==2625,"bad snapshot never replaces wallet")
	g.started = false
	if errors==0:
		print("PASS automatic checkpoint, holding, driving, stains, glass, guest, fresh and resume votes, single payout, corrupt data")
	quit(mini(1,errors))
