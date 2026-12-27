extends "res://tests/road.gd"
var mix
var host
var dry
var heavy

func run_mix(n: int):
	for i in n: mix.step(host,g,DT,true)

func start():
	await town()
	g.album.enabled = false
	host = g.sound
	host.cycle()
	mix = host.drive
	mix.clear()
	check(host.state==1,"effects only")
	for key0 in mix.LOOPS:
		var sample = host.library.get(key0)
		check(sample and sample.loop_end==48000 and sample.loop_begin==0 and sample.loop_mode==AudioStreamWAV.LOOP_FORWARD,"loop "+key0)
	dry = g.street().rigs[9]
	heavy = g.street().rigs[8]
	dry.position = Vector3(-195,.01,4.2)
	heavy.position = Vector3(-191,.01,8.3)
	g.players[0].position = dry.position
	g.players[1].position = dry.position
	check(dry.board(0) and dry.board(1),"both seated")
	g.street().link_crew()
	g.seat.fill(true)
	g.calendar.restore(84.)
	run_mix(12)
	check(mix.count==1 and mix.road[0]==0 and mix.channels.size()==6,"asphalt one motor %s %s %s %s %s"%[mix.count,mix.road,mix.channels.size(),g.mounted_driver(1),s_head()])
	if mix.channels.size()!=6:
		await end("audio setup")
		return
	check(mix.channels[0].volume_linear>.048 and mix.channels[1].volume_db<=-79. and mix.channels[2].volume_db<=-79.,"idling")
	var idle: float = mix.rpm[0]
	dry.speed = 10.
	g.motion[0] = Vector2.UP
	run_mix(42)
	check(mix.rpm[0]>idle+.35 and mix.gear[0]==2 and mix.channels[1+mix.active[0]].volume_linear>.148,"gears and tyre movement")
	g.calendar.restore(540.)
	run_mix(16)
	check(mix.road[0]==4,"snow")
	for slot in range(300,335):
		g.calendar.restore(slot*480.+60.)
		if g.calendar.weather()==g.calendar.RAIN: break
	run_mix(18)
	check(mix.road[0]==3 and mix.channels[1+mix.active[0]].stream==host.library.drive_wet,"rain crossfade")
	g.calendar.restore(84.)
	dry.controls_cab.ignition = false
	run_mix(54)
	check(mix.channels[0].volume_db<=-79 and mix.channels[1+mix.active[0]].volume_linear>.15,"coasting")
	dry.rider = -1
	check(heavy.board(1),"second vehicle")
	g.street().link_crew()
	dry.controls_cab.ignition = true
	heavy.speed = 3.4
	run_mix(16)
	check(mix.count==2 and mix.channels[3].stream==host.library.drive_diesel and mix.channels[0].stream==host.library.motor,"two independent engines")
	check(mix.channels[0].global_position.distance_to(mix.channels[3].global_position)>4.,"spatial pair")
	if DisplayServer.get_name()!="headless":
		for i in 6: await process_frame
		check(mix.channels[3].playing and mix.channels[0].playing,"GPU mode 3D voices running")
	heavy.position.x += 93.
	run_mix(56)
	check(mix.count==1 and mix.id[1]==0 and mix.channels[3].volume_db<=-79.,"distant culled")
	var initial: int = mix.checks
	run_mix(600)
	check(mix.checks-initial<=100 and mix.channels.size()==6,"bounded sampling")
	dry.position = Vector3(77,.01,-52)
	g.players[0].position = dry.position
	run_mix(15)
	check(mix.road[0]==2,"unpaved grass")
	var rural = preload("res://village/backroads.gd")
	var target: Vector2 = rural.STATIONS[0][0]-Vector2(16,0)
	dry.position = Vector3(target.x,1,target.y)
	g.players[0].position = dry.position
	run_mix(12)
	check(mix.road[0]==1,"country gravel "+str(mix.road[0]))
	host.cycle()
	check(mix.count==0 and mix.channels.all(func(ch):return ch.stream==null and not ch.playing),"mute clears all voices")
	host.stop_all()
	g.queue_free()
	await process_frame
	await process_frame
	if not errors: print("PASS motor, diesel, shared cabin, spatial pair, coasting, weather, country, attenuation, six-channel limit")
	quit(int(errors>0))

func s_head():
	return [g.street().road_surface(dry.position),g.street().winter_site,g.calendar.weather(),g.street().datum]
