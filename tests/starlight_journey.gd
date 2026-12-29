extends "res://tests/starlight_carriage.gd"
var j
var before_ticket := {}
func prepare_trip():
	await build()
	j = g.life.journey
	var old := rail.station_name(0) as String
	at(0,Vector3(.0,.0,-3.241))
	at(1,Vector3(.0,.0,-4.378))
	await run_for(45)
	switch(0)
	j.request("name/0/"+j.encoding("우리 별빛"))
	j.request("name/0/"+j.encoding("늦은 입력"))
	j.request("choose/1/2")
	check(rail.station_name(0)=="우리 별빛역" and j.rev()==1 and j.sheet().mode==0,"first trip and confirmed name "+str([old,j.sheet()]))
	await controls(0,"ride")
	await controls(1,"ride")
	check(c.seats==[0,1],"two seats beside each other "+str(c.seats))
	switch(0)
func start():
	await prepare_trip()
	g.calendar.restore(2400.*30.+2272.)
	var cash: int = g.book.data.cash
	var snaps: int = g.album.file_list.size()
	var start0: float = g.calendar.seconds
	var old_stamp: int = rail.stamp
	click()
	await run_for(8)
	c.request("ring/"+str(old_stamp))
	var d: Dictionary = j.sheet()
	check(j.running() and d.day==30 and d.mode==0 and d.memory==0 and j.patron()=="시계공 토리" and j.rev()==2,"first without collectibles "+str([d,rail.pack()]))
	if not j.running(): return await end("")
	j.prints.pose(g)
	g.cam.follow(g,.016)
	var eye: Vector3 = c.deck.to_local(g.cam.global_position)
	check(eye.x< -4.08 and g.album.file_list.size()==snaps and not g.album.busy,"framing without capture "+str(eye))
	var stages := {}
	var max_gap := .0
	var max_nodes := 0
	var frames0 := 0
	var max_speed := .0
	var midnight := false
	var dawn := false
	var count := 0
	for n in 22800:
		await step()
		if not rail.running: break
		frames0 += 1
		if n%18: continue
		if not c.sitting(0) or not c.sitting(1):
			check(false,"lost seats "+str([n,rail.pack(),c.pack()]))
			break
		if g.calendar.night(): midnight = true
		elif midnight: dawn = true
		for p in 2:
			max_gap = maxf(max_gap,c.local_pos(p).distance_to(c.Art.SEAT[p]))
		stages[j.last_mark] = true
		max_nodes = maxi(max_nodes,get_node_count())
		max_speed = maxf(max_speed,rail.speed)
		count += 1
		if n%3600==0: print("Timetable ",frames0," ",rail.meters," ",g.calendar.date_text()," ",g.calendar.offset()," route ",rail.path.id," actors ",c.seats)
	var duration: float = g.calendar.seconds-start0
	print("Journey ",frames0," dt ",duration," distance ",rail.path.length-32.," samples ",count," seat ",max_gap," nodes ",max_nodes," speed ",max_speed," dialogue ",stages," ",j.sheet())
	check(rail.dock==1 and not rail.running and duration>=300. and duration<=420.,"complete 5-7 minutes")
	check(max_gap<.011 and c.seats==[0,1] and midnight and dawn and stages.size()==5,"from darkness to sunrise")
	check(j.sheet().first==30 and j.sheet().ticket=="우리 별빛" and j.sheet().trips==[1,0,0,0] and j.sheet().mode==1 and not j.sheet().live,"ticket "+str(j.sheet()))
	check(j.date_text(j.sheet().first)=="1년차  1월 31일" and g.calendar.date_text()=="2월 1일","immutable date across sunrise "+str([g.calendar.date_text(),j.date_text(j.sheet().first)]))
	j.finish()
	check(j.sheet().trips[0]==1 and g.book.data.cash==cash and g.album.file_list.size()==snaps and not g.album.busy,"no rewards or auto photos")
	j.request("name/%d/"%j.rev()+j.encoding("물들어"))
	check(j.sheet().name=="물들어" and j.sheet().ticket=="우리 별빛","new name keeps first ticket")
	await controls(0,"ride")
	await controls(1,"ride")
	# Walk from the aisle onto the riverside platform without warping.
	at(0,Vector3(.0,.0,.0))
	for n in 112:
		if c.local_pos(0).x< -3.43: break
		await step(Vector2.LEFT)
	check(not c.aboard(0) and c.local_pos(0).x< -3. and absf(c.where(0).y-.96)<.227,"walk off "+str(c.local_pos(0)))
	await end("5.0 first full crossing at 60 Hz, two seats, no collectibles, five scenes, sunrise, date preserved after rename, walk off")
