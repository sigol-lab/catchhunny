extends "res://tests/road.gd"
const F = preload("res://village/family_pet.gd")
const I := [0,1,2,15,16]
var pets
var family
var ui
var s
var photos := false
var by := Vector2(0.,18.)
var start_money := 0

func start():
	photos = "--pictures" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
	await town()
	g.album.folder = "res://.tests/road20/pets_"+str(OS.get_process_id())
	g.album.enabled = false
	start_money = g.book.data.cash
	family = g.life.companions
	ui = g.life.journal
	s = g.street()
	pets = s.pets
	place(1,Vector2(5,16))
	# A clear line long enough for a return journey.
	for z in range(9,136):
		var clear := true
		for j in range(-16,72):
			var dest := Vector2(-11.,z+j*.2)
			if not pets.clear_at(s,dest) or not pets.clear_at(s,dest+Vector2(.49,0.)):
				clear = false
				break
		if clear:
			by = Vector2(-11.,z)
			break
	for k in 5:
		var id: int = I[k]
		place(0,by)
		var body = s.contacts.users[s.traffic.N+id]
		body.retire()
		var a: Dictionary = pets.animals[id]
		a.pos = by+Vector2(0,1.12)
		a.pace = 0.
		a.yaw = PI
		a.dir = Vector2.ZERO
		a.left = 2.
		await frames(4)
		g.request("liftpet")
		await frames(3)
		check(pets.carried[0]==id,"lift "+str(id)+" by="+str(by)+" got "+str(pets.carried))
		key(KEY_N)
		ui.select(6)
		key(KEY_2)
		await frames(2)
		ui.refresh()
		check(family.rows()[k]==[id,F.CALLS[k],0,0] and family.owners[0]==id and ui.records.size()>=10,"adopt "+str(id)+" "+str(family.rows()))
		if errors:
			await end("adopt")
			return
		var old: int = family.rev()
		key(KEY_RIGHT)
		key(KEY_1)
		check(ui.prompt.visible and ui.draft.has_focus(),"modal")
		key(KEY_N)
		key(KEY_1)
		check(ui.prompt.visible and ui.visible and g.job==41,"keyboard stays local")
		ui.accept_text("♥ /")
		check(ui.prompt.visible and old==family.rev(),"reject malformed name")
		if k==0:
			# A remote wardrobe edit arrives while the text is being entered.
			g.decide(1,"life/1/pets/wear/0/%d"%old)
			ui.accept_text("잊힌날")
			check(family.rev()==old+1 and family.rows()[0][1]==F.CALLS[0],"stale input rejected")
			key(KEY_1)
		ui.draft.text = "단추 "+str(k+1)
		ui.accept_text(ui.draft.text)
		check(family.rows()[k][1]=="단추 "+str(k+1),"UTF-8 name "+str(k))
		for i in (7 if k==0 else k+1):
			key(KEY_2)
			await frames(1)
		for i in k%4: key(KEY_3)
		await frames(3)
		check(family.rows()[k][2]==(0 if k==0 else k+1) and family.rows()[k][3]==k%4,"outfit/bed "+str(k))
		if k==4: await shot("petjournal16")
		key(KEY_ESCAPE)
		g.request("liftpet")
		await frames(2)
		check(pets.carried[0]<0,"release "+str(k))
		if k!=4:
			family.submit("rest",id,family.rev())
			a.pos = by+Vector2(0,-3.3-k*1.2)
			a.home = a.pos
		else: break
	check(family.rev()>18 and F.clean(g.life.state().pets),"schema family")
	for raw in ["00","ffff","EDAE","EE8080","-5","F090A080","C0AF","eda0bc","EA8001"]:
		check(F.name_from_hex(raw).is_empty(),"broken name "+raw)
	check(F.name_from_hex("가힣X9".to_utf8_buffer().hex_encode())=="가힣X9","valid name")
	var state: Dictionary = g.life.state().pets
	var bad: Dictionary = state.duplicate(true)
	bad.r[2][0] = 16
	check(not F.clean(bad),"species identity")
	for invalid in [null,true,3,"","\n","시/도"," 용기 ","ABCDEFGHIJK","🍥"]:
		check(not F.proper(invalid),"invalid "+str(invalid))
	switch(1)
	family.submit("call",16,family.rev())
	check(family.owners==[16,-1],"one lead per pet")
	switch(0)
	family.submit("leash",16,family.rev())
	await frames(6)
	check(family.leash[0] and family.lines[0][2].visible,"visible lead")
	await shot("petwalk16",g.players[0].global_position+Vector3(.14,.79,.6),g.players[0].global_position+Vector3(-2.4,1.71,4.2))
	g.players[0].rotation.y = 0.
	key(KEY_N)
	ui.select(6)
	key(KEY_4)
	var went := 0.
	for frame in 552:
		await frames(1)
		went = maxf(went,pets.animals[16].pos.distance_to(by))
		if family.returned[0]>0: break
	check(family.returned[0]==1 and went>5.4 and family.mode[0]==family.SHOW,"return via paws at "+str(by)+" ran "+str(went)+" "+str(family.pack()))
	var clone := preload("res://village/companions.gd").new()
	clone.read(JSON.parse_string(JSON.stringify(family.pack())))
	check(clone.pack()==family.pack(),"client mode and score")
	if photos:
		family.photograph(16,"단추 5")
		for i in 120:
			await frames(1)
			if not g.album.busy: break
		var idx = DirAccess.get_files_at(g.album.folder.path_join(Time.get_date_string_from_system()))
		check(idx.size()>=1,"explicit photo "+str(idx))
	await frames(126)
	family.submit("rest",16,family.rev())
	switch(1)
	family.submit("call",15,family.rev())
	await frames(3)
	check(family.owners==[-1,15] and family.here(1).distance_to(pets.animals[15].pos)<7.9,"partner recall")
	g.life.disconnect_peer()
	check(family.owners==[-1,-1] and family.rev()==int(state.v),"release without forgetting family")
	switch(0)
	var restored := preload("res://wallet.gd").new()
	check(restored.restore(JSON.parse_string(JSON.stringify(g.book.data))) and restored.data.life.pets==state and JSON.stringify(restored.data.life.pets)==JSON.stringify(state),"restore home "+str(restored.data.get("life",{})))
	check(g.book.data.cash==start_money,"free family")
	g.configure_work(6,false)
	await frames(18)
	check(g.job==6 and family.sleeping.size()==5 and family.beds.get_child_count()==5,"four dens plus cushion")
	await shot("petbeds16",Vector3(-6.53,.91,11.94),Vector3(-5.31,2.36,3.366))
	if photos:
		g.sound.stop_all()
		g.queue_free()
		await process_frame
		await process_frame
		if not errors: print("PASS rendered pets, wardrobes, leashes, ball, family picture and beds")
		quit(int(errors>0))
		return
	await end("5 adoptions, name IME, outfits, leads, retrieval, two owners, held, rejoin and all pet houses")
