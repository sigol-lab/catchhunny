extends "res://jobs/dispatch.gd"
## A stationary view of the yard through its closed gate. Build the same
## geometry as the working site and share materials and mesh caches. No extra
## players, vehicles from the manifest, sun, camera or simulation are active.
var my := 0
var online := false
var covered := []
var streaming := false
var original_job := -1
var room_number := -1

func fill(g,id: int,progressive:=false):
	rehearsal = true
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
		for k in 2:
			players.append(CharacterBody3D.new())
			players[k].collision_layer = 0
			add_child(players[k])
		sofa.freeze = true
		sofa.collision_layer = 0
		truck.collision_layer = 0
		add_child(sofa)
		add_child(truck)
		site = FIELDS[Atlas.trade(id)].new()
		# Use the final parent from the start. Reparenting a complete
		# job at the gate rebuilds both broad phase and render instances.
		site.position = g.site.Roads.origin(id)
		g.add_child(site)
		if progressive: site.hide()
		site.enter(self,id,true,progressive)
	else:
		position = g.site.Roads.origin(id)
		create_game(false)
		if progressive:
			hide()
			for actor in players: actor.collision_layer = 0
			original_job = id
			streaming = true
			return
		setup_work()
		configure_work(id,true)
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
	if room_number<0:
		setup_work()
		room_number = 0
		return
	if original_job in MOVES or original_job==Job.BIG_CLEAN:
		if not route:
			route = Route.new()
			add_child(route)
			route.begin_build(self,maxi(0,MOVES.find(original_job)))
			return
		if room_number<8:
			route.build_section(room_number)
			room_number += 1
			return
		if not estates.has(route.style):
			route.finish_build()
			estates[route.style] = route
			return
	configure_work(original_job,true)
	streaming = false
	reveal(g,original_job)
	show()

func take_house(g):
	# Only static architecture crosses to the full game. Furniture,
	# grips, the van, and saved work are set up by the real crew.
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
