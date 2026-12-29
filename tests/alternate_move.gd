extends "res://tests/drop.gd"
# Isolate the receiving zone. The rigid body always lands under physics.
# Never set the score, delivery flag, freeze state or wallet contents.
func land(i: int,offset: Vector3,velocity: Vector3,angle: float):
	var b := g.loads[i]
	var size: Vector3 = g.Catalog.DATA[i][2]
	b.transform = Transform3D(Basis(Vector3.UP,angle),g.route.target_map[i]+offset+Vector3.UP*size.y*.5)
	b.sleeping = false
	b.linear_velocity = velocity
	b.angular_velocity = Vector3.ZERO
	b.force_update_transform()

func run():
	var remote := SubViewport.new()
	remote.own_world_3d = true
	root.add_child(remote)
	var partner := Game.new()
	remote.add_child(partner)
	root.add_child(g)
	partner.my = 1
	for side in [g,partner]:
		side.create_game(side==g)
		side.setup_work()
		side.online = true
		side.book.path = "res://.tests/alt_move_%d_%d_%d.json"%[OS.get_process_id(),side.my,Time.get_ticks_usec()]
	for id in [3,10,11]:
		g.configure_work(id,false)
		g.round_id += 1
		await steps(3)
		var paid: int = g.book.data.rows.size()
		var parcel := 9 if g.move_required(9) else 8
		var goal: int = g.moving_count()
		check(goal==(12 if g.light_order else 20),"manifest size")
		land(parcel,Vector3(0,-12,0),Vector3.DOWN,PI)
		await steps(3)
		check(g.loads[parcel].position.distance_to(g.route.start_map[g.origin_slot(parcel)])<1.5,"rescue below floor")
		land(parcel,Vector3(0,.11,0),Vector3.RIGHT*1.7,PI)
		await steps(10)
		check(g.work_done==0,"passing through must settle first")
		await steps(95)
		check(g.work_done==1,"horizontal momentum lands the box")
		for batch in 2:
			for j in range(19,0,-1):
				if not g.move_required(j) or j==parcel or j%2!=batch: continue
				land(j,Vector3(.07,.35+.1*(j%3),-.06),Vector3(-.12,-.3,.07),PI)
			await steps(118)
			partner.on_packet("F",g.live_frame())
			check(g.work_done==partner.work_done and g.bay==partner.bay,"reverse batches sync")
		check(g.work_done==goal-1 and not g.finished and g.book.data.rows.size()==paid,"all but sofa, job "+str(id)+" slots "+str(g.bay))
		land(0,Vector3(0,.58,0),Vector3.DOWN*.4,PI)
		await steps(155)
		partner.on_packet("F",g.live_frame())
		check(g.finished and partner.finished and partner.work_done==goal,"sofa last, job "+str(id))
		check(g.book.data.rows.size()==paid+1,"one payment after continued physics")
		print("job ",id," delivered ",g.work_done," transactions ",g.book.data.rows.size()-paid)
	g.free()
	remote.free()
	await process_frame
	if not failures: print("PASS three full manifests in reverse batches, slides, rotated drops, fall rescue, sofa last, one payment per job")
	quit(int(failures>0))
