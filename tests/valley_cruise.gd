extends "res://tests/contract_play.gd"
## Road-speed regression. Sweep every centreline, both sides of the broad
## lanes, both rebased streets, then actually accelerate in separate runs.
const C = preload("res://village/coast.gd")
const B = C.Country
var cab
var road_km := 0.
var n := 0
var top := .0
var misses := 0

func road(p: Vector2,twin):
	var world := Vector3(p.x,0,p.y)
	cab.position = world-s.datum
	var speed: float = cab.spec[2]*s.traction(cab)
	var kind: int = s.road_surface(cab.position)
	n += 1
	if absf(speed-top)>.001 or kind==2 or twin.road_surface(world-twin.datum)!=kind:
		if misses<3: print("Mismatch ",p," got ",speed," wanted ",top," surface ",kind)
		misses += 1

func sweep(line: PackedVector2Array,half: float,twin):
	for i in range(1,line.size()):
		var a := line[i-1]
		var b := line[i]
		road_km += a.distance_to(b)*.001
		if a==b: continue
		var side := a.direction_to(b).orthogonal()*half
		var steps := maxi(1,ceili(a.distance_to(b)/4.))
		for j in steps:
			var mid := a.lerp(b,float(j)/steps)
			road(mid,twin)
			road(mid+side,twin)
			road(mid-side,twin)
	road(line[-1],twin)

func drive_run(seed_pos: Vector2,yaw: float,boost: bool):
	cab.transform = B.ground_pose(seed_pos,yaw)
	cab.force_update_transform()
	cab.speed = 0.
	cab.wheel_input = 0.
	cab.lateral = 0.
	cab.brake = false
	cab.controls_cab.ignition = true
	cab.axles.sample = 0.
	cab.axles.temp = 22.
	cab.pilot = 0
	g.sprinting[0] = boost
	var seen := 0.
	var low := INF
	var start_at: Vector3 = cab.position
	var expected := top*(2. if boost else 1.)
	for j in (341 if boost else 270):
		if cab.dynamics.mode==cab.dynamics.ROAD:
			cab.steer(DT,Vector2.UP)
		else:
			cab.dynamics.advance(cab,DT)
		seen = maxf(seen,cab.speed)
		if j>=(315 if boost else 250): low = minf(low,cab.speed)
	print("Drive ",seed_pos," boost ",boost," top ",seen," min ",low," distance ",cab.position.distance_to(start_at))
	check(absf(seen-expected)<.01 and absf(low-expected)<.01,"normal engine speed on "+str(seed_pos))

func start():
	await town()
	s = g.street()
	for r in s.rigs:
		if r.pickup and r.available and r.visible and r.collision_layer:
			cab = r
			break
	check(cab!=null,"pickup")
	if errors: return await end("")
	top = minf(17.6,9.9+cab.spec[2]*.73)
	var twin = g.roster.ensure(g).street()
	twin.datum = Vector3(-827.,0.,412.)
	var prior: Transform3D = cab.transform
	for region: Rect2 in s.art.surfaces.streets:
		var span := Vector2.RIGHT*region.size.x*.5 if region.size.x>region.size.y else Vector2.DOWN*region.size.y*.5
		sweep(PackedVector2Array([region.get_center()-span,region.get_center()+span]),minf(region.size.x,region.size.y)*.49,twin)
	for line in C.roads: sweep(line,5.47,twin)
	for i in B.roads.size():
		sweep(B.roads[i],5.98 if i<=B.SPOKES.size() else 3.61,twin)
	for p in [Vector2(22,53),Vector2(134,9),Vector2(-3.5,34),Vector2(62,519),Vector2(62,-529)]: road(p,twin)
	check(misses==0,"%d road gaps / %d"%[misses,n])
	cab.transform = prior
	twin.datum = Vector3.ZERO
	g.roster.clear(g)
	cab.position = Vector3(-195.,0.,3.)
	cab.operating = true
	check(s.traction(cab)==1.,"hydraulics")
	cab.operating = false
	var last := top
	for j in 85:
		cab.position.x = -195.+j*.11
		var v: float = cab.spec[2]*s.traction(cab)
		check(v<=last+.001 and last-v<.58,"smooth transition")
		last = v
	check(last<top*.75 and s.road_surface(cab.position)==2,"field")
	g.calendar.restore(68.)
	for b in [false,true]:
		drive_run(Vector2(550,166.2),PI*.5,b)
		drive_run(Vector2(-1408,-218),-PI*.5,b)
		drive_run(Vector2(-1820,-635),PI,b)
	g.sprinting[0] = false
	cab.axles.missing |= 1
	cab.steer(DT,Vector2.UP)
	check(cab.axles.engine<.3,"missing wheel still slows pickup")
	await end("road profile · %d samples, %.2f km, town / bridge / hills, %.2f and boosted %.2f km/h"%[n,road_km,top*3.6,top*7.2])
