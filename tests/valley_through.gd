extends "res://tests/through_move.gd"
## Simulate an alternate piano request. The chosen start time makes the
## in-game generator select the same two lots across runs. Players touch
## neither the cargo transform nor a completion flag, even on the slopes.
const T = preload("res://valley/ticket.gd")
const Square = preload("res://tests/from_square.gd")
var a: Array
var route
var cargo
var along := .0
var carried := .0
var highest := .0
var leg_ticks := 0
var entry := 8
var destination := 6
var quick := "--leg-only" in OS.get_cmdline_user_args()

func choose(n: int):
	var actual := false
	var ref_time: float = g.calendar.seconds
	for i in 14640:
		var test_time: float = fmod(ref_time+i/61.,2300.)
		var seed0 := int(test_time*61.+g.life.pulse*181.)
		var order := T.variation(n,1,seed0)
		if order[T.SOURCE]!=entry or order[T.TARGET]!=destination or order[T.PACK].size()!=1: continue
		if order[T.WALL]!=T.BROKEN or order[T.EVENT]==T.BLOCK: continue
		if not route.vacant_lot(order): continue
		g.calendar.seconds = test_time
		actual = true
		break
	check(actual and g.board.visible and g.dialogue.alternate.visible,"target edition")
	click(g.dialogue.alternate.get_global_rect().get_center())

func outside(left:=Vector2.ZERO,right:=Vector2.ZERO) -> bool:
	var riders := [route.where(0),route.where(1)]
	var b = cargo.body(29)
	var old: Vector3 = b.position if b else Vector3.INF
	await physics_frame
	g.motion[0] = left.limit_length()
	g.motion[1] = right.limit_length()
	g.life.tick(DT)
	g.calendar.run(g,DT)
	g.tick(DT)
	g.shifts.advance(g,DT)
	leg_ticks += 1
	if leg_ticks%8==0: g.animate(DT*8.)
	for p in 2:
		var delta: float = riders[p].distance_to(route.where(p))
		if delta>.51 or not is_finite(delta):
			check(false,"crew jump "+str([p,delta,route.where(p),riders[p],g.job]))
			return false
		along += delta*.5
	if old.is_finite() and is_instance_valid(b):
		var dist: float = b.position.distance_to(old)
		if dist>.53:
			check(false,"cargo jump "+str([dist,b.position,old]))
			return false
		carried += dist
		highest = maxf(highest,dist)
	if leg_ticks%120==0:
		check(g.job==41 and not g.seat.has(true) and not s.supplied() and g.live_frame().size()<=1076,"unaided")
		check(g.book.data.rows.size()==start_entries and g.book.data.cash==start_cash,"no early payment")
	return not errors

func stride_to(at: Vector2,loaded: bool,span0:=1.153) -> bool:
	var best := INF
	var behind := 0
	for n in 9300:
		var a0: Vector2 = at+Vector2.RIGHT*span0-route.here(0)
		var a1: Vector2 = at-Vector2.RIGHT*span0-route.here(1)
		var gap := maxf(a0.length(),a1.length())
		if gap<.139: return true
		if best>gap+.07:
			behind = 0
			best = gap
		else: behind += 1
		if behind>187 or (loaded and cargo.grip!=[29,29]): break
		if not await outside(a0*2.57,a1*2.57): return false
	check(false,"en route "+str([at,route.where(0),route.where(1),g.hit,cargo.grip,cargo.body(29).position if cargo.body(29) else "-",best]))
	for p in 2:
		var body: CharacterBody3D = g.players[p]
		for j in body.get_slide_collision_count():
			var hit := body.get_slide_collision(j)
			print("Blocking ",p," ",hit.get_normal()," ",hit.get_collider()," ",hit.get_collider().get_parent()," ",hit.get_collider_shape())
	return false

func meet() -> bool:
	if quick:
		active_id = 51
		start_cash = g.book.data.cash
		start_entries = g.book.data.rows.size()
		switch(1)
		var npc := D.resident(51)
		Driver.stand(g,1,s.residents[npc].position+Vector3.BACK*1.51)
		await frames(3)
		click()
		await frames(2)
		for idx in D.FOLK[npc][5].size():
			if not g.board.visible or g.dialogue.job==51: break
			click(g.dialogue.next.get_global_rect().get_center())
			await frames(1)
		choose(51)
		await frames(5)
	else:
		if not await Square.meet(self,51,1,false,choose): return false
	switch(0)
	check(g.job==41 and s.ticket==51 and route.index_of(51)==0,"accepted variant")
	if errors: return false
	a = route.sheet().runs[0]
	print("CHECK route ",a)
	check(a[T.SOURCE]==entry and a[T.TARGET]==destination and a[T.PACK].size()==1 and a[T.PACK][0][T.TYPE]==0,"generated chalet, cliff and piano")
	return not errors

func row_go(tr: Transform3D,x: float,z: float,loaded:=true,span0:=1.153) -> bool:
	return await stride_to(route.flat(tr*Vector3(x,0,z)),loaded,span0)

func deliver() -> bool:
	var src := T.frame(a)
	var dst := T.frame(a,true)
	var face: int = a[T.SIGN0]
	var aisle := 4.953*face
	if quick:
		for p in 2:
			var pt := src*Vector3((p*2.-1.)*1.209,T.source_height(a)+.064,-8.262)
			place(p,route.flat(pt),pt.y)
	else:
		if not await walk_up(): return false
		for z in [12.13,2.99,-6.247]:
			if not await row_go(src,aisle,z,false): return false
		if not await row_go(src,.0,-6.134,false): return false
		if not await row_go(src,.0,-8.262,false,1.212): return false
	for i in 25:
		if not await outside(): return false
	for p in [1,0]:
		switch(p)
		check(cargo.locate(p)==29,"can reach "+str([p,cargo.locate(p),route.where(p)]))
		click()
		await frames(3)
	check(cargo.grip==[29,29],"two grips "+str(cargo.grip))
	if errors: return false
	for z in [-7.639,-3.254,4.661,12.901,19.832]:
		if not await row_go(src,aisle,z): return false
	s.path.update(s,0)
	check(s.path.destination==T.point(a,true),"guidance follows the load "+str([s.goal,s.path.destination]))
	var v: Vector3 = cargo.body(29).global_position
	await shot("39_road",v,v+Vector3(3.53,2.882,5.08))
	if not await row_go(dst,.0,19.832): return false
	for z in [9.1,2.117,-2.11,-5.812]:
		if not await row_go(dst,.0,z): return false
	await outside()
	for p in 2:
		switch(p)
		click()
		await frames(3)
	for tick in 166:
		if not await outside(): return false
		if not cargo.body(29): break
	print("CHECK road ",along," cargo ",carried," largest ",highest," ticks ",leg_ticks," route ",route.sheet())
	check(T.delivered(route.sheet().runs[0]) and not cargo.body(29) and carried>=155. and route.sheet().wins==0,"verified delivery")
	return not errors

func walk_up() -> bool:
	var target: Vector2 = T.point(a)
	var to: Vector2 = T.START[entry][2]
	var planners := [s.path,T.Graph.new()]
	var steps := [route.here(0),route.here(1)]
	var last_pos := steps.duplicate()
	var crossing := [false,false]
	route.show_tab()
	await frames(2)
	key(KEY_2)
	await frames(2)
	check(s.goal.is_finite() and s.flat(s.goal).distance_to(target)<.1,"notebook waypoint")
	for n in 16470:
		var pads := []
		var arrived := true
		for p in 2:
			var pt: Vector2 = route.here(p)
			var dest: Vector2 = to+Vector2(1.25*(1-2*p),11.74 if p else 7.8)
			var d := pt.distance_to(dest)
			if d<35.: crossing[p] = true
			if crossing[p]:
				steps[p] = dest
			elif n%4==0 or pt.distance_to(steps[p])<.42:
				planners[p].update(s,p)
				steps[p] = planners[p].step
			var dir: Vector2 = (steps[p]-pt)*2.18
			g.sprinting[p] = d>8.
			pads.append(dir if d>.22 else Vector2.ZERO)
			if d>.36:
				arrived = false
				if n%340==339:
					if pt.distance_to(last_pos[p])<1.83:
						print("CHECK block ",p," ",route.where(1-p))
						for j in g.players[p].get_slide_collision_count():
							var c = g.players[p].get_slide_collision(j)
							print("CHECK collider ",c.get_collider()," ",c.get_collider().get_parent()," ",c.get_normal())
						check(false,"stalled on path to chalet "+str([pt,steps[p],planners[p].route]))
						return false
					last_pos[p] = pt
		if arrived:
			g.sprinting.fill(false)
			print("CHECK chalet path ",along," ticks ",leg_ticks," reached ",route.here(0)," ",route.here(1))
			return true
		if not await outside(pads[0],pads[1]): return false
	return false

func start():
	await town()
	g.album.enabled = false
	g.solo.assist = false
	g.solo.follow = false
	route = g.life.routes
	cargo = g.life.haul
	s = g.street()
	if not await meet():
		check(false,"NPC or route")
		return await end("")
	if not await deliver():
		check(false,"road delivery")
		return await end("")
	if quick: return await end("chalet to cliff by hand")
	switch(0)
	if not await row_go(T.frame(a,true),.0,18.3,false): return await end("")
	if not await row_go(T.frame(a,true),.0,37.0,false): return await end("")
	s.path.update(s,0)
	check(s.goal==Vector3.INF and s.path.destination.distance_to(T.R.gate(51))<27.,"guidance returns to job "+str([s.goal,s.path.destination,T.R.gate(51)]))
	if not await Square.Town.follow_case(g,51,true):
		check(false,"walked from destination to site")
		return await end("")
	s = g.site
	for p in 2: previous[p] = g.players[p].position
	await hall()
	check(route.sheet().wins==1,"one settlement")
	await finish(s.needed())
