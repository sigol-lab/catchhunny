extends RefCounted
## A non-zero day with a fresh guest and packet loss. Recreate the initial
## placement at the NPC and walk the last metre into the shift. The guest
## must observe the right inventory AND subsequent physical movement.
const D = preload("res://village/directory.gd")
var delay := .0
var low := .0
var raised := .0
var saw_grip := false

func step(g,dt: float) -> bool:
	if g.marker>31.: g.fail("repeat "+str([g.job,g.packing_pattern,g.grabbing,low,raised,g.street_plot]))
	match g.step_id:
		0:
			if not g.my:
				g.calendar.restore(3*2400.+1320.)
				g.set_actor(0,g.street().flat(g.street().residents[D.resident(3)].position)+Vector2(0,1.52))
			g.step_id = 1
		1:
			delay += dt
			if not g.my and g.street().ticket<0 and delay>.2:
				g.decide(0,"take/3")
				if g.street().ticket!=3: g.fail("repeat booking")
				for p in 2: g.set_actor(p,g.street().flat(g.street().check_in())+Vector2(-.86+1.72*p,-.55))
			if g.job!=3 or not g.street_plot: return false
			if g.packing_pattern!=3 or g.moving_count()!=12 or g.origin_slot(9)!=8 or g.origin_slot(14)!=18: g.fail("stale rooms")
			delay = .0
			g.step_id = 2
		2:
			delay += dt
			for i in 20:
				var required := i in [0,1,4,5,6,9,13,14,15,16,17,18]
				if required!=g.loads[i].visible or required!=(g.bay[i]!=g.OMITTED): g.fail("wrong repeat slot "+str(i))
			low = g.loads[0].position.y
			if g.my==1:
				g.life.ask("pin/route/124/212")
			else:
				if g.life.cursor[1]!=Vector2(31,53) or delay<.4: return false
				var at: Vector3 = g.grip_world(0,-1)-g.loads[0].basis.x*.64
				g.players[0].position = Vector3(at.x,.04,at.z)
				g.players[0].velocity = Vector3.ZERO
			delay = .0
			g.step_id = 3
		3:
			delay += dt
			if not g.my and delay>.16 and not saw_grip and g.grabbing[0]<0: g.decide(0,"grab")
			if g.grabbing[0]==0:
				saw_grip = true
				raised = maxf(raised,g.loads[0].position.y-low)
			if not saw_grip or raised<.22: return false
			if g.my==1: g.life.ask("pin/route/132/212")
			else:
				if g.life.cursor[1]!=Vector2(33,53): return false
				g.decide(0,"grab")
			g.step_id = 4
		4:
			if g.grabbing[0]!=-1: return false
			if g.job!=3 or g.packing_pattern!=3 or g.finished or g.work_done or g.book.data.cash!=130: g.fail("state lost on release")
			print("Receipt 50move role ",g.my," day 4 pattern 3, 12 active, sofa rose ",raised)
			return true
	return false
