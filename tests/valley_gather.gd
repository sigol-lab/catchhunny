extends "res://tests/commons_steps.gd"

func setup_book():
	var core: Dictionary = c.next_doc()
	core.plots[0] = c.choices[0]
	core.shops[0] = [C.COMPLETE,2,3,1,0,0,0,1,0,0,0,0]
	core.shops[1] = [C.COMPLETE,1,1,1,0,0,0,1,0,0,0,0]
	c.entry(core,C.BUILT,0,2)
	c.entry(core,C.BUILT,1,0)
	check(c.save(0,core),"prerequisite town")
	c.ready()

func choose(active: int,key0: String,n:=0,j:=0):
	switch(active)
	gather.request(gather.token(key0,n,j))
	await frames(4)

func try_start(theme: int):
	await choose(1,"start",0,theme)
	check(c.book().party[C.TOWN]==0 and c.book().party[C.THEME]==theme,"set theme "+str(theme))
	await choose(0,"sign")
	check(gather.pending[gather.LAUNCH]==0,"no early consent")
	for j in [2,0,1]:
		await visit(0,j%2,C.BOOTHS[j])
		var ask: String = gather.local_action(g.my,"grab")
		click()
		await frames(4)
		check((int(c.book().party[C.TASKS])&(1<<j))!=0,"booth "+str([theme,j,ask,gather.cue(j%2),c.book().party]))
	if errors: return
	await visit(0,0,C.CENTER+Vector3.LEFT*1.264)
	await visit(0,1,C.CENTER+Vector3.RIGHT*1.264)
	var old: String = gather.token("sign")
	click()
	await frames(4)
	check(gather.pending[gather.LAUNCH]==2,"pending second")
	if theme==0:
		gather.peer_left(1)
		check(gather.pending[gather.LAUNCH]==0 and c.book().party[C.TASKS]==7,"progress without stale signature")
		switch(0)
		gather.request(old)
		await frames(4)
		check(gather.pending[gather.LAUNCH]==0,"stale reply")
		await choose(1,"sign")
		await visit(0,1,C.CENTER+Vector3.RIGHT*6.313)
		await choose(0,"sign")
		check(c.book().party[C.HELD]==0 and gather.pending[gather.LAUNCH]==1,"cohost moved")
		await visit(0,1,C.CENTER+Vector3.RIGHT*1.264)
	else: switch(0)
	click()
	await frames(31)
	check(c.book().party[C.HELD]==theme+1 and c.book().party[C.TOWN]<0,"both players consent "+str([c.book().party,gather.pending]))
	check(not gather.page.is_empty() and gather.page.crowd.size()==6 and gather.page.sky.instance_count==112,"visitors, fireworks")
	await choose(1,"start",0,theme)
	check(c.book().party[C.TOWN]<0,"no repeats today")
	g.calendar.seconds += 7.67
	await frames(12)
	await shot("40_party"+str(theme),s.scenery.to_global(c.pose(0)*Vector3(0.,3.31,5.283)),s.scenery.to_global(c.pose(0)*Vector3(6.,8.424,22.134)))
	print("CHECK party ",theme," row ",c.book().party," guests ",gather.page.get("crowd",[]).size()," ticks ",g.live_frame().size())

func pair_wish():
	gather.select(2)
	await frames(2)
	check(journal.visible,"anniversary UI")
	gather.edit_date()
	for k in ["0230","0000","0229","042","1e20","1901","-022"]:
		journal.accept_text(k)
		check(journal.prompt.visible and not gather.pending[gather.INVITED],"reject date "+str(k))
	journal.accept_text("0101")
	check(not journal.prompt.visible and not c.book().date[C.DATE],"one signature")
	journal.close()
	await choose(0,"date",0,1)
	check(c.book().date[C.DATE]==1 and gather.vows_now(),"date confirmed")
	switch(1)
	click()
	await frames(5)
	check(journal.visible and gather.panel==2 and journal.launched==1,"2P wish")
	await shot("40_wishes")
	journal.close()
	await choose(1,"wish",0,2)
	await choose(1,"wish",0,1)
	check(not c.book().date[C.TIMES],"two duplicate wishes")
	await choose(0,"wish",0,2)
	var d: Array = c.book().date
	check(d[C.TIMES]==1 and d[C.WISH0]==2 and d[C.WISH1]==1 and not gather.vows_now(),"writes both choices")
	await choose(1,"wish",0,0)
	check(c.book().date==d,"once per year")
	check(gather.page.wish and gather.page.live and gather.page.cranes.size()==2,"simultaneous festival and anniversary")
	var start_s: float = g.calendar.seconds
	await shot("40_promise",s.scenery.to_global(c.pose(0)*Vector3(0.,2.575,9.23)),s.scenery.to_global(c.pose(0)*Vector3(2.367,3.414,16.533)))
	g.calendar.seconds = start_s+92.
	await frames(6)
	check(not gather.page.wish and gather.page.live,"independent lifetime")
	g.calendar.seconds += 19.
	await frames(5)
	check(gather.page.is_empty(),"auto clean-up")
	check(C.stamp(12,31)==365 and C.stamp(2,28)==59 and C.stamp(2,29)==0 and C.stamp(3,1)==60,"calendar")

func start():
	await begin()
	setup_book()
	await visit(0,0,C.CENTER)
	await frames(26)
	var base: int = g.book.data.cash
	await choose(0,"start",1,1)
	check(c.book().party[C.TOWN]<0,"unsettled area")
	await choose(1,"start",0,1)
	await choose(0,"cancel")
	check(gather.pending[gather.CANCEL]==1 and c.book().party[C.TOWN]==0,"both to cancel")
	await choose(0,"clear")
	await choose(1,"cancel")
	await choose(0,"cancel")
	check(c.book().party[C.TOWN]<0 and not c.book().party[C.HELD],"cancelled with both")
	for i in 3:
		g.calendar.seconds = 2400.*i+1721.
		await frames(12)
		await try_start(i)
		if errors: return await end("")
		if i==0: await pair_wish()
		if errors: return await end("")
	check(g.book.data.cash==base and c.row(0)[C.REPUTATION]==4,"no fees + friendship")
	for i in range(1,4):
		var day: int = [1,86,190,289][i]
		g.calendar.seconds = float(i*365+day-1)*2400.+88.
		await frames(12)
		await choose(1,"date",0,day)
		await choose(0,"date",0,day)
		await choose(1,"wish",0,(i+1)%3)
		await choose(0,"wish",0,i%3)
		check(c.book().date[C.TIMES]==i+1 and gather.page.wish and gather.page.season==i,"annual season "+str([i,c.book().date]))
	check(g.live_frame().size()<=1076 and C.check(JSON.parse_string(JSON.stringify(c.book()))),"packet and canonical data")
	await end("4.0 joint approval, withdrawal, rejoin, delayed votes, overlapping parties, movement, years and four seasons")
