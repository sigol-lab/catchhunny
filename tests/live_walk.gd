extends "res://tests/live_delivery.gd"
## A fresh two-process room. Talk to Bori, then obey the current local
## minimap step on each peer. No fixture positions or equipment dispatch.
const R = preload("res://village/addresses.gd")
var detours := 0
var delayed := 0.
var sidestep := 0.
var turn_dir := Vector2.ZERO
var forward := Vector2.ZERO
var tracked_at := Vector2.INF
var inside := false
var crossed := false
var guide_seen := false

func street_walk(g,p: int,s,dt: float):
	var actor: CharacterBody3D = g.players[p]
	var here: Vector2 = s.map_point(actor.position)
	if not inside:
		s.path.update(s,p)
		if s.path.route.size()<2 or not s.path.step.is_finite(): return
		guide_seen = true
		if here.distance_to(R.gate(0))<14.: inside = true
	var dest := R.gate(0)+Vector2((p*2-1)*1.19,-2.46)
	if not inside:
		dest = s.path.step
		if here.x>=54. and here.x<=70.:
			if absf(here.y+12.)<5.15: crossed = true
	if g.job==0 and here.distance_to(dest)<.32:
		g.sprinting[p] = false
		advance(6)
		return
	var delta := dest-here
	g.sprinting[p] = delta.length()>1.6
	g.motion[p] = (delta*2.75).limit_length()
	# Only steer around things actually blocking movement. A stopped
	# traffic car can otherwise yield to the player at the same crossing.
	if tracked_at.distance_to(here)>.4:
		tracked_at = here
		delayed = 0.
	else:
		delayed += dt
	if sidestep>0.:
		g.motion[p] = turn_dir if sidestep>.75 else forward
		g.sprinting[p] = true
		sidestep -= dt
		delayed = 0.
	elif delayed>.88:
		var wish := Vector3(delta.x,0,delta.y).normalized()
		var ahead := KinematicCollision3D.new()
		if actor.test_move(actor.global_transform.translated(Vector3.UP*.08),wish*.87,ahead,.001,true) and ahead.get_collider() is CharacterBody3D:
			var offset: Vector3 = actor.global_position-ahead.get_collider().global_position
			forward = delta.normalized()
			var tangent := forward.orthogonal()
			turn_dir = tangent if Vector2(offset.x,offset.z).dot(tangent)>=0. else -tangent
			sidestep = 1.21
			detours += 1

func step(g,p: int,dt: float,send: Callable) -> bool:
	if phase==16 or (phase<4 and not returning):
		return super.step(g,p,dt,send)
	age += dt
	g.motion[p] = Vector2.ZERO
	g.sprinting[p] = false
	var s = g.street()
	if age>(76. if phase==4 else 23.):
		print("FAIL walk ",report(g,p)," path ",s.path.route if s else []," jump ",inside," grip ",g.carried," sofa ",g.sofa.position," ticket ",s.ticket if s else -1," book ",g.book.data.cash)
		g.get_tree().quit(1)
		return false
	if phase==0:
		if age>.51 and g.job==0 and g.street_plot and s and s.ticket==0 and s.rigs.size()==10 and g.on_road(p):
			print("PASS 2PC rejoined outside partner's active lot ",s.map_point(g.players[p].position))
			advance(4)
		return false
	if phase==4:
		if not s or s.ticket!=0: return false
		if s.rigs.size()>10 or g.seat.has(true) or s.issued.has(true):
			print("FAIL walking party took out equipment")
			g.get_tree().quit(1)
			return false
		if p and not returning:
			if age<1.79: return false
			if g.job==0 and rejoin:
				if not crossed or not guide_seen or not g.on_road(p):
					print("FAIL no split outside ",report(g,p))
					g.get_tree().quit(1)
					return false
				print("PASS 2PC disconnect outside first worker's site ",s.map_point(g.players[p].position))
				advance(16)
				return false
		street_walk(g,p,s,dt)
		if int(age)!=int(age+dt) and int(age)%9==8:
			print("Walk ",p," ",s.map_point(g.players[p].position)," next ",s.path.step," turns ",detours)
		return false
	var side := Vector3.RIGHT*(2*p-1)*1.93
	match phase:
		6:
			if not g.street_plot or g.job!=0 or g.truck.visible or not guide_seen or (not returning and not crossed):
				print("FAIL walk handoff ",report(g,p)," visibility ",g.truck.visible," guide ",guide_seen," bridge ",crossed," returning ",returning)
				g.get_tree().quit(1)
				return false
			if approach(g,p,side+Vector3.BACK*3.128):
				print("PASS 2PC reached sofa ",p," detours ",detours," bridge ",crossed," returned ",returning)
				advance(7)
		7:
			# A partner who already picked up their side may have stepped
			# away from the starting mark under the spring load.
			if approach(g,p,side+Vector3.BACK*3.128) and (g.carried[1-p]!=0 or both(g,Vector3.BACK*3.128)):
				send.call("grab")
				advance(8)
		8:
			if g.carried==[-1,1] and g.sofa.position.y>1.58:
				advance(9)
		9:
			if approach(g,p,g.RUG+side) and both(g,g.RUG):
				advance(10)
		10:
			if age>.5:
				send.call("grab")
				advance(11)
		11:
			if g.finished and g.book.data.cash==g.Atlas.payment(0,g.elapsed) and g.book.data.rows.size()==1:
				earnings = g.book.data.cash
				advance(12)
		12:
			if g.job!=41:
				approach(g,p,side+Vector3.BACK*27.5)
			elif g.book.data.cash==earnings and g.book.data.rows.size()==1 and s.ticket<0 and not g.street_plot:
				print("PASS 2PC walked, carried without truck, paid once and exited town site ",earnings)
				advance(16)
	return false
