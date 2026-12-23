extends "res://tests/live_village.gd"
## A full trip with ordinary controls. Never sets a position, vote, car, grip,
## work counter, wallet balance or transmission directly.
var way := 0
var drove := 0.0
var progress_at := 0.
var watched := 0.
var loaded := false
var initial := Vector3.ZERO

func goto(g,x: float,z: float,tolerance:=0.275) -> bool:
	return walk(g,x-g.visit.centre.x,z-g.visit.centre.z,tolerance)

func go(g,car,target: Vector2,limit: float):
	var d: Vector2 = target-Vector2(car.position.x,car.position.z)
	var heading := atan2(-d.x,-d.y)
	var error := wrapf(heading-car.rotation.y,-PI,PI)
	var turn_input := clampf(-error*2.75,-1.0,1.0)
	var top := minf(limit,4.6) if absf(error)>0.77 else limit
	var throttle := clampf((top-car.speed)*0.54+0.437,0.0,1)
	g.motion[g.my] = Vector2(turn_input,-throttle).limit_length(1.0)

func drive(g,car):
	var pos: Vector3 = car.position
	if way==0:
		go(g,car,Vector2(29.109,-10),4.21)
		if pos.z< -7.671:
			way += 1
	elif way==1:
		go(g,car,Vector2(37.9,-12.37),4.53)
		if pos.x>34.3:
			way += 1
	elif way==2:
		go(g,car,Vector2(minf(225,pos.x+7.62),-12),14 if pos.x<199 else 5.31)
		if pos.x>224.762:
			way += 1
	elif way==3:
		go(g,car,Vector2(229.58,-20.14),4.724)
		if pos.z< -17:
			way += 1
	elif way==4:
		go(g,car,Vector2(229.365,-31.02),4.52 if pos.z> -26 else 2.78)
		if pos.z< -28.728:
			way += 1

func report(g,p: int):
	var msg: String = " side "+str(p)+" phase "+str(phase)+" node "+str(way)+" at "+str(g.players[p].position)+" t "+str(age).left(5)
	if g.job==41:
		var s = g.street()
		msg += " ticket "+str(s.ticket)+" carry "+str(s.hand)+" cases "+str(s.state.slice(5))+" boarded "+str(g.seat)
		if s.rigs.size()>10:
			var car = s.rigs[10]
			msg += " car "+str(car.position)+" facing "+str(car.rotation.y)+" speed "+str(car.speed)+" dist "+str(s.amount[5])
	else:
		msg += " field "+str(g.job)+" origin "+str(g.visit.centre)+" truck "+str(g.truck.position)
	return msg

func step(g,p: int,dt: float,send: Callable) -> bool:
	age += dt
	if phase==16:
		return age>1.43-0.713*p
	g.motion[p] = Vector2.ZERO
	if phase==0 and g.job==41 and age<0.351:
		initial = g.players[p].position
	# The physical drive can now include a queue on the bridge. In return
	# for variable travel time, detect a stuck cab much earlier than 31 s.
	if phase==14 and g.street():
		var metres: float = g.street().amount[g.street().FIRST_KIT]
		if metres>watched+1.:
			watched = metres
			progress_at = age
	if age>(52. if phase==14 else 31.) or (phase==14 and age-progress_at>14.):
		print("FAIL timeout",report(g,p))
		g.get_tree().quit(1)
		return false
	var s = g.street()
	if phase==0:
		if returning:
			if g.job==0 and g.street_plot and g.parked_town and g.parked_town.ticket==0 and age>0.3:
				if not g.truck.visible or g.parked_town.rigs.size()<11 or g.parked_town.rigs[10].visible:
					print("FAIL rejoin missing or doubled truck")
					g.get_tree().quit(1)
				send.call("pose/1")
				print("PASS 2PC guest joined active street at the same gate")
				advance(23)
			return false
		if g.job==41 and age>0.64:
			advance(1)
		return false
	if phase>=1 and phase<=15 and g.job!=41:
		print("FAIL early jump",report(g,p))
		g.get_tree().quit(1)
		return false
	match phase:
		1:
			if p==0:
				if goto(g,1.44,3.574):
					click(g)
					advance(2)
			elif g.dialogue.from_partner and g.dialogue.job==0:
				g.dialogue.accept()
				advance(3)
		2:
			if g.board.visible and g.dialogue.friend==0:
				for k in 4:
					if g.dialogue.job!=0:
						g.dialogue.cycle()
				g.dialogue.accept()
				advance(3)
		3:
			if s.ticket==0 and not g.board.visible:
				if initial.distance_to(g.players[p].position)>6:
					print("FAIL moved on acceptance")
					g.get_tree().quit(1)
				advance(4)
		4:
			if goto(g,4.2 if p==0 else -0.15,11.18+p*1.25):
				advance(5)
		5:
			if goto(g,25.55 if p==0 else 23.83,11.4+p*1.24):
				advance(6)
		6:
			if goto(g,25.55 if p==0 else 23.83,6.86 if p==0 else 4.337):
				advance(7)
		7:
			if p==0:
				if goto(g,34,7.24,0.187):
					click(g)
					advance(8)
			elif s.rigs.size()==11:
				advance(9)
		8:
			if s.rigs.size()==11:
				advance(9)
		9:
			if p==1:
				if goto(g,32.858,4.089):
					click(g)
					advance(10)
			elif goto(g,26.65,6.31):
				advance(11)
		10:
			if s.hand[p]==5 and goto(g,31.614,3.568):
				advance(11)
		11:
			if p==0:
				if goto(g,26.65,-1.689):
					send.call("ride")
					advance(13)
			elif goto(g,31.313,1.051):
				click(g)
				advance(12)
		12:
			if s.owner_id[5]==10 and g.seat[0] and goto(g,31.467,-1.692):
				send.call("ride")
				advance(13)
		13:
			if g.seat[0] and g.seat[1] and s.owner_id[5]==10:
				loaded = true
				advance(14)
		14:
			var car = s.rigs[10]
			drove = maxf(drove,s.amount[5])
			if p==0:
				drive(g,car)
			if s.parked_at_gate(0) and s.travelled(0) and car.position.z< -27:
				print("PASS 2PC drove across the river",report(g,p))
				advance(15)
		15:
			if p==1 or (not g.seat[1] and age>0.326):
				send.call("ride")
				advance(17)
		17:
			if g.seat[p]:
				return false
			var car = s.rigs[10]
			if p==0 and goto(g,226.671,-34.48):
				advance(19)
			elif p==1 and walk(g,car.position.x+2.341,car.position.z+1.32,0.275):
				click(g)
				advance(18)
		18:
			if s.hand[p]==5 and goto(g,234.707,-32.314):
				advance(19)
		19:
			if goto(g,233.149 if p==0 else 234.753,-35.389):
				if p==1:
					click(g)
				advance(20)
		20:
			if g.job==0 and g.street_plot and age>0.869 and s and s.supplied() and g.truck.visible:
				if not loaded or drove<172 or g.visit.centre!=Vector3(234,0,-49) or not g.truck.visible or g.truck.position.z<13 or g.truck.position.z>28 or not g.parked_town or g.parked_town.rigs[10].visible:
					print("FAIL work handoff",report(g,p))
					g.get_tree().quit(1)
					return false
				print("PASS 2PC parked, unloaded and entered without a jump",report(g,p))
				if rejoin:
					advance(16 if p==1 else 22)
				else:
					advance(23)
		22:
			if g.playtime.kind[1]==1:
				advance(23)
		23:
			if p==1:
				if age>0.815:
					g.dialogue.task()
					g.dialogue.accept()
					advance(24)
			elif g.dialogue.from_partner and g.dialogue.job==41:
				g.dialogue.accept()
				advance(24)
		24:
			if g.job==41 and not g.street_plot and s.ticket== -1 and not g.board.visible:
				if g.players[p].position.distance_to(Vector3(234,0,-35.38))>3.0 or not s.rigs[10].visible or s.rigs[10].position.z> -27:
					print("FAIL unexpected position after return",report(g,p))
					g.get_tree().quit(1)
				advance(16)
	return false
