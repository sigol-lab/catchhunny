extends "res://tests/contract_play.gd"
const F = preload("res://valley/finds.gd")
const T = preload("res://valley/trailer.gd")
var garage
var trailer
var h
var r

func align_car(car):
	r = car
	r.transform = Transform3D(trailer.basis,trailer.position-s.datum-trailer.basis.z*(T.HITCH+r.spec[1]*.5+.31))
	r.speed = 0.
	r.force_update_transform()
	r.update_gear()
	here(0,trailer.to_global(T.OFF+Vector3(1.76,-.44,0)))
	await run_for(11)
	check(trailer.candidate(s)==r.machine_id,"aligned coupler "+str(r.kind))
	var token: String = garage.hook_tag()
	key(KEY_Q)
	garage.request(token)
	await run_for(27)
	check(trailer.socket==r.machine_id and r.axles.trailer==T.LINK,"couple "+str(r.kind)+" "+garage.cue(0)+" "+str(trailer.pack()))

func start():
	await town()
	s = g.street()
	garage = g.life.motor
	h = g.life.haul
	trailer = garage.trailer
	var truck
	var fork
	for car in s.rigs:
		if not car.available or not car.visible or not car.collision_layer: continue
		if car.pickup: truck = car
		if car.kind==car.FORK: fork = car
	check(truck!=null and fork!=null and trailer!=null,"two tractor types")
	if errors: return await end("")
	trailer.load_at(s,[60300,-1200,1571])
	await align_car(truck)
	if errors: return await end("")
	here(0,trailer.to_global(Vector3(0,.08,2.92)))
	await run_for(9)
	key(KEY_Q)
	await run_for(42)
	check(trailer.unlocked and trailer.tail.rotation.x>2. and trailer.gate.disabled,"hinge and collision open")
	key(KEY_Q)
	await run_for(45)
	check(not trailer.gate.disabled and not trailer.unlocked,"gate closed")
	here(0,trailer.to_global(Vector3(1.98,.06,0)))
	await run_for(4)
	var hook = trailer.cargo(F.A.SIZE[0])
	var b = h.make(0,0,0,hook.origin+Vector3.UP*.18,trailer.rotation)
	await run_for(16)
	check(h.deck(0)==T.LINK,"free safe fits trailer")
	key(KEY_Q)
	await run_for(9)
	check(h.units[0].rig==T.LINK and b.freeze and garage.cargo_mass()==300.,"strap 300 kg")
	check(r.dynamics.load_kg>125.,"hitch transfers tongue weight %.2f"%r.dynamics.load_kg)
	here(0,r.to_global(Vector3(-r.spec[0]*.5-.69,.05,r.spec[5])))
	await run_for(8)
	key(KEY_F)
	await run_for(9)
	check(g.seat[0],"enter")
	var old: Vector3 = trailer.position
	var gap := 0.
	var follow := 0.
	for n in 197:
		await step(Vector2(.54 if n>86 and n<103 else (-.54 if n>103 and n<120 else 0.),-1.))
		gap = maxf(gap,trailer.to_global(T.OFF).distance_to(trailer.position_of(r)))
		follow = maxf(follow,b.global_position.distance_to(trailer.cargo(F.A.SIZE[0]).origin))
		if n==130: await shot("32-trailer",trailer.to_global(Vector3(0,1.,-2.)),trailer.to_global(Vector3(8.4,4.8,5.)))
	var dist: float = trailer.position.distance_to(old)
	await run_for(198)
	check(gap<.28 and follow<.03 and trailer.socket==r.machine_id and dist>15.,"turning trailer d %.2f gap %.2f load %.3f state %s"%[dist,gap,follow,trailer.pack()])
	key(KEY_F)
	await run_for(19)
	check(not g.seat[0],"exit truck")
	here(0,trailer.to_global(T.OFF+Vector3(-1.83,-.43,.05)))
	await run_for(7)
	key(KEY_Q)
	await run_for(35)
	check(trailer.socket<0 and r.axles.trailer<0,"tractor free")
	r.position += Vector3.LEFT*16.
	await align_car(fork)
	check(h.units[0].rig==T.LINK,"load survives swap")
	g.life.checkpoint()
	check(garage.record().get("t")==trailer.parked(),"parked position checkpoint")
	await end("3.2 pickup / forklift swap, tailgate collision, 300kg, %.1fm of turns, coupling %.3fm cargo %.3fm"%[dist,gap,follow])
