extends "res://tests/road_clearance.gd"
## Test the actual urban and country geometry, not a flat sample. Include one
## whole 40-minute day at the same decision interval as the live traffic.
const Traffic = preload("res://village/traffic.gd")
const Routes = Traffic.Routes
const N := Routes.COUNT
const CARS := Routes.CARS
const Models = Traffic.Models
var closest := INF
var held := 0
var distance := 0.

func run():
	root.add_child(g)
	g.create_game(false)
	g.setup_work()
	g.started = true
	g.online = true
	g.book.path = "res://.tests/traffic_%s.json"%OS.get_process_id()
	g.configure_work(41,false)
	await physics_frame
	var s = g.site
	var sim: Traffic = s.traffic
	var n := 0
	for lane in Routes.lanes:
		check(lane.points[0]==lane.points[-1],"seam")
		for j in range(1,lane.points.size()):
			strip(lane.points[j-1],lane.points[j],1.19 if lane.walk else 2.02)
		n += 1
	for i in Routes.STOPS:
		var branch: Routes.Lane = sim.paths[i]
		check(branch.bay>0. and branch.points[0]==branch.points[-1] and sim.in_bay(i),"commuter route "+str(i))
		for j in range(1,branch.points.size()):
			if absf(branch.knots[j]-branch.bay)<17.: strip(branch.points[j-1],branch.points[j],2.12)
	check(sim.paths.size()==48 and s.residents.size()==s.D.FOLK.size(),"separate residents")
	check(n==19 and span>45000.,"road network")
	await exercise(s,sim)
	messages(sim)
	visuals(s,sim)
	soak()
	g.started = false
	g.online = false
	g.free()
	await process_frame
	if errors:
		print("FAIL ",errors," road user checks")
	else:
		print("PASS 28 cars, 20 walkers, %d routes, %d segments, %.1f km clearance, yield to either player, restart, 244 bytes, full day %.1f km, nearest cars %.2f m, longest stop %.1f s"%[n,lanes,span*.001,distance*.001,closest,held*Traffic.STEP])
	quit(int(errors!=0))

func exercise(s,sim: Traffic):
	for pn in 2:
		var start := sim.phase[0]
		var stop := sim.paths[0].sample(start+11.)
		g.players[pn].position = Vector3(stop.x,.03,stop.y)
		for f in 30:
			sim.advance(s,.2)
		var gap := stop.distance_to(sim.centre[0])
		check(sim.pace[0]==0 and gap>2.9 and gap<4.05,"soft stop for player "+str(pn)+" gap "+str(gap))
		g.players[pn].position = s.D.PLAZA+Vector3(pn,0,0)
		for f in 15:
			sim.advance(s,.2)
		check(sim.pace[0]>4.2 and sim.phase[0]>start+12.,"restart")
	var rig = s.rigs[1]
	var home: Transform3D = rig.transform
	var pos := sim.paths[0].sample(sim.phase[0]+14.7)
	rig.position = Vector3(pos.x,0.,pos.y)
	for i in 29:
		sim.advance(s,.2)
	check(sim.pace[0]==0 and sim.centre[0].distance_to(pos)>4.4,"parked vehicle")
	rig.transform = home
	for f in 10:
		sim.advance(s,.2)
	check(sim.pace[0]>1.5,"released lane")
	var watch := sim.phase[0]
	var serial := sim.serial
	var offset := Vector3(190.0,0.,-306.)
	s.rebase(offset)
	check(sim.phase[0]==watch and s.scenery.position==-offset,"stable through local origin change")
	s.rebase(Vector3.ZERO)
	for f in 60:
		g.tick(1./60)
		await physics_frame
	check(sim.serial==serial+5,"one clock per street")
	var pet: Dictionary = s.pets.animals[0]
	var initial: Vector2 = pet.pos
	pet.pos = sim.paths[0].sample(sim.phase[0]+7.1)
	sim.player_blocks(s)
	check(sim.shoo[0].length()>.9 and sim.limit(0)<6.,"car and animal anticipate one another")
	pet.pos = initial
	var index := Traffic.L.new()
	var verge := Vector2(-71.,-7.)
	index.index([[1,8,-284,-28,0,0,1,1]])
	var clear := sim.skirt(index,verge,Vector2.RIGHT)
	check(is_equal_approx(clear.y,-8.31) and not index.covered(clear,.49),"step round a player-built flowerbed")
	index.index([[1,16,-284,-28,0,0,1,1]])
	check(sim.skirt(index,verge,Vector2.RIGHT)==verge,"floor tiles remain walkable")

func messages(sim: Traffic):
	var replica := Traffic.new()
	replica.build()
	var data := sim.packet()
	check(data.size()==244 and replica.receive(data),"first sync")
	for i in N:
		check(sim.centre[i].distance_to(replica.centre[i])<.003 and absf(sim.pace[i]-replica.pace[i])<=.026,"millimetre route position "+str(i))
	check(not replica.receive(data),"duplicate")
	check(not replica.receive(data.slice(0,-1)),"truncated")
	var raw := data.duplicate()
	raw.encode_u32(0,sim.serial-1)
	check(not replica.receive(raw),"late sequence")
	raw.encode_u32(0,sim.serial+1)
	raw.encode_u32(4,0)
	raw[-1] = 255
	var prev := replica.phase.duplicate()
	check(not replica.receive(raw) and replica.phase==prev,"invalid last speed, atomic rejection")
	raw[-1] = data[-1]
	raw.encode_u32(4,4294967295)
	check(not replica.receive(raw),"reject impossible distance")
	sim.serial += 50
	sim.phase[0] = sim.paths[0].length-.018
	sim.locate(0)
	check(replica.receive(sim.packet()),"recover after loss")
	sim.step()
	sim.serial += 1
	check(sim.phase[0]<4. and replica.receive(sim.packet()) and replica.centre[0].distance_to(sim.centre[0])<.003,"loop seam")
	var old := sim.serial
	g.on_packet("Y",data)
	check(sim.serial==old,"guest cannot change traffic")

func visuals(s,sim: Traffic):
	g.calendar.restore(1901.)
	for i in [0,1,2,3,4,6,24,31,42]:
		var p := sim.centre[i]
		g.players[0].position = Vector3(p.x+4.,B.elevation(p)+.1,p.y+4.)
		sim.draw(s,1./60)
		var model: Dictionary = sim.visuals[i]
		var node: Node3D = model.root
		check(node.visible and node.find_children("*","CollisionObject3D",true,false).is_empty(),"separate mesh "+str(i))
		check(s.contacts.users[i].get_parent()==s.scenery,"collider independent of culling "+str(i))
		check(s.flat(node.position).distance_to(p)<.12,"pose "+str(i))
		if i<CARS:
			check(model.headlights and node.find_children("*","SpotLight3D",true,false).is_empty() and model.spokes.size()==4,"night running gear uses the street batch")
			var wheels: MultiMesh = model.rims.multimesh
			check(wheels.instance_count==4 and model.rims.visible and wheels.mesh.get_surface_count()==1,"a single batch for all hubs")
			# The headless rendering server does not store GPU transforms.
			# Verify inputs everywhere, and read all four matrices on a GPU.
			check(model.wheel_at==sim.shown[i] and wheels.mesh.surface_get_array_index_len(0)>0,"hub motion follows lane distance")
			for j in 4:
				var centre := Vector3(-1.029 if j<2 else 1.029,.345,(model.nose-.537)*(-1. if j%2==0 else 1.))
				check(centre.is_equal_approx(model.spokes[j]),"wheel centre")
				if DisplayServer.get_name()!="headless":
					var hub := wheels.get_instance_transform(j)
					check(hub.origin.is_equal_approx(centre) and hub.basis.is_equal_approx(Basis(Vector3.RIGHT,fmod(sim.shown[i]/.345,TAU))),"axle and rolling phase")
			if i==24:
				check(absf(node.position.y-B.elevation(p))<.06,"terrain altitude")
		else:
			check(node.scale.x<.91 and node.hands.size()==2,"pedestrian gait")
	g.calendar.restore(804.)
	g.players[0].position = s.D.PLAZA
	sim.draw(s,.016)
	check(not sim.visuals[24].root.visible,"far vehicle culled")

func soak():
	var sim := Traffic.new()
	sim.build()
	# Isolate traffic from player or animal intervention in this deterministic run.
	var stuck := PackedInt32Array()
	var moved := PackedFloat32Array()
	stuck.resize(N)
	moved.resize(N)
	for frame in 12000:
		sim.step()
		for i in N:
			moved[i] += sim.pace[i]*Traffic.STEP
			stuck[i] = stuck[i]+1 if sim.pace[i]<.07 else 0
			held = maxi(held,stuck[i])
			for j in range(i+1,N):
				var a := sim.centre[j]-sim.centre[i]
				if a.length_squared()>36.:
					continue
				if j<CARS:
					closest = minf(a.length(),closest)
				var wi := .972 if i<CARS else .425
				var wj := .972 if j<CARS else .425
				var li: float = Models.BODY[Models.style(i)] if i<CARS else .381
				var lj: float = Models.BODY[Models.style(j)] if j<CARS else .381
				if axes(a,sim.forward[i],sim.forward[j],wi,wj,li,lj) and axes(a,sim.forward[j],sim.forward[i],wj,wi,lj,li):
					check(false,"overlap of %d and %d at time %.1f at %s and %s"%[i,j,frame*.2,sim.centre[i],sim.centre[j]])
	for i in N:
		check(moved[i]> (8400 if i<CARS else 2000),"route continues "+str(i))
		distance += moved[i]
	check(held*Traffic.STEP<30.,"no gridlock")

func axes(a: Vector2,v: Vector2,b: Vector2,wi: float,wj: float,li: float,lj: float) -> bool:
	var co := absf(v.dot(b))
	var si := absf(v.cross(b))
	return absf(a.dot(v)) < li+lj*co+wj*si and absf(a.cross(v)) < wi+wj*co+lj*si
