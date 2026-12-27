extends SceneTree
## Compare the no-preview path (late arrival) and an approach on foot to
## the same address. Exercise identical public site setup on both paths.
const D = preload("res://tests/drive_steps.gd")
const Game = preload("res://net/session.gd")
var g := Game.new()
var errors := 0
var at := -1
var totals := [[],[]]
var spread := false
var cost := []
var resumes := 0

func approach(town,away: float):
	for k in 2:
		D.stand(g,k,town.check_in()+Vector3.RIGHT*(k*2-1)+Vector3.BACK*away)

func step_load():
	var start := Time.get_ticks_usec()
	g.visit.show_street(g)
	cost.append(Time.get_ticks_usec()-start)

func interrupt(town):
	for id in D.R.LOTS:
		if id<Game.Atlas.FIRST: continue
		town.new_ticket(id)
		approach(town,158.)
		g.visit.show_street(g)
		var old = g.visit.preview.site
		for i in id%4: g.visit.show_street(g)
		if g.visit.preview.streaming: resumes += 1
		town.new_ticket(-1)
		g.visit.show_street(g)
		check(not is_instance_valid(old),"remove partial field "+str(id))
		await physics_frame
	check(resumes>0,"cancel during construction")
	# Arrive sooner than the background work through a late join.
	town.new_ticket(42)
	approach(town,120.)
	g.visit.show_street(g)
	var early = g.visit.preview.site
	approach(town,0.)
	town.travel_tick(.6)
	g.visit.incoming = true
	g.configure_work(42,true)
	check(g.site==early and not g.site.assembling and g.site.rigs.size()==12 and g.site.visible,"force ready")
	g.configure_work(g.Job.VILLAGE,true)
	await physics_frame
	town.new_ticket(14)
	approach(town,144.)
	g.visit.show_street(g)
	# Leave the last job in progress and free the entire room.

func _initialize():
	call_deferred("run")

func check(ok: bool,why: String):
	if not ok:
		print("FAIL ",at," ",why)
		errors += 1

func geometry(site) -> Array:
	var result := []
	for shape in site.ground.get_children():
		if shape is CollisionShape3D and shape.shape is BoxShape3D:
			result.append([shape.transform,shape.shape.size,shape.disabled])
	for r in site.rigs:
		result.append([r.kind,r.visible,r.collision_layer,r.collision_mask])
		check(r.controls_cab.calendar==g.calendar or not r.controls_cab.motorized,"cabin clock")
		for part in site.vehicle_parts[r.machine_id]:
			result.append([part.visible,part.collision_layer if part is CollisionObject3D else 0])
	for b in site.goods:
		result.append([b.visible,b.collision_layer,b.freeze])
	return result

func compare(id: int,replica: bool):
	at = id
	var packet := PackedFloat32Array()
	var expected := []
	for prepared in [false,true]:
		var town = g.site
		town.new_ticket(id)
		approach(town,152. if spread and prepared else 0.)
		var shown
		if prepared:
			step_load()
			shown = g.visit.preview.site
			var n := 1
			while g.visit.preview.streaming and n<600:
				check(not shown.visible,"no incomplete scenery")
				await physics_frame
				step_load()
				n += 1
			check(not g.visit.preview.streaming and shown.visible,"field available")
			if spread:
				print("steps ",g.my," ",id," ",n," peak ",cost.max()," total ",cost.reduce(func(a,b):return a+b))
				cost.clear()
			approach(town,0.)
			check(shown.game!=g and shown.position==D.R.origin(id),"preview offset")
			await physics_frame
		else:
			check(not g.visit.preview,"cold start")
		town.travel_tick(.57)
		check(town.ready_for_work,"trigger")
		g.visit.incoming = replica
		var start := Time.get_ticks_usec()
		g.configure_work(id,replica)
		totals[int(prepared)].append(Time.get_ticks_usec()-start)
		check(g.street_plot and g.site.game==g and g.site.get_parent()==g and g.site.position==Vector3.ZERO,"live field")
		check(not g.visit.preview and not g.prepared_field,"no spare")
		if prepared: check(is_instance_valid(shown) and shown==g.site,"same field")
		var frame := PackedFloat32Array()
		g.site.pack(frame)
		if prepared:
			if packet!=frame:
				for j in mini(packet.size(),frame.size()):
					if packet[j]!=frame[j]: print("word ",j," ",packet[j]," received ",frame[j])
			check(packet==frame,"site packet")
			check(expected==geometry(g.site),"physical state")
		else:
			packet = frame
			expected = geometry(g.site)
		if not replica: g.tick(1./60)
		await physics_frame
		g.animate(1./60)
		g.configure_work(g.Job.VILLAGE,replica)
		check(g.site==town and town.ticket==-1,"return")
		await physics_frame
		if prepared: check(not is_instance_valid(shown),"dispose returned job")

func run():
	spread = "--stream" in OS.get_cmdline_user_args()
	root.add_child(g)
	g.create_game(false)
	g.setup_work()
	g.book.memory_only = true
	g.started = true
	g.online = true
	var address := 0
	for replica in [false,true]:
		g.my = int(replica)
		g.configure_work(g.Job.VILLAGE,replica)
		await physics_frame
		address = 0
		totals = [[],[]]
		for id in D.R.LOTS:
			if id<Game.Atlas.FIRST: continue
			await compare(id,replica)
			address += 1
		for row in totals:
			row.sort()
			print("gate CPU us player ",g.my," ",row[address/2],"/",row[address*95/100],"/",row[-1])
	var town = g.site
	town.new_ticket(14)
	D.stand(g,0,town.check_in())
	g.visit.show_street(g)
	var discarded = g.visit.preview.site
	town.new_ticket(-1)
	g.visit.show_street(g)
	check(not is_instance_valid(discarded),"cancel hides and removes field")
	if spread:
		await interrupt(town)
		print("partial cancellations ",resumes)
	g.started = false
	g.free()
	await process_frame
	check(address==37+preload("res://jobs/manifest.gd").NEW_TRADES.size(),"all field jobs and both practice yards "+str(address))
	if not errors: print("PASS identical physical layers, actors, goods and snapshots across ",address," cold and prepared fields on both peers, cancellation")
	quit(int(errors>0))
