extends "res://tests/road.gd"
## Four physical road users take turns joining the morning and evening
## traffic. A delayed guest needs only the original phase and speed data.
const Traffic = preload("res://village/traffic.gd")
const Route = Traffic.Routes
var t: Traffic

func compare(peer: Traffic):
	check(peer.circulating()==t.circulating(),"same parked vehicles")
	for i in Route.STOPS:
		check(peer.centre[i].distance_to(t.centre[i])<.003 and absf(peer.pace[i]-t.pace[i])<.027,"same route and speed %d"%i)

func start():
	await town()
	var s = g.site
	t = s.traffic
	var peer := Traffic.new()
	peer.build()
	check(t.circulating()==24 and t.packet().size()==244,"initial shift")
	for i in Route.STOPS:
		check(t.in_bay(i) and t.paths[i].sample(t.phase[i]).distance_to(Route.STOPS[i])>4.5,"parked off the main lane")
	var morning := 180.
	for i in Route.STOPS:
		check(Traffic.schedule(morning-.1)&(1<<i) and not (Traffic.schedule(morning)&(1<<i)),"departure "+str(i))
		check(Traffic.schedule(morning+240.)&(1<<i) and not (Traffic.schedule(morning+1290.)&(1<<i)),"return and second departure")
		morning += 4.
	var k := 5
	var home := t.centre[k]
	var dir := t.forward[k]
	place(0,home-dir*5.+dir.orthogonal()*2.)
	place(1,home+dir*3.18)
	g.calendar.restore(179.)
	await frames(22)
	var body = s.contacts.users[k]
	check(body.active and body.collision_layer!=0 and t.in_bay(k),"real resting collider")
	var old := t.packet()
	check(peer.receive(old),"night replay")
	compare(peer)
	g.ui.hide()
	var at: Vector3 = s.scenery.to_global(Vector3(home.x,1.,home.y))
	await shot("28-bay",at,at+Vector3(5.83,2.11,-5.13))
	g.calendar.restore(180.1)
	await frames(74)
	check(t.centre[k].distance_to(home)<.076 and t.pace[k]==0. and t.circulating()==24,"yield to second player in front of parked car")
	place(1,home-dir*5.+dir.orthogonal()*3.56)
	g.calendar.restore(193.)
	var before := home
	for n in 96:
		await frames()
		check(t.centre[k].distance_to(before)<.975,"departure must not teleport")
		before = t.centre[k]
		if n%17==16:
			check(peer.receive(t.packet()) and not peer.receive(old),"new lane report and out-of-order parked report")
			compare(peer)
	check(t.pace[k]>2. and t.centre[k].distance_to(home)>2. and t.circulating()==28,"all commuters on road")
	var again := Traffic.new()
	again.build()
	check(again.receive(t.packet()),"join during rush hour")
	compare(again)
	var rolling := t.centre[k]
	g.ui.hide()
	await shot("28-start",at+Vector3.RIGHT*2.6,at+Vector3(8.45,2.32,-5.41))
	# End the rush while the car is still visible. It must complete the
	# route all the way back to the bay before its lights can go out.
	g.calendar.restore(489.)
	await frames(14)
	check(t.centre[k].distance_to(rolling)<2.7 and not t.in_bay(k),"no disappearing car on clock change")
	place(0,Vector2(-10.,1.))
	place(1,Vector2(13.,-1.))
	for n in 1650:
		g.calendar.advance(Traffic.STEP)
		t.advance(s,Traffic.STEP)
		if t.circulating()==24: break
	check(t.circulating()==24 and t.centre[k].distance_to(home)<.09,"all drivers return via the real lane")
	check(peer.receive(t.packet()),"restore after a long gap")
	compare(peer)
	g.calendar.restore(1485.)
	for n in 15: t.advance(s,Traffic.STEP)
	check(t.circulating()==28,"evening traffic")
	check(peer.receive(t.packet()),"evening replay")
	compare(peer)
	await end("24 to 28 to 24 to 28, staggered departures, parked contact, pedestrian priority, no teleport, late packets and new guest")
