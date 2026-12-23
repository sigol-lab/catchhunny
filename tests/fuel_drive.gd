extends "res://tests/convoy.gd"
## Drive every serviced bay on its real reserve. Only the initial breakdown
## position is staged. The pilot steers, brakes, exits, pays, and checks the tank.
const Fuel = preload("res://village/fuel.gd")
const VEHICLE := 2
var spent := 0

func approach(station: Array,side: int) -> String:
	var car = s.rigs[VEHICLE]
	var cab = car.controls_cab
	var at: Vector2 = station[0]
	var road := Vector2(Fuel.curb(at),at.y+side*68)
	car.transform = Transform3D(Basis(Vector3.UP,0 if side>0 else PI),Vector3(road.x,0,road.y))
	car.transform = g.road_pose(car.transform)
	car.target_pose = car.transform
	car.force_update_transform()
	cab.fuel = 0
	cab.ignition = false
	car.speed = 0.0
	D.stand(g,0,car.to_global(Vector3(-1.8,0,0.02)))
	D.stand(g,1,Vector3(3,0.02,5))
	await physics_frame
	var q := Fuel.nearest(g,road)
	if q.name!=station[2]:
		return "found different pump "+q.name
	g.decide(0,"dash/%d/%d/0/rescue"%[g.round_id,VEHICLE])
	if not is_equal_approx(cab.fuel,q.goal) or not s.flat(s.goal).is_equal_approx(q.point):
		return "emergency or destination"
	g.decide(0,"ride")
	if car.pilot!=0:
		return "walking to seat"
	g.decide(0,"dash/%d/%d/1/start"%[g.round_id,VEHICLE])
	if not cab.running():
		return "restart"
	var path := Fuel.drive_path(s.path,road,station,q.point)
	routes = [path]
	next = [1,1]
	var start: float = cab.fuel
	for j in 2750:
		pilot(0,VEHICLE)
		g.tick(DT)
		if j%6==0:
			g.animate(DT*6)
		await physics_frame
		if cab.fuel<=0:
			return "stranded at "+str(car.position)
		if next[0]>=path.size() and absf(car.speed)<0.047:
			break
	var here: Vector2 = s.flat(car.position)
	if not Fuel.contains(station,here) or absf(car.speed)>=0.05 or here.distance_to(q.point)>2.65:
		return "missed bay "+str(here)+" speed "+str(car.speed)+" path "+str(path)
	var remaining: float = cab.fuel
	g.decide(0,"ride")
	await physics_frame
	if g.seat[0]:
		return "exit"
	if g.cockpit(0)!=cab:
		return "out of reach after exit"
	var due: int = cab.pump.quote(g,cab).units
	g.decide(0,"dash/%d/%d/0/refill"%[g.round_id,VEHICLE])
	spent += due
	if cab.fuel!=100 or g.book.data.cash!=5000-spent:
		return "station debit"
	print("Pump ",station[2]," from ",side," reserve ",start," left %.3f, debit %d"%[remaining,due])
	return ""

func run():
	root.add_child(g)
	g.create_game(false)
	g.setup_work()
	g.book.path = "res://.tests/roadside_%d.json"%OS.get_process_id()
	g.book.data.cash = 5000
	g.started = true
	g.online = true
	g.configure_work(41,true)
	s = g.site
	g.physics_pause(false)
	await physics_frame
	var count := 0
	for station in Fuel.list(g):
		for side in [-1,1]:
			var issue: String = await approach(station,side)
			if issue:
				print("FAIL ",station[2]," ",side," ",issue)
				break
			count += 1
	g.started = false
	g.online = false
	g.free()
	await process_frame
	if count==40:
		print("PASS 40 emergency trips from both directions, parked and filled at all 20 stations, debited ",spent)
	quit(int(count!=40))
