extends SceneTree
const Game := preload("res://yard.gd")
var g := Game.new()
var failed := 0
var gpu := DisplayServer.get_name()!="headless"

func check(condition: bool,reason: String):
	if not condition:
		failed += 1
		print("FAIL ",reason)

func _initialize():
	call_deferred("run")

func photo(name: String):
	g.calendar.needs_render = true
	g._process(0.24)
	if not gpu:
		return
	for i in 2:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.tests/"+name+".png")

func run():
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.book.path = "res://.tests/clock_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	g.album.enabled = false
	g.album.folder = "res://.tests/clock_album"
	g.book.calendar = g.calendar
	g.online = true
	g.started = true
	g.enter()
	g.configure_work(41,false)
	g.cam.follow(g,1)
	var c = g.calendar
	c.restore(null)
	check(g.dolls[0].rig.coat==g.COATS[0] and g.dolls[1].rig.coat==g.COATS[1],"coats")
	check(c.seconds==0.0 and c.date_text()=="1월 1일" and not c.night() and c.countdown()=="30:00","new/save migration")
	var atlas = g.minimap.atlas
	atlas.regional = true
	for id in g.site.D.Roads.LOTS:
		var pin: Vector2 = atlas.at(g.site.D.Roads.gate(id))+Vector2.UP*6
		check(atlas.address_at(pin)==id,"select numbered lot "+str(id))
	await photo("farm_morning")
	if gpu:
		g.minimap.enlarged = true
		g.minimap.atlas.regional = false
		await photo("farm_map")
		g.minimap.atlas.regional = true
		await photo("farm_region")
		check(atlas.addresses.size()==preload("res://village/addresses.gd").LOTS.size(),"all map markers drawn")
		for mark in atlas.addresses:
			g.minimap.enlarged = true
			g.site.goal = Vector3.INF
			atlas.click(mark[1],MOUSE_BUTTON_LEFT)
			check(not g.minimap.enlarged and g.site.goal==g.site.D.point(mark[2]),"click map gate "+str(mark[3]))
		g.minimap.enlarged = true
		g.minimap.atlas.click(Vector2(873,26),MOUSE_BUTTON_LEFT)
		check(not g.minimap.enlarged and g.site.goal==g.site.D.point(g.site.Fleet.ENTRY),"dealer map")
		g.players[0].position = g.site.D.point(g.site.Fleet.ENTRY)+Vector3(-0.69,0.043,0.41)
		g.players[1].position = g.players[0].position+Vector3.RIGHT*1.45
		g.cam.follow(g,1)
		g.animate(0.3)
		await photo("farm_dealer")
		check(g.talk_here() and g.motor_desk.menu.visible,"dealer")
		g.motor_desk.select(4)
		await photo("farm_showroom")
		g.motor_desk.close()
		g.players[0].position = Vector3(-0.78,0.05,5.8)
		g.players[1].position = Vector3(0.78,0.05,5.8)
		g.cam.follow(g,1)
	var day := g.day_sun.light_energy
	for tick in 108000:
		c.advance(1.0/60)
		if tick==107998:
			check(not c.night() and c.countdown()=="00:01","last daylight frame")
	check(c.night() and c.countdown()=="10:00" and c.date_text()=="1월 1일","30m lights change")
	c.restore(1770.0)
	g.field_ui(7.0)
	await photo("farm_sunset")
	c.run(g,60.0)
	await photo("farm_night")
	check(g.day_sun.light_energy<day and g.site.avenue.night_factor>0.99,"sky and lamps")
	var saved := g.Wallet.new()
	saved.path = g.book.path
	saved.load_book()
	check(saved.data.get(c.KEY)==1830.0 and saved.data.rows.is_empty(),"clock alone persists")
	var guest := preload("res://net/session.gd").new()
	# Only the clock packets need a peer. Keep its physics bodies off the host map.
	guest.add_child(guest.truck)
	guest.add_child(guest.sofa)
	guest.my = 1
	guest.started = true
	guest.online = true
	guest.on_packet("W",c.packet())
	check(guest.calendar.seconds==1830 and guest.calendar.night(),"new guest")
	guest.receive_world('{"type":"calendar","seconds":-99}'.to_utf8_buffer())
	guest.calendar.run(guest,0.5)
	check(guest.calendar.seconds==1830.5,"extrapolate only valid updates")
	g.my = 0
	g.receive_world('{"type":"calendar","seconds":25}'.to_utf8_buffer())
	check(c.seconds==1830,"no guest clock write")
	g.online = false
	c.run(g,130.0)
	check(c.seconds==1830,"pause when disconnected")
	g.online = true
	g.configure_work(g.Job.HOME,false)
	g.animate(0.1)
	check(g.home.space.light_cache[0].visible and c.seconds==1830,"home sync")
	c.run(g,569.9)
	check(c.night() and c.countdown()=="00:01","last night second")
	c.run(g,0.1)
	g.animate(0.1)
	check(not g.home.space.light_cache[0].visible and c.date_text()=="1월 2일" and c.countdown()=="30:00","lights out on next morning")
	c.restore(c.PERIOD*31)
	check(c.date_text()=="2월 1일","month")
	c.advance(c.PERIOD*28)
	check(c.date_text()=="3월 1일","Feb")
	c.restore(c.PERIOD*365)
	check(c.date_text()=="2년차  1월 1일","year")
	g.configure_work(41,false)
	g.calendar.run(g,14.0)
	g.book.record(0,-1,3)
	guest.receive_world(c.packet())
	check(guest.calendar.seconds==c.seconds and g.book.data[c.KEY]==c.seconds,"resync and transaction stamp")
	g.calendar.run(g,2.5)
	g.leave_room()
	saved.load_book()
	check(saved.data[c.KEY]==c.PERIOD*365+16.5 and saved.data.rows.size()==1,"leave preserves clock, no duplicate rows")
	guest.free()
	g.queue_free()
	await process_frame
	if gpu:
		for i in 3:
			await RenderingServer.frame_post_draw
	if not failed:
		print("PASS 30+10 minutes, Jan 1, calendar rollover, lights, pause, save, guest sync, coats")
	quit(mini(failed,1))
