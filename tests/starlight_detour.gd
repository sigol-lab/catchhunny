extends "res://tests/starlight_journey.gd"
## Exercise the complete passenger service if all three through routes
## already carry older solid town furniture. No edits to the player's lot.
func barrier(track_id: int,which:=1) -> Array:
	var path := Track.new()
	path.build(track_id)
	var center := path.place(which,Vector3(-5.,0.,0.))
	return [track_id+1,19,roundi(center.x*4),roundi(center.z*4),0,0,1,1]

func start():
	await town()
	g.solo.assist = false
	g.solo.follow = false
	rail = g.life.rail
	c = g.life.carriage
	j = g.life.journey
	s = g.street()
	var rows: Array = g.village.layout.rows
	for i in 3: rows.append(barrier(i))
	var old0 := rows.duplicate(true)
	var coins: int = g.book.data.cash
	g.life.clear_land()
	await run_for(14)
	check(rail.workable() and rail.path.id==3 and rail.station_name(1)=="소나무 임시역","short line")
	if not rail.workable(): return await end("")
	await finish_rail(false)
	await run_for(38)
	if not c.active(): check(false,"short line missing car"); return await end("")
	at(0,Vector3(.0,.0,-3.241))
	at(1,Vector3(.0,.0,-4.378))
	await run_for(27)
	await controls(0,"ride")
	await controls(1,"ride")
	var snap: int = g.album.file_list.size()
	for side in 2:
		switch(1-side)
		click()
		await run_for(4)
		check(j.running() and j.sheet().mode==side,"first tour then sightseeing")
		if not j.running(): return await end("")
		var ticks0 := 0
		var peak0 := .0
		while rail.running and ticks0<5400:
			await step()
			ticks0 += 1
			if rail.obstructed and (ticks0%120)==0:
				print("Hold ",rail.pack()," cross ",rail.path.crossing," crew ",rail.where(0)," / ",rail.where(1)," seats ",c.seats," blocked ",rail.blocked())
				if ticks0>2800: break
			if ticks0%8==0:
				for p in 2: peak0 = maxf(peak0,c.local_pos(p).distance_to(c.Art.SEAT[p]))
		print("Branch ",rail.path.id," dock ",rail.dock," s ",ticks0/60.," peak ",peak0," trips ",j.sheet().trips)
		check(not rail.running and rail.dock==1-side and c.seats==[0,1] and peak0<.016,"docked short train")
		check(j.sheet().trips[side]==1 and j.sheet().first>=0 and not j.sheet().live,"one ticket")
		if errors: return await end("")
	check(g.album.file_list.size()==snap and rows==old0 and g.book.data.cash==coins,"town and wallet preserved")
	var ticket: Dictionary = j.sheet().duplicate(true)
	await controls(0,"ride")
	await controls(1,"ride")
	g.life.checkpoint()
	rows.append(barrier(3,0))
	g.life.clear_land()
	await run_for(28)
	check(not rail.workable() and not c.active() and not j.running(),"fully obstructed legacy arrival")
	check(j.sheet()==ticket and g.book.data.cash==coins,"closed station preserves ticket")
	rows.pop_back()
	g.life.clear_land()
	await run_for(35)
	check(rail.ready() and rail.path.id==3 and c.active() and not rail.running and j.sheet()==ticket,"recover after moving last obstacle")
	check(rows==old0,"no destructive land edits")
	await end("4.8 / 5.0 short train round trip, legacy roofs, fully obstructed approach and safe reopening")
