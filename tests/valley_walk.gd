extends "res://tests/road.gd"
## End-to-end street hand-carry. After the starting spawn every metre
## comes from the normal movement vector, motor, gravity and collisions.
const F = preload("res://valley/finds.gd")
const Y = F.Yard
var f
var h
var steps := 0
var length := 0.

func go(path: Array,kg:=true) -> bool:
	for dest in path:
		var fresh: Vector2 = f.here(0)
		var old := fresh
		for i in 4500:
			var dx: Vector2 = dest-old
			if dx.length()<.29: break
			await physics_frame
			g.motion[0] = dx.limit_length(1.)
			g.sprinting[0] = dx.length()>1.05
			g.simulate(DT)
			steps += 1
			var next: Vector2 = f.here(0)
			if (kg and h.grip[0]!=1) or (i%90==89 and next.distance_to(fresh)<.42) or i>=4499:
				check(false,"walk stalled %s towards %s after %d, grip %s, cargo %s"%[next,dest,steps,h.grip,f.pos(1)])
				return false
			if i%90==89: fresh = next
			length += next.distance_to(old)
			old = next
	g.motion[0] = Vector2.ZERO
	g.sprinting[0] = false
	await frames(8)
	return true

func start():
	await town()
	f = g.life.finds
	h = g.life.haul
	place(0,F.flat(F.spawn(1))+Vector2(0,-1.32))
	await frames(41)
	check(h.locate(0)==1,"gramophone within reach")
	click()
	await frames(21)
	check(h.grip[0]==1,"grab via LMB")
	if errors: return await end("")
	if not await go([Vector2(-44,-150),Vector2(-44,-137),Vector2(-84,-137),Vector2(-84,-106),Vector2(-124,-106),Vector2(-124,-12),Vector2(-84,-12),Y.SHOP+Vector2(0,1.21)]): return await end("")
	click()
	await frames(96)
	check(f.active_pad()==1 and not h.body(1),"stable drop handover %s"%f.pos(1))
	if errors: return await end("")
	if not await go([Y.SHOP+Vector2(2.33,1.65)],false): return await end("")
	for j in [4,3,1,0]:
		var spot = Y.SHOP+Y.TOOLS[j]+(Vector2.DOWN if j>=2 else Vector2.RIGHT)*1.31
		if not await go([spot],false): return await end("")
		check(f.interaction(0)==j,"tool within reach %d"%j)
		if j==3: key(KEY_Q)
		click()
		await frames(22)
		check(f.sheet().rows[1][F.BITS]&(1<<j)!=0,"tool activated %d"%j)
	check(f.sheet().rows[1][F.PLACE]==F.STOCK,"complete restoration")
	if not await go([Y.SHOP+Vector2(-3,3.7),Y.SHOP+Vector2(4.2,3.64)],false): return await end("")
	click()
	await frames(14)
	check(g.life.journal.visible,"talk to keeper with LMB")
	var cash: int = g.book.data.cash
	f.request("offer/"+f.tag(1))
	f.request("sell/"+f.tag(1))
	await frames(3)
	check(g.book.data.cash==cash+896 and g.book.data.rows[0][3]==896,"sale after walk")
	await end("3.1 continuous %dm carry and workshop walk, %d street frames, 4 repairs, keeper, offer and sale"%[length,steps])
