extends "res://tests/profession.gd"

func start():
	await story(62,63,"suspension over 10 contact spans, blade pitch, braking, island grid")

func contract(n: int):
	if n==62: await footbridge()
	if n==63: await turbine()

func footbridge():
	await picture("docks19",s.at(0,-5.,2.61),s.at(-14.26,24.51,9.94))
	here(0,s.at(5.53,33.05))
	await run_for(35)
	check(s.ballast<0. and not s.checked,"incomplete bridge")
	here(0,s.at(6.5,54.))
	here(1,s.at(-6.5,54.))
	for j in 15:
		if full_walk:
			var way := []
			if j==12: way = [Vector2(-11.52,-43.3),Vector2(-11.52,31.51)]
			if j in [10,11]: way = [Vector2(s.SIDE[j%2],28.24)]
			if not await carry_to(j,way): return
		else:
			var k := 9-j if j<10 else 22-j if j<13 else 27-j
			drop_near(j,s.center(k)+Vector3.UP*.325,Vector3(.12,.19,.13))
			await run_for(61)
			check(s.seats[j]==k,"exchangeable timber "+str(j))
		if j==6:
			mirror()
			check(s.valid_surface!=1023,"uninstalled gaps")
			if errors: return
	check(s.ready_for_test() and s.checked==0,"test phase")
	await run_for(44)
	mirror()
	await picture("bridge19",s.at(0.,-.2,3.63),s.at(-19.86,26.17,9.889))
	if not full_walk:
		# A person below the deck is not a load.
		here(1,s.at(.2,.1))
		await run_for(57)
		check(s.checked==0,"underpass")
		here(0,s.at(-5.53,-33.05))
		await run_for(247)
		check(s.ballast>.1 and s.sag_max>.156 and s.checked>0 and s.checked<1023,"test carriage %s %s"%[s.sag_max,s.checked])
		await picture("load19",s.at(0,-4.,3.42),s.at(12.,9.,7.287))
		mirror()
		await run_for(533)
	else:
		here(0,s.at(-.73,32.82))
		here(1,s.at(.73,32.82))
		await run_for(8)
		var max_height := 0.
		for n in 1650:
			await step(Vector2.UP,Vector2.UP)
			var pos: Vector3 = g.players[0].position
			max_height = maxf(max_height,pos.y)
			if pos.z<=-18.: break
		print("Walked bridge ",g.players[0].position,"/",g.players[1].position," checked ",s.checked," y ",max_height," sag ",s.sag_max)
		check(max_height>3. and s.sag_max>.092 and g.players[0].position.z< -16.,"crossing")
	check(s.checked==1023,"weighed every section")

func turbine():
	await picture("hill19",s.at(0,31.,5.51),s.at(14.33,51.17,5.743))
	here(0,s.handle(0)+Vector3.BACK*1.38)
	here(1,s.brake(0))
	await run_for(10)
	click()
	click()
	await run_for(61)
	check(s.pitch[0]==1 and s.stopped[0] and not s.connected and s.energy[0]==0.,"unassembled circuit")
	click()
	await run_for(37)
	check(s.pitch[0]==-1,"reverse pitch")
	here(0,s.at(11.,-1.51))
	here(1,s.at(8.53,11.))
	if not full_walk:
		drop_near(14,s.center(0)+Vector3.UP*.312)
		await run_for(62)
		check(s.seats[14]<0,"wrong transformer")
		drop_near(14,s.brake(0)+Vector3.UP*1.12)
		await run_for(62)
		check(s.stopped[0],"weighted rear brake")
		mirror()
	for j in 15:
		if full_walk:
			var path := []
			if j>=9:
				var x: float = 12.09 if j<12 else 12.63
				var q := Vector2(x,s.goods[j].position.z+(3.26 if j<12 else -3.26))
				path = [q,Vector2(x,s.goals[j].z)]
			if not await carry_to(j,path): return
		else:
			var k := (j+6)%9 if j<9 else 9+(j-8)%3 if j<12 else 12+(j-11)%3
			drop_near(j,s.center(k)+Vector3.UP*.445)
			await run_for(56)
			check(s.seats[j]==k,"substitute blade "+str(j))
			if j==8:
				check(s.rpm[0]==0. and s.stopped[0],"brake engaged through assembly")
				mirror()
	if errors: return
	check(not g.finished and s.placements==15 and not s.connected&6,"assembly does not create power")
	here(0,s.pad_q(1))
	here(1,s.handle(2)+Vector3.BACK*1.29)
	switch(1)
	await run_for(6)
	click()
	click()
	await run_for(87)
	check(s.rpm[0]<-.28 and s.pitch==[-1,1,1] and s.rpm[1]>.17 and s.rpm[2]>.17,"two control paths "+str(s.rpm))
	mirror()
	await picture("wind19",s.at(.0,33.,4.6),s.at(13.72,47.92,8.71))
	var blade: Node3D = s.blades[7]
	var tip := blade.to_global(Vector3(.544,5.304,0))
	var test := PhysicsRayQueryParameters3D.create(tip-Vector3.BACK*1.21,tip+Vector3.BACK*1.21,1)
	var hit := blade.get_world_3d().direct_space_state.intersect_ray(test)
	check(hit.get("collider")==blade,"moving outer blade")
	here(1,s.brake(2))
	var start_energy: float = s.energy[2]
	await run_for(92)
	check(s.stopped[2] and absf(s.rpm[2])<.03 and s.energy[2]<=start_energy,"braked live generator")
	here(1,s.at(7.62,31.))
	await run_for(764)
	check(s.connected==7,"three substations "+str(s.energy))
	await picture("grid19",s.at(1.14,32.,5.131),s.at(8.92,54.49,11.48))
