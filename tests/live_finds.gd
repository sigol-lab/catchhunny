extends RefCounted
const F = preload("res://valley/finds.gd")
const SITE := F.Yard.SHOP
const OWNER := SITE+F.Yard.OWNER
const DOOR := Vector2(-85,-43)
const HAMMER := Vector2(-87,-48)
const HIGH := Vector2(-89,-48)
const DESK := Vector2(-91,-48)
var sent := 0
var tool := 0
var held := 0.
var seen := false
var price := 0

func prepare(g):
	var f = g.life.finds
	# A previously parked piece will be streamed to the returning player.
	var d = f.initial()
	d.seen = 1<<1
	d.rows[1][F.X] = int(SITE.x*100)
	d.rows[1][F.Z] = int((SITE.y+3.2)*100)
	if not f.save(0,d): g.fail("unable to record parked freight")

func step(g,dt: float) -> bool:
	var h = g.life.haul
	var f = g.life.finds
	var owner: bool = g.my==0
	if g.marker>53.:
		print("freight ",h.pack()," row ",f.sheet().rows[1]," tool ",tool," near ",f.here(1)," tokens ",g.life.cursor," action ",f.interaction(1)," order ",sent," ready ",g.life.extended)
		g.fail("salvage")
		return false
	match g.step_id:
		0:
			if g.marker<.4 or f.rev()<=0: return false
			if owner:
				g.set_actor(0,OWNER+Vector2(.93,.29))
				g.set_actor(1,SITE+Vector2(-.36,1.22))
				g.mark(DOOR)
			else:
				if g.life.cursor[0]!=DOOR or h.locate(1)!=1: return false
				if not h.body(1).freeze or h.body(1).mass!=26.: g.fail("guest simulation")
				var up = h.local_action(1,"grab")
				h.request(up)
				h.request(up)
			g.step_id = 1
		1:
			if h.grip[1]!=1: return false
			held += dt
			if held<.42: return false
			if not owner:
				if h.body(1).position.y<.69: return false
				h.request(h.local_action(1,"grab"))
			g.step_id = 2
		2:
			if f.active_pad()!=1: return false
			if h.busy(1) or h.body(1): return false
			if owner:
				tool = 0
				g.set_actor(1,SITE+F.Yard.TOOLS[tool]+Vector2.RIGHT)
				g.mark(HAMMER)
			g.step_id = 3
		3:
			var bits: int = f.sheet().rows[1][F.BITS]
			if bits==27:
				if owner:
					g.set_actor(1,OWNER+Vector2(-.63,.93))
					g.mark(DESK)
				g.step_id = 4
				return false
			if bits!=sent:
				sent = bits
				tool = 1 if bits==1 else (3 if bits==3 else 4)
				if owner: g.set_actor(1,SITE+F.Yard.TOOLS[tool]+Vector2(.1,1.13))
				seen = false
			if not owner and not seen and f.interaction(1)==tool:
				var key = f.local_action(1,"grab")
				if key.begins_with("polish/"):
					f.request(key)
					f.request(key)
					seen = true
		4:
			if not owner:
				if g.life.cursor[0]!=DESK or not f.trade_near(1): return false
				f.request("offer/"+f.tag(1))
				f.request("offer/"+f.tag(1))
			g.step_id = 5
		5:
			if f.sheet().rows[1][F.ASK]!=1: return false
			if owner:
				f.request("auction/"+f.tag(1))
				f.request("sell/"+f.tag(1))
				g.mark(HIGH)
			g.step_id = 6
		6:
			if f.sale!=-1 or f.sheet().rows[1][F.ASK]<4: return false
			price = f.price(1)
			if not owner:
				f.request("sell/"+f.tag(1))
				f.request("sell/"+f.tag(1))
			g.step_id = 7
		7:
			if f.sheet().rows[1][F.PLACE]!=F.SOLD or g.book.data.cash!=130+price: return false
			if owner:
				if g.book.data.rows.size()!=2 or g.book.data.rows[0][1]!=1: g.fail("duplicate credit")
				f.request("sell/"+f.tag(1))
			print("Receipt 31 side ",g.my," price ",price," tally ",g.book.data.cash," grip ticks ",held)
			return true
	return false
