extends "res://tests/live_village.gd"
## Live transport test with fixed travel waypoints. Both players use normal
## resident and work actions. The host shortens the roads between samples.
const D = preload("res://tests/drive_steps.gd")
var original := 0.0
var pet_stage := 0

func place(g,p: int,room,at: Vector3):
	var point: Vector3 = at+room.global_position
	for unit in [g,g.roster.second]:
		if unit:
			D.stand(unit,p,point-unit.global_position)
			unit.players[p].velocity = Vector3.ZERO

func handle(g,p: int):
	var at: Vector3 = g.grip_world(0,p*2-1)+g.loads[0].basis.x*(p*2-1)*0.635
	at.y = g.floor_at(at)
	place(g,p,g,at)

func step(g,p: int,dt: float,send: Callable) -> bool:
	age += dt
	var b = g.roster.second
	g.motion[p] = Vector2.ZERO
	g.acting[p] = false
	if age>18:
		print("FAIL parallel step ",phase," p ",p," job ",g.job," second ",b.job if b else -1," pins ",g.roster.pins," roles ",g.roster.side," grips ",g.grabbing," foam ",b.spots[0].value if b else 0)
		g.get_tree().quit(1)
		return false
	if p==1 and g.street() and not g.street().pets.ready:
		return false
	if phase==16:
		return age>(0.65 if p else 1.37)
	if returning and phase==0:
		if b and b.job==4 and g.job==3 and b.street().ticket==4 and g.street().ticket==3 and g.current(p)==b and g.grabbing[0]==0 and b.spots[0].value>=0.91:
			print("PASS 2PC guest rejoined the wash with both work states")
			advance(7)
		return false
	if phase==0 and pet_stage<3:
		if g.job!=41 or not g.street():
			return false
		var pets = g.street().pets
		if p==0:
			if pet_stage==0:
				place(g,1,g,Vector3(2,0.05,7))
				var dog: Dictionary = pets.animals[0]
				dog.pos = Vector2(2,8.26)
				dog.left = 16.0
				dog.dir = Vector2.ZERO
				pet_stage = 1
			elif pet_stage==1 and pets.carried[1]==0:
				pet_stage = 2
			elif pet_stage==2 and pets.carried[1]<0:
				print("PASS 2PC host received pet pickup and release")
				pet_stage = 3
		elif pet_stage==0 and pets.nearest(g.street(),1)==0:
			send.call("pet")
			pet_stage = 1
		elif pet_stage==1 and pets.stroking[1]==0:
			send.call("liftpet")
			pet_stage = 2
		elif pet_stage==2 and pets.carried[1]==0:
			print("PASS 2PC guest stroke and hold")
			send.call("liftpet")
			pet_stage = 3
		return false
	if p==0:
		match phase:
			0:
				if age>0.75 and g.job==41:
					for i in 2:
						var who = g.street().residents[D.D.resident(3+i)]
						place(g,i,g,who.global_position+Vector3.BACK*1.69)
					if g.talk_here():
						g.dialogue.take()
						advance(1)
			1:
				if b and b.street().ticket==4:
					place(g,1,b,b.street().check_in()-Vector3.BACK*0.5)
					advance(2)
			2:
				if b.job==4:
					b.truck.position = b.PAD
					b.truck.force_update_transform()
					var m: Dictionary = b.spots[0]
					var pos: Vector3 = b.PAD+m.p+m.normal*1.06
					pos.y = 0
					place(g,1,b,pos)
					place(g,0,g,g.street().check_in()-Vector3.BACK*0.51)
					advance(3)
			3:
				if g.job==3 and b.job==4 and age>1.0:
					handle(g,0)
					send.call("grab")
					advance(4)
			4:
				if b.spots[0].value>0.9 and g.grabbing[0]==0 and g.roster.pins[1]==3:
					print("PASS 2PC guest foam and host sofa")
					handle(g,1)
					original = b.elapsed
					advance(5)
			5:
				if g.grabbing==[0,0] and absf(b.elapsed-original)<0.1:
					g.shifts.save_current(g)
					advance(6)
			6:
				if g.roster.pins[1]==4:
					advance(16)
	else:
		match phase:
			0:
				if g.street() and g.street().ticket==3 and g.street().nearby_resident(1)==D.D.resident(4) and g.talk_here():
					g.dialogue.take()
					advance(1)
			1:
				if b and b.job==4 and g.job==3 and b.street().ticket==4 and g.current(1)==b and g.grabbing[0]==0:
					send.call("strap")
					advance(2)
			2:
				if b.nozzle[1]==0:
					g.acting[p] = true
					if b.spots[0].value>=0.95:
						print("PASS 2PC second worker changed nozzle and foamed")
						advance(16 if rejoin else 7)
			7:
				if age>0.36 and g.waybill.selected()==b:
					g.waybill.cycle()
					advance(8)
			8:
				if g.current(p)==g and g.nearest(1)==0:
					send.call("grab")
					advance(9)
			9:
				if g.grabbing==[0,0] and g.grip_side[0]*g.grip_side[1]==-1 and b.spots[0].value>=0.91:
					print("PASS 2PC both holding sofa, wash preserved")
					g.waybill.cycle()
					advance(16)
	return false
