extends "res://tests/contract_play.gd"
const Track = preload("res://valley/branch_line.gd")
const B = preload("res://village/backroads.gd")
const A = preload("res://valley/rail_yard.gd")
var rail
var tr
func stand(p: int,xz: Vector2,y:=.14):
	place(p,xz,B.elevation(xz)+y)

func tap(p: int,i: int,j: int):
	switch(p)
	var at: Vector2 = rail.contact(i,j)
	stand(p,at+(Vector2(.0,.59) if i!=2 else Vector2(.0,1.38)),1.185 if i==2 else .15)
	await run_for(4)
	var v: int = rail.rev()
	var token: String = "touch/%d/%d"%[i,j]
	check(rail.local_action(p,"grab")==token,"action "+str([token,p,rail.here(p),rail.where(p),rail.cue(p)]))
	click()
	await run_for(6)
	rail.request(token)
	await run_for(2)
	check(rail.rev()==v+1,"one contact "+str([v,rail.sheet(),p,rail.here(p)]))

func survey():
	var rows := []
	for i in 4:
		var path := Track.new()
		path.survey(rows)
		check(path.id==i,"detour "+str([i,path.id]))
		var gap := INF
		for j in int(path.length):
			var v := path.frame_at(j)
			for x in [-1.05,1.05]:
				var pos: Vector3 = v*Vector3(x,0,0)
				gap = minf(gap,pos.y-B.elevation(Vector2(pos.x,pos.z)))
		check(gap>.002,"track above the ground")
		if i==3: break
		var a: Vector3 = path.place(1,Vector3(-5.,0.,0.))
		rows.append([i+1,16,roundi(a.x*4),roundi(a.z*4),0,0,1,1])
		check(not path.blocked(rows),"flat painted parking pad")
		rows[-1][1] = 19
		check(path.blocked(rows),"roofed parking")
	print("Line options ",rows.size()," normal run ",rail.path.length)

func finish_rail(use_cart:=true):
	rail = g.life.rail
	tr = g.life.roam
	s = g.street()
	await tap(0,1,1)
	await tap(1,0,0)
	if use_cart:
		switch(0)
		stand(0,Vector2(-740+tr.track,-1047.47))
		await run_for(35)
		key(KEY_F)
		await run_for(5)
		check(tr.riders[0]==tr.TRAIN,"board old handcar "+str([tr.riders,rail.where(0),tr.track]))
		if tr.riders[0]!=tr.TRAIN: return
		for j in 967:
			if rail.repaired(0): break
			await step(Vector2.RIGHT)
		check(rail.repaired(0),"cart verifies switch "+str([rail.sheet(),tr.track]))
		key(KEY_F)
		await run_for(8)
	else: await tap(0,0,1)
	await tap(1,2,0)
	await tap(0,1,0)
	await tap(1,2,1)
	check(rail.ready() and rail.rev()==6,"ready with six contacts "+str(rail.sheet()))

func start():
	await town()
	g.solo.assist = false
	rail = g.life.rail
	check(rail.workable() and not rail.ready(),"new branch")
	survey()
	rail.request("touch/0/0")
	await run_for(5)
	check(not rail.rev(),"far request denied")
	var balance: int = g.book.data.cash
	await finish_rail()
	if not rail.ready(): return await end("")
	check(is_instance_valid(rail.art.stations[0].n),"waiting room")
	check(not rail.has_clock(),"clock initially gone")
	var clock = g.life.heirloom
	var d = clock.BLANK.duplicate(true)
	d.won = 1
	d.runs = 1
	check(clock.save(1,d),"clock-after fixture")
	await run_for(32)
	check(is_instance_valid(rail.art.stations[0].clock),"late clock")
	switch(0)
	stand(0,rail.mid(0,A.BELL)+Vector2(-.94,.29),1.094)
	await run_for(6)
	var ride
	for car in s.rigs:
		if car.available:
			ride = car
			break
	if not ride:
		ride = g.truck
		ride.show()
	var old: Transform3D = ride.global_transform
	ride.global_position = s.scenery.to_global(A.ground(Track.CROSS,.23))
	ride.rotation.y = PI*.5
	stand(1,Track.CROSS+Vector2(1.2,10.11))
	await run_for(15)
	check(rail.blocked(),"vehicle detected "+str([ride.name,ride.position,s.datum]))
	rail.request("trial/"+str(rail.stamp))
	for k in 1150:
		await step()
		if rail.obstructed and rail.speed==0.: break
	check(rail.running and rail.obstructed and rail.speed<.01 and absf(rail.path.crossing-rail.meters-rail.CLEAR)<.128,"stop in front "+str([rail.pack(),rail.blocked(),ride.position,rail.here(1),rail.beside_bell(0)]))
	var before: float = rail.meters
	await run_for(90)
	check(absf(rail.meters-before)<.01,"still stopped")
	ride.global_transform = old
	await run_for(487)
	check(rail.meters>rail.path.crossing+9. and not rail.obstructed,"release crossing "+str([rail.meters,rail.blocked(),rail.speed]))
	# Keep testing the arrival/brake continuously in simulation space.
	var count := 0
	while rail.running and count<13200:
		rail.travel(DT)
		count += 1
	await run_for(20)
	check(rail.dock==1 and not rail.running and rail.speed==0.,"arrive at river")
	check(g.book.data.cash==balance,"free trial")
	print("Stopped ",before," crossing ",rail.path.crossing," ending ",rail.meters," steps ",count)
	await end("4.8 two-sided contacts, existing handcar, late clock, 3 detours and 1m terrain sweep, truck stop and passenger-free arrival")
