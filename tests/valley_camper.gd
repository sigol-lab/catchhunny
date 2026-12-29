extends "res://tests/contract_play.gd"
const Coach = preload("res://valley/camper.gd")
const Bay = Coach.Fleet
var c
var h
var van
var body_id := 1

func token(op: String,rest:="") -> String:
	return "%s/%d/%d"%[op,c.rev(),body_id]+("/"+rest if rest else "")

func call_it(op: String,rest:=""):
	c.request(token(op,rest))

func rebuild(i: int):
	body_id = i
	var k := i+Coach.FIRST
	var before: int = g.book.data.cash
	var money: int = Coach.VALUE[i]
	call_it("buy")
	check(g.book.data.cash==before,"remote sale denied")
	place(0,Coach.LOT[i]+Vector2(2.48,-.91))
	await frames(34)
	var b = h.body(k)
	check(b and b.freeze,"shell streamed "+str(i))
	if not b: return
	var ticket = token("buy")
	g.life.journal.open(g.life.modules.find(c))
	c.select_car(i)
	var ui = g.life.journal
	check(ui.records[0][0]=="인수","in yard call to action")
	click(ui.rows[0][4].get_global_rect().get_center())
	await frames(2)
	c.request(ticket)
	ui.close()
	check(g.book.data.cash==before-money and s.quote(2)==0 and not b.freeze,"one sale with chassis "+str(c.book()))
	if errors: return
	call_it("floor","3")
	call_it("wall","1")
	here(0,b.to_global(Vector3(0,-1.,2.75)))
	await run_for(7)
	call_it("service")
	check(c.book().cars[i][0]==1,"wrong end")
	here(0,b.to_global(Vector3(0,-1.,-2.93)))
	await run_for(13)
	call_it("service")
	check(c.book().cars[i][0]==2,"engine service "+str(i))
	here(0,b.to_global(Vector3(0,-1.,2.72)))
	await run_for(11)
	call_it("service")
	check(c.book().cars[i][0]==3 and not h.body(k),"electrics and shell release")
	call_it("floor","2")
	check(c.book().cars[i][4]==0,"walls block floor")
	call_it("wall","0")
	var duplicate = token("wall","1")
	call_it("wall","1")
	call_it("floor","2")
	c.request(duplicate)
	check(c.ready(c.book().cars[i]),"prepared")
	call_it("plan","-1/2/-58/110/2/1")
	var stale = token("plan","0")
	call_it("plan","-1/1/90/120/0/0")
	call_it("plan","-1/4/82/120/0/0")
	c.request(stale)
	check(c.book().rooms[i].size()==2,"layout conflicts")
	for j in 4: call_it("option",str(j))
	check(c.book().cars[i][6]==15,"four modules")

func take_out():
	place(0,Bay.ENTRY)
	await run_for(5)
	s.order(0,"car/%d/0/2/0/%d"%[g.round_id,s.revisions[0]])
	await run_for(9)
	van = s.rigs[8]
	check(van.kind==2,"dealer chassis  "+s.obstruction(0)+" near="+str(s.near_desk(0)))
	if errors: return
	here(0,van.to_global(Vector3(-2.21,.05,0)))
	await run_for(5)
	call_it("mount","0")
	await run_for(9)
	check(c.installed() and van.home_space==c,"mount on owned van "+str(c.book()))
	check(not s.free_chassis(van) and not s.obstruction(0).is_empty(),"forbid switch in service")

func start():
	await town()
	s = g.street()
	g.solo.assist = false
	g.book.data.cash = 8600
	c = g.life.coach
	h = g.life.haul
	await rebuild(1)
	if errors: return await end("")
	await take_out()
	if errors: return await end("")
	var ui = g.life.journal
	ui.open(g.life.modules.find(c))
	c.edit_plan(1)
	var editor = ui.drawing
	check(is_instance_valid(editor),"open furniture plan")
	if not editor: return await end("")
	click(editor.buttons[3].get_global_rect().get_center())
	click(editor.canvas.global_position+editor.center+Vector2(-.44,-1.16)*editor.scale_cm*100.)
	await frames(5)
	check(c.book().rooms[1].size()==3,"pointer placement "+str(c.book().rooms[1]))
	await shot("33-plan")
	key(KEY_ESCAPE)
	ui.close()
	for j in 3: call_it("open",str(j))
	check(c.outside==7,"awning table tent")
	here(1,van.to_global(Vector3(2.17,.05,0.)))
	g.calendar.restore(1810)
	call_it("rest")
	await run_for(251)
	check(g.calendar.seconds>=2400 and g.calendar.seconds<2410 and c.record().stay==0,"sleep and dawn")
	await shot("33-awn",van.to_global(Vector3(.68,1.96,.22)),van.to_global(Vector3(8.3,5.6,8.)))
	call_it("mount","0")
	check(not c.installed() and van.plate.visible and van.tail.visible,"donor restored")
	await run_for(2)
	for k in [0,2]:
		await rebuild(k)
		if errors: return await end("")
		here(0,van.to_global(Vector3(-2.21,.05,0)))
		await run_for(4)
		call_it("mount","0")
		check(c.installed() and c.view==k and c.meshes.size()==2,"model "+str(k))
		if errors: return await end("")
		if k==0: call_it("mount","0")
	check(g.book.data.cash==4470 and Coach.valid(c.book()),"three purchases")
	g.life.checkpoint()
	check(g.live_frame().size()<=1076,"frame")
	await end("3.3 three field purchases with chassis, both ends, walls, floor, stale plan, modules, dawn, stow and remount")
