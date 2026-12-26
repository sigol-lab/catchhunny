extends "res://tests/live_drive.gd"
## Continue the drive/rejoin exercise with the same pickup. Carry the
## sofa round the back and load it where we parked it, clear of the crates.
const PICKUP := Vector3.BACK*3.128
var completed := false
var earnings := 0
var loaded_sofa := false
var previous := -1

func approach(g,p: int,goal: Vector3,tol:=0.077) -> bool:
	var a: Vector3 = goal-g.players[p].position
	var d := Vector2(a.x,a.z)
	g.motion[p] = Vector2.ZERO if d.length()<tol else (d*2.2).limit_length(0.81)
	return d.length()<tol

func both(g,goal: Vector3,tol:=0.153) -> bool:
	for k in 2:
		var a: Vector3 = goal+Vector3.RIGHT*(2*k-1)*1.93-g.players[k].position
		if Vector2(a.x,a.z).length()>tol:
			return false
	return true

func van(g,point: Vector2,top: float) -> Vector2:
	var pos: Vector3 = g.truck.position
	var delta := point-Vector2(pos.x,pos.z)
	var heading := atan2(-delta.x,-delta.y)
	var error := wrapf(heading-g.truck.rotation.y,-PI,PI)
	return Vector2(clampf(-3.3*error,-1,1),-top*0.125).limit_length()

func step(g,p: int,dt: float,send: Callable) -> bool:
	if phase<23:
		return super.step(g,p,dt,send)
	g.motion[p] = Vector2.ZERO
	var s := p*2-1
	var truck: Vector3 = g.truck.position
	var side := Vector3.RIGHT*s*1.93
	var bed: Vector3 = g.truck.to_global(Vector3(0,0,1.08))
	if phase!=previous or int(age)!=int(age+dt) and int(age)%4==3:
		print("delivery ",phase," ",report(g,p)," cargo ",g.sofa.position," grip ",g.carried," straps ",g.belted," paid ",g.book.data.cash)
		previous = phase
	age += dt
	if age>33:
		print("FAIL delivery phase ",phase," ",report(g,p))
		g.get_tree().quit(1)
		return false
	if g.job==41:
		if not completed or not loaded_sofa or g.site.ticket>=0 or g.street_plot or g.book.data.cash!=earnings or g.book.data.rows.size()!=1 or g.players[p].position.distance_to(Vector3(234,0,-23))>6:
			print("FAIL payment or return ",report(g,p))
			g.get_tree().quit(1)
		else:
			print("PASS 2PC from Bori through handoff, sofa, single payment and town exit")
			advance(16)
		return false
	match phase:
		23:
			if age>0.82 and approach(g,p,side+PICKUP):
				advance(28)
		28:
			# The predicted foot position can be revised while waiting for
			# the other player to park. Keep steering to the same mark.
			if approach(g,p,side+PICKUP) and both(g,PICKUP) and not g.seat[0]:
				send.call("grab")
				advance(29)
		29:
			# One hand can already be latched on the host when the remote
			# correction arrives. Re-align without toggling that grip.
			if g.carried!=[-1,1]:
				approach(g,p,side+PICKUP)
			elif g.sofa.position.y>1.595:
				advance(25)
		25:
			var goal := Vector3.BACK*(truck.z+4.332)
			if approach(g,p,goal+side) and both(g,goal):
				advance(30)
		30:
			var goal := Vector3(bed.x,0,truck.z+4.332)
			if approach(g,p,goal+side) and both(g,goal):
				advance(31)
		31:
			if approach(g,p,bed+side) and both(g,bed):
				advance(32)
		32:
			if age>0.48+p*0.097:
				send.call("grab")
				advance(33)
		33:
			if g.belted and (p==0 or g.seat[0]):
				loaded_sofa = true
				send.call("ride")
				advance(34)
		34:
			if g.seat[0] and g.seat[1]:
				advance(35)
		35:
			if g.parked:
				send.call("ride")
				advance(36)
			elif p==0:
				var gap := truck.z+21
				if gap>maxf(0.124,g.speed*g.speed/24.0+0.093):
					g.motion[p] = van(g,Vector2(0,truck.z-6.2),4.9 if gap>3.8 else 2.51)
		36:
			if not g.belted and not g.seat[p] and age>0.543:
				send.call("grab")
				advance(37)
		37:
			if g.carried==[-1,1] and g.sofa.position.y>1.579:
				advance(38)
		38:
			if approach(g,p,g.RUG+side) and both(g,g.RUG):
				advance(39)
		39:
			if age>0.44:
				send.call("grab")
				advance(40)
		40:
			if g.finished and g.book.data.cash==g.Atlas.payment(0,g.elapsed):
				earnings = g.book.data.cash
				completed = true
				advance(41)
		41:
			approach(g,p,side+Vector3.BACK*27.5)
	return false
