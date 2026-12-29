extends "res://tests/contract_play.gd"
const Gear = preload("res://village/gear_target.gd")
func start():
	await town()
	g.solo.assist = false
	var w = g.life.works
	var h = g.life.haul
	print("Bench ",w.site," at ",w.bench)
	check(w.site>=0,"free lot")
	if errors: return await end("")
	for j in 64: check(w.definition(w.K,j).size()==4,"valid build")
	w.request("draw/0/0/26/"+w.encoding("너랑 나"))
	check(w.rev()==0,"no remote blueprinting")
	place(0,w.bench+Vector2(-.71,1.55))
	await frames(4)
	click()
	await frames(3)
	check(g.life.journal.visible,"bench opened notebook")
	for j in 3:
		var label: String = ["너랑 나","굴러라","튕기지마"][j]
		w.select_plan(j)
		w.modify(1)
		w.modify(1)
		check(w.save_plan(label)=="","name")
		w.request("draw/%d/%d/62/"%[j,j]+w.encoding(label))
		check(w.rev()==j+1 and w.sheet().plans[j]==[label,w.PRESETS[j]],"two writes same revision "+str(w.sheet()))
	g.life.journal.close()
	if errors: return await end("")
	var start_cash: int = g.book.data.cash
	for j in [0,1,2]:
		place(0,w.bench+Vector2(-.71,1.55))
		w.request("build/%d/%d"%[w.rev(),j])
		await frames(41)
		var b: RigidBody3D = w.cart()
		check(b!=null and w.active()==j,"solid cart")
		if not b: return await end("")
		print("Build ",j," ",b.position," rig ",h.units[51].rig," mass ",b.mass)
		if not j:
			check(Gear.target(g,0,251)==b and Gear.aim(b,251).distance_to(b.global_position)>.8,"rope eye")
			b.apply_central_impulse(Vector3.BACK*b.mass*1.36)
			var first := b.position
			await frames(19)
			check(first.distance_to(b.position)>.22,"rolls")
		place(0,w.flat(b.position)+Vector2(-1.17,-.47))
		await frames(3)
		check(g.life.intercept("ride"),"brake input")
		await frames(40)
		check(w.sheet().lock and b.linear_velocity.length()<.19,"braking "+str([w.sheet(),b.linear_velocity]))
		if j==1:
			place(0,w.flat(b.position)+Vector2(-1.16,.75))
			await frames(5)
			g.life.intercept("ride")
			await frames(8)
			check(w.opened() and not w.wing_shape.disabled and w.wing_shape.position.z>1.56,"moving hinge "+str(w.sheet()))
			g.life.intercept("ride")
			await frames(4)
			check(not w.opened() and w.wing_shape.disabled,"fold")
		elif j==2:
			var clock = g.life.heirloom
			place(1,w.flat(clock.patron(0))+Vector2(0,1.44))
			await frames(5)
			switch(1)
			clock.request("order/0/0")
			switch(0)
			var goods = h.body(50)
			check(goods!=null,"real clock")
			if not goods: return await end("")
			goods.position = b.position+Vector3.UP*1.32
			goods.rotation.y = PI*.5
			check(h.deck(50)==61,"cart slot")
			h.latch(50,61)
			await frames(5)
			w.request("store/"+str(w.rev()))
			check(w.active()==2 and b.mass>110 and h.units[50].rig==61,"cargo linked, no despawn")
			h.latch(50,-1)
			goods.position += Vector3(2,0,0)
			await frames(15)
			var pickup
			for r in g.street().rigs:
				if r.pickup and r.visible and r.available:
					pickup = r
					break
			check(pickup!=null,"starting pickup")
			if not pickup: return await end("")
			place(0,w.bench+Vector2(-.71,1.55))
			pickup.global_position = g.street().scenery.to_global(w.world(w.bench+Vector2(-3.5,2.2),.08))
			pickup.speed = 0.
			w.request("rail/"+str(w.rev()))
			check(w.rack.size()==4 and w.has_rail(pickup),"rail geometry "+str(w.sheet()))
			if not w.has_rail(pickup): return await end("")
			b.global_transform = h.hook(pickup,h.units[51])
			check(h.deck(51)==pickup.machine_id,"pickup load")
			h.latch(51,pickup.machine_id)
			await frames(6)
			var plan0: Dictionary = w.sheet().duplicate(true)
			w.request("rail/"+str(w.rev()))
			check(w.sheet()==plan0 and b.freeze,"loaded rail removal denied")
			g.configure_work(g.Job.HOME,false)
			await frames(13)
			g.configure_work(g.Job.VILLAGE,false)
			await frames(40)
			check(w.sheet()==plan0 and h.units.keys().count(51)==1 and w.cart() and w.cart().linear_velocity.length()<1.,"no duplicate or kick after reload")
			break
		w.request("store/"+str(w.rev()))
		await frames(6)
		check(not w.cart() and w.active()<0,"stored")
	check(g.book.data.cash==start_cash,"free workshop")
	await end("4.3 all 64 builds, three names, rope, brake, rolling, hinge, cradle and bed rails")
