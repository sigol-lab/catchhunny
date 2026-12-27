extends RefCounted
## After a real disconnect and retake, drive the normal replay channel.
## Setup positions actors on the boat and then at distant beaches. Both
## halves must see the same arrival and settle two simultaneous pickups.
const I = preload("res://village/islet.gd")
const DECK := Vector2(770.,I.SEA)
const BEACH := Vector2(920.,I.SEA)
const OFFSET := Vector2(2.75,1.5)
const FLAGS := 1+(1<<6)+(1<<11)
var retried := false
var max_slip := .0
var total := 0

func step(g,_dt: float) -> bool:
	var v = g.life.voyage
	var f = v.ferry
	if g.marker>37.:
		print("Actual ",f.pack()," ",v.flags()," ",v.day.serial," ",f.lead(0)," ",f.lead(1)," ",max_slip," ",total)
		g.fail("sailing timeout")
	if f.moving and f.clock>2. and f.clock<16.:
		if f.manifest!=3 or f.id!=1: g.fail("rider manifest")
		if not retried:
			g.life.ask("isle/sail/0")
			g.life.ask("isle/call/1")
			retried = true
		var delta := absf(f.lead(g.my).x-f.x-(OFFSET.x if g.my else 0.))
		max_slip = maxf(max_slip,delta)
		total += 1
	match g.step_id:
		0:
			if g.marker<1.1: return false
			if not g.my:
				g.set_actor(0,DECK)
				g.set_actor(1,DECK+OFFSET)
				g.mark(DECK)
			else:
				if g.life.cursor[0]!=DECK or f.choice(1)!="sail": return false
				if not g.life.intercept("grab") or not g.life.intercept("grab"): g.fail("double launch")
			g.step_id = 1
		1:
			if f.moving or f.dock!=1 or v.flags()!=1: return false
			if f.id!=2 or not retried or total<40 or g.book.data.cash!=130: g.fail("crossing")
			if f.lead(0).distance_to(BEACH)>.61 or f.lead(1).distance_to(BEACH+OFFSET)>.61: return false
			print("Crossing samples ",total," deck offset peak ",max_slip," role ",g.my)
			if max_slip>.27: g.fail("lost deck")
			if g.my: g.mark(BEACH)
			g.step_id = 2
		2:
			if not g.my:
				if g.life.cursor[1]!=BEACH: return false
				g.set_actor(0,I.SHELLS[0])
				g.set_actor(1,I.SHELLS[5])
				g.mark(I.SHELLS[0])
			else:
				if g.life.cursor[0]!=I.SHELLS[0] or v.day.choose(1)!=15: return false
				g.mark(I.SHELLS[5])
				if not g.life.intercept("grab") or not g.life.intercept("grab"): g.fail("guest shell")
				g.life.ask("isle/shore/12/0")
			g.step_id = 3
		3:
			if not g.my:
				if g.life.cursor[1]!=I.SHELLS[5]: return false
				if not g.life.intercept("grab"): g.fail("host shell")
				g.life.ask("isle/shore/11/0")
			g.step_id = 4
		4:
			if v.day.shell_count()!=2 or int(v.day.serial[0])!=2: return false
			if v.flags()!=FLAGS or g.book.data.cash!=130: g.fail("lost remote pickup or false credit")
			return true
	return false
