extends SceneTree
## All 48 addresses as a second assignment, in an already translated world.
## Drive distance is credited only by this fixture. Rental keys, loading and
## unloading, entering/leaving, the HUD and the two closing votes are real.
const D = preload("res://tests/drive_steps.gd")
const Yard = preload("res://yard.gd")
const DT := 1.0/60.0
var g := Yard.new()
var b
var foot := "--foot" in OS.get_cmdline_user_args()
var errors := 0
var seen := 0
var cases := 0
var job := 0

func _initialize():
	call_deferred("run")

func check(ok: bool,why: String) -> bool:
	if not ok:
		errors += 1
		if errors<14:
			print("FAIL ",job," ",why," roles ",g.roster.side," actual ",g.job," ",b.job if b else -1)
	return ok

func step(n: int):
	for i in n:
		g.tick(DT)
		if i%10==0:
			g._process(DT*3)
		await physics_frame

func place(p: int,room,where: Vector3):
	var world: Vector3 = where+room.global_position
	for unit in [g,b]:
		if unit:
			D.stand(unit,p,world-unit.global_position)
			unit.players[p].velocity = Vector3.ZERO
			unit.street().cooldown[p] = 0.0
			unit.players[p].force_update_transform()

func talk(id: int,p: int):
	var j := D.D.resident(id)
	var actor = g.street().residents[j]
	place(p,g,actor.global_position+Vector3.BACK*1.72)
	if p==1:
		g.decide(p,"take/"+str(id))
	else:
		if not check(g.talk_here() and g.dialogue.friend==j,"talk"):
			return
		for i in 6:
			if g.dialogue.job!=id:
				g.dialogue.cycle()
		check(g.dialogue.job==id and g.dialogue.instant.visible and not g.dialogue.instant.disabled,"single accept")
		g.dialogue.take()
	b = g.roster.second

func leave(room):
	var prompt := "vote91" if room==b else "vote41"
	g.decide(1,prompt)
	g.dialogue.update()
	if not check(g.dialogue.from_partner and g.dialogue.secondary==(room==b),"close prompt "+prompt):
		return
	g.dialogue.accept()
	g.dialogue.update()
	check(not g.board.visible,"hide accepted prompt")

func first(id: int):
	talk(id,1)
	place(1,g,g.street().check_in()-Vector3.BACK*0.5)
	await step(32)
	g.motion[1] = Vector2.UP
	await step(65)
	g.motion[1] = Vector2.ZERO
	check(g.job==id and not g.on_road(1),"first address")

func equip(s) -> bool:
	if not s.models():
		return true
	place(0,b,s.counter()-Vector3.BACK*0.78)
	g.decide(0,"grab")
	if not check(s.loan_models==s.models(),"hire "+s.clear_for_rental()):
		return false
	for k in s.kits().size():
		var j: int = s.FIRST_KIT+k
		place(0,b,s.case_spot(k)-Vector3.BACK*0.79)
		g.decide(0,"grab")
		if not check(s.hand[0]==j,"grab case "+str(k)+" actual "+str(s.hand)):
			return false
		var car = s.rigs[s.HIRES+mini(k,s.models().size()-1)]
		place(0,b,car.position+Vector3((k*2-1)*(car.spec[0]*0.5+0.795),0,car.spec[1]*0.292))
		g.decide(0,"grab")
		if not check(s.hand[0]<0 and s.issued[k] and s.owner_id[j]==car.machine_id,"load case "+str(k)):
			return false
		cases += 1
	for k in s.models().size():
		var car = s.rigs[s.HIRES+k]
		car.position = s.gate()+Vector3((k*2-1)*4.621,0,10)
		car.force_update_transform()
		if car.trail:
			car.trail.position = car.trailer_center()
		car.update_gear()
	s.follow_cargo()
	for k in s.kits().size():
		var j: int = s.FIRST_KIT+k
		s.amount[j] = 100.0
		var at: Vector3 = s.goods[j].position
		place(0,b,Vector3(at.x+(k*2-1)*0.84,0,at.z))
		g.decide(0,"grab")
		if not check(s.hand[0]==j,"unload case "+str(k)):
			return false
		place(0,b,s.check_in()+Vector3((k*2-1)*0.85,0,0))
		g.decide(0,"grab")
		if not check(s.delivered(k),"handover "+str(k)):
			return false
	return true

func run():
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.started = true
	g.online = true
	g.book.path = "res://.tests/parallel_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	g.enter()
	g.configure_work(41,false)
	await first(2)
	for id in D.R.LOTS:
		job = id
		if id==2:
			place(1,g,g.street().check_in())
			leave(g)
			await first(1)
		var main: int = g.job
		var original: Vector3 = g.players[1].position
		talk(id,0)
		if not check(b and g.roster.count(g)==2 and b.street().ticket==id,"accept second"):
			break
		var s = b.street()
		check(not g.guide.next_task(g).is_empty(),"dispatch guidance")
		if not foot and not equip(s):
			break
		place(0,b,s.check_in()-Vector3.BACK*0.51)
		b.visit.message_time = 0
		await step(34)
		g.motion[0] = Vector2.UP
		await step(64)
		g.motion[0] = Vector2.ZERO
		if not check(b.job==id and b.street_plot and (foot or b.street().supplied()) and g.current(0)==b and not b.on_road(0),"enter"):
			break
		if foot:
			check(not s.issued.has(true) and s.loan_models.is_empty() and not b.seat[0],"arrived on foot")
			for slot in b.visit.fleet:
				if slot: check(not slot[0].visible,"no rig delivered")
		g._process(DT)
		check(not g.guide.next_task(g).is_empty(),"site guidance")
		check(g.waybill.visible and g.waybill.selected()==b and g.waybill.other()==g,"card")
		check(g.minimap.g==b and not g.minimap.town_map(),"local map")
		g.waybill.cycle()
		await step(2)
		check(g.waybill.selected()==g and g.current(0)==b,"change route without changing work")
		g.waybill.cycle()
		check(g.job==main and g.players[1].position.distance_to(original)<0.2,"other player undisturbed")
		check(g.encode_state().size()<=1072 and g.roster.packet().size()<=1076,"step budget")
		place(0,b,s.check_in())
		leave(b)
		if not check(g.job==main and b.job==41 and g.roster.count(g)==1,"close just second"):
			break
		await step(1)
		seen += 1
		if seen%10==0:
			print("Checked ",seen," jobs")
	check(seen==D.R.LOTS.size(),"all addresses")
	g.started = false
	g.online = false
	g.free()
	if not errors:
		print("PASS ",seen," secondary jobs, ",cases," case handovers, independent routes, HUD and close votes")
	quit(int(errors>0))
