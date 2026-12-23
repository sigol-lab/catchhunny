extends "res://tests/collection.gd"
## Buy every prop as alternating players, check collisions and inventory
## revisions, then optionally render a catalogue using the production models.
func start():
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.book.path = "res://.tests/props_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	g.album.enabled = false
	g.online = true
	g.enter()
	g.started = true
	g.book.data.plot = {"v":1,"rev":0,"rows":[],"night":false,"wings":3}
	for j in 3:
		check(g.book.record(j%2,-1,3),"income")
	g.configure_work(6,false)
	g.work_ui()
	var ui = g.planner
	var space = g.home.space
	gallery = "--gallery" in OS.get_cmdline_user_args()
	var coords := []
	for z in [-1400,-980,-550,-150,290,750]:
		for i in 10:
			coords.append(Vector2i(-1010+i*314,z))
	var cursor := 0
	var cost := 0
	var titles := {}
	ui.open()
	for i in 50:
		var k:=i+61
		var tab:=7+i/10
		ui.category(tab)
		ui.choose(i%10)
		check(ui.tabs[tab].visible and ui.selection[L.KIND]==k,"tab "+str(k))
		check(ui.tabs[tab].get_rect().end.x<=305 and ui.tabs[tab].get_rect().end.y<201,"cabinet bounds")
		check(not titles.has(L.title(k)),"unique "+str(k))
		titles[L.title(k)] = true
		ui.dye(i%6+1)
		ui.turn(1)
		ui.clear_selection()
		var row: Array
		while cursor<coords.size():
			var p: Vector2i = coords[cursor]
			cursor+=1
			row = [0,k,p.x,p.y,0,i%6+1,1,i]
			if L.valid_position(g.home.layout,row,space.obstacles()).is_empty():
				break
		g.decide(i%2,"home/set,"+",".join(row))
		cost+=L.price(k)
		if g.home.layout.rev!=i+1:
			check(false,"rejected "+str(row))
			quit(1)
			return
		var part: StaticBody3D = space.pieces[i+1]
		check(part.find_children("*","CollisionShape3D",true,false).size()==int(k!=108),"collision "+str(k))
		if gallery:
			envelope(part,k)
		check(g.book.data.cash==6300-cost and g.book.data.rows[0][1]==i%2 and g.book.data.rows[0][2]==L.title(k),"debit "+str(k))
	if gallery:
		ui.choose(4)
		ui.pointer = g.cam.unproject_position(Vector3(-4,.08,3.5))
		ui.ghost()
		await capture("props21_ui")
	ui.close()
	check(L.kind_count()==111 and cost==4505 and g.book.data.rows.size()==53,"total")
	check(g.home.space.moving.size()==5 and g.home.space.lamps.size()==6,"animated props")
	g.calendar.restore(2400.)
	g.home.animate()
	check(g.home.space.moving[19].text=="1월 2일","desk calendar")
	g.calendar.restore(1800.)
	g.home.animate()
	check(g.home.space.moving[19].text=="1월 1일","same night")
	var restore := g.Wallet.new()
	restore.path=g.book.path
	restore.load_book()
	check(restore.data.plot==g.home.layout and restore.data.cash==1795,"load 50")
	for k in [106,110]:
		await seats(k)
	if gallery:
		g.calendar.restore(665.)
		g.calendar.light(g)
		await catalogue(61,50,"res://.tests/collection21.png")
	g.sound.stop_all()
	g.online=false
	g.started=false
	if gallery: OS.delay_msec(100)
	g.queue_free()
	await process_frame
	await process_frame
	print("PASS 111 items incl 50 new, 4505 coins, 6 lights, 5 animations, 3 seats, calendar, storage" if not failed else "FAIL prop checks "+str(failed))
	quit(mini(1,failed))
