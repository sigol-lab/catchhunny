extends "res://tests/rig_dynamics.gd"
## Compact public vehicle on the personal forklift. Exercise a home visit,
## a saved contract and a world-origin change with occupied equipment.
const Fleet = preload("res://village/fleet.gd")
var fork: Rig
var car: Rig

func refs():
	yard = g.site
	car = yard.rigs[3]
	fork = yard.rigs[Fleet.FIRST]
	check(car.kind==Rig.MINI and fork.kind==Rig.FORK,"village garage")

func verify_lift(tag: String):
	check(car.dynamics.mode==D.FORKS and car.dynamics.owner_id==fork.machine_id and fork.dynamics.load_id==car.machine_id,"load "+tag)
	check(car.position.y>1.48 and fork.height>1.7,"raised "+tag)
	replica(car,tag)
	check(peer.site.rigs[fork.machine_id].dynamics.load_id==car.machine_id,"remote reciprocal "+tag)
	check(not yard.obstruction(0).is_empty(),"cannot replace supporting forklift "+tag)

func start():
	setup_pair()
	g.started = true
	g.book.memory_only = true
	peer.book.memory_only = true
	g.online = true
	g.round_id += 1
	await stage_site(g.Job.VILLAGE)
	refs()
	line(fork,Vector3(-114,0,114.5))
	line(car,Vector3(-114,0,111.85),PI*.5)
	# Use the far door. The forklift occupies the near side of this car.
	arrange(1,car.to_global(Vector3(1.86,.08,-.29)))
	await advance(3)
	g.act(1,"ride")
	check(car.pilot==1,"car occupant enters from outside")
	await board(fork,0)
	g.decide(0,"strap")
	await drive(Vector2.DOWN,16)
	await drive(Vector2.UP,120)
	await advance(36)
	verify_lift("before")
	g.decide(1,"recover")
	g.decide(0,"ride")
	await advance(5)
	check(g.seat==[false,false],"both out before entering home")
	var old := car.position
	g.round_id += 1
	g.configure_work(g.Job.HOME,false)
	await advance(4)
	g.round_id += 1
	g.configure_work(g.Job.VILLAGE,false)
	refs()
	await advance(36)
	print("Home ",car.position," lift ",fork.height," owner ",car.dynamics.owner_id)
	verify_lift("home visit")
	check(car.position.distance_to(old)<.05 and not g.seat.has(true),"no floating car or ghost seats")
	if errors:
		quit(1)
		return
	yard.assign(g.Job.BIG_WASH)
	await board(fork,0)
	await advance(45)
	check(g.shifts.save_current(g) and g.book.data.has("outbound"),"checkpoint")
	var raw := JSON.stringify(g.book.data)
	g.started = false
	g.free()
	g = Game.new()
	root.add_child(g)
	g.create_game(false)
	g.setup_work()
	g.book.memory_only = true
	check(g.book.restore(JSON.parse_string(raw)),"isolated wallet")
	g.started = true
	g.configure_work(g.Job.VILLAGE,true)
	check(g.shifts.restore_outbound(g),"outbound resume")
	g.start_play()
	peer.start_play()
	refs()
	await advance(22)
	verify_lift("restored")
	check(g.seat[0] and fork.pilot==0 and car.position.distance_to(old)<.06,"crew on return")
	var delta := Vector3(234,0,-49)
	yard.rebase(delta)
	await advance(10)
	check((car.position+delta).distance_to(old)<.07 and car.dynamics.mode==D.FORKS,"change origin")
	yard.rebase(Vector3.ZERO)
	await advance(10)
	check(car.position.distance_to(old)<.07,"return origin")
	if not fork.operating: g.decide(0,"strap")
	await drive(Vector2.DOWN,141)
	await advance(28)
	check(car.dynamics.mode==D.ROAD and car.position.y<.03 and fork.dynamics.load_id<0,"land")
	replica(car,"landed")
	if not errors: print("PASS compact public car, garage denial, home, outbound save, pilot, origin changes and landing")
	quit(int(errors>0))
