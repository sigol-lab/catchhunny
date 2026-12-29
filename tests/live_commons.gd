extends RefCounted
## The first process departs with an unfinished bakery, two prepared
## booths and a pending proposal. A replacement finishes the last physical
## delivery, opens the store and signs in the same real-time session.
const C = preload("res://valley/commons_plan.gd")
const SLOT := 41
var next_debug := 14.
var pose_seen := false
var delayed := .0
var after_pin := false

func prepare(g):
	var c = g.life.commons
	if not c.picked(0): return g.fail("no default site")
	var d: Dictionary = c.next_doc()
	d.plots[0] = c.choices[0]
	d.shops[0] = [127,2,1,1,1,0,0,3,0,1,1,0]
	d.shops[1] = [31,4,1,0,0,0,0,0,0,0,0,0]
	d.work = [1,1]
	d.party = [0,1,3,0,0,-1,0,-1]
	for j in 3: d.loads[j] = C.pose(C.original(1,c.choices[0],j),.0)
	c.entry(d,C.BUILT,0,0,2,2)
	if not c.save(0,d): return g.fail("bakery work order")
	c.ready()
	g.life.gather.request(g.life.gather.token("date",0,183))
	if not g.life.gather.pending[4] or not g.life.haul.body(SLOT): g.fail("pending date")

func step(g,dt: float) -> bool:
	var c = g.life.commons
	var f = g.life.gather
	var h = g.life.haul
	var guest: bool = g.my==1
	var d: Dictionary = c.book()
	var b: RigidBody3D = h.body(SLOT)
	var pin: Vector2
	if g.marker>42.:
		g.fail("commons timeout")
		return false
	if g.marker>next_debug:
		next_debug += 4.
		print("Field QA commons step ",g.step_id," actor ",g.my," positions ",c.where(0)," ",c.where(1)," visitor ",c.current," votes ",f.pending," blocks ",c.choices," work ",d.work," shops ",d.shops.slice(0,2)," party ",d.party," date ",d.date," holds ",h.grip," inventory ",h.units.keys()," cursor ",g.life.cursor," time ",g.calendar.seconds)
	if not c.picked(0) or d.plots[0]<0: return false
	pin = c.square(0).round()
	match g.step_id:
		0:
			if not b or d.work[0]!=1 or d.shops[1][0]!=31 or d.party[2]!=3: return false
			if f.pending[f.INVITED] or f.pending[f.CHOICE] or d.date[C.DATE] or h.body(SLOT-1):
				g.fail("stale consent or delivered item returned")
				return false
			if not guest:
				g.set_actor(0,c.square(0,C.BOOTHS[2]))
				g.set_actor(1,c.flat(b.position)+Vector2(.0,-1.147))
				g.mark(pin)
			else:
				if g.life.cursor[0]!=pin: return false
				var grab: String = h.local_action(1,"grab")
				if not grab.begins_with("up/41/"): return false
				h.request(grab)
				h.request(grab)
			g.step_id = 1
		1:
			if not b or h.grip[1]!=SLOT: return false
			pose_seen = true
			if guest:
				delayed += dt
				if delayed<.187: return false
				var drop: String = h.local_action(1,"grab")
				if not drop.begins_with("down/41/"): return false
				h.request(drop)
				h.request(drop)
			else:
				f.request(f.token("place",0,2))
				f.request(f.token("place",0,2))
			g.step_id = 2
		2:
			if not pose_seen or h.grip[1]>=0 or d.party[2]!=7: return false
			if not guest:
				if not b: return false
				b.transform = Transform3D(Basis(Vector3.UP,.34),c.door(1)*C.INLET+Vector3.UP*1.09)
				b.linear_velocity = Vector3(-.221,-.718,.163)
				b.angular_velocity = Vector3.ZERO
				b.sleeping = false
				g.set_actor(1,c.go(1,C.BOARD))
			g.step_id = 3
		3:
			if b or d.shops[1][0]!=63: return false
			if guest:
				var open0: String = c.local_action(1,"grab")
				if not open0.begins_with("finish/1/"): return false
				c.request(open0)
				c.request(open0)
			g.step_id = 4
		4:
			if d.shops[1][0]!=127 or d.work[0]>=0: return false
			if not guest:
				g.set_actor(1,c.go(0,C.STAND))
				g.calendar.restore((floori(g.calendar.seconds/39.)+1)*39.+12.)
				g.mark(pin+Vector2(1,0))
			else:
				if g.life.cursor[0]!=pin+Vector2(1,0): return false
				var order: String = c.local_action(1,"grab")
				if not order.begins_with("serve/0/"): return false
				c.request(order)
				c.request(order)
			g.step_id = 5
		5:
			if g.book.data.cash!=226 or d.shops[0][C.SERVED]!=1: return false
			if not guest:
				g.set_actor(0,c.square(0,C.CENTER+Vector3.LEFT*1.41))
				g.set_actor(1,c.square(0,C.CENTER+Vector3.RIGHT*1.41))
				f.request(f.token("sign"))
			else:
				if not f.at(1,0) or f.pending[1]!=1: return false
				var start: String = f.local_action(1,"grab")
				if not start.begins_with("sign/"): return false
				f.request(start)
				f.request(start)
			g.step_id = 6
		6:
			if d.party[C.HELD]!=1 or f.page.is_empty() or f.page.crowd.size()!=6: return false
			if guest:
				f.request(f.token("date",0,1))
			else:
				if f.pending[4]!=2: return false
				f.request(f.token("date",0,1))
			g.step_id = 7
		7:
			if d.date[0]!=1 or f.pending[4]!=0: return false
			f.request(f.token("wish",0,1+g.my))
			f.request(f.token("wish",0,1+g.my))
			g.step_id = 8
		8:
			if d.date[1]!=1 or f.page.is_empty() or not f.page.wish or f.page.crowd.size()!=6: return false
			if g.book.data.cash!=226 or d.date.slice(2,6)!=[1,1,2,1] or d.party[3]!=1 or d.shops[1][C.ACTORS]!=3 or h.body(SLOT):
				g.fail("stale or duplicated commerce")
				return false
			if not after_pin:
				g.mark(pin+Vector2(2.,0.))
				after_pin = true
			if g.life.cursor[1-g.my]!=pin+Vector2(2.,0.): return false
			print("Receipt 40 side ",g.my," held ",pose_seen," guest ",d.shops[1][2]," queue ",d.party," wishes ",d.date," served ",d.shops[0][5]," cash ",g.book.data.cash," frame ",g.live_frame().size())
			return true
	return false
