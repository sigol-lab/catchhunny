extends "res://jobs/dispatch.gd"
## A stationary view of the yard through its closed gate. Build the same
## geometry as the working site and share materials and mesh caches. No extra
## players, vehicles from the manifest, sun, camera or simulation are active.
var my := 0
var online := false
var covered := []

func fill(g,id: int):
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
			add_child(players[k])
		sofa.freeze = true
		sofa.collision_layer = 0
		truck.collision_layer = 0
		add_child(sofa)
		add_child(truck)
		site = FIELDS[Atlas.trade(id)].new()
		# Use the final parent from the start. Reparenting a complete
		# job at the gate rebuilds both broad phase and render instances.
		g.add_child(site)
		site.enter(self,id,true)
		site.position = g.site.Roads.origin(id)
	else:
		create_game(false)
		setup_work()
		configure_work(id,true)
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
