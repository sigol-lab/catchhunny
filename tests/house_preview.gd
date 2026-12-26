extends "res://tests/field_preview.gd"
## Exercise all eleven original layouts both from the road and from a
## standalone job. A used workshop must not keep a wall across the road.
const ADDRESSES := [3,10,11,5,9,7,8,0,1,2,4]
const WORKSHOPS := [7,8,9]
const HOUSES := [3,5,10,11]
var early := false
var transferred := 0

func yard():
	if at in HOUSES: return g.route
	return g.site

func entrance(roadside: bool):
	if at not in HOUSES and at not in WORKSHOPS: return
	var ground = yard().ground
	var z: float = D.R.LOTS[at][2]
	var ray := PhysicsRayQueryParameters3D.create(Vector3(0,.9,z+1.2),Vector3(0,.9,z-1.2),1)
	var hit := g.get_world_3d().direct_space_state.intersect_ray(ray)
	check((not hit.has("collider") or hit.collider!=ground) if roadside else hit.get("collider")==ground,"open curb "+str(roadside)+" "+str(hit.get("collider")))
	check(yard().roadside==roadside,"matching layout")
	if at==g.Job.BIG_CLEAN:
		check(g.clean_yard.get_parent()==g and g.litter.size()==60 and g.mess.size()==24,"one cleanup inventory")
		for obj in g.litter:
			check(is_instance_valid(obj) and obj.collision_layer==16,"live waste")
	if at in HOUSES:
		check(g.route.g==g and g.route.start_map.size()==20 and g.route.target_map.size()==20,"rooms and destinations")
		if g.route.ivy: check(g.route.screens.game==g,"divider owner")
		if at!=5:
			check(g.loads.size()==20,"all furniture")
			for j in g.loads.size(): check(g.loads[j].visible,"item "+str(j))
	else:
		check(g.site.game==g,"workshop owner")
		if at!=9:
			for i in g.garage.stack_panels.size():
				check(g.garage.stack_panels[i].material_override==g.paint(g.garage.FLEET[g.garage.car_style(i)]),"stack color")

func exercise(town,replica: bool):
	town.new_ticket(at)
	approach(town,149.)
	g.visit.show_street(g)
	var view = g.visit.preview
	check(is_instance_valid(view),"street view")
	if not is_instance_valid(view): return
	var ticks := 0
	while not early and view.streaming and ticks<100:
		check(not view.visible,"partial scene hidden")
		await physics_frame
		g.visit.show_street(g)
		ticks += 1
	var scene
	if not early:
		check(not view.streaming and view.visible,"ready")
		scene = view.route if at in HOUSES else view.site
	approach(town,0.)
	town.travel_tick(.58)
	g.visit.incoming = replica
	g.round_id += 1
	g.configure_work(at,replica)
	await physics_frame
	check(g.street_plot and g.job==at and not is_instance_valid(view),"preview consumed")
	if is_instance_valid(scene):
		check(scene==yard(),"reused")
		transferred += 1
	entrance(true)
	if not replica: g.tick(1./60)
	g.animate(1./60)
	check(g.live_frame().size()<=1076,"packet")
	g.configure_work(g.Job.VILLAGE,replica)
	await physics_frame
	check(g.site==town and town.ticket<0,"normal exit")
	print("house ",at," guest ",replica," force ",early," stages ",ticks)

func run():
	root.add_child(g)
	g.create_game(false)
	g.setup_work()
	g.book.memory_only = true
	g.started = true
	g.online = true
	for replica in [false,true]:
		g.my = int(replica)
		g.configure_work(g.Job.VILLAGE,replica)
		await physics_frame
		for id in ADDRESSES:
			at = id
			early = false
			await exercise(g.site,replica)
			if at in HOUSES or at in WORKSHOPS:
				g.configure_work(at,replica)
				await physics_frame
				entrance(false)
				g.configure_work(g.Job.VILLAGE,replica)
				await physics_frame
			early = true
			await exercise(g.site,replica)
			var town = g.site
			town.new_ticket(at)
			approach(town,100.)
			g.visit.show_street(g)
			var partial = g.visit.preview
			for i in id%4: g.visit.show_street(g)
			town.new_ticket(-1)
			g.visit.show_street(g)
			check(not is_instance_valid(partial),"old property removed")
			await physics_frame
	check(transferred>=5,"transfer count "+str(transferred))
	g.started = false
	g.free()
	await process_frame
	if not errors: print("PASS original 11 layouts, staggered and immediate entry on both peers, 14 standalone transitions, 22 cancellations")
	quit(int(errors>0))
