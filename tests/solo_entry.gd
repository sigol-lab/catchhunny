extends SceneTree
var failures := 0
func _initialize():
	call_deferred("run")

func wait_frames(count: int):
	for i in count: await physics_frame

func press(button: Button):
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = button.get_global_rect().get_center()
		event.global_position = event.position
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event,true)

func check(ok: bool,why: String):
	if not ok:
		failures += 1
		print("FAIL ",why)

func run():
	change_scene_to_file("res://yard.tscn")
	await wait_frames(10)
	var g = current_scene
	check(g.account.box.visible and g.cloud!=null,"login")
	var entry = g.account.box.get_node_or_null("Practice")
	check(entry is Button and entry.text.contains("싱글") and entry.text.contains("저장 안 함"),"visible practice and isolation label")
	if not entry is Button:
		quit(1)
		return
	press(entry)
	await wait_frames(20)
	g = current_scene
	check(g.solo and not g.cloud and not g.link.active and g.job==41,"practice from login")
	if not g.solo:
		quit(1)
		return
	g.open_room(true,"127.0.0.1")
	check(not g.link.active and not g.book.cloud and g.book.memory_only,"cannot join")
	g.solo.key(g,KEY_F2)
	g.players[1].position = g.site.residents[0].position+Vector3.BACK*1.7
	await wait_frames(3)
	check(g.talk_here(),"2P resident")
	g.dialogue.take()
	await wait_frames(8)
	check(g.site.ticket==3 and g.my==1,"2P accepts")
	g.solo.key(g,KEY_F5)
	check(g.solo.chooser.visible,"open chooser")
	for child in g.solo.chooser.get_children():
		if child is Label and child.text.begins_with("차량 연습"):
			check(child.position.x>=420 and child.position.x+child.get_minimum_size().x<=733,"vehicle label clears icon and panel edge")
		if child is Button and child.text.contains("사다리차"):
			press(child)
			break
	await wait_frames(15)
	g = current_scene
	check(g.job==42 and not g.cloud and g.my==0 and not g.link.active and g.book.memory_only,"fresh machine yard")
	g.solo.key(g,KEY_F5)
	for child in g.solo.chooser.get_children():
		if child is Button and child.text.contains("크레인"):
			press(child)
			break
	await wait_frames(22)
	g = current_scene
	check(g.job==41 and not g.solo.follow and g.site.rigs[8].kind==5 and g.site.rigs[9].kind==16,"crane and dump selection")
	g.solo.key(g,KEY_F5)
	for child in g.solo.chooser.get_children():
		if child is Button and child.text.contains("현장 통과"):
			press(child)
			break
	await wait_frames(22)
	g = current_scene
	check(g.job==41 and g.site.ticket==14 and not g.solo.follow and g.book.memory_only and not g.seat.has(true),"gate selection")
	g.solo.key(g,KEY_F5)
	for child in g.solo.chooser.get_children():
		if child is Button and child.text.contains("마을 산책"):
			press(child)
			break
	await wait_frames(22)
	g = current_scene
	check(g.job==41 and g.site.ticket<0 and g.solo.follow and g.site.rigs[8].kind==3 and g.site.rigs[9].kind==1 and not g.cloud and not g.link.active,"leave training, restore garage")
	if not failures: print("PASS login to solo, guest NPC, blocked room, restart, training and original fleet")
	quit(int(failures>0))
