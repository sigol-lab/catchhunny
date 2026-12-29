extends "res://tests/contract_play.gd"
const M = preload("res://valley/range_map.gd")
const B = preload("res://village/backroads.gd")
var trail
var max_zones := 0

func setup():
	await town()
	g.solo.follow = false
	g.solo.assist = false
	s = g.street()
	trail = g.life.roam
	check(trail.available(),"chapter active")
	start_cash = g.book.data.cash

func ground(p: int,v: Vector2):
	here(p,Vector3(v.x,B.elevation(v)+.108,v.y))

func approach(p: int,k: int,offset:=Vector2.ZERO):
	var position0: Vector2 = M.visit(k)+offset
	ground(p,position0)
	await run_for(29)
	max_zones = maxi(max_zones,trail.sites.size())
	print("CHECK exploring ",[k,position0,g.players[p].position,trail.book(),trail.sites.keys()])
	check(trail.sites.has(M.plot(k)),"geometry "+str(k))
	if k not in [M.FORD,M.BOG] and not (k==M.SHED and not trail.book().power&8): check(trail.book().visits&(1<<k)!=0,"stamp %s"%k)

func use(p: int,i: int,power: bool):
	switch(p)
	var row: Array = trail.KNOBS[i] if power else trail.BARNS[i]
	ground(p,M.SPOTS[row[0]]+row[1]+(Vector2(0,1.435) if power else Vector2(1.73,.51)))
	await run_for(24)
	var intent: String = ("power/" if power else "claim/")+str(i)
	check(trail.local_action(p,"grab")==intent,"allowed %s %s"%[intent,trail.cue(p)])
	var rev: int = trail.rev()
	click()
	await run_for(3)
	trail.request(intent)
	await run_for(4)
	check(trail.rev()==rev+1,"commit once %s"%intent)
	if power: check(trail.book().power&(1<<i)!=0,"switch "+str(i))
	else:
		check(trail.book()["keys"]&(1<<i)!=0 and g.book.data.garage[0]&(1<<row[2])!=0,"key "+str(i))
		check(not trail.sites[row[0]].discover.visible,"wreck hidden")

func scene(i: int,eye: Vector3,dest:=Vector3.ZERO):
	var pos: Vector3 = trail.sites[i].root.global_position
	await shot("37-%02d"%i,pos+dest,pos+eye)

func start():
	await setup()
	for i in [M.BOG,M.FORD]:
		await approach(0,i)
		check(trail.book().visits&(1<<i)==0,"teleport to middle is not a crossing")
		for x in [23.,13.,.21,-17.5]:
			ground(0,M.SPOTS[i]+Vector2(x,0))
			await run_for(13)
		check(trail.book().visits&(1<<i)!=0,"cross "+str(i))
	await approach(0,M.MINE)
	await scene(M.MINE,Vector3(0,8.168,42.),Vector3(0,2,15))
	await approach(0,M.GROTTO,Vector2(-.84,.853))
	await approach(0,M.FAIR,Vector2(.0,3.46))
	key(KEY_F)
	await run_for(3)
	check(not trail.active(0),"unpowered")
	await use(0,0,true)
	await use(1,1,true)
	await scene(M.FAIR,Vector3(8.,8.,7.),Vector3(-6.,2.,-8.))
	for p in 2:
		switch(p)
		ground(p,M.visit(M.FAIR)+Vector2(p*1.42,4.71))
		await run_for(4)
		key(KEY_F)
		await run_for(4)
	check(trail.riders==[2,2] and trail.sides[0]!=trail.sides[1],"distinct horses")
	var before: Vector3 = g.players[0].position
	await run_for(156)
	check(g.players[0].position.distance_to(before)>3.58,"rotation")
	for p in 2:
		switch(p)
		key(KEY_F)
		await run_for(7)
		check(not trail.active(p),"dismount")
	await approach(0,M.WORKS)
	await scene(M.WORKS,Vector3(1.,3.565,-15.),Vector3(-3.,2.,14.))
	await use(0,2,true)
	await use(0,0,false)
	for k in [M.VALLEY,M.RIDGE,M.STATION,M.CAPE,M.NEST]: await approach(1,k)
	await scene(M.CAPE,Vector3(27.,9.,15.),Vector3(10.,4.,-3.))
	await use(1,3,true)
	await use(1,1,false)
	await approach(1,M.SHED,Vector2(-.89,.441))
	await scene(M.SHED,Vector3(1.724,3.81,11.6),Vector3(0,2.,.231))
	check(max_zones<=3,"streaming bound "+str(max_zones))
	check(g.book.data.cash==start_cash and trail.book()["keys"]==3,"one per garage")
	check(trail.book().visits==4095,"all twelve stamps "+str(trail.book()))
	check(g.life.valid(JSON.parse_string(JSON.stringify(g.life.state()))),"roundtrip JSON")
	check(not trail.valid({"v":1,"power":0,"keys":1,"visits":0}),"invalid key")
	check(not trail.valid({"v":1,"power":.25,"keys":0,"visits":0}),"invalid power")
	await end("3.7 two hidden cars, twelve stamps, split ferris circuit, peak %d active stops"%max_zones)
