extends "res://tests/contract_play.gd"
const C = preload("res://valley/commons_plan.gd")
var c
var h
var journal
var gather
var history

func begin():
	await town()
	s = g.street()
	c = g.life.commons
	h = g.life.haul
	gather = g.life.gather
	journal = g.life.journal
	history = g.life.history
	g.solo.assist = false
	await frames(5)
	check(c.choices.all(func(n): return n>=0 and n<6),"available town sites "+str(c.choices))
	check(g.book.memory_only and g.life.bound and g.life.extended,"isolated 4.0 practice")

func around(k: int,p: int,spot: Vector3,stable:=5):
	switch(p)
	var v: Vector3 = c.door(k)*spot
	place(p,c.flat(v),v.y+.126)
	await frames(stable)

func visit(n: int,p: int,spot: Vector3):
	switch(p)
	var v: Vector3 = c.pose(n)*spot
	place(p,c.flat(v),v.y+.141)
	await frames(6)

func hit_at(k: int,p: int,spot: Vector3):
	await around(k,p,spot)
	click()
	await frames(4)

func push_tag(k: int,op: String,j:=-1):
	c.request(c.click_tag(op,k,j))
	await frames(3)

func wait_for_user(k: int):
	for m in 43:
		if c.arrives(k): break
		g.calendar.seconds += 1.
	await frames(5)

func deposit(k: int,j: int):
	var slot := C.FIRST+j
	var body0: RigidBody3D = h.body(slot)
	if not is_instance_valid(body0):
		check(false,"load missing "+str([k,j,c.book(),h.units.keys()]))
		return
	var v: Vector3 = c.door(k)*C.INLET
	var half: float = h.units[slot].size.y*.5
	body0.rotation = Vector3(0.,.229,.0)
	body0.position = v+Vector3(.357,half+.371,.0)
	body0.linear_velocity = Vector3(-.132,-1.341,.053)
	body0.angular_velocity = Vector3(.0,.2,.0)
	body0.sleeping = false
	await run_for(22)
	check(is_instance_valid(h.body(slot)) and not int(c.row(k)[C.FLAGS])&(8<<j),"no midair delivery "+str([k,j]))
	for _i in 124:
		if not is_instance_valid(h.body(slot)): break
		await step()
	var why := ""
	if is_instance_valid(h.body(slot)): why = str([body0.position-v,body0.linear_velocity,c.timers,c.row(k),body0.get_contact_count()])
	check(not is_instance_valid(h.body(slot)) and (int(c.row(k)[C.FLAGS])&(8<<j))!=0,"crate "+str([k,j])+why)

func build(k: int):
	var n := k/2
	var first := k%2
	await visit(n,1-first,C.CENTER)
	await hit_at(k,first,C.BOARD)
	check(c.book().work[0]==k,"begin reconstruction "+str([k,c.choices,c.book().work,c.where(first),c.cue(first),g.life.cached_hint]))
	if errors: return
	check(h.body(C.FIRST)!=null and h.body(C.FIRST).mass==128 and h.body(C.FIRST+2)!=null,"all three loads")
	check(c.book().plots[n]==c.choices[n],"pinned lot")
	if k==0:
		await push_tag(k,"finish")
		check(c.book().work[0]==0 and c.row(k)[C.FLAGS]==0,"no shortcut")
		await hit_at(k,0,C.WORK[0])
		await around(k,0,C.BOARD)
		await push_tag(k,"pause")
		check(c.book().work[0]<0 and c.row(k)[C.FLAGS]==1 and not h.body(C.FIRST+2),"partial refund")
		await hit_at(k,1,C.BOARD)
		check(c.book().work[0]==0,"resume other actor")
		await push_tag(k,"paint",6)
		check(c.row(k)[C.COLOR0]==6,"custom walls")
		var old: Dictionary = g.book.data.duplicate(true)
		var wallet = preload("res://wallet.gd").new()
		check(wallet.restore(JSON.parse_string(JSON.stringify(old))) and wallet.data.life.commons==c.book(),"unfinished save")
		await shot("40_crates",s.scenery.to_global(c.pose(n)*Vector3(0.,.32,-7.7)),s.scenery.to_global(c.pose(n)*Vector3(.2,6.,-18.3)))
	for j in [2,1,0]:
		if k>0 or j!=0: await hit_at(k,(first+j)%2,C.WORK[j])
		check((int(c.row(k)[C.FLAGS])&(1<<j))!=0,"crew "+str([k,j,c.row(k),c.cue(g.my)]))
		if errors: return
	await around(k,0,C.WORK[0]+Vector3.BACK*.414)
	await visit(n,1,C.CENTER)
	for j in [1,2,0]:
		await deposit(k,j)
		if errors: return
	check(c.row(k)[C.FLAGS]==C.ALL,"ready to open")
	await hit_at(k,1-first,C.BOARD)
	switch(0)
	await frames(14)
	check(c.row(k)[C.FLAGS]==C.COMPLETE and c.row(k)[C.ACTORS]==3 and c.book().work[0]<0,"ribbon "+str(c.row(k)))
	check(is_instance_valid(c.blocks[n].rooms[k%2].owner),"live new resident "+str(k))
	if errors: return
	print("CHECK open ",k," ",C.STORES[k]," serial ",c.rev()," bits ",c.row(k)," traffic ",g.live_frame().size())
