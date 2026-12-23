extends SceneTree
const Game = preload("res://yard.gd")
const L = preload("res://village/layout.gd")
const Ctrl = preload("res://village/controller.gd")
const T = L.Town
const C = L.C
const Drive = preload("res://tests/drive_steps.gd")
var g := Game.new()
var guest := Game.new()
var viewport := SubViewport.new()
var failed := 0
var save := "res://.tests/fields_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
var site
var data

func _initialize():
	call_deferred("start")

func check(ok: bool,msg: String):
	if not ok:
		failed += 1
		if failed<11:
			print("FAIL ",msg)

func start():
	viewport.own_world_3d = true
	root.add_child(viewport)
	root.add_child(g)
	viewport.add_child(guest)
	for peer in [g,guest]:
		peer.set_process(false)
		peer.set_physics_process(false)
		peer.started = true
		peer.online = true
		peer.book.path = save+"_%d.json"%peer.get_instance_id()
		peer.enter()
	guest.my = 1
	g.book.path = save
	g.configure_work(41,false)
	await physics_frame
	site = g.site
	data = g.village
	check(g.bounds.size==Vector2(2280,1500),"full extent")
	check(site.residents.size()==21 and site.rigs.size()==10,"residents and rides")
	check(g.live_frame().size()==1076,"wire budget")
	guest.on_packet("F",g.live_frame())
	check(guest.job==41,"guest visit")
	for k in 8:
		g.tick(1.0/60)
		g.animate(1.0/60)
		guest.on_packet("F",g.live_frame())
		guest.animate(1.0/60)
		await physics_frame
	explore()
	decoration()
	ground_cover()
	await physics_frame
	resume()
	await physics_frame
	while_working()
	await physics_frame
	await cart_after_shift()
	for peer in [g,guest]:
		peer.started = false
		peer.online = false
		peer.configure_work(0,false)
	await process_frame
	if not failed:
		print("PASS seamless 2280x1500 town, resident-only requests, all 96 facilities, live 2P landscaping, quote & conflict, seats, undo and host reload")
	quit(mini(1,failed))

func explore():
	var offered := []
	for i in T.FOLK.size():
		var friend: Node3D = site.residents[i]
		g.players[1].position = friend.position+Vector3(0,0.04,1.72)
		check(site.nearby_resident(1)==i,"talk to "+T.FOLK[i][0])
		for job in T.FOLK[i][5]:
			g.decide(1,"vote%d"%job)
			check(g.votes==[-1,job],"job %d"%job)
			g.decide(1,"decline")
			offered.append(job)
	for i in g.Wallet.JOBS.size():
		if i==41: continue
		check(i in offered and i<T.STORIES.size(),"every job is reachable "+str(i))
	g.players[1].position = Vector3(52,0.03,0)
	g.decide(1,"vote9")
	check(g.votes==[-1,-1],"no remote proposals")
	for z in T.BRIDGES:
		var q := PhysicsRayQueryParameters3D.create(Vector3(51,0.5,z),Vector3(73,0.5,z),1)
		check(not g.get_world_3d().direct_space_state.intersect_ray(q),"bridge")
	var bank := PhysicsRayQueryParameters3D.create(Vector3(52,0.5,0),Vector3(55,0.5,0),1)
	check(not g.get_world_3d().direct_space_state.intersect_ray(bank).is_empty(),"bank")
	g.players[1].position = Vector3(0.96,0.03,5.8)
	g.open_design()
	check(g.town_editor.active and not g.hud.visible,"design")
	for i in 12:
		g.town_editor.choose_group(i)
		for j in 8:
			g.town_editor.choose(j)
			g.town_editor.dye((j+i)%10)
			g.town_editor.turn(1)
			g.town_editor.update(0.016)
			check(g.town_editor.sample.get_child_count()>=5,"preview")
	g.town_editor.close()

func place(k: int,x: float,z: float,pn:=0,price:=5500,rot:=0) -> Array:
	var row := [0,k,roundi(x*4),roundi(z*4),rot,0,1,0]
	var old: int = data.layout.rev
	g.decide(pn,Ctrl.key(row,price))
	if data.layout.rev==old:
		return []
	return data.index.pick(Vector2(x,z),mini(C.DATA[k][C.LAYER],2))

func decoration():
	var a := place(17,5,14,0,0)
	check(a.size()==8,"welcome parking lot")
	check(place(17,5,14).is_empty(),"overlap")
	check(place(41,62,-45).is_empty(),"water")
	check(place(0,1.6,1.8).is_empty(),"keep NPC accessible")
	check(place(0,0,5.8).is_empty(),"keep spawn clear")
	check(place(0,6.6,4.5).is_empty(),"keep cart clear")
	check(place(16,1138,5).is_empty(),"rotated edge")
	for i in 4:
		check(not place(0,1+i*2,19,i%2,0).is_empty(),"free lamps")
	check(place(0,9,19,1).is_empty(),"no overdraft")
	check(g.book.record(0,-1,3),"initial payment")
	g.sync_book()
	check(place(0,9,19,1,0).is_empty(),"other player used last voucher")
	check(not place(0,9,19,1,105).is_empty(),"paid guest lamp")
	check(g.book.data.cash==1995 and g.book.data.rows.size()==2 and g.book.data.rows[0][1]==1 and g.book.data.rows[0][3]==-105,"charge once")
	var seat := place(32,11,19)
	check(not seat.is_empty(),"bench")
	if not seat: return
	g.players[0].position = Vector3(10.45,0.08,20.32)
	g.players[1].position = Vector3(11.55,0.08,20.32)
	for i in 2:
		g.act(i,"grab")
	check(site.seated==[seat[0],seat[0]],"two bench places")
	g.decide(1,Ctrl.key(seat,0,true))
	check(data.index.pick(Vector2(11,19))==seat,"seat locked while sitting")
	for i in 2:
		g.act(i,"jump")
	check(site.seated==[-1,-1],"stand up")
	g.decide(1,Ctrl.key(seat,0,true))
	check(data.index.pick(Vector2(11,19)).is_empty(),"stored")
	var again := place(32,16,19,0)
	check(again and again[0]==seat[0],"reuse stored")
	if not again: return
	var moved := again.duplicate()
	moved[L.Z] += 18
	moved[L.ANGLE] = 5
	moved[L.DYE] = 6
	g.decide(0,Ctrl.key(moved,0))
	var rev: int = data.layout.rev
	g.decide(1,Ctrl.key(again,0,true))
	check(data.layout.rev==rev and data.index.pick(L.point(moved)),"reject stale revision")
	g.decide(0,"town/undo")
	check(not data.index.pick(L.point(again)).is_empty(),"undo")
	g.decide(0,"town/night")
	var packet := JSON.stringify({"type":"town","town":data.layout}).to_utf8_buffer()
	guest.receive_world(packet)
	check(guest.village.layout==data.layout and guest.site.avenue.evening,"guest terrain and sunset")
	var damaged: Dictionary = data.layout.duplicate(true)
	damaged.rows[1][0] = damaged.rows[0][0]
	check(L.clean(damaged).is_empty(),"duplicate rejected")
	damaged = data.layout.duplicate(true)
	damaged.rows[0][1] = 2345
	check(L.clean(damaged).is_empty(),"unknown kind rejected")
	var before: int = data.layout.rev
	g.book.writable = false
	g.decide(0,"town/night")
	check(data.layout.rev==before and data.layout.night,"atomic save failure")
	g.book.writable = true
	g.save_error = false

func flowers(tile: Vector2i) -> int:
	var count := 0
	for group in site.avenue.bloom[tile].get_children():
		count += group.multimesh.instance_count
	return count

func ground_cover():
	# The corner of a rotated stall can extend into a different render cell.
	for tile in site.art.wildflowers:
		for patch in site.art.wildflowers[tile]:
			var p: Vector2 = patch[0]
			if absf(p.x)<35 or absf(p.y)>127 or fposmod(p.x,32.0)>1.1:
				continue
			var center := (p-Vector2(1.5,0)).snappedf(0.25)
			if not data.index.problem([0,16,roundi(center.x*4),roundi(center.y*4),5,0,1,0],site).is_empty():
				continue
			var before := flowers(tile)
			var parking := place(16,center.x,center.y,1,0,5)
			check(parking and data.index.covered(p) and flowers(tile)<before,"parking suppresses flowers across cells")
			var path := place(24,p.x,p.y)
			check(not path.is_empty(),"path under parking")
			g.decide(1,"town/undo")
			check(data.index.covered(p) and flowers(tile)<before,"still covered by path")
			g.decide(0,"town/undo")
			check(not data.index.covered(p) and flowers(tile)==before,"reveal flowers after storing both layers")
			return
	check(false,"need a parking spot across the tile boundary")

func resume():
	var b := g.Wallet.new()
	b.path = save
	b.load_book()
	check(b.writable and b.data.cash==1995 and b.data.get("village")==data.layout,"reload stored town")
	var uid: int = data.layout.rev
	g.players[1].position = site.residents[0].position+Vector3.BACK*1.69
	g.decide(1,"vote3")
	g.decide(0,"vote3")
	check(g.job==41 and g.site.ticket==3,"both accepted in town")
	var problem := Drive.approach(g)
	check(problem.is_empty(),"collect and deliver "+problem)
	check(g.job==3 and g.street_plot,"drive to work")
	g.elapsed = 72.814
	g.decide(0,"vote41")
	g.decide(1,"vote41")
	check(g.job==41 and g.village.layout.rev==uid,"return without losing town")
	check(g.shifts.cards.has(3),"resume entry")
	g.players[0].position = g.site.residents[0].position+Vector3.BACK*1.66
	g.decide(0,"vote103")
	g.decide(1,"vote103")
	check(g.job==41 and g.site.ticket==103,"second drive required")
	problem = Drive.approach(g)
	check(problem.is_empty(),"deliver to saved site "+problem)
	check(g.job==3 and absf(g.elapsed-72.814)<0.15,"resume through resident")
	check(g.visit.incoming_cars.size()==1 and g.truck.visible and not g.parked_town.rigs[10].visible,"no duplicate on repeat delivery")
	check(g.truck.position.distance_to(g.parked_town.rigs[10].position)<0.015,"returned to arriving vehicle")

func while_working():
	if not g.street_plot:
		return
	Drive.stand(g,1,Vector3(0,0,7))
	Drive.stand(g,0,T.point(Vector2(-109.5,105.77))-site.datum)
	g.hud.show()
	check(g.talk_here() and g.motor_desk.menu.visible,"garage while partner works")
	g.motor_desk.select(4)
	g.motor_desk.submit()
	g.motor_desk.close()
	check(site.rigs[8].kind==4 and g.book.data.cash==595,"one transaction in mid-visit")
	g.open_design()
	var ui = g.town_editor
	if check_active(ui):
		check(ui.focus.distance_to(T.point(Vector2(-109.5,105.77)))<0.05,"map coordinates in editor")
		ui.choose(0)
		ui.update(0.016)
		check(ui.sample.get_parent()==site.scenery,"preview uses parent map")
		ui.close()
	var rev: int = data.layout.rev
	g.decide(1,"town/night")
	check(data.layout.rev==rev,"inside player cannot edit from work")
	g.decide(0,"town/night")
	check(data.layout.rev==rev+1 and g.book.data.visit.layout==rev+1,"save live world and garden together")
	var bench: Vector3 = T.point(Vector2(16,19))-site.datum
	Drive.stand(g,0,bench+Vector3(0,0,1.104))
	g.decide(0,"grab")
	check(site.seated[0]>=0,"sit on a village bench while partner works")
	g.decide(0,"grab")
	g.toggle_map()
	g.minimap.update_map()
	check(g.minimap.town_map() and g.minimap.atlas.regional,"road map available during shift")
	g.toggle_map()
	guest.on_packet("F",g.live_frame())
	guest.on_packet("T",g.visit.live_packet(g))
	guest.receive_world(JSON.stringify({"type":"town","town":data.layout}).to_utf8_buffer())
	guest.view.render(guest,0.4)
	check(guest.parked_town and guest.parked_town.rigs[8].kind==4 and guest.village.layout==data.layout,"guest sees garage + landscaping")
	guest.toggle_map()
	guest.minimap.update_map()
	check(not guest.minimap.town_map(),"worker gets local floor plan")
	guest.toggle_map()
	guest.toggle_map(true)
	guest.minimap.update_map()
	check(guest.minimap.town_map(),"worker can see partner on full map")
	check(g.job==3 and g.parked_town==site,"town activities keep the job open")

func cart_after_shift():
	if not g.street_plot:
		return
	# Settlement stops the job stopwatch. The road, shop cooldown and
	# steering should all continue until the last person leaves.
	g.finished = true
	var old: float = g.elapsed
	var clock: float = site.town_time()
	Drive.stand(g,0,T.point(Vector2(-109.5,105.77))-site.datum)
	for k in 55:
		g.tick(1.0/60)
		await physics_frame
	check(g.elapsed==old and site.town_time()>clock+0.85,"separate work and village clocks")
	g.decide(0,"garage/%d/0/10/100/%d"%[g.round_id,site.revisions[0]])
	var cart = site.rigs[8]
	if cart.kind!=10:
		check(false,"garage cooldown continues after job")
		return
	Drive.stand(g,0,cart.to_global(Vector3(0,0,1.41)))
	g.decide(0,"grab")
	var origin: Vector3 = cart.position
	g.motion[0] = Vector2.DOWN
	for k in 88:
		g.tick(1.0/60)
		await physics_frame
	g.motion[0] = Vector2.ZERO
	check(cart.pusher==0 and cart.position.distance_to(origin)>2,"push a street cart during a visit")
	check(g.players[0].position.distance_to(cart.to_global(Vector3(0,0,1.43)))<0.53,"street pusher follows trolley")
	g.decide(0,"grab")
	check(site.pushing[0]==-1 and g.street_plot,"release cart without interrupting companion")

func check_active(ui) -> bool:
	check(ui.active,"village editor opened")
	return ui.active
