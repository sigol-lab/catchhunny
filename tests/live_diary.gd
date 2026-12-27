extends RefCounted
## Used only with a localhost invitation. The private six slots must never
## arrive through a payload. Only the look the player confirms may arrive.
const O = preload("res://home/outfit.gd")
const U = preload("res://home/uniforms.gd")
const CHECK := Vector2(21,31)
const ACK := Vector2(24,32)
const CONFIRM := Vector2(26,35)

func prepare(g):
	g.life.ask("diary/gift/0")
	g.life.ask("diary/gift/0")
	g.request("punch")
	if g.life.diary.current.g!=1 or g.life.diary.current.n[0]!=1: g.fail("host initial stats")

func step(g,_dt: float) -> bool:
	var d = g.life.diary
	if g.marker>22.:
		print(d.journal()," ",g.outfits.worn)
		g.fail("diary timeout")
	var a: Array = U.PAIRS[1][0]+[7]
	var b: Array = U.PAIRS[1][1]+[2]
	if g.my==0:
		match g.step_id:
			0:
				if g.marker<1.: return false
				if g.life.state().diary.n[0]!=1 or d.current.f[4]!=1: g.fail("guest left before diary flushed")
				g.set_actor(0,CHECK-Vector2.RIGHT*4)
				g.set_actor(1,CHECK)
				g.calendar.restore(6*2400.+94.)
				g.outfits.store(g,3,O.SETS[0])
				g.outfits.equip(g,0,a)
				g.mark(CHECK)
				g.step_id = 1
			1:
				if d.current.g!=3 or d.current.n[0]!=2 or g.outfits.worn!=[a,b]: return false
				if g.outfits.slots[3]!=O.SETS[0] or g.life.state().has("closet"): g.fail("host private closet")
				if g.marker<2.42: return false
				d.flush()
				g.mark(ACK)
				g.step_id = 2
			2:
				if g.life.cursor[1]!=CONFIRM: return false
				if d.pending or g.book.data.cash!=130 or g.life.state().diary.n[0]!=2: g.fail("duplicate payment/punch")
				g.mark(CONFIRM)
				g.step_id = 3
			3: return g.marker>6.5
	else:
		match g.step_id:
			0:
				if g.life.cursor[0]!=CHECK or g.outfits.worn[0]!=a: return false
				if d.journal().g!=1 or d.journal().n[0]!=1 or g.outfits.slots!=g.outfits.BLANK: g.fail("missing rejoin log or data leak")
				g.outfits.store(g,3,O.SETS[2])
				g.outfits.equip(g,1,b)
				g.request("punch")
				g.request("punch")
				g.life.ask("diary/gift/1")
				g.life.ask("diary/gift/1")
				g.life.ask("diary/gift/5")
				g.step_id = 1
			1:
				if g.life.cursor[0]!=ACK or d.journal().n[0]!=2: return false
				if d.journal().g!=3 or d.journal().f[4]!=1 or g.outfits.slots[3]!=O.SETS[2]: g.fail("bad remote data")
				g.mark(CONFIRM)
				g.step_id = 2
			2: return g.life.cursor[0]==CONFIRM
	return false
