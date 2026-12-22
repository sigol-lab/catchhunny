extends SceneTree
const L = preload("res://home/layout.gd")
const Game = preload("res://yard.gd")
var g := Game.new()
var failed := 0

func _initialize():
	call_deferred("start")

func check(value: bool,msg: String):
	if not value:
		print("FAIL ",msg)
		failed += 1

func start():
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	var legacy := L.initial()
	legacy.erase("wings")
	check(L.clean(legacy)==L.initial(),"0.8 save import")
	legacy.wings = 4
	check(L.clean(legacy).is_empty(),"invalid lot state")
	g.book.path = "res://.tests/lots_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	g.online = true
	g.enter()
	g.configure_work(6,false)
	g.work_ui()
	var design := g.planner
	var space := g.home.space
	var before := L.initial()
	design.open()
	design.show_lots()
	check(design.survey.visible and design.order.disabled and design.estimate==L.NORTH,"no money")
	design.close_lots()
	g.decide(1,"home/expand,1,0")
	g.decide(1,"home/expand,2,0")
	g.decide(0,"home/set,0,2,1600,0,0,0,1,0")
	check(g.home.layout==before and g.book.data.rows.is_empty(),"overdraft and bounds")
	check(g.book.record(1,-1,g.Job.BIG_MOVE),"earnings")
	design.show_lots()
	design.select_lot(L.EAST)
	check(design.estimate==L.EAST and not design.order.disabled,"east selection")
	check(space.area.end.x==14 and space.fence.collision_layer==1,"preview is visual only")
	design.purchase()
	check(g.book.data.cash==300 and g.book.data.rows.size()==2 and not design.survey.visible,"one order")
	check(g.home.layout.wings==L.EAST and g.bounds.end.x==22 and space.fence.visible,"east extension")
	check(L.capacity(g.home.layout.wings)==232 and design.grid_wings==L.EAST,"grid and capacity")
	g.decide(1,"home/expand,2,0")
	g.decide(1,"home/expand,2,1")
	g.decide(0,"home/set,0,2,-1500,0,0,0,1,1")
	g.decide(0,"home/set,0,2,0,1300,0,0,1,1")
	g.decide(0,"home/set,0,2,1740,-1475,0,0,1,1")
	check(g.home.layout.rev==1 and g.book.data.cash==300,"duplicate, wrong side and corner reject")
	design.choose(0)
	design.pointer = g.cam.unproject_position(Vector3(16,0.085,-3))
	design.place()
	check(g.home.layout.rows.back()[L.X]==1600 and g.book.data.cash==115,"physical placement in extension")
	check(g.book.record(1,-1,g.Job.BIG_WASH),"more earnings")
	design.show_lots()
	g.decide(1,"home/expand,1,1")
	check(g.home.layout.rev==2 and design.survey.visible,"stale order rejected")
	g.decide(1,"home/expand,1,2")
	check(g.book.data.rows[0][1]==1 and g.book.data.rows[0][3]==-1250 and g.book.data.cash==815,"guest payment and ledger")
	check(g.home.layout.wings==3 and not design.survey.visible and not design.extend_button.visible,"two expansions")
	check(g.bounds.position.y== -18.5 and g.bounds.end.x==22 and L.capacity(3)==L.CAPACITY,"outer fences")
	g.decide(1,"home/set,0,28,1825,-1450,0,3,1,3")
	check(g.home.layout.rev==4 and g.book.data.cash==505,"shared corner enabled")
	g.truck.position = Vector3(1,0,8)
	g.decide(0,"home/set,0,2,800,-505,0,0,1,4")
	check(g.home.layout.rev==4,"future parking bay reserved")
	design.close()
	var restored := g.Wallet.new()
	restored.path = g.book.path
	restored.load_book()
	check(restored.data.plot==g.home.layout and restored.data.cash==505,"persist all changes")
	var packet := JSON.stringify({"type":"home","plot":g.home.layout}).to_utf8_buffer()
	g.configure_work(3,false)
	check(space.base.collision_layer==0 and space.fence.collision_layer==0,"expanded fence disabled")
	g.configure_work(6,false)
	check(space.pieces.size()==before.rows.size()+2 and g.bounds.position.y< -18,"return with extra furniture")
	await physics_frame
	g.players[0].position = Vector3(11.25,0.04,2)
	g.motion[0] = Vector2.RIGHT
	for i in 160:
		g.walk(0,1.0/60)
		await physics_frame
	check(g.players[0].position.x>16,"walk through old boundary")
	g.my = 1
	g.home.reset()
	g.home.receive(packet)
	check(g.home.layout.wings==3 and g.home.layout.rows.size()==35,"guest import")
	var full := L.initial()
	full.wings = 3
	while full.rows.size()<L.CAPACITY:
		full.rows.append([full.rows.size()+1,39,0,0,0,5,0,0])
	check(not L.clean(full).is_empty() and JSON.stringify(full).length()<39000,"full layout fits on the wire")
	full.rows.append([289,0,0,0,0,0,0,0])
	check(L.clean(full).is_empty(),"overflow")
	if not failed:
		print("PASS legacy plot, preview, expansion in both directions, stale writes, guest payment, active fences, placement, reload")
	quit(1 if failed else 0)
