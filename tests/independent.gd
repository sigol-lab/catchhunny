extends SceneTree
## No equipment at the door. Alternate who gets there first, leaving
## the partner at the garage. Exercise both loops, including all short
## lessons and the free yards, then close explicitly from two locations.
const D = preload("res://tests/drive_steps.gd")
const Session = preload("res://net/session.gd")
const R = D.R
const DT := 1.0/60.0
var g := Session.new()
var seen := 0
var errors := 0
var waiting := 0

func _initialize():
	call_deferred("run")

func check(ok: bool,why: String):
	if not ok:
		errors += 1
		if errors<=18:
			print("FAIL ",why," job ",g.job," actor positions ",g.players[0].position," / ",g.players[1].position," seat ",g.seat)

func frames(n: int):
	for t in n:
		g.tick(DT)
		if t%6==0:
			g.animate(DT*6)
		await physics_frame

func try_one(id: int):
	var s = g.street()
	D.ask(g,id)
	var worker := seen%2
	var runner := 1-worker
	var rover = s.rigs[8]
	rover.transform = rover.starting
	rover.force_update_transform()
	D.stand(g,runner,rover.to_global(Vector3(-1.726,0,0)))
	g.decide(runner,"ride")
	check(rover.pilot==runner,"cannot board before opening "+str(id))
	var original: Vector3 = rover.position
	D.stand(g,worker,s.check_in()-Vector3.BACK*0.51)
	await frames(32)
	if g.job!=id:
		check(false,"solo arrival failed "+str(id))
		return
	check(g.parked_town==s and g.seat[runner] and g.mounted_body(runner)==rover,"crew or world replaced")
	check((rover.position+s.datum).distance_to(original)<0.004,"moving reference point")
	check(g.visit.incoming_cars.is_empty() and not g.finished,"arrived without equipment")
	for item in g.visit.fleet:
		if item:
			waiting += 1
			check(not item[0].visible and item[0].collision_layer==0,"unissued work machine")
	var travel: Vector3 = rover.position
	g.motion[worker] = Vector2.UP
	g.motion[runner] = Vector2.UP
	await frames(62)
	g.motion = [Vector2.ZERO,Vector2.ZERO]
	check(not g.on_road(worker) and g.on_road(runner),"inside and outside controls")
	check(g.players[worker].position.z<s.gate().z-0.592 and absf(g.players[worker].position.y)<0.65,"blocked gate")
	check(rover.position.distance_to(travel)>0.91 and rover.pilot==runner,"remote throttle")
	g.decide(0,"vote41")
	g.decide(1,"vote41")
	check(g.job==id and g.street_plot,"closing vote must not yank worker out")
	await frames(45)
	g.decide(runner,"ride")
	check(not g.seat[runner] and g.players[runner].position.distance_to(rover.position)<5,"walk around village")
	var start: Vector3 = g.players[runner].position
	g.motion[runner] = Vector2.RIGHT
	g.motion[worker] = Vector2.DOWN
	await frames(58)
	g.motion = [Vector2.ZERO,Vector2.ZERO]
	check(g.on_road(worker) and g.on_road(runner) and g.job==id,"walk out for more equipment")
	check(g.players[runner].position.distance_to(start)>0.56 and (g.players[runner].position+s.datum).distance_to(original)<15,"partner still at garage")
	g.motion[worker] = Vector2.UP
	await frames(57)
	g.motion[worker] = Vector2.ZERO
	check(not g.on_road(worker) and g.job==id,"re-enter without second arrival")
	g.motion[worker] = Vector2.DOWN
	await frames(67)
	g.motion[worker] = Vector2.ZERO
	check(g.visit.gate_ready(g),"can close across town")
	g.decide(1,"vote41")
	g.decide(0,"vote41")
	check(g.job==41 and g.site==s and s.ticket<0,"close a shared visit")
	check(not g.book.data.has("visit") and g.book.data.cash==0,"no reward or lingering visit")
	await physics_frame
	seen += 1

func drive_in():
	# The first arrival can also be at the wheel. Keep driving through
	# the open gate, get out, then reverse onto the street and close.
	var s = g.site
	D.ask(g,0)
	var cart = s.rigs[0]
	D.stand(g,0,s.counter()-Vector3.BACK*0.78)
	cart.transform = Transform3D(Basis.IDENTITY,s.gate()+Vector3(2.72,0,8.5))
	cart.force_update_transform()
	D.stand(g,1,cart.to_global(Vector3(-1.83,0,0)))
	g.decide(1,"ride")
	check(cart.pilot==1,"mount public cart at the forecourt")
	g.motion[1] = Vector2.UP
	for n in 169:
		await frames(1)
		if g.street_plot and cart.position.z<s.gate().z-2.1:
			break
	if g.job!=0 or not g.street_plot:
		check(false,"unaccompanied driver can open lot")
		return
	check(cart.position.z<s.gate().z-2 and cart.speed>2 and g.mounted_body(1)==cart,"retain car, driver and throttle during arrival")
	check(s.close_to_counter(0) and s.rigs.size()==10 and not s.supplied(),"partner stayed in depot and no equipment was spawned")
	g.motion[1] = Vector2.ZERO
	await frames(52)
	g.decide(1,"ride")
	check(not g.seat[1] and not g.on_road(1),"start working after direct drive-in")
	g.decide(1,"ride")
	g.motion[1] = Vector2.DOWN
	for n in 212:
		await frames(1)
		if cart.position.z>s.gate().z+6:
			break
	check(cart.position.z>s.gate().z+5.5 and cart.pilot==1 and g.street_plot,"reverse through gate while visit remains open")
	var point: Vector3 = cart.position+s.datum
	g.decide(0,"vote41")
	g.decide(1,"vote41")
	check(g.job==41 and g.mounted_body(1)==cart and g.seat[1] and cart.position.distance_to(point)<0.01,"closing while driving keeps seat and world position")

func run():
	root.add_child(g)
	g.create_game(false)
	g.setup_work()
	g.book.path = "res://.tests/solo_%d.json"%Time.get_ticks_usec()
	g.started = true
	g.online = true
	g.configure_work(41,false)
	await physics_frame
	for id in R.LOTS:
		await try_one(id)
		if g.job!=41 or g.street().ticket>=0:
			break
	var expected := 36
	for id in R.NEW_STOPS: expected += R.vehicles(id).size()
	check(seen==R.LOTS.size() and waiting==expected,"all job gates and transport roles")
	if g.job==41:
		await drive_in()
	g.online = false
	g.started = false
	g.free()
	await process_frame
	if not errors:
		print("PASS either player opens all %d lots alone, partner drives in town, supply runs and free re-entry, %d absent machines"%[seen,waiting])
	quit(int(errors>0))
