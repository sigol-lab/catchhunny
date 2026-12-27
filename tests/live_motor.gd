extends RefCounted
const B = preload("res://village/motor_book.gd")
const IN := Vector2(-110,106)
const NEGOTIATE := Vector2(-108,109)
const OUT := Vector2(-104,107)

func prepare(g):
	g.set_actor(0,B.Fleet.ENTRY)
	g.life.ask("tune/set/1/0/4/2")
	if g.life.tuning.rev()!=1: g.fail("prepare engine")

func step(g,_dt: float) -> bool:
	var t = g.life.tuning
	var shop = g.life.workshop
	var s = g.street()
	if g.marker>29.:
		print("motors ",shop.pack()," ",shop.row()," ",t.spec(1)," ",t.here(1)," ",s.rigs[9].tuning.spec)
		g.fail("motor time")
		return false
	if g.my==0:
		match g.step_id:
			0:
				if g.marker<.55: return false
				g.set_actor(0,B.Fleet.ENTRY+Vector2.LEFT*1.1)
				g.set_actor(1,B.Fleet.ENTRY+Vector2.RIGHT*.61)
				g.mark(IN)
				g.step_id = 1
			1:
				if t.rev()<2 or shop.lot<0: return false
				if t.rev()!=2 or t.spec(1)[11]!="둘이 71" or t.spec(1)[4]!=2 or shop.lot!=0: g.fail("repeated plate")
				g.life.ask("shop/bid/1/0")
				g.life.ask("tune/set/1/1/3/2")
				g.life.ask("tune/set/1/2/1/1")
				if shop.lot!=0 or t.rev()!=3 or t.spec(1)[3]!=0: g.fail("stale buyer")
				g.mark(NEGOTIATE)
				g.step_id = 2
			2:
				if shop.epoch<4 or g.life.cursor[1]!=OUT: return false
				if shop.bid!=B.reserve(0) or shop.waiting or not shop.row().is_empty() or g.book.data.cash!=130: g.fail("reserve")
				g.life.ask("shop/leave/0/4")
				g.mark(OUT)
				g.step_id = 3
			3: return shop.lot<0
	else:
		match g.step_id:
			0:
				if g.life.cursor[0]!=IN or not shop.by_desk(1) or t.rev()!=1: return false
				if t.spec(1)[4]!=2 or s.rigs[9].tuning.spec[4]!=2: g.fail("engine lost on rejoin")
				t.edit("둘이 71",1,1)
				t.edit("따치",1,1)
				g.life.ask("shop/bid/0/0")
				g.life.ask("shop/bid/0/0")
				g.step_id = 1
			1:
				if g.life.cursor[0]!=NEGOTIATE or shop.epoch!=2 or t.rev()!=3: return false
				if shop.bid!=B.opening(0)+5 or t.spec(1)[11]!="둘이 71" or t.spec(1)[1]!=1 or s.rigs[9].tuning.spec!=t.spec(1): g.fail("guest trim")
				g.life.ask("shop/bid/0/2")
				g.life.ask("shop/bid/0/2")
				g.step_id = 2
			2:
				if shop.epoch!=4: return false
				g.life.ask("shop/buy/0/4")
				g.mark(OUT)
				g.step_id = 3
			3:
				if g.life.cursor[0]!=OUT or shop.lot>=0: return false
				if g.book.data.cash!=130 or g.book.data.rows.size()!=1 or t.spec(1)[4]!=2: g.fail("wrong buyer")
				return true
	return false
