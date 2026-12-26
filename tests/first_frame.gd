extends "res://tests/click.gd"
## An accepted host snapshot, never a blank or malformed one, unlocks 2P.
func start():
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.book.memory_only = true
	g.started = true
	g.my = 1
	g.start_play()
	await frames(4)
	check(g.awaiting_scene and not g.hud.visible and g.waiting_ui.visible and not g.hand_available(),"holding screen")
	click()
	key(KEY_F)
	check(not g.dashboard.held and not g.mouse_hand and not g.seat.has(true),"no interaction")
	g.on_packet("F",PackedByteArray([7,9]))
	g.last_frame = Time.get_ticks_msec()-6600
	await frames(3)
	check(g.awaiting_scene and g.target.is_empty() and g.wait_text.text.contains("코드"),"no valid snapshot")
	g.leave_room("lost")
	check(not g.awaiting_scene and not g.hud.visible and not g.waiting_ui.visible and not g.online,"disconnect")
	g.my = 1
	g.started = true
	g.start_play()
	var area := SubViewport.new()
	area.own_world_3d = true
	root.add_child(area)
	var host := preload("res://net/session.gd").new()
	area.add_child(host)
	host.book.memory_only = true
	host.create_game(false)
	host.setup_work()
	host.configure_work(host.Job.VILLAGE,true)
	host.start_play()
	host.tick(DT)
	g.on_packet("F",host.live_frame())
	await frames(3)
	check(not g.awaiting_scene and g.hud.visible and not g.waiting_ui.visible and g.hand_available(),"gameplay")
	check(g.job==41 and not g.target.is_empty() and g.my==1,"real village")
	g.leave_room()
	g.my = 1
	g.started = true
	g.start_play()
	host.round_id += 1
	host.configure_work(host.Job.HOME,true)
	g.on_packet("F",host.live_frame())
	await frames(3)
	var town = g.visit.resting_town
	check(g.job==6 and not g.awaiting_scene and town and not town.visible,"resting outside fresh indoor join")
	host.round_id += 1
	host.configure_work(host.Job.VILLAGE,true)
	g.on_packet("F",host.live_frame())
	await frames(3)
	check(is_instance_valid(town) and g.site==town and g.job==41 and g.hud.visible,"street ready for guest")
	g.leave_room()
	g.my = 0
	g.started = true
	g.start_play()
	await frames(2)
	check(g.hud.visible and not g.awaiting_scene and g.online,"host accepts commands immediately")
	g.sound.stop_all()
	g.free()
	area.free()
	await process_frame
	if not errors: print("PASS loading gate, ignored input, delayed or lost first frame, rejoin and host")
	quit(int(errors>0))
