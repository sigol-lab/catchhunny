extends "res://tests/road.gd"

func start():
	await town()
	var book = g.life.journal
	var logs = g.life.stories
	key(KEY_N)
	await frames(2)
	check(book.visible and book.records.size()==4+preload("res://jobs/manifest.gd").NEW_TRADES.size() and book.heading.text=="다음에 만날 이웃","open journal")
	await shot("journal13")
	key(KEY_1)
	check(g.street().goal.is_finite() and not book.visible and g.job==41 and not g.board.visible,"route only")
	mouse(true,CENTER,MOUSE_BUTTON_MIDDLE)
	mouse(false,CENTER,MOUSE_BUTTON_MIDDLE)
	await frames(3)
	check(g.life.cursor[0].is_finite() and is_instance_valid(g.life.flags[0]),"middle click flag")
	var pin: Vector2 = g.life.cursor[0]
	switch(1)
	key(KEY_N)
	key(KEY_4)
	await frames(2)
	check(g.street().flat(g.street().goal).distance_to(pin)<.1 and not book.visible,"other actor follows pin")
	# A returning pair that completed later stages out of order.
	for arc in logs.TASKS:
		for n in [3,1,2]: check(g.book.record(n%2,-1,arc[n]),"old receipt")
	await frames(3)
	check(logs.progress==[0,0,0],"pending prologue")
	for i in 3:
		check(g.book.record(i%2,-1,logs.TASKS[i][0]),"prologue %d"%i)
		await frames(3)
		check(logs.progress[i]==4,"story reaches invitation %d"%i)
		var point: Vector2 = logs.destination[i]
		for p in 2: place(p,point+Vector2(1.2*p-.6,2.08))
		await frames(3)
		switch(0)
		click()
		await frames(2)
		check(logs.arrived(i),"open %d"%i)
		click()
		switch(1)
		click()
		await frames(16)
		check(logs.dinner[i]>logs.age and logs.audience==[-1,-1],"dinner %d"%i)
		check(logs.render_keys[i]==12 and is_instance_valid(logs.sites[i]),"rebuild %d"%i)
		await shot("story13_"+str(i),Chapter.point(point,1.38),Chapter.point(point+Vector2(4.5,9.4),4.3))
	check(g.life.state().get("seen",0)==7,"permanent venues")
	var restored := preload("res://wallet.gd").new()
	check(restored.restore(JSON.parse_string(JSON.stringify(g.book.data))) and restored.data.life.seen==7,"save roundtrip")
	for bad in [{"seen":8},{"aids":[2]},{"last":-.1},{"rev":"ah"}]:
		check(not g.life.valid(bad),"invalid section")
	var h = g.life.help
	var cash: int = g.book.data.cash
	for k in 10:
		g.calendar.restore(35+320*k)
		await frames(2)
		check(h.kind==k and not h.done(),"event spawn "+str(k))
		var untouched: int = h.bits
		g.life.ask("help/%d/0/%d/-1"%[h.slot-1,h.bits])
		g.life.ask("help/%d/0/%d/-1"%[h.slot,h.bits])
		check(h.bits==untouched and h.moving==[-1,-1],"old or distant click")
		if h.kind!=k: continue
		var steps = {4:[0,2],6:[0,2,4],8:[2,0,1]}.get(k,range(h.total()))
		if k in [0,4,8]:
			switch(1)
			place(1,h.center()+Vector2(0,3.))
			await frames(2)
			await shot("road13_"+str(k),Chapter.point(h.center(),.84),Chapter.point(h.center()+Vector2(3.4,9.4),5.))
		for n in steps:
			if h.done(): break
			var p: int = n%2
			switch(p)
			place(1-p,h.center()+Vector2(10.,8.))
			var at: Vector2 = h.positions[n]
			var dest: Vector2 = h.target(n)
			if k==5: at = h.center()
			place(p,at+Vector2(0,.68))
			await frames()
			click()
			await frames()
			if k in [4,6,8]: continue
			check(h.moving[p]==n or h.is_fixed(n),"take %d/%d actual %s"%[k,n,h.moving])
			if h.moving[p]!=n: continue
			if k==0 and n==0:
				place(1,at+Vector2(0,-.76))
				switch(1)
				click()
				await frames()
				check(h.moving==[0,0],"two pulls")
				g.life.disconnect_peer()
				check(h.moving==[0,-1],"release missing grip only")
				g.calendar.restore(31+320+5)
			# Walk towards the destination while the host integrates mass/damping.
			for j in 450:
				if h.is_fixed(n): break
				place(p,at.move_toward(dest,.06*j))
				await frames()
			check(h.is_fixed(n),"reach %d/%d"%[k,n])
		check(h.done() and g.life.state().get("last",-1)==k,"event finish "+str(k))
		var before: int = g.book.data.rows.size()
		g.life.ask("help/%d/0/0/-1"%k)
		await frames()
		check(g.book.data.rows.size()==before and before==13+k,"one award "+str(k))
		check(JSON.stringify(h.pack()).length()<300,"small snapshot")
		if g.board.visible: key(KEY_ESCAPE)
	check(g.book.data.cash==cash+1350 and g.life.help.times(6)==2,"total cash and friendship")
	var raw = g.life.state().duplicate(true)
	g.receive_book(JSON.stringify({"start":0,"count":0,"last":true,"cash":0,"rows":[],"owned":[]}).to_utf8_buffer())
	check(g.life.state()==raw,"late ledger event keeps town state")
	await end("three stories, merged history, invites, pins, ten incidents, dual grip, reconnect, late ledger")
