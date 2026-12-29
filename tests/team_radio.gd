extends "res://tests/road.gd"
## UI, same-screen role swap and simulated replay at the real public inputs.
const MW := MOUSE_BUTTON_MIDDLE

func drift(where: Vector2):
	var e := InputEventMouseMotion.new()
	e.position = where
	e.global_position = where
	root.push_input(e,true)

func start():
	await town()
	var link = g.life.radio
	var cash: int = g.book.data.cash
	var old := Vector3(140,0,18)
	var a := Vector2(-20,-12)
	var b := Vector2(120,-12)
	place(1,b)
	place(0,a)
	await frames(4)
	mouse(true,CENTER,MW)
	mouse(false,CENTER,MW)
	check(g.life.cursor[0].is_finite() and not link.active(0),"short pin")
	mouse(true,Vector2(4,6),MW)
	await frames(21)
	check(link.hovering and link.chosen==-1,"no accidental gesture at edge")
	key(KEY_ESCAPE)
	mouse(false,CENTER,MW)
	check(not link.active(0),"escape")
	switch(1)
	mouse(true,CENTER,MW)
	drift(CENTER+Vector2(0,-88))
	await frames(23)
	check(link.hovering and link.chosen==0,"hold and flick")
	await shot("22-wheel")
	mouse(false,CENTER,MW)
	check(link.active(1) and link.calls[1].at.distance_to(b)<1.,"host selected coordinates")
	var packed: Array = link.rows()
	g.life.ask("call/1")
	check(link.rows()==packed,"cooldown")
	switch(0)
	await frames(5)
	g.site.goal = old
	check(link.card.visible and link.title.text=="같이 들자!","recipient only")
	await shot("22-call")
	click(link.answer.get_global_rect().get_center())
	await frames(3)
	check(link.followed==1 and g.site.goal.distance_to(Chapter.point(b))<1. and not g.mouse_hand,"route acceptance")
	check(g.road_hud.expanded and g.site.path.route.size()>1 and absf(g.site.path.remaining-140.)<1.,"immediate walking guidance")
	check(not g.life.notice_line.visible,"only the sender sees the delivery confirmation")
	await shot("22-route")
	click(link.answer.get_global_rect().get_center())
	check(link.followed<0 and g.site.goal==old,"restore previous route")
	key(KEY_I)
	await frames(3)
	check(g.ledger.visible and not link.card.visible,"ledger blocks answer")
	await shot("22-ledger")
	key(KEY_I)
	key(KEY_N)
	await frames(3)
	await shot("22-book")
	key(KEY_ESCAPE)
	await frames(2)
	link.accept()
	g.site.goal = Vector3(14,0,0)
	await frames(2)
	check(link.followed<0 and g.site.goal==Vector3(14,0,0),"manual destination wins")
	var peer = preload("res://village/team_call.gd").new()
	peer.g = g
	peer.receive([[23,34,10,1,5],[1,2,1,0,400]])
	check(not peer.active(1) and not peer.active(0),"invalid messages ignored")
	peer.receive(JSON.parse_string(JSON.stringify(packed)))
	check(peer.active(1) and peer.calls[1].at.distance_to(b)<1.,"wire round trip")
	var start: float = g.life.pulse
	var deadline: float = peer.calls[1].expires
	var t := .0
	var overflow := 0
	for tick in 3600:
		t += DT
		g.life.pulse = t
		peer.calls[1].expires = t+link.LIFE
		if ceili((peer.calls[1].expires-t)*10)>280: overflow += 1
		if peer.rows()[1][4]!=280:
			check(false,"unstable initial TTL at tick "+str(tick))
			break
	check(overflow>0,"includes floating-point boundary cases")
	g.life.pulse = start
	peer.calls[1].expires = deadline
	var end_time: float = peer.calls[1].expires
	g.life.pulse += 31.
	peer.receive(packed)
	check(not peer.active(1) and peer.calls[1].expires==end_time,"no replay after expiry")
	peer.free()
	g.life.ask("call/3")
	check(link.active(0),"new call")
	g.life.disconnect_peer()
	check(not link.active(0) and not link.active(1) and not link.card.visible,"disconnect clears calls")
	check(cash==g.book.data.cash and g.site.ticket==-1,"no spend, job or save")
	await end("wheel tap, corner cancel, ask, route, modal, restore, invalid packets, expiry, disconnect")
