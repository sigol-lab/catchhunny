extends RefCounted
## Two real clients and a fresh guest process. The host stages the NPC and
## gate approaches exactly once. Both pilots then use only their own stick,
## action button and the same cargo snapshots as a human player.
const D = preload("res://village/directory.gd")
var target_job := 64
const CLICK := Vector2(631,367)
const SIDE := [-1.,1.]
const GUIDES := [Vector2(-11.6,55.),Vector2(0.,55.),Vector2(11.6,55.)]
var menu_wait := 0.
var phase := -1
var elapsed := 0.
var dock := -1
var start_at := -1.
var next_log := 0.
var since_click := 0.
var trip_steps := 0
var max_lead := 0.
var wait_rejoin := false
var release_sent := false
var saw_peer := false
var two_hands := 0
var ready_at := .0
var side := 0

func touch(g,at:=CLICK):
	for pressed in [true,false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = at
		e.global_position = at
		g.get_viewport().push_input(e,true)
	since_click = 0.

func goto(n: int):
	phase = n
	elapsed = 0.

func seek(g,dest: Vector2,radius:=.21) -> bool:
	var delta: Vector2 = dest-g.site.flat(g.players[side].position)
	if delta.length()<radius:
		g.motion[side] = Vector2.ZERO
		return true
	var power := .242 if side==1 else .87
	g.motion[side] = (delta*power).limit_length()
	return false

func setup(g,dt: float):
	var s = g.street()
	if g.job==target_job:
		g.motion[side] = Vector2.ZERO
		if g.marker<.47 or not g.street_plot: return
		if g.restarted:
			# This job pauses its physical bodies while the host waits.
			# A seat or a hand is a persistent grip, unlike the one-shot
			# fuse action. Verify it on each client, then release in order.
			if phase!=-5:
				if g.site.hand!=[0,0]:
					if g.marker>4.: g.fail("missing held fridge "+str(g.site.hand))
					return
				print("Checkpoint resumed holding fridge ",side," cargo ",g.site.goods[0].position," hands ",g.site.hand)
				goto(-5)
			if elapsed<1.45: return
			if not release_sent and (side or g.site.hand[1]<0):
				touch(g)
				release_sent = true
				return
			if not release_sent or g.site.hand!=[-1,-1]: return
			if since_click<.84: return
			print("Checkpoint released on foot ",side," cargo ",g.site.goods[0].position," hands ",g.site.hand)
		else:
			print("Checkpoint from NPC at gate ",side," ",g.players[side].position)
		if not g.visit.incoming_cars.is_empty(): g.fail("unexpected rental supply")
		wait_rejoin = not g.restarted
		start_at = g.test_age
		dock = -1
		goto(0)
		return
	if g.job!=41 or g.book.data.cash!=130: return
	if s.ticket<0:
		if g.restarted:
			g.fail("contract lost on restart")
			return
		var person := D.resident(target_job)
		if side==0:
			if phase==-1:
				var at: Vector2 = s.flat(s.residents[person].position)
				g.set_actor(0,at+Vector2(1.42,2.12))
				g.set_actor(1,at+Vector2(0.,1.52))
				goto(-2)
		else:
			menu_wait -= dt
			if menu_wait>0.: return
			if g.board.visible:
				if g.dialogue.job==target_job:
					touch(g,g.dialogue.instant.get_global_rect().get_center())
					menu_wait = 2.
				else:
					touch(g,g.dialogue.next.get_global_rect().get_center())
					menu_wait = .141
			elif s.nearby_resident(1)==person:
				touch(g)
				menu_wait = .36
		return
	if s.ticket!=target_job: g.fail("wrong assignment")
	if side==0 and phase==-2:
		var origin: Vector2 = s.flat(s.check_in())
		for p in 2: g.set_actor(p,origin+Vector2(SIDE[p]*.95,-.55))
		goto(-3)

func next_item(g,j: int):
	if dock!=-1: print("Delivered ",dock," client ",side," hands ",two_hands," t ",snappedf(g.test_age,.1))
	dock = j
	release_sent = false
	ready_at = 0.
	two_hands = 0
	goto(0 if j%5==0 and (j or not g.restarted) else 2)

func signal_work(g,house: int):
	var s = g.site
	var target: Vector2 = s.flat(s.selector(house))+Vector2(SIDE[side]*.91,1.07)
	if phase!=8 and phase!=9: goto(8)
	if phase==8:
		if seek(g,target,.31): goto(9)
	elif s.aims[house]!=s.TURNS[house] and side==house%2 and since_click>1.17:
		if s.flat(g.players[side].position).distance_to(target)>.72: goto(8)
		else: touch(g)

func carry(g,dt: float,j: int):
	var s = g.site
	var pair: bool = s.heavy(j)
	var src: Vector2 = s.flat(s.goods[j].position)
	var width: float = s.dims[j].x*.455+.75
	var sign0: float = SIDE[side]
	var x: float = s.LINES[j/5]
	var relative: Vector2 = s.flat(g.players[side].position)
	var offset := Vector2.RIGHT*sign0
	var aim: Vector2 = s.flat(s.goals[j])
	var gap := src.distance_to(aim)
	if phase==0:
		if j==0 or seek(g,Vector2(x+sign0*2.53,-13.),.37): goto(1)
	elif phase==1:
		if seek(g,GUIDES[j/5]+offset*2.53,.36): goto(2)
	elif phase==2:
		# Stay on the same side of the row on the way back. Loose
		# furniture after a reconnect may no longer be on its rack.
		if not pair and side: return
		var ahead := Vector2(src.x+sign0*2.48,src.y+2.37)
		if seek(g,ahead,.31): goto(3)
	elif phase==3:
		var handle: Vector2 = s.flat(s.grab_point(j,int(sign0)))
		var target: Vector2 = handle+offset*.78 if pair else src+Vector2.DOWN*1.19
		if seek(g,target,.23):
			ready_at += dt
			if ready_at>.15 and s.nearest(side)==j: goto(4)
		else: ready_at = 0.
	elif phase==4:
		if s.hand[side]==j:
			if not pair or s.hand[1-side]==j:
				saw_peer = saw_peer or pair
				goto(5)
			return
		# Wait for a delayed partner before lifting one end.
		var other: Vector2 = s.flat(g.players[1-side].position)
		if pair and other.distance_to(src-offset*width)>1.04: return
		if since_click>1.47:
			if s.nearest(side)!=j: goto(3)
			else: touch(g)
	elif phase==5:
		if wait_rejoin:
			if side and elapsed>.45:
				g.ok("interrupted with first fridge in both hands")
			return
		if s.hand[side]!=j:
			if release_sent or (gap<1.25 and s.hand[1-side]==-1): goto(6)
			else: g.fail("unexpected release of "+str([j,src,s.hand]))
			return
		if pair and s.hand[1-side]==j:
			two_hands += 1
			trip_steps += 1
			max_lead = maxf(max_lead,absf(g.players[0].position.z-g.players[1].position.z))
		if pair and side==0 and two_hands<86 and g.motion[1].length()<.01: return
		# The remaining player is holding one end. Do not continue to
		# push towards the old midpoint of two moving handles after the
		# guest has set their end down in the receiver.
		var partner_set_down: bool = pair and not side and two_hands>0 and s.hand[1]<0
		if not release_sent and gap>.415 and not (partner_set_down and gap<1.27):
			var motion := (aim-src)*(.421 if side else .91)
			if pair and not partner_set_down:
				var other: Vector2 = s.flat(g.players[1-side].position)
				motion += (other-relative+offset*width*2.)*(.36 if side else .87)
			g.motion[side] = motion.limit_length()
		elif not release_sent and (not pair or side or s.hand[1]==-1):
			touch(g)
			release_sent = true
			goto(6)
	elif phase==6:
		if elapsed>3.1 and s.state[j]!=s.FIXED:
			g.fail("unsettled "+str([j,src,gap,s.hand]))

func seating(g,dt: float) -> bool:
	side = g.my
	g.motion[side] = Vector2.ZERO
	elapsed += dt
	since_click += dt
	if g.restarted and wait_rejoin:
		release_sent = false
		wait_rejoin = false
		goto(-4)
	if g.test_age>next_log:
		var brief := str([g.site.hand,g.site.placements,g.site.found]) if g.job==64 else str([g.street().ticket,g.dialogue.job,g.board.visible])
		print("Shift pilot ",side," t ",snappedf(g.test_age,.1)," stage ",phase," j ",dock," actor ",g.players[side].position," scene ",g.job," ",brief)
		next_log = g.test_age+12.
	if elapsed>78.:
		g.fail("pilot stalled "+str([dock,phase,g.players[0].position,g.players[1].position]))
		return false
	if phase<0:
		setup(g,dt)
		return false
	if g.job!=target_job: return false
	var s = g.site
	var j: int = s.placements
	if j>0 and j%5==0 and not s.found&(1<<(j/5-1)):
		signal_work(g,j/5-1)
	elif j==15:
		if not g.finished or g.book.data.rows.size()!=2: return false
		if s.found!=7 or g.book.data.rows[0][3]<g.Atlas.REWARD[target_job] or g.book.data.cash!=130+g.book.data.rows[0][3]: g.fail("incorrect payment")
		if not g.restarted or not saw_peer or trip_steps<10700 or max_lead>4.3: g.fail("incomplete pair journey "+str([trip_steps,max_lead]))
		for index in 15:
			var slot: int = s.seats[index]
			if s.state[index]!=s.FIXED or s.hand.has(index) or slot<0 or slot>=15 or s.occupant[slot]!=index or s.goods[index].position.distance_to(s.center(slot))>.075:
				g.fail("unsettled item "+str([index,slot,s.state[index],s.goods[index].position]))
				return false
			print("Harbour fixed ",index," client ",side," slot ",slot," at ",s.goods[index].position)
		print("Receipt harbour side ",side," steps ",trip_steps," max lead ",max_lead," rejoined ",g.restarted," coins ",g.book.data.cash)
		return true
	else:
		if j!=dock: next_item(g,j)
		carry(g,dt,j)
	return false
