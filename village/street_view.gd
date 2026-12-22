extends "res://jobs/dispatch.gd"
## A stationary view of the yard through its closed gate. Build the same
## geometry as the working site and share materials and mesh caches. No extra
## players, vehicles from the manifest, sun, camera or simulation are active.
var my := 0
var online := false

func fill(g,id: int):
	rehearsal = true
	street_plot = true
	meshes = g.meshes
	mats = g.mats
	book = g.book
	create_game(false)
	setup_work()
	round_id = g.round_id+1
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
					n.hide()
					if n is CollisionObject3D:
						n.collision_layer = 0
			else:
				r.chip.hide()
	position = g.site.Roads.origin(id)
	barrier(g,self,g.site.Roads.LOTS[id][2])

static func barrier(g,parent: Node3D,south: float):
	var plank: Node3D = g.group(parent,Vector3(0,0,south+0.13))
	for side in [-1,1]:
		g.box(plank,Vector3(side*4.168,0.644,0),Vector3(8.306,0.358,0.178),g.RED)
		g.box(plank,Vector3(side*7.809,0.517,0),Vector3(0.31,1.191,0.404),g.DARK)
		for k in 7:
			g.box(plank,Vector3(side*(0.524+1.217*k),0.641,0),Vector3(0.426,0.341,0.201),g.MILK).rotation.z = 0.348
	g.batch_props(plank)
