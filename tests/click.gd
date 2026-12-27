extends SceneTree
## Inject viewport events so the engine delivers press and release through
## Control filtering before the world can consume them.
const Game = preload("res://yard.gd")
# A network replay uses its own Game subclass. An unmounted Game has
# child bodies/camera controls that only become children in _ready.
var g: Game = null if "--crew-shift" in OS.get_cmdline_user_args() else Game.new()
var errors := 0
const DT := 1.0/60
const CENTER := Vector2(631,367)

func _initialize():
	call_deferred("start")

func check(ok: bool,msg: String):
	if not ok:
		print("FAIL ",msg)
		errors += 1

func mouse(down: bool,where:=CENTER,button:=MOUSE_BUTTON_LEFT):
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = down
	e.position = where
	e.global_position = where
	root.push_input(e,true)

func click(where:=CENTER):
	mouse(true,where)
	mouse(false,where)

func key(code: Key,shift:=false):
	for down in [true,false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.shift_pressed = shift
		e.pressed = down
		root.push_input(e,true)

func frames(n:=1):
	for i in n:
		await physics_frame
		g._physics_process(DT)
		g._process(DT)

func start():
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.book.path = "res://.tests/click_%d.json"%OS.get_process_id()
	g.started = true
	g.online = true
	g.enter()
	g.configure_work(g.Job.MOVE,false)
	await frames(4)
	var edge := InputEventMouseMotion.new()
	edge.position = Vector2(621,682)
	root.push_input(edge,true)
	await frames(2)
	check(g.book_button.is_visible_in_tree(),"edge reveals wallet")
	click(g.book_button.get_global_rect().get_center())
	check(g.ledger.visible and not g.carried[0],"wallet does not grab")
	click(CENTER)
	check(not g.mouse_hand and not g.carried[0],"wallet blocks clicks")
	key(KEY_ESCAPE)
	await frames(2)
	mouse(true)
	await frames(2)
	check(g.carried[0]!=0 and g.mouse_hand and g.acting[0],"press takes sofa")
	mouse(false,g.book_button.get_global_rect().get_center())
	await frames(3)
	check(not g.acting[0] and g.carried[0]!=0,"release over UI stops hold, retains grip")
	click()
	await frames(4)
	check(not g.carried[0],"second press releases sofa")
	key(KEY_X)
	await frames(2)
	check(g.gestures.menu.visible,"action palette")
	click(g.gestures.buttons[2].get_global_rect().get_center())
	await frames(4)
	check(g.playtime.kind[0]==3 and not g.gestures.menu.visible and not g.carried[0] and not g.acting[0],"click gesture without grabbing")
	g.configure_work(g.Job.WASH,false)
	var pt: Vector3 = g.spots[0].p
	g.players[0].position = g.truck.to_global(Vector3(pt.x+signf(pt.x)*1.31,0.04,pt.z))
	await frames(5)
	mouse(true)
	await frames(24)
	var sprayed := 0.0
	for slot in g.spots:
		sprayed += slot.value
	check(g.mouse_hand and g.acting[0] and sprayed>0.05,"left held sprays")
	key(KEY_I)
	await frames(2)
	check(g.ledger.visible and not g.acting[0] and not g.mouse_hand,"overlay releases sprayer")
	mouse(false)
	key(KEY_ESCAPE)
	await frames(5)
	var total := 0.0
	for slot in g.spots:
		total += slot.value
	check(is_equal_approx(total,sprayed),"no leaked spray")
	g.configure_work(g.Job.MACHINES,false)
	var r = g.site.rigs[5]
	g.players[0].position = r.to_global(Vector3(2.23,0.08,r.spec[5]))
	await frames(5)
	key(KEY_F)
	key(KEY_Q)
	mouse(true)
	await frames(20)
	check(r.pilot==0 and r.operating and r.blade_down and r.sway.x<1 and g.site.water>0.0,"click operates a water cannon")
	mouse(false)
	await frames(4)
	check(not r.blade_down,"cannon stops on release")
	g.configure_work(g.Job.VILLAGE,false)
	await frames(4)
	key(KEY_TAB)
	await frames(4)
	check(g.minimap.enlarged and not g.board.visible,"map only")
	click(Vector2(311,324))
	await frames(5)
	check(not g.board.visible and not g.mouse_hand and not g.minimap.enlarged,"waypoint closes map")
	g.players[0].position = g.site.residents[0].position+Vector3(0,0.03,1.582)
	await frames(3)
	click()
	await frames(3)
	check(g.board.visible and g.dialogue.friend==0 and not g.mouse_hand,"resident click")
	key(KEY_ESCAPE)
	key(KEY_B)
	await frames(2)
	check(g.town_editor.active and not g.hand_available(),"design mode owns pointer")
	key(KEY_ESCAPE)
	g.town_editor.close()
	# A quick acceptance can reach the sender before an intermediate
	# "waiting for your partner" snapshot has ever been rendered.
	g.players[0].position = g.site.residents[0].position+Vector3(0,0.03,1.43)
	g.dialogue.start(0,0)
	g.dialogue.accept()
	check(g.votes==[0,-1],"first invitation")
	g.vote(1,0)
	g.dialogue.update()
	check(g.site.ticket==0 and not g.board.visible and not g.dialogue.pending,"accepted before next UI frame")
	g.dialogue.start(0,0)
	g.dialogue.update()
	check(g.board.visible and g.dialogue.instant.visible,"can re-open an active job to mark directions")
	g.dialogue.reset()
	g.online = false
	g.started = false
	g.configure_work(0,false)
	await process_frame
	if not errors:
		print("PASS mouse press, carry, release, gesture, spray, cannon, UI capture, map, NPC and design")
	quit(int(errors!=0))
