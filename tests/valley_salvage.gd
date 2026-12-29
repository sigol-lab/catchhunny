extends "res://tests/contract_play.gd"
## Continuous ordinary play. From the initial plaza, walk to a public truck,
## ride to the loft, extract the heavy item and earn a single shared receipt.
const F = preload("res://valley/finds.gd")
const Y = F.Yard
const DriverRoad = preload("res://tests/live_drive.gd")
var f
var h
var r
var driver := DriverRoad.new()
var stride := [0.,0.]
var odometer := .0
var taken := .0
var biggest := .0
var drift := .0
var hitch := false
var checkpoints := 0
var top_speed := .0
var use_helper := false

func step(a:=Vector2.ZERO,b:=Vector2.ZERO):
	if not use_helper:
		await super.step(a,b)
		return
	await physics_frame
	clock_ticks += 1
	g.motion[0] = a.limit_length()
	g.simulate(DT)
	if clock_ticks%8==0: g.animate(8.*DT)

func log_mark(stage: String):
	checkpoints += 1
	print("CHECK ",clock_ticks," ",stage," at ",f.where(0)," / ",f.where(1)," cab ",r.position," ",r.rotation.y," / ",r.pilot,",",r.rider," item ",h.body(0).position if h.body(0) else "far"," grip ",h.grip)

func fail_at(tag: String,target) -> bool:
	log_mark("failed "+tag)
	for dir in [-r.basis.z,r.basis.z,-r.basis.x,r.basis.x]:
		var test0 := KinematicCollision3D.new()
		if r.test_move(r.global_transform,dir*5.4,test0,.002,true):
			var ob = test0.get_collider()
			var part = test0.get_collider_shape()
			var info = [part.global_position,part.shape.size] if part is CollisionShape3D and part.shape is BoxShape3D else [part]
			print("CHECK direction ",dir," ",test0.get_position()," ",test0.get_normal()," ",ob.get_path()," ",info)
	for p in 2:
		var actor = g.players[p]
		for j in actor.get_slide_collision_count():
			var hit = actor.get_slide_collision(j)
			print("CHECK blocker ",p," ",hit.get_collider()," ",hit.get_collider().get_parent()," ",hit.get_normal())
	check(false,tag+" "+str([target,g.hit,g.seat,r.speed,g.info.text,g.life.notice_line.text]))
	return false

func once(l:=Vector2.ZERO,r0:=Vector2.ZERO) -> bool:
	var pos0: Vector3 = r.position
	var players := [f.where(0),f.where(1)]
	var on_board := g.seat.duplicate()
	var item: Vector3 = h.body(0).position if h.body(0) else Vector3.INF
	await step(l,r0)
	odometer += r.position.distance_to(pos0)
	top_speed = maxf(top_speed,r.speed)
	for p in 2:
		if not g.seat[p] and not on_board[p]:
			var d: float = players[p].distance_to(f.where(p))
			stride[p] += d
			if d>.69: return fail_at("player jumped",d)
	if item.is_finite() and h.body(0):
		var moved: float = item.distance_to(h.body(0).position)
		if not hitch and h.units[0].rig<0:
			taken += moved
			biggest = maxf(biggest,moved)
		if hitch:
			drift = maxf(drift,h.body(0).global_position.distance_to(h.hook(r,h.units[0]).origin))
			if h.units[0].rig!=r.machine_id or drift>.013: return fail_at("lost cargo",drift)
	if clock_ticks%60==0 and (g.live_frame().size()>1076 or g.book.data.rows.size()!=start_entries or s.ticket>=0):
		return fail_at("payment or job before sale",g.book.data.cash)
	return true

func rest(n: int):
	for _i in n:
		if not await once(): break

func walk(a: Vector2,b:=Vector2.INF,slow:=false,tolerance:=.184) -> bool:
	var best := INF
	var last := 0
	for i in 5700:
		var left: Vector2 = a-f.here(0) if a.is_finite() else Vector2.ZERO
		var right: Vector2 = b-f.here(1) if b.is_finite() else Vector2.ZERO
		var gap := left.length() if use_helper else maxf(left.length(),right.length())
		if gap<=tolerance:
			g.sprinting.fill(false)
			return true
		if gap+.09<best:
			best = gap
			last = i
		if i-last>165: break
		g.sprinting = [not slow and left.length()>1.38,not slow and right.length()>1.38]
		if not await once(left*2.85,right*2.85): return false
	return fail_at("footpath",[a,b,best])

func key_at(p: int,code: Key):
	switch(p)
	key(code)
	await rest(5)

func hand(p: int):
	switch(p)
	click()
	await rest(4)

func doors() -> bool:
	var a: Vector3 = r.to_global(Vector3(-1.69,.08,r.spec[5]))
	var b: Vector3 = r.to_global(Vector3(1.69,.08,r.spec[5]))
	if not await walk(F.flat(a),F.flat(b)): return false
	await rest(12)
	await key_at(0,KEY_F)
	await key_at(1,KEY_F)
	await rest(12)
	switch(0)
	if r.pilot!=0 or r.rider!=1: return fail_at("board both",r.spec)
	log_mark("boarded")
	return true

func drive(point0: Vector2,cap:=7.,radius:=1.65) -> bool:
	var best := INF
	var last := 0
	for j in 7400:
		var v: float = F.flat(r.position).distance_to(point0)
		if v<=radius: return true
		if v+.147<best:
			best = v
			last = j
		if j-last>177: break
		driver.go(g,r,point0,cap if v>12. else minf(cap,5.12))
		if not await once(g.motion[0]): return false
	return fail_at("drive",[point0,best])

func drive_to(path: Array) -> bool:
	for a in path:
		if not await drive(Vector2(a[0],a[1]),a[2],a[3]): return false
	await rest(126)
	if absf(r.speed)>.26: return fail_at("stop",path[-1])
	await key_at(1,KEY_F)
	await key_at(0,KEY_F)
	await rest(12)
	if g.seat.has(true): return fail_at("both out",g.seat)
	log_mark("disembark")
	return true

func departure() -> bool:
	for car in s.rigs:
		if car.pickup and car.available and car.visible and car.position.distance_to(g.players[0].position)<20.: r = car
	if not r:
		check(false,"initial pickup")
		return false
	log_mark("start")
	if not await walk(Vector2(-4.74,7.96),Vector2(-3.81,5.873)): return false
	if not await walk(Vector2(-8.01,8.06),Vector2(-7.59,5.644)): return false
	if not await walk(Vector2(-9.21,8.05),Vector2(-8.24,4.559)): return false
	if not await doors(): return false
	return await drive_to([[-16.4,6.3,4.,1.31],[-21.6,-6.4,5.82,1.87],[-27.9,-13.55,4.81,1.96],
		[-188.,-13.35,10.3,1.91],[-196.61,-7.,4.21,2.35],[-196.74,24.,7.62,2.21],[-203.34,32.,4.3,2.1],[-226.66,32.,3.39,1.91]])

func safe() -> bool:
	if not h.body(0) or h.body(0).mass!=300.: return fail_at("wrong loft",h.units.keys())
	if not await walk(Vector2(-228.54,34.),Vector2(-219.29,30.15)): return false
	if not await walk(Vector2(-228.54,26.6),Vector2(-219.29,22.397),true): return false
	if not await walk(Vector2(-223.23,25.69),Vector2(-219.391,21.135),true): return false
	if not await walk(Vector2(-223.23,23.54),Vector2(-221.764,21.03),true): return false
	if f.interaction(1)!=6: return fail_at("not at pane",f.interaction(1))
	await key_at(1,KEY_G)
	if not await walk(Vector2.INF,Vector2(-220.505,20.36),true): return false
	if not await walk(Vector2.INF,Vector2(-220.403,18.025),true): return false
	if f.interaction(1)!=7: return fail_at("not at hatch",f.interaction(1))
	await key_at(1,KEY_Q)
	await rest(83)
	if f.sheet().broken!=3 or h.body(0).position.y>1.17: return fail_at("release",f.sheet().broken)
	log_mark("gravity")
	if not await walk(Vector2(-223.33,18.09),Vector2(-219.301,20.767),true): return false
	if not await walk(Vector2.INF,Vector2(-219.29,29.207),true): return false
	if not await walk(Vector2.INF,Vector2(-220.81,28.697),true): return false
	if not await walk(Vector2.INF,Vector2(-220.67,18.04),true): return false
	await rest(7)
	await hand(0)
	await hand(1)
	await rest(12)
	if h.grip!=[0,0]: return fail_at("joint grip",[h.locate(0),h.locate(1)])
	await key_at(0,KEY_Q)
	await key_at(1,KEY_Q)
	if not await walk(Vector2(-223.254,24.94),Vector2(-220.75,24.94),true): return false
	log_mark("through the door")
	var at: Vector3 = h.hook(r,h.units[0]).origin
	if not await walk(Vector2(at.x-1.235,27.58),Vector2(at.x+1.235,27.58),true): return false
	for i in 196:
		if h.deck(0)==r.machine_id: break
		if not await once(Vector2.DOWN,Vector2.DOWN): return false
	if h.deck(0)!=r.machine_id: return fail_at("range to bed",[h.deck(0),at,h.high])
	log_mark("at bed")
	await key_at(0,KEY_Q)
	await rest(22)
	if h.units[0].rig!=r.machine_id: return fail_at("lash",h.units[0].rig)
	hitch = true
	log_mark("loaded")
	return true

func bring_back() -> bool:
	if not await walk(Vector2(-229.747,29.338),Vector2(-225.4,29.09)): return false
	if not await walk(Vector2(-229.747,33.954),Vector2.INF): return false
	if not await doors(): return false
	var road := [[-233.,31.17,6.,1.72],[-241.,25.,4.76,1.964],[-241.,-5.,7.48,2.67],
		[-232.,-12.,4.26,1.988],[-126.,-11.14,9.38,2.437],[-106.,-11.594,4.9,1.576],
		[-97.2,-20.228,4.26,1.96],[-91.246,-24.395,3.55,1.382],[-80.91,-24.395,3.26,1.791]]
	return await drive_to(road)

func unload() -> bool:
	var hook := F.flat(h.body(0).position)
	if not await walk(hook+Vector2(.98,-1.806),hook+Vector2(-2.161,1.973)): return false
	if not await walk(Vector2.INF,hook+Vector2(-2.161,-1.834)): return false
	if not await walk(hook+Vector2(1.011,-1.589),hook+Vector2(-1.011,-1.589)): return false
	await rest(12)
	log_mark("at rear")
	hitch = false
	if "--auto-lift" in OS.get_cmdline_user_args():
		switch(0)
		if not g.solo.assist: key(KEY_F4)
		use_helper = true
		await hand(0)
		for t in 193:
			if g.solo.street_help.paired==0: break
			await rest(1)
	elif "--late-lift" in OS.get_cmdline_user_args():
		await hand(1)
		await rest(57)
		await hand(0)
	else:
		await hand(0)
		await hand(1)
	if h.grip!=[0,0]: return fail_at("unload grip",[h.locate(0),h.locate(1)])
	if not (h.high[0] and h.high[1]) or h.lift_floor[0]!=h.lift_floor[1]: return fail_at("mismatched lift",h.lift_floor)
	log_mark("two grips "+str(h.lift_floor))
	if not await walk(Vector2(-82.836,-30.),Vector2(-85.164,-30.),true): return false
	if h.grip!=[0,0]: return fail_at("over the rail",h.high)
	if not await walk(Y.SHOP+Vector2(1.164,.5),Y.SHOP+Vector2(-1.164,.5),true): return false
	log_mark("at yard")
	await hand(0)
	if use_helper:
		if h.grip!=[-1,-1]: return fail_at("helper did not release",h.grip)
		use_helper = false
		key(KEY_F4)
	else:
		await hand(1)
	await rest(102)
	if f.active_pad()!=0 or h.body(0): return fail_at("workshop pad",f.active_pad())
	return true

func to_work(p: int,index: int) -> bool:
	var to: Vector2 = Y.SHOP+Y.TOOLS[index]+(Vector2.RIGHT if index<2 else Vector2.DOWN)*1.392
	if not await walk(to if p==0 else Vector2.INF,to if p==1 else Vector2.INF,true): return false
	await rest(7)
	if f.interaction(p)!=index: return fail_at("station",index)
	if index==3: await key_at(p,KEY_Q)
	await hand(p)
	if not int(f.sheet().rows[0][F.BITS])&(1<<index): return fail_at("station click",index)
	return true

func trade() -> bool:
	if not await walk(Y.SHOP+Vector2(3.8,.89),Y.SHOP+Vector2(-3.92,1.842)): return false
	for task in [[0,4],[1,0],[1,1],[0,3],[1,2]]:
		if not await to_work(task[0],task[1]): return false
	if f.sheet().rows[0][F.PLACE]!=F.STOCK or f.sheet().rows[0][F.BITS]!=31: return fail_at("stock",f.sheet().rows[0])
	if not await walk(Y.SHOP+Vector2(3.486,-2.134)): return false
	if not await walk(Y.SHOP+Vector2(3.532,3.142)): return false
	if not await walk(Y.SHOP+Vector2(5.081,4.316)): return false
	await rest(7)
	await hand(0)
	var ui = g.life.journal
	if not ui.visible or ui.section!=g.life.modules.find(f): return fail_at("shopkeeper",f.interaction(0))
	for i in [2,3]:
		if ui.rows[i][4].disabled: return fail_at("auction unavailable",ui.rows[i][4].text)
		click(ui.rows[i][4].get_global_rect().get_center())
		await frames(7)
	if f.sale!=0 or f.sheet().rows[0][F.ASK]!=1: return fail_at("offer before auction",f.sale)
	await frames(290)
	if f.sale!=-1 or f.price(0)<=F.A.VALUE[0]: return fail_at("no bids",f.price(0))
	ui.refresh()
	var receipt: int = f.price(0)
	var old: String = f.tag(0)
	click(ui.rows[1][4].get_global_rect().get_center())
	await frames(6)
	f.request("sell/"+old)
	ui.close()
	await frames(23)
	check(g.book.data.cash==start_cash+receipt and g.book.data.rows.size()==start_entries+1,"one credit after repeated sale")
	check(f.sheet().rows[0][F.PLACE]==F.SOLD and g.book.writable,"saved and sold")
	var clone := g.Wallet.new()
	check(clone.restore(JSON.parse_string(JSON.stringify(g.book.data))) and clone.data.cash==g.book.data.cash and clone.data.life.finds==f.sheet(),"sale survives reload")
	print("CHECK auction ",receipt," work ",f.sheet().rows[0]," drove ",odometer," on foot ",stride," load ",taken," peak ",biggest," drift ",drift)
	return not errors

func start():
	await town()
	s = g.street()
	f = g.life.finds
	h = g.life.haul
	g.solo.assist = false
	start_entries = g.book.data.rows.size()
	start_cash = g.book.data.cash
	if not await departure(): return await end("")
	if not await safe(): return await end("")
	if not await bring_back(): return await end("")
	if not await unload(): return await end("")
	if not await trade(): return await end("")
	check(odometer>392. and biggest<.56 and drift<.013 and stride[0]>50. and stride[1]>50. and taken>18.,"continuous travel")
	await end("3.1 from spawn, two seats, both exits, broken window, 300 kg through trapdoor, free carry, straps, %.1fm, five repairs, auction and single credit"%odometer)
