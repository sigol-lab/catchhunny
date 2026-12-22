extends RefCounted
## Fast fixtures for testing every address, without waiting for 48 long
## drives. road_trip.gd and the two-process test exercise the real road.
const R = preload("res://village/addresses.gd")
const D = preload("res://village/directory.gd")

static func stand(g,p: int,where: Vector3):
	var b: CharacterBody3D = g.players[p]
	b.position = where+Vector3.UP*0.055
	b.force_update_transform()
	g.impulses[p] = Vector3.ZERO
	g.motion[p] = Vector2.ZERO

static func ask(g,ticket: int):
	var index := D.resident(ticket%100)
	stand(g,0,g.site.residents[index].position+Vector3.BACK*1.72)
	g.decide(0,"vote%d"%ticket)
	g.decide(1,"vote%d"%ticket)

static func equip(g) -> String:
	var s = g.site
	s.cooldown = [0.0,0.0]
	if s.ticket<0:
		return "no ticket"
	stand(g,1,s.depot_point()+Vector3(9,0,2))
	stand(g,0,s.counter()-Vector3.BACK*0.774)
	if s.kits():
		g.decide(0,"grab")
		if s.loan_models!=s.models() or s.rigs[s.HIRES].position.distance_to(s.bay_for(0))>0.08:
			return "no hire %s (%s)"%[s.clear_for_rental(),s.loan_models]
	for k in s.kits().size():
		var j: int = s.FIRST_KIT+k
		stand(g,k,s.case_spot(k)-Vector3.BACK*0.805)
		g.decide(k,"grab")
		if s.hand[k]!=j:
			return "grabbing "+str(k)
		var car = s.rigs[s.HIRES+mini(k,s.models().size()-1)]
		var side: int = k*2-1
		stand(g,k,car.position+Vector3(side*(car.spec[0]*0.5+0.823),0,car.spec[1]*0.292))
		g.decide(k,"grab")
		if s.hand[k]!= -1 or s.owner_id[j]!=car.machine_id or not s.issued[k]:
			return "loading %d at %s (cab %s, grip %s, issued %s, owner %s)"%[k,s.here(k),car.position,s.hand,s.issued,s.owner_id]
	return ""

static func approach(g) -> String:
	var issue := equip(g)
	if issue:
		return issue
	var s = g.site
	for k in s.models().size():
		var car = s.rigs[s.HIRES+k]
		car.position = s.gate()+Vector3((k*2-1)*4.621,0,10)
		car.force_update_transform()
		if car.trail:
			car.trail.position = car.trailer_center()
		car.update_gear()
	s.follow_cargo()
	s.cooldown = [0.0,0.0]
	for k in s.kits().size():
		s.amount[s.FIRST_KIT+k] = s.distance(s.depot_point(),s.check_in())+1.0
	return deliver(g)

static func deliver(g) -> String:
	var s = g.site
	var id: int = s.job_id()
	g.visit.update(g,0.016)
	for k in s.kits().size():
		var j: int = s.FIRST_KIT+k
		var p: Vector3 = s.goods[j].position
		stand(g,k,Vector3(p.x+(k*2-1)*0.84,0,p.z))
		g.decide(k,"grab")
		if s.hand[k]!=j:
			return "unloading "+str(k)
		stand(g,k,s.check_in()+Vector3((k*2-1)*0.85,0,0))
		g.decide(k,"grab")
		if not s.delivered(k):
			return "delivery "+str(k)
	for k in 2:
		stand(g,k,s.check_in()+Vector3((k*2-1)*0.675,0,0.282))
	s.travel_tick(0.57)
	g.visit.message_time = 0
	g.visit.advance(g,0.016)
	if g.job!=id or not g.street_plot:
		return "enter"
	return ""
