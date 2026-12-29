extends "res://tests/contract_play.gd"
const F = preload("res://valley/finds.gd")
const Y = F.Yard
const K = preload("res://village/gear_art.gd")
const G = preload("res://village/gear_target.gd")
var h

func start():
	await town()
	s = g.street()
	h = g.life.haul
	var kit = g.life.rigging
	var at = F.point(Y.SETS[1])
	here(0,at+Vector3(1.34,3.27,0))
	await run_for(42)
	g.players[0].rotation.y = -PI*.5
	kit.choose(K.CORD)
	check(G.material_of(g,0,200)==G.METAL and G.weight(h.body(0),200)==300.,"300 kg anchor")
	click()
	await step()
	check(not kit.picked[0].is_empty() and kit.picked[0][1]==200,"pick safe anchor")
	here(0,at+Vector3(2.81,3.27,3.48))
	await run_for(4)
	click()
	await run_for(4)
	check(kit.tied(0,200),"attach handline")
	var prev: Vector3 = h.body(0).position
	for i in 4:
		key(KEY_Q)
		await run_for(15)
	var pull := prev.distance_to(h.body(0).position)
	check(pull>.18,"pull across the floor %.2f"%pull)
	kit.collect_mine()
	kit.choose(0)
	check(not kit.tied(0,200),"release")
	var r
	for car in s.rigs:
		if car.pickup and car.available and car.visible and car.collision_layer:
			r = car
			break
	check(r!=null,"pickup in village")
	if not r: return await end("")
	r.position = Vector3(569,.06,-12.)
	r.rotation = Vector3(0,PI*.5,0)
	r.force_update_transform()
	r.update_gear()
	here(0,r.to_global(Vector3(1.65,.12,1.18)))
	await run_for(9)
	var target: Transform3D = h.hook(r,{"size":F.A.SIZE[1]})
	var body = h.make(1,1,32,target.origin+Vector3.UP*.287,target.basis.get_euler())
	await run_for(7)
	check(h.deck(1)==r.machine_id and h.locate(0)==1,"rack within reach %d %d at %s / %s / %s"%[h.deck(1),h.locate(0),g.players[0].position,target.origin,body.position])
	key(KEY_Q)
	await run_for(10)
	check(h.units[1].rig==r.machine_id and body.freeze,"tie to bed")
	if errors: return await end("")
	here(0,r.to_global(Vector3(-r.spec[0]*.5-.63,.14,r.spec[5])))
	await run_for(6)
	key(KEY_F)
	await run_for(15)
	check(g.seat[0] and r.pilot==0,"board pickup")
	var start_at: Vector3 = r.position
	var peak := 0.
	for i in 162:
		await step(Vector2.UP)
		peak = maxf(peak,body.global_position.distance_to(h.hook(r,h.units[1]).origin))
	var distance := start_at.distance_to(r.position)
	check(distance>12. and h.units[1].rig==r.machine_id and peak<.014,"follow travelling deck %.3f after %.2f m"%[peak,distance])
	await run_for(170)
	g.life.checkpoint()
	check(F.position_of(g.life.finds.sheet().rows[1]).distance_to(body.position)<.17,"checkpoint while tied")
	await end("3.1 cord shifted the safe %.2fm, pickup drove %.1fm, rack delta %.2fm, checkpoint"%[pull,distance,peak])
