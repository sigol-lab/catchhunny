extends "res://tests/click.gd"
# Use the host viewport and inject the same messages received from a guest.
var serial := 0
var move_key: Key = KEY_NONE

func press(code: Key,down: bool):
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func move(code: Key):
	if move_key==code: return
	if move_key!=KEY_NONE: press(move_key,false)
	move_key = code
	if code!=KEY_NONE: press(move_key,true)

func step_guest(dir: Vector2):
	serial += 1
	var msg := PackedByteArray()
	msg.resize(16)
	msg.encode_float(0,dir.x)
	msg.encode_float(4,dir.y)
	msg.encode_u32(12,serial)
	g.on_packet("M",msg)

func guest_grip():
	g.on_packet("A","grab".to_ascii_buffer())

func start():
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.book.path = "res://.tests/sofa_keys_%d.json"%OS.get_process_id()
	g.started = true
	g.online = true
	g.enter()
	g.configure_work(g.Job.MOVE,false)
	g.visit.prepare_fleet(g)
	await frames(40)
	click()
	await frames(7)
	guest_grip()
	await frames(24)
	check(g.carried==[-1,1],"staggered grips")
	for d in g.dolls:
		check(d.rig.finish.pull>.72 and d.rig.local[0].origin.y<.38 and d.rig.sweat.visible,"squat under load")
	var dropped := false
	var released := false
	for i in 900:
		var dz: float = g.sofa.position.z-g.RUG.z
		if i==110:
			move(KEY_NONE)
			step_guest(Vector2.ZERO)
			await frames(18)
			guest_grip()
			await frames(6)
			click()
			await frames(40)
			check(g.carried==[0,0] and g.book.data.rows.is_empty(),"no roadside payment")
			dropped = true
			guest_grip()
			await frames(4)
			click()
			await frames(28)
			check(g.carried==[-1,1],"re-grip in opposite order")
		if not released and dz<.42:
			move(KEY_NONE)
			step_guest(Vector2.ZERO)
			await frames(10)
			click()
			await frames(3)
			guest_grip()
			released = true
		if not released:
			move(KEY_W)
			step_guest(Vector2.ZERO if i<5 else Vector2.UP)
		await frames()
		if i==15: check(g.motion[0].y<-.9,"W through physical bindings")
		if g.finished: break
	move(KEY_NONE)
	await frames(40)
	print("end ",g.sofa.position," grip ",g.carried," rows ",g.book.data.rows.size())
	check(dropped and released and g.finished and not g.truck.visible,"on foot delivery")
	check(g.book.data.rows.size()==1 and g.book.data.cash==g.Atlas.payment(0,g.elapsed),"one payment")
	if not errors: print("PASS viewport clicks, W, guest packets, stop, drop, regrip and delivery")
	quit(int(errors>0))
