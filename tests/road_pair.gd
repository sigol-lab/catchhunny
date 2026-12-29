extends SceneTree
## Real invitation, application-level latency/jitter, loss on transient reports,
## and an actual second guest process. Setup places the crew at an incident.
## All subsequent actions go through the same requests as normal input.
class Pair:
	extends "res://tests/delay_pair.gd".Observer
	var round_stage := 0
	var check_name := "chapter13"
	var restarted := false
	var marker := 0.
	var probe := 0.
	var step_id := 0
	var extension
	const POINT := Vector2(100,-44)
	const CONFIRM := Vector2(102,-46)
	const HOME := Vector2(106,-44)
	const Chapter = preload("res://village/chapter.gd")

	func start_play():
		if online: return
		restarted = connections>0 or "--returning" in args
		connections += 1
		test_phase = 0
		if my==0 and not restarted: calendar.restore(1320.)
		super.start_play()
		if restarted:
			round_stage = 10
			marker = 0.

	func fail(which: String):
		print("FAIL ",check_name," ",which," side=",my," phase=",round_stage," step=",step_id," job=",job," s=",life.serial," accepted=",life.accepted," kind=",life.help.kind," bits=",life.help.bits," moving=",life.help.moving," pin=",life.cursor," cash=",book.data.cash," active=",online," pos=",players[1].position)
		get_tree().quit(1)

	func ok(what: String):
		test_phase = 12
		print("PASS 2PC ",check_name," ",what," role=",my," cash=",book.data.cash," sent_W_bytes=",life.packed_at)
		if DisplayServer.get_name()=="headless":
			get_tree().quit()
			return
		# End sampling now. As in yard.close_game, allow the audio mixer to
		# retire any active WAVs before exiting the rendered test process.
		closing = true
		set_physics_process(false)
		set_process(false)
		sound.stop_all()
		get_tree().create_timer(.16).timeout.connect(get_tree().quit)

	func set_actor(p: int,pos: Vector2):
		var u = current(p)
		u.players[p].position = Chapter.point(pos,.09)-u.road_origin()
		u.players[p].velocity = Vector3.ZERO
		u.players[p].reset_physics_interpolation()
		u.motion[p] = Vector2.ZERO

	func mark(pos: Vector2):
		life.ask("pin/point/%d/%d"%[roundi(pos.x*4.),roundi(pos.y*4.)])

	func smoke(dt: float):
		test_age += dt
		var route := check_name.begins_with("chapterjob")
		if test_age>(2540. if route else 1870. if check_name=="chapter20shift" else 95.): fail("timeout")
		if round_stage==32 and my==0 and not online:
			ok("reconnected")
			return
		if not online or not hud.visible or not life.bound or (not life.stage_id and not (job==Job.HOME and check_name=="chapter38" and round_stage>=20)): return
		if job!=Job.VILLAGE and round_stage<20 and check_name!="chapter20shift" and not route: return
		marker += dt
		var h = life.help
		if extension and extension.has_method("seating") and round_stage>=2 and round_stage<30:
			if extension.seating(self,dt):
				round_stage = 30
				marker = 0.
			return
		if round_stage==0:
			if h.kind!=4 or marker<.55: return
			if my==0:
				if extension and extension.has_method("prepare"): extension.prepare(self)
				set_actor(0,h.positions[0]+Vector2(0,.73))
				set_actor(1,h.positions[2]+Vector2(0,.73))
				mark(POINT)
				round_stage = 1
			elif life.cursor[0]==POINT and h.closest(1)==2:
				mark(CONFIRM)
				round_stage = 1
		elif round_stage==1:
			if my==0:
				if life.cursor[1]!=CONFIRM: return
				if not life.intercept("grab"): fail("host fuse")
				round_stage = 2
			elif h.bits==1 and h.closest(1)==2:
				# The repeated click sees the same old puzzle on a delayed client.
				if not life.intercept("grab") or not life.intercept("grab"): fail("guest fuse")
				round_stage = 2
		elif round_stage==2:
			if not h.done() or book.data.cash!=130 or life.state().get("last",-1)!=4: return
			if book.data.rows.size()!=1 or int(book.data.rows.front()[1])!=1: fail("actor or payment")
			if my==1:
				mark(HOME)
				round_stage = 3
			elif life.cursor[1]==HOME:
				calendar.restore(1636.)
				set_actor(1,Vector2(49.5,53.))
				round_stage = 3
		elif round_stage==3:
			if h.kind!=5: return
			if my==1:
				if h.closest(1)!=0: return
				if not life.intercept("grab"): fail("boat")
				round_stage = 4
			elif h.moving[1]==0: round_stage = 4
		elif round_stage==4:
			if my==1 and h.moving[1]==0:
				if extension and extension.has_method("before_return"): extension.before_return(self)
				ok("exit holding the boat")
		elif round_stage==10:
			if h.kind!=5 or book.data.cash!=130 or life.state().get("last",-1)!=4 or marker<.47: return
			if h.moving[1]!=-1 or book.data.rows.size()!=1: fail("restart retained grip or double paid")
			if my==0:
				mark(Vector2(-2,4))
				round_stage = 11
			elif life.cursor[0]==Vector2(-2,4):
				if not life.intercept("grab"): fail("retake")
				round_stage = 11
		elif round_stage==11:
			if h.moving[1]==0:
				if my==1:
					if not life.intercept("grab"): fail("let go")
				round_stage = 12
		elif round_stage==12:
			if h.moving[1]!=-1: return
			round_stage = 20
			marker = 0.
		elif round_stage==20:
			if extension:
				if not extension.step(self,dt): return
			round_stage = 30
			marker = 0.
		elif round_stage==30:
			# Confirm that both sides reached their terminal assertion before exit.
			if marker<.7: return
			life.ask("pin/route/84/116")
			round_stage = 31
		elif round_stage==31:
			if life.cursor[1-my]!=Vector2(21,29) or life.cursor[my]!=Vector2(21,29): return
			marker = 0.
			test_phase = 12
			round_stage = 32
		elif round_stage==32 and marker>(1.7 if my==0 else .22):
			ok("reconnected")

func _initialize():
	var args := OS.get_cmdline_user_args()
	if not "--smoke" in args or not "--rejoin" in args or not OS.get_environment("CH_TEST_INVITE").is_absolute_path() or DisplayServer.get_name()!="headless":
		printerr("Use tests/two_pcs.py with --rtt and --rejoin")
		quit(1)
		return
	var g := Pair.new()
	for arg in args:
		if arg.begins_with("--rtt="): g.lag_ms = int(arg.get_slice("=",1))/2
		if arg.begins_with("--jitter="): g.jitter_ms = int(arg.get_slice("=",1))
		if arg.begins_with("--loss="): g.loss_percent = int(arg.get_slice("=",1))
		if arg.begins_with("--scenario=chapter"): g.check_name = arg.get_slice("=",1)
	if g.check_name=="chapter14": g.extension = preload("res://tests/live_gear.gd").new()
	if g.check_name=="chapter15": g.extension = preload("res://tests/live_dates.gd").new()
	if g.check_name=="chapter16": g.extension = preload("res://tests/live_pets.gd").new()
	if g.check_name=="chapter17": g.extension = preload("res://tests/live_motor.gd").new()
	if g.check_name=="chapter18": g.extension = preload("res://tests/live_festival.gd").new()
	if g.check_name=="chapter19": g.extension = preload("res://tests/live_diary.gd").new()
	if g.check_name=="chapter20": g.extension = preload("res://tests/live_voyage.gd").new()
	if g.check_name=="chapter20shift": g.extension = preload("res://tests/live_shift.gd").new()
	if g.check_name=="chapter20boat": g.extension = preload("res://tests/live_crossing.gd").new()
	if g.check_name=="chapter31lift": g.extension = preload("res://tests/live_lift_safe.gd").new()
	if g.check_name=="chapter31": g.extension = preload("res://tests/live_finds.gd").new()
	if g.check_name=="chapter32": g.extension = preload("res://tests/live_axles.gd").new()
	if g.check_name=="chapter33": g.extension = preload("res://tests/live_camper.gd").new()
	if g.check_name=="chapter34": g.extension = preload("res://tests/live_shops.gd").new()
	if g.check_name=="chapter35": g.extension = preload("res://tests/live_rescue.gd").new()
	if g.check_name=="chapter36": g.extension = preload("res://tests/live_hands.gd").new()
	if g.check_name=="chapter37": g.extension = preload("res://tests/live_trails.gd").new()
	if g.check_name=="chapter38": g.extension = preload("res://tests/live_studio.gd").new()
	if g.check_name=="chapter39": g.extension = preload("res://tests/live_routes.gd").new()
	if g.check_name=="chapter40": g.extension = preload("res://tests/live_commons.gd").new()
	if g.check_name=="chapter41": g.extension = preload("res://tests/live_calls.gd").new()
	if g.check_name=="chapter42": g.extension = preload("res://tests/live_clock.gd").new()
	if g.check_name=="chapter50sale": g.extension = preload("res://tests/live_market.gd").new()
	if g.check_name=="chapter50line": g.extension = preload("res://tests/live_line.gd").new()
	if g.check_name=="chapter50": g.extension = preload("res://tests/live_journey.gd").new()
	if g.check_name=="chapter50window": g.extension = preload("res://tests/live_window.gd").new()
	if g.check_name=="chapter50move": g.extension = preload("res://tests/live_repack.gd").new()
	if g.check_name=="chapter49": g.extension = preload("res://tests/live_carriage.gd").new()
	if g.check_name=="chapter48": g.extension = preload("res://tests/live_rail.gd").new()
	if g.check_name=="chapter47": g.extension = preload("res://tests/live_barge.gd").new()
	if g.check_name=="chapter46": g.extension = preload("res://tests/live_snacks.gd").new()
	if g.check_name=="chapter45": g.extension = preload("res://tests/live_cinema.gd").new()
	if g.check_name=="chapter44": g.extension = preload("res://tests/live_film.gd").new()
	if g.check_name=="chapter43": g.extension = preload("res://tests/live_works.gd").new()
	g.lag_rng.seed = 7101 if "--host" in args else 8231
	root.add_child.call_deferred(g)
