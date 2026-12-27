extends "res://tests/road.gd"
var q
var capture := false

func start():
	await town()
	q = g.life.roadtrip
	g.album.folder = "res://.tests/road20/stamps_"+str(OS.get_process_id())
	g.album.enabled = false
	capture = "--pictures" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
	var cash: int = g.book.data.cash
	var rows: int = g.book.data.rows.size()
	var dates := [0,58,59,150,151,242,243,333,334,364,365]
	var quarters := [0,0,1,1,2,2,3,3,0,0,0]
	for j in dates.size():
		g.calendar.restore(dates[j]*g.calendar.PERIOD+.161)
		check(g.calendar.season()==quarters[j],"quarter "+str(j))
	key(KEY_N)
	g.life.journal.select(10)
	await frames(3)
	check(g.life.journal.visible and g.life.journal.records.size()==21,"21 destinations")
	if capture: await shot("calendar18")
	key(KEY_1)
	check(not g.life.journal.visible and g.street().flat(g.street().goal).is_equal_approx(q.target(0)),"route")
	check(q.view.loaded.is_empty(),"no unseen geometry")
	check(g.life.valid({"travel":2097151}) and not g.life.valid({"travel":1<<21}),"bounds")
	g.life.ask("fair/go/14/0")
	check(not g.life.state().has("travel"),"no distant souvenirs")
	for zone in 4:
		g.calendar.restore((dates[[0,2,4,6][zone]]+1)*g.calendar.PERIOD+128.)
		for k in 3:
			var i: int = zone*3+k
			check(q.places[i]==q.TOWN[zone]+Vector2(18.*(k-1),0.),"fair moved "+str(q.places[i]))
			await approach(i)
			await play(i)
			await frames(3)
			if q.points[i]!=1:
				check(false,"no result %d state %s info %s pos %s"%[i,q.pack(),q.cue(0),q.here(0)])
				if errors>2: break
			check(q.view.loaded.size()<=9,"view budget")
			if capture and i in [1,2,5,6,7,9,10]:
				await frames(10)
				await see(i)
			check(int(g.life.state().get("travel",0))&(1<<i)!=0,"stamp "+str(i))
		print("Season ",zone," booths ",q.points.slice(zone*3,zone*3+3))
		if errors>3: break
	for i in range(12,21):
		g.calendar.restore((i*43%365)*g.calendar.PERIOD+167.)
		switch(0)
		var road: Vector2 = q.B.STOPS[i-q.SOUTH][1]
		check(q.B.gravel(q.places[i])<.11 and road.distance_to(q.places[i])>15.2,"bay "+str(i))
		await approach(i)
		var floor0: float = q.B.elevation(q.target(i))
		check(absf(g.players[0].position.y+g.road_origin().y-floor0)<.41,"walkable "+str(i)+" "+str(g.players[0].position))
		click()
		click()
		await frames(18)
		check(q.level[i]==8 and q.points[i]==1,"stop "+str(i))
		check(q.view.loaded.size()==1,"leave prior area "+str(i))
		if i in [13,20]: check(q.shelter(0),"sheltered")
		if capture and i in [12,13,16,17,20]: await see(i)
	if not errors:
		var db = preload("res://wallet.gd").new()
		check(db.restore(JSON.parse_string(JSON.stringify(g.book.data))) and db.data.life.travel==2097151,"stamp book")
	var layer = preload("res://village/roadtrip.gd").new()
	layer.read(JSON.parse_string(JSON.stringify(q.pack())))
	check(layer.pack()==q.pack(),"state roundtrip")
	var invalid: Dictionary = q.pack()
	invalid.motion[5] = "foo"
	layer.read(invalid)
	check(layer.pack()==q.pack(),"bad guest motion")
	check(cash==g.book.data.cash and rows==g.book.data.rows.size(),"no tickets")
	if capture:
		g.sound.stop_all()
		g.queue_free()
		await process_frame
		await process_frame
		if not errors: print("PASS rendered four seasons, 21 souvenirs")
		quit(int(errors>0))
		return
	await end("ice bounds, roll, gifts, vows, fruit, volley, three drains, four quarters and 9 off-road stops")

func see(i: int):
	var origin: Transform3D = q.anchor(i)
	var eye := Vector3(4.28,4.786,10.85)
	if i==q.CAVE: eye = Vector3(0,1.87,4.13)
	if i==q.FALLS: eye = Vector3(5.1,4.195,12.34)
	var aim := Vector3(0,1.24,-.19)
	if i==q.FALLS: aim.y += 1.49
	await shot("season18_"+str(i),origin*aim,origin*eye)

func approach(i: int):
	switch(0)
	var place0: Vector2 = q.target(i)
	place(0,place0,q.B.elevation(place0)+.09)
	place(1,place0-Vector2(11.8,0.),q.B.elevation(place0)+.09)
	await frames(19)
	check(q.closest(0)==i,"LMB range %d %s %s"%[i,q.closest(0),q.here(0)])
	check(q.view.loaded.has(i),"built "+str(i))

func play(i: int):
	match i:
		q.ICE:
			click()
			click()
			await frames(15)
			check(q.level[0]==1 and q.glide==Vector2.ZERO,"duplicate placement")
			click()
			await frames(217)
			check(q.level[0]==3 and q.stone.y> -3.,"failed ice %.2f"%q.stone.y)
			click()
			await frames(43)
			click()
			await frames(233)
			check(q.stone.distance_to(Vector2(0,-4.85))<=1.44,"slide %.2f"%q.stone.y)
		q.BODY:
			click()
			await frames(17)
			place(0,q.places[i]+Vector2(-4.,0))
			await frames(7)
			check(q.snow<.1,"teleport does not count")
			for n in 4:
				for step in 152:
					await physics_frame
					g.motion[0] = Vector2.RIGHT*(1. if n%2==0 else -1.)
					g.life.tick(DT)
					g.tick(DT)
					if q.level[i]==8: break
				if q.level[i]==8: break
			g.motion[0] = Vector2.ZERO
		q.TREE,q.BUNCH,q.FLOOD,q.MARKET:
			for j in [2,0,1]:
				switch(j%2)
				place(g.my,q.places[i]+q.marker(i,j))
				await frames(14)
				click()
				click()
				await frames(4)
			switch(0)
			await frames(45)
		q.LUNCH:
			click()
			place(1,q.target(i)+Vector2.RIGHT*1.38)
			switch(1)
			await frames(6)
			click()
		q.VOW:
			click()
			await frames(15)
			g.life.ask("fair/go/5/0")
			check(q.level[i]==1,"cannot accept own promise")
			place(1,q.target(i)+Vector2.LEFT*1.24)
			switch(1)
			await frames(6)
			click()
			click()
		q.VOLLEY:
			click()
			await frames(121)
			check(q.level[i]==0 and not q.points[i],"miss")
			place(1,q.target(i)+Vector2(1.13,-.54))
			click()
			for j in 3:
				switch(1-j%2)
				await frames(73)
				check(q.ball.y>0. and q.momentum.z>0.,"air return "+str(q.ball))
				click()
				check(int(q.size0)==j+1,"rally %d %s %s"%[j,q.ball,q.here(g.my)])
		q.BUCKET:
			place(1,q.target(i)+Vector2.RIGHT*1.58)
			for j in 9:
				switch(j%2)
				click()
				await frames(11)
				if q.level[i]==8: break
		q.CHESTNUT:
			click()
			await frames(43)
			click()
			await frames(23)
			check(q.level[i]==0,"early pan")
			click()
			await frames(187)
			click()
		q.FRUIT:
			click()
			await frames(143)
			check(q.tries==0,"missed fruit")
			for j in 3:
				switch(j%2)
				place(g.my,q.places[i]+q.apple)
				await frames(135)
