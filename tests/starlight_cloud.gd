extends RefCounted
## Three independent Windows sessions using the normal loopback room,
## account authentication and SQL, even when one committed reply is lost.
## The middle of the train route is covered at full length in starlight_journey.
var g
var t
var c
var r
var j
var h
const TICKET := "둘만의 은하수"

func seat(p: int,z: float):
	var at: Vector3 = c.deck.transform*Vector3(0.,.0,z)
	var b = g.players[p]
	b.position = at-g.road_origin()+Vector3.UP*.097
	b.rotation.y = c.deck.rotation.y
	b.velocity = Vector3.ZERO
	b.force_update_transform()
	b.reset_physics_interpolation()
	g.motion[p] = Vector2.ZERO

func approach():
	r.meters = r.home_m(1-r.dock)-r.direction*5.2
	c.deck.jump(c.pose())
	for p in 2: c.fix_seat(p,true)
	h.follow_decks()
	r.publish()
	c.publish()

func board():
	if t.host:
		seat(0,-3.22)
		seat(1,-4.36)
		g.life.intercept("ride")
	else:
		await t.wait_until(func():return c.seats[0]==0 and c.nearest_seat(1)==1,"mirror boarding")
		var cmd: String = c.local_action(1,"ride")
		c.request(cmd)
		c.request(cmd)
	await t.wait_until(func():return c.seats==[0,1],"both passengers")

func ring():
	if not t.host:
		var cmd: String = c.local_action(1,"grab")
		c.request(cmd)
		c.request(cmd)
	await t.wait_until(func():return j.running() and r.speed>1.2,"train starts")

func flush(seq: int):
	if t.host:
		await t.wait_until(func():return g.cloud.queue.is_empty() and g.cloud.confirmed==seq,"receipt durable",75000)
		g.life.ask("pin/route/%d/816"%(412+seq*4))
	else:
		await t.wait_until(func():return g.life.cursor[0]==Vector2(103+seq,204),"host flushed",75000)

func outbound():
	if t.host:
		for a in [[1,1],[1,0],[2,0],[2,1],[0,0],[0,1]]: r.finish(0,a[0],a[1])
	await t.wait_until(func():return r.ready() and c.active(),"rail restored")
	await board()
	if not t.host:
		var cmd: String = "name/0/"+j.encoding(TICKET)
		j.request(cmd)
		j.request(cmd)
	await t.wait_until(func():return j.rev()==1 and j.sheet().name==TICKET,"guest station")
	await ring()
	if t.host:
		await t.create_timer(1.).timeout
		approach()
	await t.wait_until(func():return j.rev()==3 and not r.running and r.dock==1 and c.sheet().at==1,"first ticket")
	if not t.host:
		j.request("choose/3/3")
		j.request("choose/3/2")
	await t.wait_until(func():return j.rev()==4 and j.sheet().mode==3,"guest chose mail")
	await ring()
	await t.wait_until(func():return j.postal() and j.mail()!=null and j.rev()==5,"one mail en route")
	await flush(0)
	if g.book.data.cash or not g.book.data.rows.is_empty() or j.sheet().ticket!=TICKET or j.sheet().trips!=[1,0,0,0]:
		return t.fail("wrong ticket before role swap")

func homebound():
	await t.wait_until(func():return j.rev()==5 and r.dock==1 and c.active(),"pending after swap")
	if not j.sheet().live or r.running or c.seats!=[-1,-1] or j.mail() or c.sheet().at!=1 or j.sheet().ticket!=TICKET or g.book.data.cash:
		return t.fail("unsafe restored passenger, freight or ledger")
	await board()
	await ring()
	await t.wait_until(func():return j.postal() and j.mail()!=null,"manifest reissued")
	if t.host:
		if not c.strap(56): return t.fail("mail left its cradle")
		h.latch(56,63)
		h.publish()
		await t.create_timer(1.).timeout
		approach()
	await t.wait_until(func():return j.rev()==6 and g.book.data.cash==235 and not j.mail(),"mail wage")
	if t.host: j.finish()
	await flush(1)

func play(driver):
	t = driver
	g = t.g
	c = g.life.carriage
	r = g.life.rail
	j = g.life.journey
	h = g.life.haul
	await t.wait_until(func():return g.life.starlight and g.life.bound and g.hand_available(),"active 5.0 protocol")
	var last: bool = "--read-town" in t.args
	if t.swap: await homebound()
	elif not last: await outbound()
	if t.swap or last:
		await t.wait_until(func():return j.rev()==6 and g.book.data.rows.size()==1 and c.active(),"read through")
		if g.book.data.cash!=235 or int(g.book.data.rows[0][1])!=int(t.swap) or j.sheet().ticket!=TICKET or j.sheet().trips!=[1,0,0,1] or j.sheet().first<0 or j.sheet().live or r.running or r.dock or c.sheet().at or j.mail():
			return t.fail("changed traveller, receipt, stop or ticket after reopening")
	print("PASS starlight stored ",g.my," reversed ",t.swap," read ",last," v ",j.rev()," coins ",g.book.data.cash)
