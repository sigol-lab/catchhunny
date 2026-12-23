extends "res://tests/live_village.gd"
## Two clients use the actual mouse bindings after staging a rental at the gate.
## First delivery opens the site. Only then does player two unload their case.
const Trip = preload("res://tests/drive_steps.gd")
const ID := 36

func tap(g,code: Key):
	for down in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		g.get_viewport().push_input(event,true)

func fail(g,msg: String):
	var s = g.street()
	print("FAIL box unload ",msg," role ",g.my," phase ",phase," job ",g.job," seats ",g.seat)
	if s: print("ticket ",s.ticket," hands ",s.hand," states ",s.state.slice(5)," case ",s.goods[6].position)
	g.get_tree().quit(1)

func start_test(g):
	Trip.ask(g,ID)
	var trouble = Trip.equip(g)
	if trouble!="":
		fail(g,trouble)
		return
	var s = g.street()
	var car = s.rigs[10]
	car.position = s.gate()+Vector3(-4.621,0,10)
	s.Space.place_vehicle(car)
	car.speed = 2.81
	s.follow_cargo()
	for k in 2:
		s.amount[s.FIRST_KIT+k] = 65.0
		var pos: Vector3 = s.goods[s.FIRST_KIT+k].position
		Trip.stand(g,k,Vector3(pos.x+(2*k-1)*.84,0,pos.z-.43))
		g.players[k].rotation.y = PI*(.5-k)
		g.players[k].velocity = Vector3.ZERO
	print("stage two cases on hired truck at arrival")
	advance(1)

func step(g,p: int,dt: float,send: Callable) -> bool:
	age += dt
	g.motion[p] = Vector2.ZERO
	if age>15.0:
		fail(g,"timeout")
		return false
	var s = g.street()
	if not s: return false
	var mat: Vector3 = s.check_in() if s.ticket>=0 else Vector3.ZERO
	match phase:
		0:
			if p==0 and age>1.1: start_test(g)
			elif p==1 and s.ticket==ID and s.state[6]==s.CARGO: advance(4)
		1:
			if age>.98 and not sent and s.parked_at_gate(0):
				click(g)
				sent = true
			if s.hand[0]==5: advance(2)
		2:
			if s.hand[0]!=5: fail(g,"first case released")
			if walk(g,mat.x-7.23,mat.z+.1): advance(3)
		3:
			if s.hand[0]!=5 and not sent: fail(g,"first case lost")
			if not sent and walk(g,mat.x-1.45,mat.z+.1):
				click(g)
				sent = true
			if s.delivered(0): advance(4)
		4:
			if g.job==ID and s.delivered(0) and s.state[6]==s.CARGO:
				print("after site entry role ",p," second visible ",s.goods[6].is_visible_in_tree()," attached ",s.owner_id[6])
				advance(5)
		5:
			if p==0: walk(g,mat.x-5.4,mat.z)
			elif age>1.3 and not sent:
				click(g)
				sent = true
			if s.hand[1]==6: advance(6)
		6:
			var dist: float = s.goods[6].position.distance_to(g.players[1].position)
			if s.hand[1]!=6 or dist>3.0 or not s.goods[6].is_visible_in_tree():
				fail(g,"second box vanished")
				return false
			if age>.85:
				print("second case retained for 0.85s on role ",p," distance ",dist)
				advance(7)
		7:
			if p==1 and not sent:
				if s.hand[1]!=6: fail(g,"second grip lost")
				if walk(g,mat.x-.55,mat.z+2.58): advance(8)
			if p==0 and s.supplied(): advance(9)
		8:
			if not sent and walk(g,mat.x+.6,mat.z+.3):
				click(g)
				sent = true
			if s.supplied(): advance(9)
		9:
			if not s.delivered(0) or not s.delivered(1) or not s.supplied() or g.book.data.cash or not g.book.data.rows.is_empty():
				fail(g,"both stamps expected without settlement")
				return false
			if age>.68: advance(10)
		10:
			if p==0 and age>.88 and not sent:
				tap(g,KEY_ESCAPE)
				if not g.board.visible: fail(g,"task close missing")
				tap(g,KEY_ENTER)
				sent = true
			if p==1 and g.board.visible and g.dialogue.from_partner and not sent:
				tap(g,KEY_ENTER)
				sent = true
			if sent and g.job==41 and not g.roster.busy(g):
				advance(11)
		11:
			if age>.47:
				print("PASS 2PC box unload v",ProjectSettings.get_setting("application/config/version")," role ",p," two LMB unloads, two walks and two stamps, no phantom payout")
				advance(16)
		16: return age>(1.43 if not p else .46)
	return false
