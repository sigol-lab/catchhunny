extends SceneTree
const Game = preload("res://yard.gd")
var g := Game.new()
var failed := 0

func _initialize():
	call_deferred("start")

func check(pass_ok: bool, msg: String):
	if pass_ok:
		return
	print("FAIL ",msg)
	failed += 1

func start():
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.book.path = "res://.tests/menu_%d.json"%OS.get_process_id()
	g.online = true
	g.enter()
	g.configure_work(g.Job.HOME,false)
	g.toggle_board()
	check(g.job_cards[3].visible and not g.job_cards[10].visible,"original moving card")
	g.toggle_house()
	check(g.job_cards[10].visible and not g.job_cards[3].visible,"alternate moving card")
	g.toggle_house()
	check(g.job_cards[11].visible and not g.job_cards[10].visible,"mill card")
	g.toggle_house()
	check(g.job_cards[3].visible and not g.job_cards[11].visible,"loop through all three")
	g.swap_tier()
	check(not g.job_cards[10].visible and g.job_cards[2].visible,"practice page")
	g.toggle_board()
	g.decide(1,"vote10")
	g.toggle_board()
	check(g.job_cards[10].visible and g.board.visible,"respond to a partner vote")
	g.select_job(10)
	check(g.job==10 and not g.board.visible,"join the new move")
	g.work_ui()
	g.hint.text = g.prompt()
	g.field_ui(0.2)
	check(not g.compact and g.keys_label.visible,"controls on arrival")
	g.field_ui(6)
	check(g.compact and not g.room_ui.visible and not g.keys_label.visible and g.hud.size.x<800,"reduce UI")
	var event := InputEventMouseMotion.new()
	event.position = Vector2(127,661)
	g._input(event)
	g.field_ui(0.2)
	check(not g.compact and g.room_ui.visible and g.book_button.visible,"edge mouse motion")
	g.field_ui(6)
	g.votes[1] = 7
	g.field_ui(0.1)
	check(not g.compact,"vote visible")
	g.votes[1] = -1
	g.field_ui(6)
	g.finished = true
	g.field_ui(0.1)
	check(not g.compact,"payment visible")
	g.configure_work(0,false)
	g.field_ui(6)
	check(not g.compact and g.keys_label.visible,"opt-in practice")
	g.sound.cycle()
	check(g.sound.state==1,"effects-only mode")
	for channel in g.sound.music:
		if channel.stream:
			check(channel.stream_paused,"mute all themes")
	g.sound.cycle()
	g.sound.cycle()
	check(g.sound.library.size()==20 and not g.sound.music[0].stream_paused,"soundtrack loaded")
	if not failed:
		print("PASS cycling three houses, following partner, compact controls, reminders, music and practice")
	quit(mini(1,failed))
