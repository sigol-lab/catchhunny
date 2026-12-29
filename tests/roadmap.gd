extends SceneTree
const Game = preload("res://net/session.gd")
var host := Game.new()
var peer := Game.new()
var remote := SubViewport.new()
var errors := 0
var dt := 1./60.

func _initialize():
	call_deferred("run")

func check(ok: bool,what: String):
	if not ok:
		errors += 1
		print("FAIL ",what)

func run():
	remote.own_world_3d = true
	root.add_child(remote)
	root.add_child(host)
	remote.add_child(peer)
	peer.my = 1
	for g in [host,peer]:
		g.create_game(g==host)
		g.setup_work()
		g.online = true
		g.book.path = "res://.tests/roadmap_%d_%d.json"%[OS.get_process_id(),g.my]
		g.configure_work(3,g==peer)
	host.round_id = 1
	await physics_frame
	var origin := Vector3(0,0,-18)
	for p in 2:
		host.players[p].position = origin+Vector3.RIGHT*p*.7
	var pair := [9,14] if host.move_required(9) and host.move_required(14) else [3,8]
	host.loads[pair[0]].position = origin+Vector3(.6,.6,.7)
	host.loads[pair[1]].position = origin+Vector3(-.65,.6,.9)
	await physics_frame
	host.decide(1,"grab")
	host.decide(1,"offhand")
	var a: int = host.grabbing[1]
	var b: int = host.spare_grip[1]
	check(a in pair and b in pair and a!=b,"two independent grips")
	host.decide(0,"grab")
	check(host.grabbing[0]!=a and host.grabbing[0]!=b,"ownership")
	var payload := host.live_frame()
	peer.on_packet("F",payload)
	check(peer.spare_grip==host.spare_grip and peer.grabbing==host.grabbing and payload.size()<=1080,"guest sees both in budget")
	host.decide(1,"grab")
	check(host.grabbing[1]==b and host.left_only[1],"release primary")
	host.decide(1,"offhand")
	check(host.grabbing[1]<0 and host.spare_grip[1]<0,"release second")
	host.decide(1,"offhand")
	host.decide(1,"grab")
	host.stumble(1)
	for index in pair:
		check(host.grabbing[1]<0 and host.spare_grip[1]<0 and not host.players[1].get_collision_exceptions().has(host.loads[index]),"fall releases both")
	var bend := absf(host.drive_turn(16.,Vector2.RIGHT,dt))
	check(bend<absf(host.drive_turn(8.,Vector2.RIGHT,dt)),"speed-sensitive steering")
	host.controls_cab.flat = true
	check(absf(host.drive_turn(16.,Vector2.RIGHT,dt))<bend,"flat changes steering")
	host.configure_work(host.Job.TEST_YARD,false)
	var pickup = host.site.rigs[1]
	pickup.animate(dt)
	check(pickup.springs.size()==4,"pickup wheel springs")
	var y: float = pickup.wheels[0][0].position.y
	pickup.controls_cab.flat = true
	for j in 30: pickup.animate(dt)
	check(pickup.wheels[0][0].position.y<y-.06,"independent flat wheel")
	host.round_id += 1
	peer.on_packet("F",host.live_frame())
	check(peer.site and peer.site.rigs[1].controls_cab.flat,"damage snapshot")
	for day in [0,59,151,243,334,364,365]:
		for slot in 5:
			host.calendar.restore(day*2400+slot*480+90)
			peer.calendar.receive(JSON.parse_string(host.calendar.packet().get_string_from_utf8()))
			check(host.calendar.weather()==peer.calendar.weather() and host.calendar.season()==peer.calendar.season(),"forecast sync")
			check(host.calendar.weather(1)==forecast_at(host.calendar.seconds+480),"forecast boundary")
	host.calendar.restore(540)
	check(host.calendar.weather()==host.calendar.SNOW and host.calendar.grip()<.8,"snow traction")
	var logbook := []
	for i in 3: logbook.append(["day",0,host.Wallet.JOBS[3]+" · 빠른 완료 +50",500,500])
	logbook.push_front(["day",1,"룰렛 당첨",100,600])
	host.book.data.rows = logbook
	peer.book.data.rows = JSON.parse_string(JSON.stringify(logbook))
	check(host.book.standings().level==1 and peer.book.standings().gross==1500,"company excludes unrelated deposits")
	check(host.book.standings().trust([3])=="단골" and peer.book.proficiency()==host.book.proficiency(),"trust shared")
	host.book.data.rows.push_front(["day",1,host.Wallet.JOBS[4],350,950])
	check(host.book.standings().count==4 and host.book.standings().fast==3,"incremental reputation")
	host.configure_work(3,false)
	check(host.origin_slot(14)==18 and host.origin_slot(9)==8,"return visit")
	host.round_id += 1
	peer.on_packet("F",host.live_frame())
	var changed := 14 if host.move_required(14) else 8
	check(peer.move_required(changed) and peer.loads[changed].position.distance_to(host.loads[changed].position)<.1,"new layout replicated")
	host.elapsed = 99
	check(host.high_pressure() and host.Atlas.grade(3,0)=="S","pressure boost")
	host.elapsed = 100
	check(not host.high_pressure() and host.Atlas.grade(3,5000)=="C","pressure reset")
	var plan = preload("res://home/planner.gd")
	var base := [4,3,45,25,13,5,1,2]
	check(plan.blueprint(base,7)==[0,3,0,0,13,5,1,7] and base[0]==4,"clone independent of old uid and revision")
	var photo = preload("res://album.gd")
	var point: Vector2 = photo.LOOKOUTS[0][1]
	check(photo.date_spot(point,point+Vector2.ONE)=="솔안 풍차" and photo.date_spot(point,point+Vector2.RIGHT*15)=="","date requires both people")
	var person = preload("res://village/resident.gd")
	var lanes = preload("res://village/traffic.gd")
	check(person.excursion(200,0)==0 and person.excursion(200,3)==1 and person.excursion(2100,3)==0,"staggered rest")
	check(lanes.pace_factor(180,.69)<lanes.pace_factor(900,1.),"snow at rush hour")
	for id in [45,30,14,31,5]:
		host.book.data.rows.push_front(["d",1,host.Wallet.JOBS[id],100,100])
	peer.book.data.rows = JSON.parse_string(JSON.stringify(host.book.data.rows))
	check(host.book.standings().stages==[3,1,1] and peer.book.standings().report()==host.book.standings().report(),"out-of-order rebuilding and reload")
	host.configure_work(host.Job.TEST_YARD,false)
	pickup = host.site.rigs[1]
	pickup.speed = -9.
	pickup.surge = -8.
	check(not pickup.hard_stop(),"reverse acceleration")
	pickup.surge = 8.
	check(pickup.hard_stop(),"reverse braking")
	pickup.speed = 0.
	check(not pickup.hard_stop(),"idle particles")
	for id in [3,10,11]:
		for season_day in 4:
			host.calendar.restore(season_day*2400)
			host.configure_work(id,false)
			host.round_id += 1
			var message := host.live_frame()
			peer.on_packet("F",message)
			check(peer.round_id==host.round_id and peer.packing_pattern==host.packing_pattern and peer.job==id and message.size()<=1080,"valid packed layout "+str([id,season_day,host.packing_pattern,peer.packing_pattern]))
			var occupied := {}
			for index in host.loads.size():
				check(host.move_required(index)==peer.move_required(index),"same list on both machines")
				if not host.move_required(index):
					for side in [host,peer]:
						check(not side.loads[index].visible and not side.loads[index].collision_layer and side.loads[index].freeze and side.bay[index]==side.OMITTED,"skipped slots are inert")
					continue
				var slot: int = host.origin_slot(index)
				check(not occupied.has(slot),"unique start slot")
				occupied[slot] = true
				check(host.loads[index].position.distance_to(peer.loads[index].position)<.02,"guest spawn slot")
			check(occupied.size()==(12 if host.light_order else 20),"all requested pieces present")
	host.free()
	peer.free()
	remote.free()
	await process_frame
	if errors==0: print("PASS ",ProjectSettings.get_setting("application/config/version")," two worlds, interrupted commands and snapshots")
	quit(int(errors>0))

func forecast_at(t: float) -> int:
	peer.calendar.restore(t)
	return peer.calendar.weather()
