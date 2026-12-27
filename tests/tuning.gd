extends "res://tests/road.gd"
const B = preload("res://village/motor_book.gd")
const Fleet = B.Fleet
var t
var s
var ui
var pics := false

func start():
	await town()
	g.album.folder = "res://.tests/road20/bodyshop_"+str(OS.get_process_id())
	g.album.enabled = false
	pics = "--pictures" in OS.get_cmdline_user_args()
	s = g.street()
	t = g.life.tuning
	ui = g.life.journal
	g.life.ask("tune/set/1/0/0/2")
	check(t.rev()==0,"remote")
	place(0,Fleet.ENTRY)
	place(1,Fleet.ENTRY+Vector2.RIGHT*1.38)
	await frames(6)
	click()
	await frames(2)
	check(g.motor_desk.menu.visible,"open motor")
	g.motor_desk.select(1)
	click(Vector2(622,140))
	await frames(3)
	if not ui.visible or g.life.modules[ui.section]!=t:
		check(false,"tuning door")
		await end("dealer")
		return
	check(t.choice==1 and t.ready(1)=="","open for pickup "+t.ready(1))
	key(KEY_2)
	check(ui.prompt.visible,"plate prompt")
	ui.accept_text("신혼❤️")
	check(ui.prompt.visible and not t.rev(),"reject emoji")
	ui.accept_text("달빛07")
	await frames(4)
	check(not ui.prompt.visible and t.rev()==1 and t.spec(1)[11]=="달빛07","write plate")
	key(KEY_4)
	await frames(3)
	check(t.spec(1)[0]==1 and t.rev()==2,"wheel option")
	if pics: await shot("custom17")
	g.life.ask("tune/plate/1/2/0000")
	g.life.ask("tune/set/1/2/10/1")
	g.life.ask("tune/set/1/2/4/4")
	g.life.ask("tune/set/8/2/10/1")
	g.life.ask("tune/reset/1/1")
	check(t.rev()==2,"wrong trim, unowned, stale, malformed")
	key(KEY_3)
	await frames(3)
	check(g.motor_desk.menu.visible and g.motor_desk.pick==1,"showroom")
	g.motor_desk.close()
	var r = s.rigs[9]
	r.pilot = 1
	g.life.ask("tune/set/1/2/2/1")
	r.pilot = -1
	r.speed = .8
	g.life.ask("tune/set/1/2/2/1")
	r.speed = 0.
	check(t.rev()==2,"no changes to occupied or moving car")
	var before: int = g.book.data.cash
	var row := [3,1,2,2,2,2,2,2,3,2,0,"달빛07"]
	for k in 10:
		g.life.ask("tune/set/1/%d/%d/%d"%[t.rev(),k,row[k]])
	await frames(5)
	check(t.spec(1)==row and g.book.data.cash==before and r.tuning.spec==row and r.tuning.solids.size()>=3,"trim live, no debit")
	check(s.rigs[2].tuning.spec==B.TRIM,"rental stays original")
	if pics:
		var target: Vector3 = r.global_position+Vector3.UP*1.29
		await shot("pickupkit17",target,target+Vector3(-5.172,2.184,6.38))
		await shot("pickupbed17",target,target+Vector3(5.7,2.944,-5.))
		if g.motor_desk.open():
			g.motor_desk.select(1)
			await frames(22)
			await shot("preview17")
			g.motor_desk.close()
	var w := preload("res://wallet.gd").new()
	var d: Dictionary = JSON.parse_string(JSON.stringify(g.book.data))
	var restored := w.restore(d)
	check(restored and w.data.life.trims["1"]==row,"read after restore %s %s %s"%[restored,d.get("garage"),d.life])
	check(JSON.stringify(w.data.life)==JSON.stringify(g.book.data.life),"repeat save byte-equivalent after guest becomes host")
	var nested := {"market":{"v":2,"s":[1,4,2],"w":[7,8,12,4]},"pets":{"r":[[3,"구름",2,2]]},"camp":[[76,422],[]],"aids":[5,1],"seen":5,"datebook":6,"house":{"v":16,"r":[[1,4,0,2,3,7]]},"test":.171}
	var copy: Dictionary = JSON.parse_string(JSON.stringify(nested))
	preload("res://village/life.gd").restore_numbers(copy)
	check(JSON.stringify(copy)==JSON.stringify(nested),"nested counter and integer grid round trip")
	d = d.duplicate(true)
	d.life.trims["8"] = row
	check(not w.restore(d),"reject unowned")
	check(g.live_frame().size()<=1076,"unchanged physics packet")
	s.bring_out(1,3)
	await frames(3)
	check(s.rigs[9].tuning.spec==B.TRIM,"return to garage")
	s.bring_out(1,1)
	await frames(3)
	r = s.rigs[9]
	check(r.tuning.spec==row,"rebuilt after recall")
	t.reset(1,t.rev())
	check(t.spec(1)==row,"confirm reset")
	t.reset(1,t.rev())
	await frames(4)
	check(t.spec(1)==B.TRIM and r.tuning.extras.is_empty() and r.tuning.solids.is_empty() and is_zero_approx(r.shell.position.y),"factory restored")
	await powertrain(r)
	await all_models()
	if not errors: print("PASS 24 trims, Korean plates, invalid combinations, busy pad, preview, springs, gearing, consumption, rollback and recall")
	g.sound.stop_all()
	g.queue_free()
	await process_frame
	await process_frame
	quit(int(errors>0))

func powertrain(r):
	var speeds := []
	var spent := []
	var c = r.controls_cab
	var original: Transform3D = r.transform
	for engine in 4:
		var row := B.TRIM.duplicate()
		row[4] = engine
		r.tuning.adjust(r,row)
		r.transform = Transform3D(Basis.IDENTITY,Vector3(-195,.01,4.2))
		r.speed = 0.
		c.fuel = 100.
		r.force_update_transform()
		for j in 21:
			r.steer(DT,Vector2.UP)
		speeds.append(r.speed)
		c.fuel = 70.
		c.advance(10.,10.)
		spent.append(70.-c.fuel)
		c.fuel = 6.
		c.advance(10.,10.)
		check(is_equal_approx(c.fuel,5.),"emergency range "+str(engine))
	print("gearing m/s ",speeds," burn ",spent)
	check(speeds[3]>speeds[2] and speeds[2]>speeds[0] and speeds[0]>speeds[1],"relative gearing")
	check(spent[1]<spent[0] and spent[2]>spent[0] and spent[2]>spent[3],"fuel use")
	r.transform = original
	r.speed = 0.
	r.force_update_transform()
	var springs := []
	for k in 3:
		var row := B.TRIM.duplicate()
		row[3] = k
		row[1] = k+1
		r.tuning.adjust(r,row)
		if k==0: check(r.tuning.grip(false,false)>r.tuning.grip(true,false),"gravel")
		if k==1: check(r.tuning.grip(false,false)<r.tuning.grip(true,false),"road")
		if k==2: check(r.tuning.grip(true,true)>r.tuning.grip(true,false),"rain")
		r.dynamics.load_kg = 1750.
		for j in 55: r.body_response(DT)
		springs.append(r.dynamics.compression)
	check(springs[1]>springs[0] and springs[0]>springs[2],"cargo springs "+str(springs))
	r.dynamics.load_kg = 0.
	r.tuning.adjust(r,B.TRIM)

func all_models():
	var all := {}
	for model in Fleet.PRICES.size():
		if not Fleet.legal(model): continue
		s.bring_out(1,model)
		await frames(2)
		var r = s.rigs[9]
		var trim := B.TRIM.duplicate()
		for k in 11:
			if B.allowed(model,k): trim[k] = B.CHOICES[k].size()-1
		trim[11] = "따치뭉치77"
		all[str(model)] = trim
		r.tuning.adjust(r,trim)
		var count: int = r.tuning.extras.size()
		r.tuning.adjust(r,trim)
		r.animate(DT)
		r.update_gear()
		check(count>0 and count==r.tuning.extras.size(),"no ghost accessories "+str(model))
		if trim[7]:
			r.pilot = 0
			r.tuning.illuminate(r,.24)
			check(r.tuning.spots.size()==2 and r.tuning.spots[0][0].visible,"lights "+str(model))
			r.pilot = -1
			r.tuning.illuminate(r,.2)
			check(not r.tuning.spots[0][0].visible,"lights off")
		if pics and model in [8,16,4,9]:
			var centre: Vector3 = r.global_position+Vector3.UP*1.66
			if model==8: centre -= Vector3.BACK*1.97
			await shot("fit17_"+str(model),centre,centre+Vector3(-8.3,3.021,7.21))
		var bodies: Array = r.tuning.solids.duplicate()
		r.tuning.adjust(r,B.TRIM)
		for body in bodies: check(body.disabled,"immediately disabled")
		await frames(2)
		for body in bodies: check(not is_instance_valid(body),"removed collider")
	check(all.size()==24 and B.valid_trim(JSON.parse_string(JSON.stringify(all))),"24 model trim table")
