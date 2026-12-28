extends "res://tests/doorway.gd"
## The first visit to a saved home, both with advance notice and when
## the latest plan only becomes available at the door. No disk saves.
const L = preload("res://home/layout.gd")

func expanded(count: int) -> Dictionary:
	# Same 40-column cookie jar grid as the two-peer home_limit test.
	var plan := L.initial()
	plan.wings = L.NORTH|L.EAST
	plan.rev = 2
	for i in count:
		plan.rev += 1
		plan.rows.append([plan.rows.size()+1,67,-1120+i%40*78,-1554+int(i/40)*68,i%24,i%7,1,plan.rev])
	return L.clean(plan)

func showcase() -> Dictionary:
	var plan := L.initial()
	for k in [44,47,52,67,79,100,105]:
		var i: int = plan.rev
		plan.rev += 1
		plan.rows.append([plan.rows.size()+1,k,i*288-840,525,0,0,1,plan.rev])
	return L.clean(plan)

# Use every catalog model at once. The first seven remain in view in
# both fixtures. Pack the rest in the two extensions using real placement
# rules, keeping each colour, collider and ID on its own row.
func full_catalog() -> Dictionary:
	var plan := showcase()
	plan.wings = L.EAST|L.NORTH
	plan.rev += 2
	var seen := {}
	var remaining := []
	for row in plan.rows: seen[row[L.KIND]] = true
	for k in L.kind_count():
		if not seen.has(k): remaining.append(k)
	remaining.sort_custom(func(x,y): return L.extent(x).z>L.extent(y).z)
	var zones := [Rect2(-11.85,-15.85,31.7,5.7),Rect2(12.15,-9.9,7.7,19.7)]
	var n := 0
	var at: Vector2 = zones[0].position
	var depth := 0.
	for k in remaining:
		var dims := L.extent(k)
		if at.x+dims.x>zones[n].end.x:
			at.x = zones[n].position.x
			at.y += depth+.14
			depth = 0.
		if at.y+dims.z>zones[n].end.y:
			n += 1
			if n>=zones.size():
				check(false,"no space for "+L.title(k))
				return {}
			at = zones[n].position
			depth = 0.
		var x := roundi(100.*(at.x+dims.x/2.))
		var z := roundi(100.*(at.y+dims.z/2.))
		plan.rev += 1
		var row := [plan.rows.size()+1,k,x,z,0,k%7,1,plan.rev]
		var why := L.valid_position(plan,row,[])
		check(why.is_empty(),L.title(k)+" "+why)
		plan.rows.append(row)
		seen[k] = true
		at.x += dims.x+.14
		depth = maxf(depth,dims.z)
	print("Variety ",seen.size()," unique ",plan.rows.size()," items")
	check(seen.size()==L.kind_count(),"all models placed")
	return L.clean(plan)

func check_greenhouse(shell):
	for uid in shell.rows:
		if shell.rows[uid][L.KIND]!=85: continue
		for part in shell.pieces[uid].get_children():
			if not part is MultiMeshInstance3D or not part.material_override is ShaderMaterial: continue
			if part.material_override.shader!=preload("res://village/clearcoat.gdshader"): continue
			check(not part.multimesh.use_colors and not part.multimesh.use_custom_data,"plain greenhouse glass")
			return
	check(false,"greenhouse panes are batched")

func discard_preview():
	# Two snapshots can arrive before the guest opens the door. A late
	# copy of the first must not replace the newer layout. Then leave
	# this room before entering and check that no furniture is exposed.
	var h = g.home
	var old := expanded(20)
	switch(1)
	h.read_packet({"type":"home","plot":old})
	await frames(5)
	check(h.standby.pieces.size()>33 and not h.space,"guest preparing")
	var latest := old.duplicate(true)
	latest.rev += 1
	latest.rows[33][L.OUT] = 0
	latest.rows[33][L.REV] = latest.rev
	h.read_packet({"type":"home","plot":latest})
	h.read_packet({"type":"home","plot":old})
	check(h.layout==latest and h.pending_row>=0,"late plot ignored")
	h.reset()
	await frames(2)
	check(h.pending_row<0 and h.standby.wings==0 and h.standby.pieces.size()==33,"cancel on room reset")
	body_state(h.standby,false)
	switch(0)

func same_batches(a: Node,b: Node) -> bool:
	var first = a.find_children("*","MultiMeshInstance3D",false,false)
	var second = b.find_children("*","MultiMeshInstance3D",false,false)
	if first.is_empty() or first.size()!=second.size(): return false
	for i in first.size():
		if first[i]==second[i] or first[i].multimesh!=second[i].multimesh: return false
	return true

func start():
	var opts := OS.get_cmdline_user_args()
	if "--tour" not in opts or "--inspect-art" not in opts:
		print("FAIL --tour and --inspect-art required")
		quit(1)
		return
	set_meta("practice_job",41)
	if gpu: RenderingServer.frame_pre_draw.connect(draw_start)
	previous = Time.get_ticks_usec()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.solo.follow = false
	g.solo.assist = false
	check(g.job==g.Job.VILLAGE and not g.cloud and g.book.memory_only and not g.link.active,"practice only")
	world = g.get_world_3d().space
	var late := "--late" in opts
	var variety := "--variety" in opts
	var glass := "--showcase" in opts or variety
	var plan := full_catalog() if variety else (showcase() if glass else expanded(20 if "--small" in opts else 255))
	check(not plan.is_empty() and g.home.standby!=null,"valid plan and hidden house")
	if errors:
		quit(1)
		return
	var cash: int = g.book.data.cash
	var receipts: int = g.book.data.rows.size()
	if not gpu: await discard_preview()
	if not late:
		g.book.data.plot = plan.duplicate(true)
		g.home.enter(g)
	if "--night" in opts: g.calendar.restore(2010.)
	place(0,Vector2(-10.88,1.15))
	place(1,Vector2(-8.88,1.15))
	g.cam.start_view()
	await block("street",-1,120 if gpu else 20)
	var shell = g.home.standby
	if not late:
		for i in L.CAPACITY+2:
			if g.home.pending_row<0: break
			await frame()
		check(g.home.pending_row<0 and shell.pieces.size()==plan.rows.size(),"finished background work")
	check(not g.home.space and not shell.visible and not shell.can_process(),"private shell")
	body_state(shell,false)
	print("Placed before entry ",shell.pieces.size()," / ",plan.rows.size())
	if late:
		g.book.data.plot = plan.duplicate(true)
		g.home.enter(g)
		check(g.home.pending_row>=0 and shell.pieces.size()==33,"enter before the first batch")
	for i in (4 if gpu else 2):
		await block("enter"+str(i+1),g.Job.HOME,65 if gpu else 14)
		check(g.home.space==shell and not g.home.standby and g.home.pending_row<0,"one live house")
		check(shell.rows.size()==plan.rows.size() and g.home.layout==plan and shell.pieces.size()==plan.rows.size(),"all furnished")
		if not glass:
			check(same_batches(shell.pieces[34],shell.pieces[41]),"reuse geometry, separate placements")
			check(not same_batches(shell.pieces[34],shell.pieces[35]),"independent dyes")
			check(shell.pieces[34].global_position!=shell.pieces[41].global_position,"individual positions")
			check(shell.pieces[34].collision_layer==1 and shell.pieces[41].collision_layer==1,"separate colliders")
		else:
			check(shell.pieces[35].has_node("Glass") and shell.moving.has(38),"glass and calendar are live")
			if variety and i==0: check_greenhouse(shell)
		await block("return"+str(i+1),g.Job.VILLAGE,65 if gpu else 14)
		check(g.home.layout==plan and not shell.visible,"preserve on exit")
	check(g.book.data.cash==cash and g.book.data.rows.size()==receipts,"no spurious payments")
	if gpu: RenderingServer.frame_pre_draw.disconnect(draw_start)
	await end("furnished entry, %d items, late=%s, no purchases"%[plan.rows.size(),late])
