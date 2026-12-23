extends SceneTree
## Wait for the actual collision world to update. Drive the delivered
## vehicles through the opening and reverse back to the same street.
const Session = preload("res://net/session.gd")
const D = preload("res://tests/drive_steps.gd")
const R = D.R
var g := Session.new()
var errors := 0
var machines := 0
var trips := 0
const DT := 1.0/60.0

func _initialize():
	call_deferred("start")

func check(ok: bool,text: String) -> bool:
	if not ok:
		print("FAIL ",text)
		errors += 1
	return ok

func travel(id: int):
	D.ask(g,id)
	var e := D.approach(g)
	if not check(not e,"arrival %d "%id+e):
		g.site.unhold(0)
		g.site.unhold(1)
		g.site.end_trip()
		return
	await physics_frame
	var fleet: Array = g.visit.incoming_cars.duplicate()
	if not fleet:
		g.decide(0,"vote41")
		g.decide(1,"vote41")
		await physics_frame
		return
	var south: float = R.LOTS[id][2]
	var cars := []
	machines += fleet.size()
	trips += 1
	for pn in 2:
		if pn<fleet.size():
			var work = fleet[pn][1]
			cars.append(work)
			D.stand(g,pn,work.position+Vector3((2*pn-1)*2.054,0,0))
		else:
			D.stand(g,pn,Vector3(1.067,0,south+16.223))
	await physics_frame
	for pn in cars.size():
		g.decide(pn,"ride")
		if not check(g.seat[pn] and g.mounted_body(pn)==cars[pn],"board %d/%d"%[id,pn]):
			return
	g.tick(DT)
	await physics_frame
	for way in [-1,1]:
		var aim := south+(-1.52 if way<0 else 18.91)
		for t in 710:
			var reached := true
			for pn in cars.size():
				var gap: float = (aim-cars[pn].position.z)*way
				reached = reached and gap<=0
				g.motion[pn] = Vector2(0,way*0.875) if gap>0 else Vector2.ZERO
				if cars[pn]==g.truck and gap>0:
					# Aim down the centre of the lane to clear the two garden walls.
					var target := atan2(-way*g.truck.position.x,minf(gap+4,6))
					var delta := wrapf(target-g.truck.rotation.y,-PI,PI)
					g.motion[pn] = Vector2(clampf(way*2.8*delta,-0.86,0.86),way*0.51)
			if reached:
				break
			g.tick(DT)
			await physics_frame
			if g.job==41:
				break
		if way<0:
			for pn in cars.size():
				var c = cars[pn]
				check(c.position.z<aim+0.17,"blocked %d/%d south %.2f at "%[id,pn,south]+str(c.position))
			g.motion = [Vector2.ZERO,Vector2.ZERO]
			for t in 68:
				g.tick(DT)
				await physics_frame
		else:
			check(g.job==id,"an unfinished visit must stay open on the road")
			g.decide(1,"vote41")
			g.decide(0,"vote41")
			if not check(g.job==41,"exit %d at "%id+str(g.players[0].position)+" / "+str(g.players[1].position)):
				return
			for pn in cars.size():
				var c = g.site.rigs[fleet[pn][0]]
				check(c.pilot==pn and g.seat[pn] and g.mounted_body(pn)==c,"seat lost %d/%d"%[id,pn])
				check(c.position.z>R.gate(id).y+14,"vehicle moved %d/%d"%[id,pn])
			var ground: StaticBody3D = g.site.ground
			var live: Transform3D = PhysicsServer3D.body_get_state(ground.get_rid(),PhysicsServer3D.BODY_STATE_TRANSFORM)
			check(live.is_equal_approx(ground.global_transform),"stale collision world "+str(id))
			g.motion = [Vector2.ZERO,Vector2.ZERO]
			for t in 120:
				g.tick(DT)
				await physics_frame
			for pn in cars.size():
				var back = g.site.rigs[fleet[pn][0]]
				check(absf(back.position.y)<0.07,"return height %d/%d at %s"%[id,pn,back.position])
				g.decide(pn,"ride")
				check(absf(g.players[pn].position.y)<0.22,"exit height %d/%d"%[id,pn])
				check(not g.seat[pn],"leave vehicle %d/%d"%[id,pn])
			print("ran ",id," / ",cars.size())
	await physics_frame

func start():
	root.add_child(g)
	g.create_game(false)
	g.setup_work()
	g.started = true
	g.online = true
	g.book.path = "res://.tests/gates_%s.json"%OS.get_process_id()
	g.configure_work(41,false)
	await physics_frame
	for id in R.LOTS:
		await travel(id)
		if g.job!=41:
			print("interrupted ",id)
			g.visit.clear(g)
			g.configure_work(41,false)
			await physics_frame
	check(machines>=30,"too few machines "+str(machines))
	g.online = false
	g.started = false
	g.configure_work(0,true)
	await process_frame
	if not errors:
		print("PASS %d deliveries with %d physical vehicles, drivers, entry and reverse exit"%[trips,machines])
	else:
		print("FAILED %d (%d / %d)"%[errors,trips,machines])
	quit(1 if errors else 0)
