extends RefCounted
const Aid = preload("res://valley/rescue.gd")
var restored := false
var peak := 0.
var through := 0

func lay(g,i: int):
	var r = g.life.rescue
	var b = g.life.haul.body(Aid.FIRST+i)
	if not b: return g.fail("absent panel")
	b.position = Aid.point(r.center+Aid.A.TARGETS[7][(i+2)%3],.667)
	b.linear_velocity = Vector3.ZERO
	b.angular_velocity = Vector3.ZERO
	b.sleeping = false

func prepare(g):
	var r = g.life.rescue
	if not r.start_call(0,7): return g.fail("start bridge")
	g.set_actor(0,r.center+Vector2(-6.,.18))
	r.refresh()
	lay(g,0)
	if not r.resolve(0,0): g.fail("preliminary panel")

func step(g,_dt: float) -> bool:
	var r = g.life.rescue
	var h = g.life.haul
	var d = r.book()
	if g.marker>24.:
		print("Field QA crossing ",r.here(1)," ",r.crossed," ",d," ",g.players[1].position," ",peak," ",through)
		g.fail("crossing timer")
		return false
	match g.step_id:
		0:
			if g.marker<.62 or d.bits!=1 or r.current!=7: return false
			if g.my==0:
				g.set_actor(0,r.center+Vector2(2.,-7.41))
				g.set_actor(1,r.center+Vector2(-6.618,.08))
			restored = true
			g.step_id = 1
		1:
			if not r.bridge or not h.body(20) or not h.body(21) or not r.near(1,r.center,9.): return false
			if g.my==1: g.mark(r.center+Vector2(2.,2.))
			elif g.life.cursor[1]==r.center+Vector2(2.,2.):
				lay(g,2)
				lay(g,1)
			else: return false
			g.step_id = 2
		2:
			if d.bits!=7 or r.level(r.center)<.42 or h.body(20) or h.body(21): return false
			if g.book.data.cash!=130: g.fail("early pay")
			g.step_id = 3
		3:
			if d.id>=0:
				var x: float = r.here(1).x-r.center.x
				if absf(x)<1.85:
					through += 1
					peak = maxf(peak,r.where(1).y)
				if g.my==1: g.motion[1] = Vector2.RIGHT if x<5.45 and d.bits==7 else Vector2.ZERO
				return false
			g.motion[g.my] = Vector2.ZERO
			if g.book.data.cash!=940 or r.bridge: return false
			if d.won!=1 or not restored or through<4 or peak<.33:
				g.fail("missed crossing "+str([through,peak,d]))
				return false
			print("Receipt 35 side ",g.my," partial ",restored," span ticks ",through," elevation ",peak," cash ",g.book.data.cash)
			return true
	return false
