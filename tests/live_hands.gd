extends RefCounted
const Team = preload("res://valley/teamwork.gd")
const Field = Team.T
var held := false
var steps := 0
var received := false
var carried := false

func step(g,dt: float) -> bool:
	var h = g.life.haul
	var ctrl = g.life.team
	var c: Vector2 = Field.FIELD
	var guest: bool = g.my==1
	if ctrl.mode[1]==Team.READY: received = true
	var go := c+Vector2(2.,1.)
	if g.marker>34.:
		print("Field QA grip ",h.pack()," pose ",g.playtime.kind," response ",ctrl.pack()," work ",[held,g.life.cursor,steps])
		g.fail("catch deadline")
		return false
	match g.step_id:
		0:
			if not guest:
				g.set_actor(0,c+Vector2(-4.73,3.48))
				g.set_actor(1,c+Vector2(-4.873,8.012))
				g.players[0].rotation.y = 0.
				g.players[1].rotation.y = PI
				g.mark(go)
			g.step_id = 1
		1:
			if not h.body(25) or g.life.cursor[0]!=go or not ctrl.near(1,c,10.): return false
			if guest:
				var offer: String = ctrl.token(1,"offer",0,ctrl.ages[1])
				ctrl.request(offer)
				ctrl.request(offer)
			else:
				if not g.life.intercept("grab"): g.fail("pickup")
			g.step_id = 2
		2:
			if h.grip[0]==25: held = true
			if not guest:
				if not held or not received or h.body(25).position.y<.96: return false
				if not g.life.intercept("punch"): g.fail("throw")
			elif not held: return false
			g.step_id = 3
		3:
			if h.grip[1]!=25 or not h.left[1] or ctrl.caught[1]!=1: return false
			if guest:
				var down: String = h.local_action(1,"offhand")
				if not down.begins_with("down"): g.fail("open")
				h.request(down)
				h.request(down)
			g.step_id = 4
		4:
			if h.busy(0) or h.busy(1): return false
			if not guest:
				g.set_actor(0,c+Vector2(.364,.26))
				g.set_actor(1,c+Vector2(-.923,.21))
				g.mark(go+Vector2(1.,2.))
			else:
				if g.life.cursor[0]!=go+Vector2(1.,2.) or ctrl.where(1).distance_to(ctrl.where(0))>2.: return false
				g.request("pose/31")
			g.step_id = 5
		5:
			# Leave the play action only after the guest has seen a full
			# trip. The acknowledgement can arrive after the actual jump.
			if g.playtime.passenger(0) and g.playtime.kind[1]==31:
				steps += 1
				if guest: g.motion[1] = Vector2.RIGHT
				var x: float = ctrl.here(1).x-c.x
				if x>1. and not carried:
					carried = true
					if guest:
						g.motion[1] = Vector2.ZERO
						g.life.ask("pin/route/36/80")
				if guest and carried: g.motion[1] = Vector2.ZERO
			if g.life.cursor[1]==Vector2(9,20) and carried:
				if not guest: g.request("jump")
				g.step_id = 6
		6:
			if g.playtime.kind[0] or g.playtime.kind[1]: return false
			if not held or not carried or steps<9 or not received or g.book.data.cash!=130:
				g.fail("handoff history")
				return false
			print("Receipt 36 side ",g.my," first and second ",held," catches ",ctrl.caught[1]," shoulder ticks ",steps," cash ",g.book.data.cash)
			return true
	return false
