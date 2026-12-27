extends "res://tests/road.gd"
var d
var pictures := false
var base := 0

func start():
	pictures = "--pictures" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
	await town()
	g.album.folder = "res://.tests/road20/passport_"+str(Time.get_ticks_usec())
	g.album.enabled = false
	d = g.life.outings
	base = g.book.data.cash
	check(d.prepared and d.sites.size()==20,"promenade mounted")
	key(KEY_N)
	key(KEY_DOWN)
	key(KEY_DOWN)
	key(KEY_DOWN)
	await frames(2)
	check(g.life.journal.visible and g.life.journal.records.size()==23,"guide open")
	key(KEY_1)
	check(g.street().flat(g.street().goal)==d.destinations[0],"destination only")
	for k in d.SITES.size():
		var origin := Vector2(d.SITES[k][0],d.SITES[k][1])
		if d.sites[k]!=origin:
			var half := Vector2(d.SITES[k][2],d.SITES[k][3])*.5
			for obstacle in g.village.index.fixed:
				if obstacle[2]!=d.NAMES[k] and absf(origin.x-obstacle[0].x)<half.x+obstacle[1].x and absf(origin.y-obstacle[0].y)<half.y+obstacle[1].y: print("Conflict ",k," with ",obstacle)
		check(d.sites[k]==origin,"location "+str(k)+" "+str(d.sites[k]))
	if pictures:
		await gallery()
		return
	for i in d.SITES.size():
		await enter_date(i,0)
		if not d.active(0): continue
		await play(i)
		await finish_date(0)
		if d.active(1): await finish_date(1)
	for i in [d.PITCH,d.CAMPER]:
		switch(0)
		place(0,Vector2(-10,440))
		await frames(2)
		d.card_camp(i)
		check(not d.sites[i].is_finite(),"refuse blocking road")
		var clearing := Vector2(-75,499)
		for x in range(-115,-6,3):
			var spot := Vector2(x,499)
			if d.fits(spot+Vector2.UP*3.,Vector2(3.8,3.6),d.NAMES[i]):
				clearing = spot
				break
		place(0,clearing)
		await frames(2)
		d.card_camp(i)
		print("Camp ",d.here(0)," ",g.life.notice_line.text)
		check(d.sites[i].is_finite(),"camp "+str(i))
		if d.sites[i].is_finite():
			await enter_date(i,0)
			d.card_camp(i)
			check(d.sites[i].is_finite(),"camp occupied")
			await cook()
			await finish_date(0)
			d.card_camp(i)
			check(not d.sites[i].is_finite(),"fold and release footprint")
	for invalid in [{"datebook":-1},{"fish":4096},{"dishes":64},{"camp":[[1000000,0],[]]},{"camp":"1"}]:
		check(not g.life.valid(invalid),"save bounds "+str(invalid))
	var restored := preload("res://wallet.gd").new()
	check(restored.restore(JSON.parse_string(JSON.stringify(g.book.data))) and restored.data.life.has("fish") and restored.data.life.has("dishes"),"fish and recipes persisted")
	check(g.book.data.cash==base,"no accidental payments")
	switch(1)
	var gifts = g.life.together
	var prev: Array = g.outfits.worn[0].duplicate()
	gifts.give(8)
	check(gifts.parcel[0]==8 and not gifts.opened[0],"gift")
	await frames(76)
	gifts.give(7)
	check(gifts.parcel[0]==8,"unopened gift stays")
	switch(0)
	key(KEY_N)
	g.life.journal.select(4)
	key(KEY_1)
	check(gifts.opened[0],"surprise opened")
	key(KEY_1)
	check(g.wardrobe.visible() and g.wardrobe.draft[0]==3 and g.outfits.worn[0]==prev,"recipient alone tries on")
	g.wardrobe.close()
	check(g.outfits.worn[0]==prev,"refused recommendation not saved")
	await end("20 dates, bowling pins, fresh + salt fish, dishes, paired pedal and kayak, stars, 16 kart gates, sled, reconnect and duplicate commands")

func enter_date(i: int,p: int):
	switch(p)
	if not d.active(1-p): place(1-p,d.destinations[i]+Vector2(-5,1.1))
	place(p,d.destinations[i]+Vector2((p*2-1)*.597,.169))
	await frames(2)
	var old := int(d.stamp[p])
	click()
	await frames(2)
	check(d.control[p]==i,"enter %d by %d at %s target %d"%[i,p,str(d.here(p)),d.target(p)])
	g.life.ask("dates/start/%d/%d"%[i,old])
	g.life.ask("dates/out/%d"%old)
	check(d.control[p]==i and d.stamp[p]==old+1,"stale start and exit")
	if d.active(p):
		var snapshot: Dictionary = JSON.parse_string(JSON.stringify(d.pack()))
		snapshot.r[p][0] = 999
		d.read(snapshot)
		check(d.control[p]==i,"bad peer payload")
		check(not g.players[p].collision_layer,"free while riding")
		print("Enter ",d.NAMES[i]," ",p," ",d.here(p))

func finish_date(p: int):
	switch(p)
	var old: int = d.stamp[p]
	key(KEY_F if p==0 else KEY_ESCAPE)
	await frames(2)
	check(not d.active(p) and g.players[p].collision_layer==8 and not g.seat[p],"leave %d/%d"%[p,old])
	g.life.ask("dates/tap/%d/0"%old)
	check(not d.active(p),"late use")

func step_dir(dir: Vector2,seconds:=1):
	for k in seconds:
		await physics_frame
		g.motion[g.my] = dir
		g.simulate(DT)
	g.motion[g.my] = Vector2.ZERO

func cook():
	switch(0)
	click()
	var a = d.duties[0]
	await frames(int(60.*(a.next-a.t+.37)))
	click()
	check(a.stage==2,"cooked "+str(a))

func play(i: int):
	var a = d.duties[0]
	match i:
		d.WHEEL,d.CAROUSEL:
			await enter_date(i,1)
			if not d.active(1): return
			await frames(186)
			var before: Vector3 = g.players[1].position
			click()
			await frames(36)
			check(g.players[1].position.distance_to(before)>.22 and g.players[0].position.distance_to(g.players[1].position)<3.55,"same ride")
			g.life.disconnect_peer()
			check(d.active(0) and not d.active(1) and g.players[1].collision_layer==8,"lost passenger")
		d.ARCADE:
			await step_dir(Vector2.RIGHT,4)
			click()
			check(a.score==1,"mole struck")
		d.BOWL:
			click()
			await frames(248)
			check(a.stage==2 and a.score>0 and a.score<=10,"knocked actual pins "+str(a))
			print("Pins down ",a.score)
			key(KEY_Q)
			await frames(3)
			check(a.stage==0,"pins reset")
		d.CAMP,d.PICNIC,d.COOK: await cook()
		d.STARS:
			for pt in d.SKY:
				var count := 0
				while a.pos.distance_to(pt)>.15 and count<170:
					await step_dir((pt-a.pos).normalized())
					count += 1
				click()
				await frames(10)
			check(a.score==7,"connected constellation")
		d.SPARKS:
			key(KEY_Q)
			click()
			await enter_date(i,1)
			click()
			await frames(10)
			check(a.next-a.t>2.5 and a.step==1,"heart burst")
		d.SWIM,d.KAYAK,d.SWAN:
			var initial: Vector2 = d.here(0)
			if i==d.SWIM:
				for sea in [initial]+d.SURF:
					var coast := 99.
					for k in range(1,d.Coast.shore.size()):
						coast = minf(coast,sea.distance_to(Geometry2D.get_closest_point_to_segment(sea,d.Coast.shore[k-1],d.Coast.shore[k])))
					check(coast>10.5 and not d.Coast.contains(sea),"actual sand ribbon width "+str(sea)+" gap "+str(coast))
			if i!=d.SWIM: await enter_date(i,1)
			click()
			await step_dir(Vector2(1,-1).normalized(),192)
			print("water ",initial,"→",d.here(0)," ",a.pos," ",a.v)
			var now: Vector2 = d.here(0)
			check(initial.distance_to(now)>2.1 and (not d.Coast.contains(now) if i==d.SWIM else now.x>=55 and now.x<69),"shared paddle and open sea")
			if d.active(1):
				await finish_date(1)
				check(d.active(0),"owner continues")
		d.FISH,d.DEEP:
			click()
			var old: int = d.trigger[0]-1
			await frames(14)
			g.life.ask("dates/tap/%d/%d"%[d.stamp[0],old])
			check(a.stage==1,"delayed duplicate cast")
			await frames(int(60.*(a.next-a.t+.38)))
			click()
			check(a.score==1 and bool(int(g.life.state().get("fish",0))&(1<<a.step)),"fish landed")
		d.CASTLE:
			await enter_date(i,1)
			for n in 8:
				switch(n%2)
				click()
				await frames(25)
			check(a.score==8 and d.duties[1].score==8,"shared sandcastle")
		d.KART:
			for k in 4700:
				if a.stage==2: break
				var heading: float = (a.pos/d.RADIUS).angle()
				var pt: Vector2 = Vector2.RIGHT.rotated(heading+.231)*d.RADIUS
				var error := angle_difference(PI+a.angle,(pt-a.pos).angle())
				await step_dir(Vector2(clampf(error*3.61,-1.,1.),-.82))
			check(a.stage==2 and a.score==16,"kart lap all checkpoints "+str(a))
			print("Kart laps ",a.score," in ",snappedf(a.t,.1))
		d.SLED:
			click()
			for k in 625:
				if a.stage==2: break
				var offset: float = d.GATES[mini(a.score,4)][0]-a.pos.x
				await step_dir(Vector2(clampf(offset*.48,-1.,1.),0.))
			check(a.stage==2 and a.step>=3,"sled genuine slope "+str(a))
		d.PHOTO:
			click()
			check(not d.taking and d.private_photos[0].is_empty(),"headless never saves")

func gallery():
	for i in [d.WHEEL,d.CAROUSEL,d.BOWL,d.CAMP,d.STARS,d.SPARKS,d.SWAN,d.FISH,d.DEEP,d.SWIM,d.KART,d.SLED,d.PHOTO]:
		await enter_date(i,0)
		if not d.active(0): continue
		await enter_date(i,1)
		await frames(20)
		if i==d.PHOTO:
			for j in 4:
				key(KEY_Q)
				await frames(16)
				click()
				await RenderingServer.frame_post_draw
				await frames(4)
			for n in 300:
				if not g.album.busy: break
				await frames(1)
			print("Photo path ",g.album.folder)
			var path: String = g.album.folder.path_join(Time.get_date_string_from_system())
			var files := DirAccess.get_files_at(path)
			check(files.size()==3 and not g.album.busy,"one original, frame and record")
		elif i in [d.BOWL,d.SPARKS,d.FISH,d.DEEP]:
			for j in 2:
				switch(j)
				click()
			await frames(68)
		elif i==d.WHEEL:
			await shot("seaside15",Chapter.point(d.sites[i]+Vector2(8,0),7.34),Chapter.point(d.sites[i]+Vector2(17,31),13.87))
		await frames(10)
		await shot("date15_"+str(i))
		await finish_date(1)
		await finish_date(0)
	await end("rendered dates and manual four cuts")
