extends "res://tests/contract_play.gd"
var f

func go(k: int,i: int,p: int):
	var spot: Vector2 = f.at(k,i)
	var offset := Vector2(0,1.26)
	if i==2: offset = Vector2.ZERO
	place(p,spot+offset,f.world(spot).y+.075)
	switch(p)
	await frames(5)
	f.refresh_scene()

func inspect(k: int,i: int,p: int):
	await go(k,i,p)
	var start_v: int = f.rev()
	if i==2:
		var v: Vector2 = f.main(k)-f.here(p)
		var old: Transform3D = g.cam.global_transform
		g.cam.global_basis = Basis.looking_at(f.point(-v).normalized())
		check(f.local_action(p,"grab").begins_with("miss"),"wrong angle rejected")
		g.cam.global_basis = Basis.looking_at(f.point(v).normalized())
		check(g.life.intercept("grab"),"through viewfinder")
		g.cam.global_transform = old
	else: click()
	await frames(4)
	check(f.known(k,i) and f.rev()==start_v+1,"inspect at "+str([k,i,p,f.at(k,i),f.here(p),f.nearest(p),f.sheet(),g.life.cached_hint]))
	f.request("inspect/%d/0"%(k*5+i))
	check(f.rev()==start_v+1,"idempotent inspection")

func start():
	await town()
	g.solo.assist = false
	f = g.life.film
	check(f.site>=0,"screening lot")
	print("theater ",f.cinema())
	var cash: int = g.book.data.cash
	f.request("inspect/9/0")
	check(f.rev()==0,"no remote clue")
	for k in 3:
		for j in 2:
			var image0 = f.prints.still(k,bool(j))
			check(image0 and image0.get_width()==880 and image0==f.prints.still(k,bool(j)),"original resident artwork")
	await inspect(2,4,0)
	check(f.found(2) and not f.known(2,0),"direct discovery")
	for k in 3:
		await inspect(k,0,1)
		await inspect(k,1,0)
		if errors: return await end("")
		if k==1:
			g.calendar.restore(1857.)
			g.configure_work(g.Job.HOME,false)
			await frames(9)
			g.configure_work(g.Job.VILLAGE,false)
			await frames(16)
		await inspect(k,3,1)
		await inspect(k,2,0)
		if k!=2: await inspect(k,4,1)
		if errors: return await end("")
	check(f.sheet().bits==32767 and f.rev()==15 and cash==g.book.data.cash,"all memories once")
	f.show_tab()
	await frames(3)
	f.print_card(1,true)
	check(g.life.journal.visible and is_instance_valid(g.life.journal.drawing),"borrowed copy")
	g.life.journal.close_drawing()
	g.life.journal.close()
	await end("4.4 fifteen clues, evening change, six prints, direct destination, split trail, re-entry")
