extends "res://tests/coast_drive.gd"
## A whole circuit from the mainland, across the causeway twice. The first
## parked position is the only fixture. A* must not route via an absent ferry.
const I = preload("res://village/islet.gd")
const R = preload("res://village/addresses.gd")
var corners := 0
var bridge_count := 0
var passed := 0
var seconds := 0

func run():
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.started = true
	g.online = true
	g.album.enabled = false
	g.book.memory_only = true
	g.enter()
	g.configure_work(41,false)
	var lane: PackedVector2Array = I.roads[0]
	route = lane.duplicate()
	route.append_array(I.roads[1].slice(1))
	lane = lane.slice(0,lane.size()-1)
	lane.reverse()
	route.append_array(lane)
	var path: PackedVector2Array = g.street().path.trace(R.OFFICE,R.gate(64)+Vector2.DOWN*R.BAY,R.road(64))
	check(path.size()>4 and path[-1]==R.gate(64)+Vector2.DOWN*R.BAY,"to check-in")
	var water := false
	for i in range(1,path.size()):
		var v := Geometry2D.get_closest_point_to_segment(Vector2(915.,I.BRIDGE),path[i-1],path[i])
		if v.distance_to(Vector2(915.,I.BRIDGE))<2.: water = true
		check(not I.CHANNEL.grow(-1.5).has_point(Geometry2D.get_closest_point_to_segment(I.CHANNEL.get_center(),path[i-1],path[i])),"no ferry assumption")
	check(water,"continuous route via bridge")
	for p in [I.MARKET,I.COVE,I.LIGHT,I.COTTAGE,I.SIGNAL]+I.SHELLS:
		check(Coast.contains(p) and Coast.Country.elevation(p)<=.01,"level landmark "+str(p))
	r = g.site.rigs[2]
	place(0)
	await physics_frame
	physics_frame.connect(ride)

func ride():
	var here: Vector2 = g.site.flat(r.position)
	if here.distance_to(route[step])<3.62:
		step += 1
		prev = 0
		if step==route.size():
			check(total>880 and worst<4.7,"island circuit")
			check(r.broken==0 and not r.controls_cab.flat,"impact free")
			check(g.seat==[true,true] and g.live_frame().size()==1076,"crew and frame")
			check(bridge_count==2 and passed>=1,"two crossings, work site")
			if not errors: print("PASS causeway and island %.1f m, max offset %.2f m, fuel %.1f%%, %d ticks"%[total,worst,r.controls_cab.fuel,seconds])
			g.started = false
			g.online = false
			quit(int(errors>0))
			set_meta("done",true)
			physics_frame.disconnect(ride)
			return
	prev += 1
	if prev>520:
		check(false,"blocked at %s to %s, fuel %.1f"%[here,route[step],r.controls_cab.fuel])
		physics_frame.disconnect(ride)
		quit(1)
		return
	var center := Geometry2D.get_closest_point_to_segment(here,route[step-1],route[step])
	worst = maxf(worst,center.distance_to(here))
	var close := route[step].distance_to(Vector2(987.,I.BRIDGE))<19.
	pilot.go(g,r,route[step],5.4 if close else 9.7)
	g.life.tick(1./60.)
	g.tick(1./60.)
	var next: Vector2 = g.site.flat(r.position)
	seconds += 1
	if (here.x<915.)!=(next.x<915.): bridge_count += 1
	if next.distance_squared_to(I.WAY)<16.: passed += 1
	if seconds%8==0: g.animate(8./60.)
	total += here.distance_to(next)
