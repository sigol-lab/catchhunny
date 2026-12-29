extends "res://jobs/dispatch.gd"
## A stationary view of the yard through its closed gate. Build the same
## geometry as the working site and share materials and mesh caches. No extra
## players, vehicles from the manifest, sun, camera or simulation are active.
var my := 0
var online := false
var covered := []
var streaming := false
var original_job := -1
var room_number := -2
var sections: Array[Callable] = []
var debris_ready := false
var structure_ready := false

func markers():
	for k in 2:
		players.append(CharacterBody3D.new())
		players[k].collision_layer = 0
		add_child(players[k])
	sofa.freeze = true
	sofa.collision_layer = 0
	truck.collision_layer = 0
	add_child(sofa)
	add_child(truck)

func compact_yard():
	# The working building supplies its own floor, equipment and boundary.
	# Only the layout references shared by configure_work are needed here.
	markers()
	training_area = group(self)
	training_ground = StaticBody3D.new()
	training_ground.collision_layer = 0
	training_area.add_child(training_ground)
	training_gate = group(training_area)
	training_horizon = group(training_area)
	training_stop = CollisionShape3D.new()
	training_ground.add_child(training_stop)
	bins = group(self)
	wash_ground = group(self)
	room_number = 0

func fill(g,id: int,progressive:=false):
	rehearsal = true
	light_order = g.light_order
	street_plot = true
	meshes = g.meshes
	mats = g.mats
	book = g.book
	round_id = g.round_id+1
	if id>=Atlas.FIRST:
		# The field owns all visible nodes. Its setup only needs two
		# position markers, not a second fully built playground.
		job = id
		guest_view = true
		markers()
		site = FIELDS[Atlas.trade(id)].new()
		# Use the final parent from the start. Reparenting a complete
		# job at the gate rebuilds both broad phase and render instances.
		site.position = g.site.Roads.origin(id)
		g.add_child(site)
		if progressive: site.hide()
		site.enter(self,id,true,progressive)
	else:
		position = g.site.Roads.origin(id)
		original_job = id
		streaming = true
		hide()
		if id in MOVES or id in [Job.SCRAP,Job.RESTORE,Job.REMODEL]:
			compact_yard()
		else:
			prepare_yard()
		if not progressive: advance(g,true)
		return
	streaming = field_job() and site.assembling
	if not streaming: reveal(g,id)

func advance(g,immediate: bool):
	if not streaming: return
	if original_job>=0:
		var end := Time.get_ticks_usec()+2400
		while streaming:
			advance_house(g)
			if not immediate and Time.get_ticks_usec()>=end: return
		return
	site.advance_build(immediate)
	streaming = site.assembling
	if not streaming: reveal(g,job)

func advance_house(g):
	if room_number==-2:
		create_crew(false,false)
		for actor in players: actor.collision_layer = 0
		room_number = -1
		return
	if room_number<0:
		setup_work()
		room_number = 0
		return
	if original_job in MOVES or original_job==Job.BIG_CLEAN:
		if not route:
			route = Route.new()
			add_child(route)
			sections = route.begin_build(self,maxi(0,MOVES.find(original_job)))
			return
		if not sections.is_empty():
			var step: Callable = sections.pop_front()
			step.call()
			if sections.is_empty(): estates[route.style] = route
			return
		if original_job in MOVES and loads.size()<Catalog.DATA.size():
			setup_cargo(2)
			return
		if original_job==Job.BIG_CLEAN and not debris_ready:
			if not clean_yard:
				build_bins()
			elif litter.size()<SCRAPS:
				build_debris(8)
			elif mess.size()<STAINS:
				build_spills(5)
			else:
				batch_props(clean_yard)
				debris_ready = true
			return
	if original_job==Job.BIG_WASH and van_tops.size()<FLEET.size():
		if not wash_accessories:
			build_wash_bays()
		else:
			build_vans(1)
		return
	if not structure_ready and original_job in [Job.SCRAP,Job.RESTORE]:
		if not garage:
			garage = Garage.new()
			add_child(garage)
		structure_ready = garage.build_step(self)
		return
	if not structure_ready and original_job==Job.REMODEL:
		if not inn:
			inn = Inn.new()
			add_child(inn)
		structure_ready = inn.build_step(self)
		return
	configure_work(original_job,true)
	streaming = false
	reveal(g,original_job)
	show()

func take_house(g):
	# Transfer a complete, unopened inventory only into an empty pool.
	# configure_work resets the items before the host applies real grips,
	# progress or saved placements. Never replace an existing pool.
	if not loads.is_empty() and g.loads.is_empty():
		for b in loads: b.reparent(g,false)
		for marker in bay_markers: marker.reparent(g.truck,false)
		g.loads = loads
		g.cargo_draw = cargo_draw
		g.cargo_name = cargo_name
		g.cargo_bands = cargo_bands
		g.bay_markers = bay_markers
		g.bay = bay
		g.settled = settled
		g.wobble = wobble
		g.cargo_motion = cargo_motion
	if wash_accessories and not g.wash_accessories:
		wash_accessories.reparent(g.training_area,false)
		for top in van_tops: top.reparent(g.truck,false)
		for brush in brushes: brush.reparent(g,false)
		g.wash_accessories = wash_accessories
		g.van_tops = van_tops
		g.brushes = brushes
	if clean_yard and not g.clean_yard:
		clean_yard.reparent(g,false)
		g.clean_yard = clean_yard
		g.receptacles = receptacles
		g.litter = litter
		g.litter_start = litter_start
		g.mess = mess
		g.erased = erased
		g.gone = gone
		g.thrower = thrower
		g.mops = mops
	if route and not g.estates.has(route.style):
		route.reparent(g,false)
		route.g = g
		if route.screens: route.screens.game = g
		g.estates[route.style] = route
	if inn and not g.inn:
		inn.reparent(g,false)
		inn.game = g
		g.inn = inn
	if garage and not g.garage:
		garage.reparent(g,false)
		garage.game = g
		g.garage = garage

func reveal(g,id: int):
	for body in players:
		body.hide()
		body.collision_layer = 0
	if moving_job() or id==Job.MOVE:
		truck.hide()
		truck.collision_layer = 0
	elif field_job():
		var wanted: Array = g.site.models().duplicate()
		for i in site.rigs.size():
			var r = site.rigs[i]
			if r.kind in wanted:
				wanted.erase(r.kind)
				for n in site.vehicle_parts[i]:
					covered.append([n,n.visible,n.collision_layer if n is CollisionObject3D else 0])
					n.hide()
					if n is CollisionObject3D:
						n.collision_layer = 0
		site.show()
	g.site.art.belt.fronts[id].hide()
	position = g.site.Roads.origin(id)
	barrier(g,self,g.site.Roads.LOTS[id][2])

func take_field():
	for row in covered:
		row[0].visible = row[1]
		if row[0] is CollisionObject3D:
			row[0].collision_layer = row[2]
	var field = site
	site = null
	field.position = Vector3.ZERO
	return field

static func barrier(g,parent: Node3D,south: float):
	var plank: Node3D = g.group(parent,Vector3(0,0,south+0.13))
	for side in [-1,1]:
		g.box(plank,Vector3(side*4.168,0.644,0),Vector3(8.306,0.358,0.178),g.RED)
		g.box(plank,Vector3(side*7.809,0.517,0),Vector3(0.31,1.191,0.404),g.DARK)
		for k in 7:
			g.box(plank,Vector3(side*(0.524+1.217*k),0.641,0),Vector3(0.426,0.341,0.201),g.MILK).rotation.z = 0.348
	g.batch_props(plank)
