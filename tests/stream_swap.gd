extends "res://tests/field_preview.gd"
## The first approach in a fresh process starts with cold special-vehicle
## models. A second order in the same world shares two of those models.
const Fleet = preload("res://jobs/fleet_model.gd")

func overlap(cancel: bool):
	var main = g.site
	main.new_ticket(42)
	var b = g.roster.ensure(g)
	b.site.new_ticket(44)
	var midpoint: Vector3 = main.gate().lerp(b.site.gate(),.5)+Vector3.BACK*135.
	for unit in [g,b]:
		for k in 2: D.stand(unit,k,midpoint+Vector3.RIGHT*k)
		unit.visit.show_street(unit)
		check(unit.visit.preview and unit.visit.preview.streaming,"two cold approaches")
	var show = g.visit.preview.site
	var depot = b.visit.preview.site
	var dropped := false
	for i in 300:
		if cancel and not dropped and i==3:
			g.roster.clear(g)
			check(not is_instance_valid(depot) and not is_instance_valid(b),"cancel second field with room")
			dropped = true
		if not dropped:
			b.visit.show_street(b)
		g.visit.show_street(g)
		if not g.visit.preview.streaming and (dropped or not b.visit.preview.streaming): break
		await physics_frame
	check(not g.visit.preview.streaming and show.rigs.size()==12,"all special vehicles")
	for i in show.rigs.size():
		var r = show.rigs[i]
		check(r.fleet_model and r.fleet_model.model and Fleet.cache.has(r.kind),"complete model "+str(i))
	if cancel:
		check(dropped,"cancelled during approach")
	else:
		check(not b.visit.preview.streaming and depot.rigs.size()==3,"joint fleet")
		for r in depot.rigs:
			check(r.fleet_model and r.fleet_model.model and r.fleet_model.model!=show.rigs[r.kind-13].fleet_model.model,"same source, independent models")
		g.roster.clear(g)
	check(not is_instance_valid(depot) and is_instance_valid(show),"independent property lifetime")
	main.new_ticket(-1)
	g.visit.show_street(g)
	check(not is_instance_valid(show),"old showroom removed")
	await physics_frame

# Stop during a row, not just while parsing a model. Forcing an expired
# deadline after each complete item makes the cut independent of CPU speed.
func detail_swap(id: int,key: String,total: int,cancel: bool):
	at = id
	var town = g.site
	town.new_ticket(id)
	approach(town,150.)
	g.visit.show_street(g)
	var work = g.visit.preview.site
	var target := total/3+1
	if id in [20,21]:
		# Stop partway through the second facade in both manifests.
		target = 141
	for i in 500:
		if not work.assembling or work.get(key).size()>=target: break
		work.slice_until = 1
		work.build_more.emit()
	var n: int = work.get(key).size()
	check(n>=target and n<total and work.assembling and not work.visible,"hidden partial "+key+" "+str(n))
	check(g.site==town and not g.prepared_field,"no premature handover")
	if cancel:
		town.new_ticket(-1)
		g.visit.show_street(g)
		check(not is_instance_valid(work) and not g.visit.preview,"drop partial "+key)
	else:
		approach(town,0.)
		town.travel_tick(.6)
		g.configure_work(id,false)
		check(work==g.site and work.visible and not work.assembling,"complete on arrival "+key)
		check(work.get(key).size()==total,"no duplicated parts "+key)
		g.tick(1./60.)
		g.configure_work(41,false)
		check(g.site==town,"same town after entry "+key)
	await physics_frame
	check(not is_instance_valid(work),"released "+key)

func run():
	root.add_child(g)
	g.create_game(false)
	g.setup_work()
	g.book.memory_only = true
	g.started = true
	g.online = true
	g.configure_work(41,false)
	await physics_frame
	await overlap(false)
	await overlap(true)
	# Force the two suspension points around a previously unseen source.
	# Abort the first pass, then ask for an immediate entrance the next.
	for stop in [true,false]:
		Fleet.cache.erase(13)
		var town = g.site
		town.new_ticket(42)
		approach(town,150.)
		g.visit.show_street(g)
		var work = g.visit.preview.site
		for i in 50:
			if work.reading_model==13: break
			g.visit.show_street(g)
		check(work.reading_model==13,"new GLB suspended")
		if stop:
			town.new_ticket(10)
			approach(town,150.)
			g.visit.show_street(g)
			check(not is_instance_valid(work) and g.visit.drawing==10,"replace suspended job")
			town.new_ticket(-1)
			g.visit.show_street(g)
		else:
			approach(town,0.)
			town.travel_tick(.6)
			g.configure_work(42,false)
			check(g.site==work and g.site.rigs.size()==12 and not work.assembling,"join before model ready")
			g.configure_work(41,false)
		await physics_frame
	var full := "--full-orders" in OS.get_cmdline_user_args()
	for cancel in [true,false]:
		for id in [20,21]: await detail_swap(id,"products",324 if full else 216,cancel)
		await detail_swap(45,"lanterns",96 if full else 48,cancel)
		for id in [46,47]: await detail_swap(id,"tiles",144 if full else 90,cancel)
	g.started = false
	g.free()
	await process_frame
	if not errors: print("PASS overlapping machine and depot jobs, all 12 GLBs, cancel second world, swap in flight, early arrival and ten partial facade, light and road transitions")
	quit(int(errors>0))
