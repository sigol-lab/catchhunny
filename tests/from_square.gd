extends RefCounted
## Spawn, find an NPC in N and physically walk to the person. The second
## worker starts at home. Both navigate independently once the offer opens.
const Book = preload("res://village/directory.gd")
const Town = preload("res://tests/town_walk.gd")
const RoadUser = preload("res://village/road_body.gd")
const DT := 1./60.

static func walk(h,id: int,who: int) -> bool:
	if not await meet(h,id,who): return false
	var g = h.g
	if "--pickup" in OS.get_cmdline_user_args():
		if not await preload("res://tests/share_ride.gd").travel(h,id,who): return false
	h.switch(0)
	if not await Town.follow_case(g,id,true): return false
	h.s = g.site
	print("Both entered ",id," from starting plaza ",g.players[0].position," / ",g.players[1].position," elapsed ",g.elapsed)
	return g.job==id and not g.street().supplied() and not g.finished

static func meet(h,id: int,who: int,buddy:=false,choose:=Callable()) -> bool:
	var g = h.g
	var s = g.street()
	h.active_id = id
	if buddy:
		if not g.solo.follow: h.key(KEY_F3)
		if not g.solo.assist: h.key(KEY_F4)
	else:
		g.solo.assist = false
		g.solo.follow = false
	h.start_cash = int(g.book.data.cash)
	h.start_entries = g.book.data.rows.size()
	h.switch(who)
	var npc := Book.resident(id)
	var start: Vector2 = s.map_point(g.players[who].position)
	var anchor: Vector2 = Book.FOLK[npc][2]
	h.key(KEY_N)
	if "--pickup" in OS.get_cmdline_user_args():
		# This leg uses the public finder and keyboard, not a contact
		# assignment. The pedestrian variant exercises the original pages.
		h.click(g.life.journal.find_button.get_global_rect().get_center())
		await h.frames(1)
		if not g.life.journal.query.has_focus(): return false
		for number in str(id+1):
			for down in [true,false]:
				var e := InputEventKey.new()
				e.keycode = number.unicode_at(0)
				e.unicode = e.keycode
				e.pressed = down
				h.root.push_input(e,true)
		await h.frames(2)
		if g.life.journal.finder.found!=[id]: return false
		h.key(KEY_ENTER)
		h.key(KEY_1)
		print("Search by street ",id+1," resident ",npc," as ",who)
	else:
		g.life.journal.select(0)
		for page in (1+(id-50)/4): h.key(KEY_RIGHT)
		h.key(KEY_1+(id-50)%4)
	await h.frames(3)
	if s.ticket!=-1 or not s.goal.is_finite() or anchor.distance_to(s.flat(s.goal))>.1:
		print("FAIL destination ",s.goal," for ",id)
		return false
	var actor: CharacterBody3D = g.players[who]
	var total := .0
	var prev := start
	var spot := start
	var step := start
	var no_gain := 0
	var evade := 0
	var avoid := Vector2.ZERO
	for i in 3600:
		var pos: Vector2 = s.map_point(actor.position)
		var length := pos.distance_to(prev)
		if length>.51:
			print("FAIL abrupt change ",prev," to ",pos)
			return false
		total += length
		prev = pos
		if s.nearby_resident(who)==npc: break
		if i%4==0 or pos.distance_to(step)<.41:
			s.path.update(s,who)
			step = s.path.step if s.goal.is_finite() else anchor
		var velocity := (step-pos)*1.57
		no_gain = no_gain+1 if length<.012 else 0
		g.sprinting[who] = pos.distance_to(anchor)>7.
		if no_gain>=17 and evade<=0:
			var test := KinematicCollision3D.new()
			var delta := Vector3(velocity.x,.0,velocity.y).normalized()
			if actor.test_move(actor.global_transform.translated(Vector3.UP*.072),delta*.63,test,.001,true):
				var block = test.get_collider()
				var off: Vector3 = actor.global_position-block.global_position
				var side := velocity.normalized().orthogonal()
				avoid = side if side.dot(Vector2(off.x,off.z))>=0 else -side
				evade = 49 if block is RoadUser and block.kind==RoadUser.CAR else 13
		if evade>0:
			evade -= 1
			velocity = avoid
		if i%250==249:
			if pos.distance_to(spot)<1.1:
				print("FAIL meeting ",id," at ",pos," to ",step," target ",anchor," path ",s.path.route)
				return false
			spot = pos
		await h.physics_frame
		g.motion[who] = velocity.limit_length()
		g.simulate(DT)
		if i%7==0: g.animate(DT*7.)
	g.motion[who] = Vector2.ZERO
	g.sprinting[who] = false
	await h.frames(6)
	print("Neighbour ",npc," by ",who," path ",total," m from ",start," to ",s.map_point(actor.position))
	if s.nearby_resident(who)!=npc:
		print("FAIL no neighbour ",id," at ",s.map_point(actor.position)," expected ",anchor)
		return false
	h.click()
	await h.frames(2)
	if g.dialogue.job!=id or not g.board.visible:
		print("FAIL could not see offer ",id)
		return false
	if choose.is_valid(): choose.call(id)
	else: h.click(g.dialogue.instant.get_global_rect().get_center())
	await h.frames(5)
	if s.ticket!=id or g.job!=41 or s.supplied() or g.street_plot:
		print("FAIL accepted ",id," got ",s.ticket," in ",g.job)
		return false
	return true
