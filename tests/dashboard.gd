extends "res://tests/click.gd"
## Same click and keyboard dispatch as a player. UI and server checks must agree.
var other = preload("res://net/session.gd").new()

func fkey(down: bool):
	var e := InputEventKey.new()
	e.keycode = KEY_F
	e.pressed = down
	root.push_input(e,true)

func long_f():
	fkey(true)
	await frames(29)
	fkey(false)
	await frames(3)

func command(p: int,op: String,id: int=-1):
	g.decide(p,"dash/%d/%d/%d/%s"%[g.round_id,id,int(g.seat[p]),op])

func press(op: String):
	var b: Button = g.dashboard.buttons[op]
	check(b.is_visible_in_tree() and not b.disabled,"button "+op)
	click(b.get_global_rect().get_center())

func snap(label: String):
	var wire := g.encode_state()
	check(wire.size()<=1076,"size "+label)
	other.receive_state(wire)
	check(other.job==g.job and other.driver==g.driver and g.seat==other.seat,"guest seats "+label)
	if other.job!=g.job:
		return
	check(other.controls_cab.dent==g.controls_cab.dent and other.controls_cab.bits()==g.controls_cab.bits() and absf(g.controls_cab.fuel-other.controls_cab.fuel)<0.11,"truck "+label)
	if g.field_job():
		for i in g.site.rigs.size():
			var c = g.site.rigs[i].controls_cab
			var b = other.site.rigs[i].controls_cab
			check(c.dent==b.dent and c.bits()==b.bits() and absf(c.fuel-b.fuel)<0.51 and other.site.rigs[i].broken==g.site.rigs[i].broken,"vehicle %d %s"%[i,label])

func photo(label: String):
	if DisplayServer.get_name()=="headless":
		return
	for i in 3:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.tests/"+label+".png")

func start():
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.book.path = "res://.tests/dash_%d.json"%OS.get_process_id()
	g.started = true
	g.online = true
	g.enter()
	g.configure_work(0,false)
	var unseen := SubViewport.new()
	unseen.own_world_3d = true
	unseen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(unseen)
	unseen.add_child(other)
	other.create_game(false)
	other.setup_work()
	other.configure_work(0,true)
	var c = g.controls_cab
	command(1,"hood")
	check(not c.service,"cannot service remotely")
	g.decide(1,"dash/28/-1/0/hood")
	check(not c.service,"stale round")
	for i in 2:
		g.players[i].position = g.truck.to_global(Vector3(-2.19+4.38*i,0.05,-1.07))
	await frames(3)
	await long_f()
	check(g.dashboard.menu.visible and not g.seat[0],"external access")
	press("door0")
	press("hood")
	press("jack")
	await frames(22)
	check(c.hinge==1 and c.service and c.raised and c.doors[0].rotation.y< -0.8 and c.hood.rotation.x>0.8 and c.jack.visible,"door, hood, jack")
	await photo("engine")
	snap("under repair")
	press("jack")
	press("hood")
	key(KEY_ESCAPE)
	await frames(3)
	key(KEY_F)
	g.request("dash/%d/-1/1/door0"%g.round_id)
	g.decide(1,"ride")
	await frames(8)
	check(g.driver==0 and g.seat==[true,true] and c.hinge==0,"tap boards")
	await long_f()
	check(g.dashboard.menu.visible and g.driver==0,"driver panel without getting out")
	command(1,"r")
	command(1,"brake")
	command(1,"door0")
	check(not c.brake and not c.hinge and c.gear==c.AUTO,"passenger cannot take over")
	command(1,"glass1")
	command(1,"station")
	await frames(2)
	press("wipe")
	press("volume")
	press("lights")
	press("brake")
	await frames(40)
	check(c.down==2 and c.windows[1].scale.y<0.04 and c.channel==1 and c.level==3 and not c.lights and not c.beam.visible and c.wipe==1 and c.brake,"power window, music, lights, brake")
	check(g.drive_speed(0,Vector2.UP,DT,1)==0,"brake blocks drive")
	await photo("dashboard")
	press("brake")
	press("start")
	check(not c.ignition and g.drive_speed(0,Vector2.UP,DT,1)==0,"engine cuts power")
	press("start")
	press("p")
	g.work_ui()
	check("주차 기어" in g.keys_label.text and "F 꾹" in g.keys_label.text and "F12" not in g.keys_label.text,"gear is not a binding")
	check(g.drive_speed(0,Vector2.UP,DT,1)==0,"park")
	press("r")
	check(g.drive_speed(0,Vector2.UP,DT,1)==0 and g.drive_speed(0,Vector2.DOWN,DT,1)<0,"reverse")
	press("d")
	check(g.drive_speed(0,Vector2.DOWN,DT,1)==0 and g.drive_speed(0,Vector2.UP,DT,1)>0,"drive")
	press("n")
	check(g.drive_speed(0,Vector2.UP,DT,1)==0,"neutral")
	press("switch")
	await frames(3)
	check(g.driver==1 and g.dashboard.buttons["start"].disabled,"switch")
	g.decide(0,"punch")
	check(not g.cab_damage,"open window cannot break")
	command(1,"glass1")
	g.punch[0] = 0.0
	g.decide(0,"punch")
	check(g.cab_damage==2,"closed window can break")
	snap("window")
	key(KEY_F)
	c.impact(8.01)
	c.fuel = 0.0
	c.ignition = false
	await frames(2)
	key(KEY_F)
	g.decide(1,"ride")
	await frames(3)
	check(g.driver<0 and c.flat,"both exit with flat")
	await long_f()
	press("repair")
	press("refill")
	command(0,"wheel")
	check(c.flat,"requires jack")
	press("jack")
	press("wheel")
	press("jack")
	check(not c.flat and c.fuel==1.0 and not g.cab_damage,"service complete")
	var old: Vector3 = g.truck.position
	press("push")
	await frames(15)
	check(old.distance_to(g.truck.position)>0.16,"rolling in neutral")
	# A previous version stored no accessory bits and no fuel counter.
	var frame: PackedByteArray = g.encode_state()
	frame.encode_float(44*4,0)
	frame.encode_float(45*4,8)
	other.receive_state(frame)
	check(other.controls_cab.fuel==100.0 and other.controls_cab.ignition and other.controls_cab.lights and other.cab_damage==4,"old save")
	g.configure_work(42,false)
	var r = g.site.rigs[0]
	for i in 2:
		g.players[i].position = r.to_global(Vector3(-2.164+4.328*i,0.06,r.spec[5]))
	await frames(3)
	key(KEY_F)
	g.decide(1,"ride")
	await frames(4)
	check(r.pilot==0 and r.rider==1,"board ladder")
	command(0,"start",5)
	check(g.site.rigs[5].controls_cab.ignition and r.controls_cab.ignition,"wrong car")
	command(0,"start",0)
	g.motion[0] = Vector2.UP
	r.tick(DT)
	g.decide(0,"strap")
	check(not r.operating and is_zero_approx(r.speed),"motor guards pumps")
	command(0,"start",0)
	command(1,"station",0)
	command(1,"glass1",0)
	command(0,"door0",0)
	command(0,"switch",0)
	check(r.pilot==1 and r.rider==0 and r.controls_cab.channel==1 and r.controls_cab.down==2,"machine controls")
	r.speed = 1.84
	command(1,"p",0)
	r.tick(DT)
	check(r.controls_cab.gear==0 and r.controls_cab.hinge==0,"moving interlock")
	r.speed = 0
	await frames(3)
	await long_f()
	g.cam.follow(g,1.0)
	await frames(40)
	await photo("ladderpanel")
	snap("rig")
	for site_id in [40,42]:
		g.configure_work(site_id,false)
		await frames(2)
		for i in g.site.rigs.size():
			var machine = g.site.rigs[i]
			machine.controls_cab.unpack(524287,952+i)
			machine.broken = 15
			machine.controls_cab.dent = (i%7)+1
		g.controls_cab.dent = 6
		snap("all bits")
	g.online = false
	g.started = false
	g.configure_work(0,false)
	other.configure_work(0,true)
	await process_frame
	if not errors:
		print("PASS press/hold F, dash roles, ignition, gears, windows, sound, repairs, push, old saves, all vehicle bits")
	quit(int(errors!=0))
