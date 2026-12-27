extends SceneTree
const Game = preload("res://yard.gd")
const D = preload("res://tests/drive_steps.gd")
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
	g.configure_work(g.Job.VILLAGE,false)
	g.players[1].position = Vector3(-140,0,20)
	g.decide(1,"vote10")
	check(g.votes[1]==-1,"a distant client cannot order a job")
	g.toggle_map()
	check(g.minimap.enlarged and not g.board.visible,"the map cannot start jobs")
	g.toggle_map()
	g.players[0].position = g.site.residents[0].position+Vector3.BACK*2
	check(g.talk_here() and g.dialogue.job==3,"moving resident")
	for id in [10,11,0,51,3,10]:
		g.dialogue.cycle()
		check(g.dialogue.job==id,"alternate story")
	g.dialogue.accept()
	g.work_ui()
	check(g.job==41 and g.dialogue.waiting and g.votes==[10,-1],"waiting for reply")
	g.decide(1,"decline")
	g.work_ui()
	check(not g.board.visible and g.job==41,"declining does not change the job")
	g.players[1].position = g.site.residents[0].position+Vector3.BACK*1.5
	g.decide(1,"vote10")
	g.players[0].position = Vector3(110,0,20)
	g.work_ui()
	check(g.dialogue.from_partner and g.board.visible,"remote invitation")
	var before: Vector3 = g.players[0].position
	g.dialogue.accept()
	g.work_ui()
	g.field_ui(0.25)
	g.waybill.update()
	check(g.job==41 and g.site.ticket==10 and not g.board.visible,"accepted with no jump")
	check(g.players[0].position==before and g.waybill.visible,"travel slip is visible")
	g.toggle_map()
	check(g.minimap.enlarged and g.minimap.atlas.regional,"street map on duty")
	g.toggle_map()
	var issue := D.approach(g)
	check(issue.is_empty() and g.job==10 and g.street_plot and not g.board.visible,"join the new move at its address "+issue)
	g.work_ui()
	g.hint.text = g.prompt()
	g.field_ui(0.2)
	check(g.compact and not g.keys_label.visible and not g.hint.visible,"no movement bar on arrival")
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
	check(g.hint.visible and not g.keys_label.visible,"payment visible")
	g.configure_work(0,false)
	g.field_ui(6)
	check(g.compact and not g.keys_label.visible,"no basic key legend in practice")
	g.sound.cycle()
	check(g.sound.state==1,"effects-only mode")
	for channel in g.sound.music:
		if channel.stream:
			check(channel.stream_paused,"mute all themes")
	g.sound.cycle()
	g.sound.cycle()
	for key in g.sound.THEMES+g.sound.SOUNDS:
		check(g.sound.library.has(key),"audio loaded "+key)
	check(g.sound.music.size()==g.sound.THEMES.size() and not g.sound.music[0].stream_paused,"soundtrack resumed")
	if not failed:
		print("PASS cycling three houses, following partner, compact controls, reminders, music and practice")
	quit(mini(1,failed))
