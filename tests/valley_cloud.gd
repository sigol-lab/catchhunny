extends RefCounted
## Loaded only in the disposable localhost copy prepared by local_store.py.
## Run two accounts, exchange hosts, then reopen the first seats in two
## fresh processes. No production identity or room is used.
const C = preload("res://valley/commons_plan.gd")
const D = preload("res://village/directory.gd")
var g
var c
var h
var f
var q
var tree

func stand(p: int,v: Vector3):
	var body = g.players[p]
	body.position = v+Vector3.UP*.118-g.road_origin()
	body.velocity = Vector3.ZERO
	body.force_update_transform()
	body.reset_physics_interpolation()
	g.motion[p] = Vector2.ZERO

func drop_at(j: int):
	var item: RigidBody3D = h.body(C.FIRST+j)
	var half: float = h.units[C.FIRST+j].size.y*.5
	var xy: Vector3 = c.door(0)*C.INLET
	item.transform = Transform3D(Basis(Vector3.UP,.185),xy+Vector3.UP*(half+.283))
	item.linear_velocity = Vector3(.056,-.41,.079)
	item.angular_velocity = Vector3.ZERO
	item.sleeping = false
	await tree.wait_until(func():return int(c.row(0)[C.FLAGS])&(8<<j) and not h.body(C.FIRST+j),"district pallet "+str(j))

func first():
	if tree.host:
		g.book.begin(3)
		if not g.book.record(0,-1,3,660):
			tree.fail("salary setup")
			return
		g.sync_book()
		await tree.wait_until(func():return g.cloud.confirmed==1 and g.cloud.queue.is_empty(),"town seed funds")
		stand(0,c.door(0)*C.BOARD)
		stand(1,c.door(0)*C.WORK[1])
		c.request(c.click_tag("start",0))
		await tree.wait_until(func():return c.book().work[0]==0 and h.body(C.FIRST)!=null,"started work")
		stand(0,c.door(0)*C.WORK[0])
		c.request(c.click_tag("rebuild",0,0))
	else:
		await tree.wait_until(func():return c.book().work[0]==0 and c.row(0)[0]==1 and c.nearby(0,1,C.WORK[1],2.11),"one repaired")
		var token: String = c.click_tag("rebuild",0,1)
		c.request(token)
		c.request(token)
	await tree.wait_until(func():return c.row(0)[C.FLAGS]==3,"two repairs")
	if tree.host:
		await drop_at(0)
		await drop_at(1)
		var npc := D.resident(4)
		stand(0,g.street().residents[npc].position+Vector3.BACK*1.468)
		await tree.wait_until(func():return g.street().nearby_resident(0)==npc,"neighbour")
		q.request("order/4/"+str(q.rev()))
		stand(1,c.pose(0)*C.CENTER)
	else:
		await tree.wait_until(func():return q.index_of(4)==0 and c.row(0)[C.FLAGS]==27,"second paid shift")
		f.request(f.token("date",0,141))
	await tree.wait_until(func():return f.pending[f.INVITED]==2 and q.index_of(4)==0 and h.body(41) and not h.body(40),"no auto accept, third load stays")
	if tree.host: await tree.wait_until(func():return g.cloud.queue.is_empty(),"flush partial run",65000)
	if g.book.data.cash!=2625 or c.book().date[C.DATE]!=0 or c.row(0)[2]!=3:
		tree.fail("unwanted charge or date")
		return
	print("PASS saved first two pallets. Real NPC order, declined proposal and two roles ",g.my)

func second():
	await tree.wait_until(func():return c.row(0)[0]==27 and c.book().work[0]==0 and h.body(41) and q.index_of(4)==0,"resume uncompleted after swap")
	if h.body(40) or h.body(39) or f.pending[f.INVITED] or c.book().date[0] or g.book.data.cash!=2625 or g.book.data.rows.front()[1]!=1:
		tree.fail("unexpected ballot or payer after host reversal")
		return
	if tree.host:
		stand(0,c.door(0)*C.BOARD)
		stand(1,c.door(0)*C.WORK[2])
	else:
		await tree.wait_until(func():return c.nearby(0,1,C.WORK[2],2.19),"at fuse")
		c.request(c.click_tag("rebuild",0,2))
	await tree.wait_until(func():return c.row(0)[0]==31,"all repairs done")
	if tree.host:
		await drop_at(2)
		c.request(c.click_tag("finish",0))
		stand(0,c.door(0)*C.STAND)
		stand(1,c.door(0)*(C.STAND+Vector3.LEFT*1.738))
		c.request(c.click_tag("license",0))
		await tree.wait_until(func():return g.cloud.confirmed==2 and g.cloud.queue.is_empty(),"receipt after simulated reply loss",75000)
		g.calendar.restore((floori(g.calendar.seconds/39.)+1)*39.+11.)
		g.calendar.transmit(g)
		g.life.ask("pin/route/628/800")
	else:
		await tree.wait_until(func():return g.life.cursor[0]==Vector2(157,200) and c.row(0)[4] and c.owner_here(0,1) and c.arrives(0),"guest customer after replay",75000)
		var order: String = c.click_tag("serve",0)
		c.request(order)
		c.request(order)
	await tree.wait_until(func():return c.row(0)[5]==1 and g.book.data.cash==2536,"no duplicate transaction",75000)
	if tree.host:
		f.request(f.token("start",0,1))
		for j in 3:
			stand(0,c.pose(0)*C.BOOTHS[j])
			f.request(f.token("place",0,j))
		stand(0,c.pose(0)*(C.CENTER+Vector3.RIGHT*1.42))
		stand(1,c.pose(0)*(C.CENTER+Vector3.LEFT*1.42))
		f.request(f.token("sign"))
	else:
		await tree.wait_until(func():return c.book().party[2]==7 and f.pending[1]==1 and f.at(1,0),"cohost guest")
		f.request(f.token("sign"))
	await tree.wait_until(func():return c.book().party[3]==1,"one gathering")
	if not tree.host: await tree.wait_until(func():return f.pending[4]==1,"date vote")
	f.request(f.token("date",0,1))
	await tree.wait_until(func():return c.book().date[0]==1 and not f.pending[4],"two votes")
	f.request(f.token("wish",0,g.my+1))
	await tree.wait_until(func():return c.book().date[1]==1,"two witnesses")
	if tree.host:
		await tree.wait_until(func():return g.cloud.queue.is_empty() and g.cloud.confirmed==3,"all messages durable",65000)
		g.life.ask("pin/route/560/802")
	else: await tree.wait_until(func():return g.life.cursor[0]==Vector2(140,200.5),"both saved",65000)

func play(driver):
	tree = driver
	g = tree.g
	c = g.life.commons
	h = g.life.haul
	f = g.life.gather
	q = g.life.routes
	await tree.wait_until(func():return g.life.extended and g.life.bound and c.picked(0) and g.hand_available(),"active Valley protocol")
	var last: bool = "--read-town" in tree.args
	if tree.swap: await second()
	elif not last: await first()
	if last or tree.swap:
		await tree.wait_until(func():return c.book().date[1] and g.book.data.cash==2536 and c.book().party[3] and q.index_of(4)==0,"read back town")
		if g.book.data.rows.size()!=3 or c.book().date.slice(0,6)!=[1,1,1,1,2,1] or c.book().work[0]!=-1 or c.row(0)[0]!=127 or c.row(0)[5]!=1:
			return tree.fail("reading closed town")
		if int(g.book.data.rows[0][1])!=int(tree.swap):
			return tree.fail("sale lost account")
		if last and (not c.book().log.any(func(e):return e[2]==C.PAIR) or not c.book().log.any(func(e):return e[2]==C.PARTY)):
			return tree.fail("history missing")
	print("PASS district saved by ",g.my," swapped ",tree.swap," reload ",last," v ",c.rev()," cash ",g.book.data.cash," order ",q.index_of(4))
