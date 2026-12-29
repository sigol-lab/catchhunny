extends RefCounted
## The quest's own winch is deliberately unused. A guest ties their ordinary
## rope to a washed-up sign, reels it with Q and clears their own rigging.
const K = preload("res://village/gear_art.gd")
const A := Vector2(724.,-184.)
var wait := .0
var anchor := Vector3.ZERO
var moved := .0
var turns := 0
var focus := false

func step(g,dt: float) -> bool:
	var b = g.life.barge
	var kit = g.life.rigging
	var guest: bool = g.my==1
	wait += dt
	if g.marker>43.:
		g.fail("cord "+str([b.job(),kit.picked,kit.joints,kit.ropes.keys(),turns,moved,g.life.cursor]))
		return false
	match g.step_id:
		0:
			if not guest:
				g.set_actor(0,b.office(0)+Vector2(0,-1.15))
				g.players[0].position.y = .69
				b.request("order/0/0")
			g.step_id = 1
		1:
			if b.job()!=0 or not b.object(): return false
			if not guest:
				var q: RigidBody3D = b.object()
				q.position = b.world(A,b.GOODS[0][1].y*.5+.18)
				q.linear_velocity = Vector3.ZERO
				q.force_update_transform()
				g.set_actor(1,A+Vector2(1.78,0))
				g.life.haul.publish()
			g.step_id = 2
		2:
			if guest:
				if not b.object() or b.here(1).distance_to(A)>2.3: return false
				kit.choose(K.CORD)
				if kit.select_target(1,K.CORD,0)!=254: return false
				var tagged: String = preload("res://village/cargo_call.gd").token(g.life.haul,54,-1)
				g.life.ask("call/0"+tagged)
				var token: String = kit.local_action(1,"grab")
				for i in 2: g.life.ask(kit.code+"/"+token)
			g.step_id = 3
		3:
			if kit.picked[1]!=[0,254,-1]: return false
			var radio = g.life.radio
			if not radio.active(1): return false
			var call0: Dictionary = radio.calls[1]
			if call0.get("item")!=54 or call0.get("end")!=-1 or radio.focus_unit(call0)!=b.object(): g.fail("river contact"); return false
			focus = true
			if not guest: g.set_actor(1,A+Vector2(5.4,0))
			g.step_id = 4
		4:
			if guest:
				if b.here(1).distance_to(A)<5. or kit.select_target(1,K.CORD,0)>=0: return false
				g.life.ask(kit.code+"/"+kit.local_action(1,"grab"))
			g.step_id = 5
		5:
			if not kit.tied(0,254) or kit.ropes.is_empty(): return false
			if kit.joints.size()!=1 or kit.joints[0][3]!=291: g.fail("wrong line")
			anchor = b.object().position
			wait = .0
			g.step_id = 6
		6:
			if not b.object(): g.fail("lost sign"); return false
			moved = maxf(moved,b.object().position.x-anchor.x)
			if guest and turns<4 and wait>.41:
				g.life.ask(kit.code+"/"+kit.local_action(1,"strap"))
				wait = .0
				turns += 1
			if moved<.32 or guest and (turns<4 or wait<1.4): return false
			if guest: kit.collect_mine()
			g.step_id = 7
		7:
			if not kit.joints.is_empty() or not kit.ropes.is_empty(): return false
			if not focus or b.job()!=0 or not b.object() or g.book.data.cash!=130 or b.line!=-1: g.fail("automatic credit or missing freight")
			print("Receipt 50line role ",g.my," matched end ",focus," ordinary cord, sign moved ",moved)
			return true
	return false
