extends "res://tests/contract_play.gd"
const Plan = preload("res://home/beach_plan.gd")
const I = Plan.I
var v
var d

func at(pos: Vector2,side:=0):
	switch(side)
	place(side,pos)
	await run_for(8)

func snap(tag: String,at0: Vector3,eye0: Vector3):
	if not images: return
	g.ui.hide()
	await shot(tag,at0,eye0)
	g.ui.show()

func interact(index: int,p:=0):
	await at(d.place_to(index),p)
	if index==d.BEACON: return
	check(d.choose(p)==index,"aim "+str(index)+" at "+str(d.here(p)))
	click()
	await run_for(22)

func start():
	await town()
	g.solo.assist = false
	g.album.enabled = false
	s = g.street()
	v = g.life.voyage
	d = v.day
	var initial: int = g.book.data.cash
	g.calendar.restore(730.)
	await at(I.COVE)
	await run_for(45)
	check(d.loaded,"local loading")
	click()
	check(not v.flags() and not d.fireworks,"locked wishes")
	# Same XZ under the top level does not count. Walk the entire helix
	# at street speed, with the actual lamp height as the only completion.
	await at(d.TOP)
	check(d.choose(0)<0,"underpass")
	await snap("light20",Chapter.point(I.LIGHT,8.87),Chapter.point(I.LIGHT+Vector2(17.,22.52),8.41))
	for j in range(1,81):
		var q := I.LIGHT+Vector2(sin(j*PI/20.),cos(j*PI/20.))*5.6
		var ticks := 0
		while ticks<55 and d.here(0).distance_to(q)>.235:
			var push: Vector2 = d.here(0).direction_to(q)
			await step(push)
			ticks += 1
		if ticks>=55:
			check(false,"spiral step %d at %s goal %s"%[j,g.players[0].position,q])
			break
	await run_for(12)
	print("Reached ",g.players[0].position," with ",clock_ticks," ticks")
	check(g.players[0].position.y>=13.2 and d.choose(0)==d.BEACON,"top")
	click()
	await run_for(23)
	check(v.flags()&(1<<Plan.VIEW) and d.glow>15. and d.light.visible,"search beam")
	if errors:
		await end("spiral")
		return
	await snap("look20",Chapter.point(I.LIGHT+Vector2(-41.,61.),5.93),Chapter.point(I.LIGHT+Vector2(5.28,8.8),16.659))
	await at(I.SHELLS[0])
	await at(I.SHELLS[5],1)
	var one: String = v.local_action(0,"grab")
	var two: String = v.local_action(1,"grab")
	var other: int = int(v.revision())
	v.act(1,two.split("/"))
	v.act(0,one.split("/"))
	v.act(1,two.split("/"))
	check(d.shell_count()==2 and v.revision()==other,"distinct concurrent shells")
	v.act(0,"shore/12/1".split("/"))
	check(d.shell_count()==2,"server distance")
	for i in [4,1,3,2]:
		await at(I.SHELLS[i],i%2)
		if i==4: await snap("shell20",Chapter.point(I.SHELLS[i],.59),Chapter.point(I.SHELLS[i]+Vector2(-2.7,3.16),2.28))
		click()
		await run_for(4)
	check(d.shell_count()==6 and (v.flags()&Plan.SHELLS)==Plan.SHELLS,"all shells")
	g.calendar.restore(1993.)
	await interact(d.WISH)
	await run_for(414)
	check(v.flags()&(1<<Plan.WISH) and d.fireworks>0.,"wishes")
	await snap("lantern20",Chapter.point(I.COVE+Vector2(0.,13.),2.683),Chapter.point(I.COVE+Vector2(6.59,-6.211),4.75))
	g.calendar.restore(1294.)
	await interact(d.CHIME)
	check(d.notes==0,"wrong note")
	for j in d.BELL.size():
		await interact(d.CHIME+d.BELL[j],j%2)
		check(d.notes==j+1,"chime "+str(j))
	await snap("chimes20",Chapter.point(I.SIGNAL,2.09),Chapter.point(I.SIGNAL+Vector2(-1.8,9.36),3.677))
	check(v.flags()&(1<<Plan.BELL),"colour sequence")
	for i in 4: await interact(6)
	check(d.weight()>d.order() and not v.flags()&(1<<Plan.MARKET),"overweight")
	await interact(d.BASKET)
	check(d.weight()==0,"empty pan")
	await at(d.place_to(6))
	var command: String = v.local_action(0,"grab")
	click()
	v.act(0,command.split("/"))
	check(d.weight()==5,"same command double")
	for k in [5,5,2]:
		if d.weight()==d.order(): break
		await interact(6 if k==5 else 4,1)
	check(d.weight()==d.order() and v.flags()&(1<<Plan.MARKET),"17kg exact")
	await snap("shops20",Chapter.point(I.MARKET,1.37),Chapter.point(I.MARKET+Vector2(-7.87,-12.24),4.26))
	var replica := preload("res://village/island_day.gd").new()
	replica.read(JSON.parse_string(JSON.stringify(d.pack())))
	check(replica.pack()==d.pack(),"snapshot")
	g.calendar.restore(2408.)
	await run_for(10)
	check(d.weight()==0 and d.order()==21,"next shop day")
	check(g.book.data.cash==initial and v.flags()==Plan.SHELLS+30,"stamps and no money requirement "+str(v.flags()))
	place(0,Vector2(5.,.71))
	await run_for(61)
	check(not d.area.visible,"cull away from island")
	print("Stamps ",v.flags()," serial ",d.serial)
	await end("spiral climb, two pickers, lanterns, echo bell, shared sales scale, daily refresh")
