extends RefCounted
const C = preload("res://valley/camper.gd")
const STAND := Vector2(606,-11)
const TURN := Vector2(605,-11)
const RIDE := Vector2(604,-11)
const STOP := Vector2(603,-11)
var elapsed := 0.
var count := 0
var error := 0.
var dist := .0
var turn := 0.
var ready := false
var fresh := 0

func spot_ok(m) -> bool:
	return m.bodies.back().at.y<.93 and m.bodies.back().at.y> -1.63

func prepare(g):
	# Historical save fixture. All actual purchases are exercised through
	# both the dealer and authenticated transactions in valley_camper/db.
	var s = g.street()
	var prior = g.book.data.duplicate(true)
	var d := C.initial()
	d.cars[0] = [3,-43200,-38400,0,2,0,7]
	d.rooms[0] = [[2,-58,110,2,1],[1,90,120,0,0]]
	d.owned = 1
	d.v = 1
	d.active = 0
	d.bay = 0
	prior.life = g.life.state().duplicate(true)
	prior.life.campers = d
	prior.garage = [14,2,1]
	if not g.book.save(prior): return g.fail("van fixture")
	s.purchases = 14
	s.bring_out(0,2)
	var car = s.rigs[8]
	car.position = Vector3(608,.01,-12.)
	car.rotation = Vector3(0,PI*.5,0)
	car.force_update_transform()
	car.update_gear()
	g.life.coach.attach(d)
	g.life.full()

func step(g,dt: float) -> bool:
	var unit = g.life.coach
	var actor: bool = g.my==0
	var m = unit.rider_space
	if g.marker>28.:
		print("Field QA ",unit.book()," ticks ",count," space ",m.network()," distance ",dist," installed=",unit.installed()," seat ",g.seat)
		g.fail("camper timer")
		return false
	if not unit.installed(): return false
	var r = unit.cart
	if r.rider==1 and g.step_id>1:
		if absf(r.speed)>1.: count += 1
		if not m.bodies.back().pin and spot_ok(m): fresh += 1
		var local: Vector3 = r.shell.to_local(r.seat_frame(1).origin)-C.Art.ORIGIN
		var spot: Vector2 = m.bodies.back().at
		dist = maxf(dist,1.1-spot.y)
		turn = maxf(turn,absf(m.flip))
		if m.bodies.size()>2:
			error = maxf(error,absf(unit.meshes[0].position.z-1.1))
			error = maxf(error,absf(local.x-spot.x))
	match g.step_id:
		0:
			if g.marker<.62 or unit.book().rooms[0].size()!=2: return false
			if actor:
				for p in 2: g.set_actor(p,C.flat(r.to_global(Vector3(-2.1 if p==0 else 2.1,.08,r.spec[5]))))
				g.mark(STAND)
			else:
				if g.life.cursor[0]!=STAND or not unit.close_to(r,1): return false
				var token := "plan/%d/0/-1/3/-100/-140/0/1"%unit.rev()
				unit.request(token)
				unit.request(token)
			g.step_id = 1
		1:
			if unit.book().rooms[0].size()!=3: return false
			if actor:
				g.request("ride")
				g.mark(TURN)
			else:
				if r.pilot!=0 or g.life.cursor[0]!=TURN: return false
				g.request("ride")
			g.step_id = 2
		2:
			if r.pilot!=0 or r.rider!=1 or m.rider!=1: return false
			if not actor: unit.request("strap/%d/0"%unit.rev())
			g.step_id = 3
		3:
			if m.belt: return false
			if not actor:
				g.mark(RIDE)
			elif g.life.cursor[1]!=RIDE: return false
			g.step_id = 4
		4:
			if actor:
				elapsed += dt
				g.motion[0] = Vector2(0,-1.)
				if elapsed<3.5: return false
				g.motion[0] = Vector2.ZERO
				g.mark(STOP)
			elif g.life.cursor[0]!=STOP: return false
			g.step_id = 5
		5:
			if absf(r.speed)>.03 or count<16: return false
			if m.bodies[1].at.y>-.43 or dist<.53 or turn<.28: return false
			if fresh<4 or error>.045 or r.pilot!=0 or r.rider!=1: return g.fail("seat or sofa")
			if not ready:
				print("Receipt 33 side ",g.my," ticks ",count," sliding ",fresh," error ",error," drift ",dist," roll ",turn," fridge ",m.bodies[1].at)
				if actor: g.life.checkpoint()
				ready = true
			return true
	return false
