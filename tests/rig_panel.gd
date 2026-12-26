extends "res://tests/dashboard.gd"
const R = preload("res://jobs/rig.gd")
const PanelInfo = preload("res://jobs/rig_readout.gd")
const Field = preload("res://jobs/field.gd")
var screen := SubViewport.new()

func setup():
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.book.path = "res://.tests/instrument_%d.json"%OS.get_process_id()
	g.book.memory_only = true
	g.album.enabled = false
	g.started = true
	g.online = true
	g.legacy_test = true
	g.enter()
	screen.own_world_3d = true
	screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(screen)
	screen.add_child(other)
	other.create_game(false)
	other.setup_work()
	other.my = 1
	other.online = true
	other.book.memory_only = true
	other.link.active = true
	other.link.authenticated = true
	other.init_link()

func place(r: R,pos: Vector3,angle:=0.):
	r.transform = Transform3D(Basis(Vector3.UP,angle),pos)
	r.update_gear()
	r.contacts.sync_guard()
	g.Space.place_vehicle(r)

func ride(pn: int,r: R,side: float):
	g.players[pn].position = r.to_global(Vector3((r.spec[0]*.5+.77)*side,.08,r.spec[5]))
	g.players[pn].force_update_transform()
	await advance(3)
	g.decide(pn,"ride")
	check(r.mounted(pn),"board "+r.NAMES[r.kind])

func advance(n: int,axis:=Vector2.ZERO,click_held:=false):
	g.motion[0] = axis
	g.acting[0] = click_held
	for j in n:
		await physics_frame
		g.tick(DT)
		if j%2==0 or j==n-1: other.on_packet("F",g.live_frame())
		g._process(DT)
	g.motion[0] = Vector2.ZERO
	g.acting[0] = false
	g.road_hud.refresh(.1)

func gauge(title: String):
	var meter = g.road_hud
	check(meter.visible and meter.gauge.get("title","").contains(title),title+" seen "+str(meter.gauge))
	if meter.gauge.is_empty(): return
	var whole := Rect2(0,0,1280,720)
	var global: Rect2 = Rect2(meter.position+meter.gauge_bounds.position,meter.gauge_bounds.size)
	check(whole.encloses(global),"fits viewport")
	check(not meter.gauge_bounds.intersects(Rect2(meter.size.x-174,100,174,80)),"clear speed")
	check(g.font.get_string_size(meter.gauge.title,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x<=143 and g.font.get_string_size(meter.gauge.line,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x<=152,"fits type "+title)

func lift():
	g.round_id += 1
	g.configure_work(g.Job.VILLAGE,false)
	var fork: R = g.site.rigs[8]
	var car: R = g.site.rigs[3]
	var home := Vector3(-114,0,114.5)
	place(fork,home)
	place(car,home+Vector3.FORWARD*2.65,PI*.5)
	await ride(1,car,1.)
	await ride(0,fork,1.)
	g.site.goal = Vector3(116,0,28)
	g.decide(0,"strap")
	await advance(16,Vector2.DOWN)
	gauge("포크 정렬")
	check(g.road_hud.gauge.get("level")==PanelInfo.READY,"both blades ready")
	check(g.site.path.route.size()>1 and g.road_hud.gauge_bounds.end.y<12,"gauge above navigation")
	await photo("rc10-align")
	await advance(119,Vector2.UP)
	await advance(12)
	gauge("포크 운반")
	check(absf(g.road_hud.gauge.get("fraction",0)-980./3500.)<.005,"actual mass with pilot")
	var guest_car = other.site.rigs[3]
	check(PanelInfo.status(guest_car,1,g.binds).title.contains("지게차"),"partner sees carrier")
	g.link.authenticated = true
	g.link.output.clear()
	g.decide(1,other.intent("ride"))
	other.link.pending = g.link.output.duplicate()
	g.link.output.clear()
	g.link.authenticated = false
	other.link.drain_packets()
	var remap = g.binds.bound.recover
	g.binds.bound.recover = KEY_Y
	check(PanelInfo.status(guest_car,1,g.binds).get("line","").contains("Y"),"guest exit feedback uses rebound key")
	var message := {"type":"exit","round":other.round_id-1,"vehicle":3,"kind":0,"reason":Field.Exit.MOVING}
	other.receive_world(JSON.stringify(message).to_utf8_buffer())
	check(guest_car.site.denial(1)==Field.Exit.CARRIED,"stale exit hint dropped")
	g.binds.bound.recover = remap
	await photo("rc10-lift")
	g.minimap.enlarged = true
	g.road_hud.refresh(.1)
	check(not g.road_hud.visible and g.road_hud.gauge.is_empty(),"hidden on open map")
	g.minimap.enlarged = false
	await advance(147,Vector2.DOWN)
	await advance(5)
	check(car.dynamics.mode==car.dynamics.ROAD,"land")
	g.decide(1,"ride")
	await advance(3)
	check(not g.seat[1] and other.site.denial(1)==Field.Exit.OK,"exit after landing clears both hints")
	g.decide(1,"ride")
	await advance(3)
	check(g.seat[1] and other.site.exit_until[1]==0,"new ride does not inherit a denial")

func obstruction():
	g.round_id += 1
	g.configure_work(g.Job.MACHINES,false)
	var r: R = g.site.rigs[0]
	await ride(0,r,1.)
	g.decide(0,"strap")
	await advance(3)
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	g.site.add_child(wall)
	wall.global_transform = r.global_transform
	wall.global_position = r.column.to_global(Vector3(0,0,8.2))
	g.solid(wall,Vector3.ZERO,Vector3(5,7,.056))
	g.box(wall,Vector3.ZERO,Vector3(5,7,.054),"9bafae")
	await advance(5)
	await advance(175,Vector2.UP,true)
	gauge("닿았어요")
	var replica = other.site.rigs[0]
	check(replica.dynamics.blocked and replica.snare<0 and replica.pilot==0 and replica.rider<0,"wall replicated independently of roles")
	await photo("rc10-stop")
	await advance(35,Vector2.DOWN,true)
	gauge("발판")
	check(not replica.dynamics.blocked,"indicator clears on retreat")
	g.decide(0,"ride")
	g.road_hud.refresh(.1)
	gauge("발판이 높아요")
	for rig in g.site.rigs:
		if rig==r: continue
		rig.operating = true
		rig.update_gear()
		var reading := PanelInfo.status(rig,0,g.binds)
		check(reading.is_empty() or is_finite(reading.fraction),"instrument "+rig.NAMES[rig.kind])

func limits():
	g.round_id += 1
	g.configure_work(g.Job.TEST_YARD,false)
	var fork: R = g.site.rigs[R.FORK]
	var tow: R = g.site.rigs[R.TOW]
	var mini: R = g.site.rigs[R.MINI]
	place(fork,Vector3(0,0,2.92))
	place(tow,Vector3.ZERO,PI*.5)
	await ride(0,fork,-1.)
	g.decide(0,"strap")
	await advance(17,Vector2.DOWN)
	gauge("하중 초과")
	check(g.road_hud.gauge.get("level")==PanelInfo.CAUTION,"3510kg tow truck vs 3500kg rated lift")
	await advance(59,Vector2.UP)
	check(not fork.dynamics.engaged() and not tow.dynamics.engaged() and tow.position.y<.05,"overload denied")
	await advance(72,Vector2.DOWN)
	place(tow,Vector3(-14,0,0))
	place(mini,Vector3(.93,0,0),PI*.5)
	await advance(4)
	check(g.road_hud.gauge.get("level")==PanelInfo.NORMAL,"off centre not aligned")
	await advance(44,Vector2.UP)
	check(not fork.dynamics.engaged() and not mini.dynamics.engaged(),"single tine not enough")
	g.round_id += 1
	g.book.data.garage = [R.GaragePaint.MAXIMUM,R.CRANE,R.MIXER]
	g.configure_work(g.Job.VILLAGE,false)
	var crane: R = g.site.rigs[8]
	var mixer: R = g.site.rigs[9]
	place(crane,Vector3(-61,0,-16))
	place(mixer,Vector3(crane.bucket.position.x,0,crane.bucket.position.z))
	await ride(0,crane,-1.)
	g.decide(0,"strap")
	await advance(54,Vector2.UP,true)
	gauge("하중 초과")
	check(g.road_hud.gauge.get("line","").contains("8.72"),"loaded drum capacity shown")
	g.decide(0,"grab")
	await advance(39,Vector2.UP,true)
	check(not crane.dynamics.engaged() and not mixer.dynamics.engaged() and mixer.position.y<.05,"hook overload denied")

func start():
	setup()
	await lift()
	await obstruction()
	await limits()
	g.sound.stop_all()
	if DisplayServer.get_name()!="headless": OS.delay_msec(160)
	g.started = false
	g.online = false
	if not errors: print("PASS alignment and overload limits, paired exit feedback, bound key, route, map, thin-wall indicator, ladder and instruments")
	quit(int(errors>0))
