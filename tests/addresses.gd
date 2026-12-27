extends SceneTree
const Session = preload("res://net/session.gd")
const Drive = preload("res://tests/drive_steps.gd")
const R = Drive.R
const D = Drive.D
var g := Session.new()
var guest := Session.new()
var failed := 0
var runs := 0

func _initialize():
	call_deferred("run")

func check(ok: bool,msg: String):
	if not ok:
		failed += 1
		if failed<30:
			print("FAIL ",msg)

func init_peer(node,p: int):
	if p==0:
		root.add_child(node)
	else:
		var viewport := SubViewport.new()
		viewport.own_world_3d = true
		root.add_child(viewport)
		viewport.add_child(node)
	node.my = p
	node.create_game(false)
	node.setup_work()
	node.online = true
	node.started = true
	node.book.path = "res://.tests/road_%d_%d.json"%[OS.get_process_id(),p]
	node.configure_work(41,p==1)

func static_checks():
	var found := {}
	for row in R.ROWS:
		for id in row:
			var t := str(id)
			check(not found.has(id) and R.LOTS.has(id),"unique "+t)
			check(D.resident(id)>=0 and not R.name_at(R.gate(id)).is_empty(),"address "+t)
			var rect := R.plot(id).grow(1.0)
			check(Rect2(-R.LIMIT,R.LIMIT*2).encloses(rect),"outside "+t)
			check(not rect.intersects(Rect2(-R.CORE,2*R.CORE)),"in village square "+t)
			for r in found:
				check(not rect.intersects(found[r]),"intersection "+t+" "+str(r))
			found[id] = rect
			for s in R.STREETS:
				check(not rect.intersects(Rect2(-680,s-6,1360,12)),"street "+t)
			for x in R.MERIDIANS+[62]:
				check(not rect.intersects(Rect2(x-9,-470,18,940)),"lane "+t)
			check(R.vehicles(id).size()<=R.kits(id).size() and R.kits(id).size()<=2,"packing capacity "+t)
			if id in R.M.SITES or id in [0,1,2]:
				check(not R.vehicles(id).is_empty(),"work needs transport "+t)
	for id in R.M.SITES+[0,1,2,40,42]:
		check(found.has(id),"unreachable "+str(id))

func mirror():
	var wire := g.live_frame()
	check(wire.size()<=1076,"packet overflow")
	guest.on_packet("F",wire)
	check(guest.job==g.job and guest.round_id==g.round_id,"matching job "+str(g.job))
	check(guest.street_plot==g.street_plot,"matching space "+str(g.job))

func cross_gate(id: int):
	var south: float = R.LOTS[id][2]
	for direction in [-1,1]:
		var goal: float = south+(-1.12 if direction<0 else 3.18)
		for step in 128:
			var ready := true
			for pn in 2:
				var need: bool = direction*(goal-g.players[pn].position.z)>0.03
				g.motion[pn] = Vector2(0,direction) if need else Vector2.ZERO
				ready = ready and not need
			if ready:
				break
			g.tick(1.0/60)
			await physics_frame
		for pn in 2:
			var pos: Vector3 = g.players[pn].position
			check(absf(goal-pos.z)<0.8 and absf(pos.y)<0.81,"gate obstructed %d side %d (need %.2f, at %s)"%[id,pn,goal,pos])
			if absf(goal-pos.z)>0.8:
				Drive.stand(g,pn,Vector3((pn*2-1)*0.694,0,goal))
		g.motion = [Vector2.ZERO,Vector2.ZERO]
		check(g.visit.gate_ready(g)==(direction>0),"exit authorization "+str(id))

func visit(id: int) -> bool:
	var old = g.site
	Drive.ask(g,id)
	var title := str(id)
	if g.job!=41 or old.ticket!=id:
		check(false,"did not accept in town "+title)
		return false
	check(not g.street_plot,"jump on acceptance "+title)
	mirror()
	check(guest.site.ticket==id,"guest manifest "+title)
	var err := Drive.approach(g)
	if err:
		check(false,err+" at "+title)
		return false
	check(g.parked_town==old,"town was replaced "+title)
	check(g.parked_town.scenery.position.is_equal_approx(-R.origin(id)),"anchored "+title)
	check(g.visit.gate_ready(g),"arrival position "+title)
	for j in 2:
		var p: Vector3 = old.check_in()+Vector3((j*2-1)*0.675,0.055,0.282)
		check(g.players[j].position.distance_to(p)<0.004,"changed location "+title)
	if g.field_job():
		check(absf(g.site.area.y-R.LOTS[id][2])<0.001 and absf(g.site.area.x-R.LOTS[id][0])<0.001,"size "+title)
	for pair in g.visit.incoming_cars:
		var car = old.rigs[pair[0]]
		check(not car.visible,"duplicate "+title)
		check(pair[1].is_visible_in_tree() and pair[1].collision_layer!=0,"invisible working vehicle "+title)
		check(pair[1].position.distance_to(car.position)<0.01,"vehicle snapped "+title)
	var msg := {"round":float(g.round_id),"state":g.visit.outside.to_byte_array().hex_encode()}
	if id%2==0:
		guest.visit.receive(guest,msg)
	mirror()
	if id%2:
		guest.visit.receive(guest,msg)
	check(guest.parked_town!=null and guest.parked_town.ticket==id,"guest arrival "+title)
	check(guest.visit.incoming_cars.size()==g.visit.incoming_cars.size(),"guest vehicle handoff "+title)
	for n in 4:
		g.tick(1.0/60)
		g.animate(1.0/60)
		guest.animate(1.0/60)
		mirror()
		guest.on_packet("T",g.visit.live_packet(g))
		await physics_frame
	check(g.visit.gate_ready(g),"safe apron "+title)
	await cross_gate(id)
	g.decide(1,"vote41")
	g.decide(0,"vote41")
	check(g.job==41 and g.site==old,"exit from "+title)
	if g.job!=41:
		return false
	mirror()
	for side in [g,guest]:
		check(side.site.ticket== -1 and side.parked_town==null,"finished ticket "+title)
		check(side.village.index.fixed.size()>300,"street missing "+title)
		var belt = side.site.art.belt
		check(not belt.closures[id].disabled and not belt.fronts[id].visible,"gate closed "+title)
		check(belt.last_lot!=null and belt.last_lot.number==id and belt.last_lot.get_child_count()>4,"work missing from street "+title)
		for r in side.site.rigs:
			check(r.visible and r.collision_layer!=0,"missing car "+title+" "+str(r.machine_id))
	await physics_frame
	runs += 1
	return true

func run():
	init_peer(g,0)
	init_peer(guest,1)
	await physics_frame
	static_checks()
	for id in R.LOTS:
		print("address ",id)
		if not await visit(id):
			break
	for side in [g,guest]:
		side.online = false
		side.started = false
		side.configure_work(0,true)
	await process_frame
	if not failed and runs==R.LOTS.size():
		print("PASS all ",R.LOTS.size()," distinct road addresses, gated work, hand loading, machinery transfer, compact packets, 2P scenes, physical return and both message orders")
	else:
		print("FAILED ",failed," after ",runs)
	quit(int(failed>0 or runs!=R.LOTS.size()))
