extends "res://tests/road.gd"
## A cached street remains in the scene tree while both players are home.
## Enter before each of the three deferred storefronts, then cross a
## roadside event boundary while the furniture editor is still live.

func change(job: int):
	g.round_id += 1
	g.configure_work(job,false)
	check(g.job==job,"transition "+str(job))

func start():
	await town(6)
	var story = g.life.stories
	var road = g.life.help
	var date = g.life.outings
	var book = g.book
	var coins: int = book.data.cash
	for turn in 3:
		change(g.Job.VILLAGE)
		var street = g.street()
		await frames(1+turn*14)
		check(g.life.stage_id==street.get_instance_id(),"mount "+str(turn))
		var area = story.area
		check(is_instance_valid(area) and story.render_keys.count(-1)==2-turn,"stagger "+str(story.render_keys))
		check(book.record(turn%2,-1,story.TASKS[turn][0]),"receipt before door")
		coins += book.PAY[story.TASKS[turn][0]]
		if turn==0:
			place(0,date.destinations[date.WHEEL])
			click()
			check(date.active(0),"start ride")
		if turn==1:
			place(1,road.positions[0]+Vector2(0,.53))
			switch(1)
			click()
			check(road.moving[1]==0,"second person holding a log")
		change(g.Job.HOME)
		check(g.visit.resting_town==street and not g.street() and not street.visible,"cache survives the door")
		g.life.read_pings([[turn*4,28],[]])
		var stage: Array = story.render_keys.duplicate()
		var slot: int = road.slot
		g.calendar.restore(35+turn*320)
		# Multiple simulation steps can occur before queue_free runs.
		for n in 4: g.life.tick(.23)
		check(g.life.stage_id==0 and not is_instance_valid(story.area) and not is_instance_valid(road.area),"park all roots now")
		check(story.render_keys==stage and road.slot==slot,"no deferred outdoor rebuild indoors")
		check(date.control==[-1,-1] and road.moving==[-1,-1] and g.players[0].collision_layer==8,"free both actions")
		await frames(32)
		check(not is_instance_valid(area) and g.life.annex.model.live and g.home.space.visible,"release after frame, keep house")
		check(story.progress[turn]==1 and book.data.rows.size()==turn+1,"ledger inside")
		switch(0)
	change(g.Job.VILLAGE)
	await frames(53)
	check(road.kind==0 and road.linger>0.,"held log keeps outdoor grace period")
	for n in 36: g.life.tick(.2)
	check(is_instance_valid(g.life.flags[0]) and g.life.flags[0].get_parent()==g.street().scenery,"replay indoor pin on street")
	check(story.render_keys==[1,1,1] and road.kind==2,"return finishes all three and new event "+str([story.render_keys,road.kind]))
	for site in story.sites:
		check(is_instance_valid(site) and site.get_parent()==story.area,"each physical venue")
	check(g.street().scenery.get_children().filter(func(n):return n==story.area or "Town_letters" in n.name).size()==1,"one set of shops")
	check(book.data.rows.size()==3 and book.data.cash==coins,"no duplicated money")
	await end("early return with cached town, delayed storefronts, event rollover, ride, log, annex and three receipts")
