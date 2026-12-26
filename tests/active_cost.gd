extends "res://tests/bed_freight.gd"
## Time in-game steps after arranging the encounter. Includes motion,
## contacts, unloads, snapshot generation/consumption and guest animation.
const DT := 1./60.
var server := PackedInt64Array()
var receiver := PackedInt64Array()
var combined := PackedInt64Array()
var moved := 0.
var strikes := 0
var packet_size := 0
var seq := 0

func stats(series: PackedInt64Array) -> String:
	series.sort()
	var n := series.size()
	return "%d/%d/%d"%[series[n/2],series[n*95/100],series[n*99/100]]

func record():
	await physics_frame
	seq += 1
	var t := Time.get_ticks_usec()
	g.tick(DT)
	g.animate(DT)
	var mid := Time.get_ticks_usec()
	if not seq%2:
		var packet := g.live_frame()
		packet_size = maxi(packet_size,packet.size())
		peer.on_packet("F",packet)
	peer.view.render(peer,DT)
	peer.animate(DT)
	var end := Time.get_ticks_usec()
	server.append(mid-t)
	receiver.append(end-mid)
	combined.append(end-t)

func report(label: String):
	print("active_us ",label," host=",stats(server)," peer+wire=",stats(receiver)," both=",stats(combined)," samples=",seq," bytes=",packet_size)
	server.clear()
	receiver.clear()
	combined.clear()
	seq = 0

func drive_case():
	await setup_load(2)
	lever("loosen",1)
	await advance(120)
	for t in 1440:
		var phase := t%240
		g.motion[0] = Vector2.UP if phase<62 else Vector2.DOWN if phase>=120 and phase<182 else Vector2.ZERO
		var start := pickup.position
		await record()
		moved += pickup.position.distance_to(start)
	g.motion[0] = Vector2.ZERO
	print("travel ",moved," loose ",yard.tie_down.free_count(pickup))
	check(moved>39. and yard.tie_down.free_count(pickup)==2 and peer.seat==[true,true],"loaded and moving")
	report("driving")

func impact_case():
	for trial in 4:
		g.round_id += 1
		await stage_site(g.Job.TEST_YARD)
		var dig: Rig = yard.rigs[Rig.DIGGER]
		var car: Rig = yard.rigs[Rig.CART]
		line(dig,Vector3(0,0,3))
		await board(dig,0)
		g.decide(0,"strap")
		g.decide(0,"punch")
		await drive(Vector2.UP,7)
		var pivot := dig.bucket.global_position
		line(car,Vector3(pivot.x+1.84,0,pivot.z))
		yard.mount_item(car,2,0)
		yard.mount_item(car,4,1)
		await board(car,1)
		if trial%2: g.decide(1,"dash/%d/%d/1/loosen"%[g.round_id,car.machine_id])
		await advance(6)
		for tick in 204:
			g.motion[0] = Vector2.RIGHT if tick<33 else Vector2.ZERO
			await record()
		if car.dynamics.mode==D.OVERTURNED: strikes += 1
	print("rolls ",strikes)
	check(strikes==4 and packet_size<=1076,"four rollovers and same payload size")
	report("impact")

func start():
	setup_pair()
	g.book.memory_only = true
	peer.book.memory_only = true
	g.started = true
	g.online = true
	g.legacy_test = true
	await drive_case()
	await impact_case()
	if not errors: print("PASS loaded acceleration, braking, collisions, occupied rollovers and remote playback")
	quit(int(errors>0))
