extends "res://tests/contract_play.gd"
const G = preload("res://village/gear_target.gd")
const Art = preload("res://village/gear_art.gd")
var kit

func start():
	var parts := "--parts" in OS.get_cmdline_user_args()
	await town(10 if parts else 41)
	kit = g.life.rigging
	if parts:
		await unpack()
		return await end("two-person furniture packing, window and door removal, physical clearance, saved shape and legacy client")
	s = g.site
	var initial: int = g.life.packed_at
	var start_ship := Vector3(-3.4,0,-12.)
	here(1,start_ship+Vector3.LEFT*8.)
	for k in [Art.RAMP,Art.LADDER]:
		here(0,start_ship)
		await run_for(7)
		g.players[0].rotation.y = PI*.5
		key(KEY_N)
		key(KEY_DOWN)
		key(KEY_DOWN)
		key(KEY_RIGHT)
		check(g.life.journal.section==2 and g.life.journal.offset>0,"notebook")
		if images and k==Art.RAMP: await shot("gear14")
		key(KEY_1 if k==Art.RAMP else KEY_2)
		check(kit.armed(0) and kit.mode[0]==k and g.hand_available(),"arm")
		click()
		await step()
		if not kit.devices.size()==1:
			check(false,"install %s room %s pos %s notice %s"%[kit.devices,G.scope(g,0),g.players[0].position,g.life.notice_line.text])
			break
		key(KEY_ESCAPE)
		check(not kit.armed(0) and not g.board.visible,"hands")
		var top := 0.
		for t in 149:
			await step(Vector2.RIGHT)
			top = maxf(top,g.players[0].position.y)
			if t==83 and k==Art.LADDER: await picture("ladder14",start_ship+Vector3(3.9,1.65,0),start_ship+Vector3(-.6,3.86,7.5))
			if top>(1.44 if k==Art.RAMP else 3.16): break
		check(top>(1.4 if k==Art.RAMP else 3.1),"climb %d %.2f"%[k,top])
		kit.collect_mine()
		check(kit.devices.is_empty() and kit.supports.is_empty(),"fold")
		await run_for(4)
	await material_test()
	await connections()
	await convoy()
	await ride_ramp()
	check(initial==g.life.packed_at,"solo messages")
	await end("menu + LMB, both incline walks, draft vs iron, balloon, cable lift, tape snap, magnet and convoy")

func material_test():
	drop_near(3,Vector3(61.,1.2,53.))
	drop_near(4,Vector3(64.,1.2,53.))
	drop_near(2,Vector3(60.,1.3,49.))
	drop_near(1,Vector3(62.,1.3,-12.))
	await run_for(160)
	var levels := []
	for j in range(1,5): levels.append(snappedf(s.goods[j].position.y,.01))
	var d0 = g.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(64.,1.,53.),Vector3(64.,-4.,53.),1))
	print("Bridge, foam, pallet, iron levels ",levels)
	check(levels[0]>.28 and levels[1]>.03 and levels[2]>-.36 and levels[3]+s.dims[4].y*.5<-.1 and not d0.is_empty() and absf(d0.position.y-levels[3]+s.dims[4].y*.5)<.065,"water displacement and road deck")
	for j in range(1,5): s.return_item(j)

func touch(k: int,j: int,at: Vector3):
	here(0,at)
	await run_for(3)
	kit.choose(k)
	if j>=0:
		var anchor = G.target(g,0,j)
		if anchor:
			var gap: Vector3 = anchor.global_position-g.players[0].global_position
			g.players[0].rotation.y = atan2(gap.x,gap.z)
	var selected: int = kit.select_target(0,k,0)
	check(selected==j,"selection %d expected %d at %s got %d hint %s"%[k,j,at,selected,kit.cue(0)])
	click()
	await step()

func connections():
	var home := Vector3(134.,0.,86.)
	here(1,home+Vector3.RIGHT*14.)
	drop_near(0,home+Vector3.UP*.51)
	drop_near(1,home+Vector3.LEFT*2.09+Vector3.UP*.51)
	await run_for(24)
	await touch(Art.MAGNET,0,home+Vector3.BACK*.96)
	check(kit.joints.is_empty(),"non magnetic timber")
	await touch(Art.BALLOON,0,home+Vector3.BACK*1.32)
	check(kit.joints.size()==1,"attach balloon")
	for j in 2:
		var loc: Vector3 = home+Vector3.LEFT*(j*2.09)+Vector3.UP*3.
		s.goods[j].position = loc
		s.goods[j].sleeping = false
		s.goods[j].linear_velocity = Vector3.ZERO
	await run_for(34)
	var diff: float = s.goods[0].position.y-s.goods[1].position.y
	check(diff>.61,"balloon fall %.2f"%diff)
	kit.collect_mine()
	await run_for(65)
	await touch(Art.TAPE,0,home+Vector3.BACK)
	here(0,home+Vector3.LEFT*2.1+Vector3.BACK)
	await run_for(4)
	click()
	await run_for(2)
	check(kit.joints.size()==1 and kit.picked[0].is_empty(),"adhesion %s"%[kit.joints])
	if kit.joints.size()==1:
		s.goods[1].apply_central_impulse(Vector3.LEFT*38.)
		here(0,home+Vector3.BACK*2.7)
		await run_for(42)
		check(s.goods[0].position.x<home.x-.05,"tape transfers impulse")
		kit.advance(55.1)
		check(kit.joints.is_empty(),"tape expires")
	kit.collect_mine()
	s.return_item(0)
	s.return_item(1)
	drop_near(4,home+Vector3.UP*.71)
	await run_for(27)
	await touch(Art.MAGNET,4,home+Vector3.RIGHT*4.23)
	await run_for(86)
	check(s.goods[4].position.x>home.x+.55,"iron attraction %s"%s.goods[4].position)
	kit.collect_mine()
	s.return_item(4)
	here(0,home+Vector3.FORWARD*1.66)
	await run_for(4)
	g.players[0].rotation.y = 0.
	kit.choose(Art.HOIST)
	click()
	await step()
	if not kit.devices.size():
		check(false,"hoist post "+g.life.notice_line.text)
		return
	drop_near(2,home+Vector3.FORWARD*2.21+Vector3.UP*.43)
	await run_for(26)
	await touch(Art.CORD,2,home+Vector3.FORWARD*3.01)
	here(0,home+Vector3.BACK*.65)
	await run_for(2)
	click()
	await step()
	check(not kit.picked[0].is_empty() and kit.picked[0][2]>=500,"cable guide")
	here(0,home+Vector3.BACK*4.2)
	await run_for(4)
	click()
	await run_for(4)
	for i in 4:
		key(KEY_Q)
		await run_for(11)
	var height: float = s.goods[2].position.y
	print("Pulley height ",height," line ",kit.joints)
	check(height>1.31,"reel lift")
	await picture("pulley14",home+Vector3.UP*2.23,home+Vector3(8.,4.32,4.))
	kit.peer_left(0)
	await step()
	check(kit.joints.is_empty(),"walking away releases hand")
	kit.collect_mine()
	s.return_item(2)

func convoy():
	var home := Vector3(577.,0.,-12.)
	var cars := []
	for r in s.rigs:
		if r.visible and r.available and not r.pinned and r.collision_layer and r.dynamics.mass(r)>400.: cars.append(r)
	if cars.size()<3:
		check(false,"not enough available cars")
		return
	for i in 3:
		var r = cars[i]
		r.position = home+Vector3.LEFT*7.*i+Vector3.UP*.07
		r.rotation = Vector3(0,PI*.5,0)
		r.brake = false
	kit.choose(Art.CHAIN)
	for i in 2:
		for j in [i,i+1]:
			here(0,cars[j].position+Vector3.BACK*1.44)
			await run_for(3)
			var index0: int = kit.select_target(0,Art.CHAIN,0)
			check(index0==G.RIG+cars[j].machine_id,"convoy endpoint %d got %d"%[j,index0])
			click()
			await step()
	check(kit.joints.size()==2,"convoy %s"%[kit.joints])
	here(0,cars[2].position+Vector3.BACK*1.71)
	await run_for(5)
	var x: float = cars[2].position.x
	for i in 4:
		key(KEY_Q)
		await run_for(2)
		await run_for(14)
	print("convoy ",kit.joints," delta ",cars[2].position.x-x," v ",cars[2].dynamics.kick," flags ",cars[2].dynamics.mode," / ",cars[2].controls_cab.locked())
	check(absf(cars[2].position.x-x)>.1,"towed the third car")
	kit.collect_mine()
	here(0,home)

func ride_ramp():
	var at := Vector3(592.,0.,-12.)
	here(0,at)
	here(1,at+Vector3.BACK*3.5)
	var motor = s.rigs[2]
	motor.rotation = Vector3(0,-PI*.5,0)
	motor.position = at-Vector3.RIGHT*6.5
	motor.dynamics.kick = Vector3.ZERO
	motor.speed = 0.
	motor.brake = false
	await run_for(11)
	g.players[0].rotation.y = PI*.5
	kit.choose(Art.RAMP)
	click()
	key(KEY_ESCAPE)
	await run_for(2)
	if kit.devices.size()!=1:
		check(false,"ramp setup for passenger test")
		return
	for pn in 2:
		here(pn,motor.position+Vector3.BACK*(1.69 if pn else -1.69))
		await run_for(2)
		switch(pn)
		key(KEY_F)
		await run_for(4)
		check(s.vehicle(pn)==motor,"ramp seat "+str(pn))
	switch(0)
	var highest := 0.
	var released := false
	var taken := false
	for t in 466:
		await step(Vector2.UP)
		highest = maxf(highest,motor.position.y)
		released = released or motor.dynamics.mode==motor.dynamics.FLIGHT
		if motor.position.y>1.15 and not taken:
			taken = true
			await picture("pickup14",at+Vector3(6.28,1.68,0),at+Vector3(2.4,3.42,8.3))
		if motor.position.x>at.x+19. or g.hit[0]>0.: break
	print("Ramp ride ",motor.position-at," height ",highest," air ",released," speed ",motor.speed)
	check(released and highest>1.43 and motor.position.x>at.x+12. and absf(motor.position.y)<.08 and s.vehicle(1)==motor,"pickup ramp crest and landing")
	kit.collect_mine()

func unpack():
	var part := g.joinery
	var i := 0
	var b: RigidBody3D = g.loads[i]
	var full: Vector3 = b.get_child(0).shape.size
	var kg := b.mass
	var legacy := g.encode_state()
	kit.choose(Art.SPANNER)
	here(0,b.position+Vector3.BACK*(full.z*.5+1.)-Vector3.UP*(full.y*.5))
	await run_for(11)
	g.players[0].rotation.y = PI
	check(kit.select_target(0,Art.SPANNER,11)==G.LOAD,"point at sofa "+kit.cue(0))
	var tap: String = kit.local_action(0,"grab")
	click()
	g.life.ask("tools/"+tap)
	await run_for(12)
	check(part.compact(i) and b.get_child(0).shape.size.x<full.x and b.mass==kg,"real shape and stale duplicate protection")
	var pane = g.route.panels[0]
	var leaf = g.route.screens.leaves[0]
	for item in [pane,leaf]:
		here(0,g.to_local(item.to_global(Vector3(1.23,0,0))))
		await run_for(4)
		var diff: Vector3 = item.global_position-g.players[0].global_position
		g.players[0].rotation.y = atan2(diff.x,diff.z)
		check(kit.select_target(0,Art.SPANNER,11)==(G.PANE if item==pane else G.DOOR),"point at panel "+kit.cue(0))
		click()
		await step()
		check(not item.visible and not item.collision_layer,"detached "+kit.cue(0))
	check(part.panes==1 and part.leaves==1 and not g.route.hit_glass(pane.position,.5),"no ghost pane")
	var saved := g.encode_state()
	check(saved.size()==legacy.size()+12 and g.live_frame().size()<=1076,"optional tail")
	var mirror = preload("res://net/session.gd").new()
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	root.add_child(viewport)
	viewport.add_child(mirror)
	mirror.my = 1
	mirror.create_game(false)
	mirror.setup_work()
	mirror.online = true
	mirror.started = true
	mirror.configure_work(10,true)
	check(mirror.receive_state(saved) and mirror.joinery.packed_mask==1 and not mirror.route.panels[0].visible and not mirror.route.screens.leaves[0].collision_layer,"resume assembly")
	check(not mirror.receive_state(saved.slice(0,saved.size()-4)) and mirror.joinery.panes==1,"truncated tail")
	check(mirror.receive_state(legacy) and not mirror.joinery.packed_mask and mirror.route.panels[0].visible and mirror.route.screens.leaves[0].visible,"old snapshot")
	viewport.queue_free()
	here(0,pane.position)
	await step()
	check(not part.panel(g,0,false),"person blocks assembly")
	here(0,Vector3(8.,0,10.))
	await run_for(7)
	check(part.panel(g,0,false) and pane.visible and pane.collision_layer==1,"window installed")
	check(part.panel(g,0,true) and leaf.visible and leaf.collision_layer==1,"door installed")
	check(part.fold(g,0) and b.get_child(0).shape.size==full,"sofa restored")
