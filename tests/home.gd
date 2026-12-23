extends SceneTree
const L = preload("res://home/layout.gd")
const Game = preload("res://yard.gd")
var g := Game.new()
var failed := 0

func _initialize():
	call_deferred("start")

func check(value: bool, text: String):
	if not value:
		failed += 1
		print("FAIL ",text)

func start():
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.book.path = "res://.tests/housing_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	g.online = true
	g.enter()
	g.configure_work(6,false)
	g.work_ui()
	var space := g.home.space
	var design := g.planner
	var initial: int = g.home.layout.rows.size()
	check(initial==space.pieces.size(),"initial scene")
	for j in L.kind_count():
		var test_prop := StaticBody3D.new()
		space.add_child(test_prop)
		design.Art.decorate(g,test_prop,j,j%7)
		design.Art.collider(g,test_prop,j)
		test_prop.free()
	g.request("home/set,0,0,-650,350,6,1,1,0")
	check(g.home.layout.rev==0 and g.book.data.cash==0,"no overdraft")
	check(g.book.record(0,-1,3),"seed income")
	design.open()
	design.choose(0)
	design.turn(1)
	design.dye(4)
	design.pointer = g.cam.unproject_position(Vector3(5.5,0.08,4.25))
	design.ghost()
	check(design.available and design.selection[L.ANGLE]==1,"preview and rotation")
	check(design.selection[L.X]==550 and design.selection[L.Z]==425,"viewport projection")
	design.place()
	check(g.home.layout.rows.size()==initial+1,"new object")
	var uid := initial+1
	check(g.book.data.cash==1915 and g.book.data.rows.size()==2,"charged once")
	check(g.home.layout.rev==1 and g.home.layout.rows.back()[L.DYE]==4,"saved tint")
	# Stale simultaneous order must neither spend nor modify the layout.
	g.decide(1,"home/set,0,2,-375,75,6,1,1,0")
	check(g.book.data.cash==1915 and g.home.layout.rev==1,"stale purchase")
	g.decide(1,"home/set,%d,0,525,625,6,1,1,1"%uid)
	design.select([uid,0,550,425,1,4,1,1])
	design.pointer = g.cam.unproject_position(Vector3(5,0.08,1.5))
	design.place()
	check(g.home.layout.rev==2 and g.home.layout.rows.back()[L.Z]==625,"stale edit")
	g.decide(0,"home/undo")
	check(g.home.layout.rev==2,"cannot undo partner change")
	g.decide(1,"home/undo")
	check(g.home.layout.rev==3 and g.home.layout.rows.back()[L.Z]==425,"undo position")
	design.select(g.home.layout.rows.back())
	design.store_item()
	check(L.stock(g.home.layout,0)==1 and not space.pieces.has(uid),"put in storage")
	g.decide(1,"home/set,0,0,550,425,0,0,1,4")
	check(g.home.layout.rows.size()==uid and L.stock(g.home.layout,0)==0 and g.book.data.cash==1915,"reuse without charge")
	g.decide(0,"home/set,0,2,575,425,0,0,1,5")
	g.decide(0,"home/set,0,2,0,320,0,0,1,5")
	g.decide(1,"home/set,0,2,800,-500,0,0,1,5")
	g.decide(1,"home/set,0,2,1180,450,0,0,1,5")
	check(g.home.layout.rev==5,"overlap, spawn, truck, out-of-bounds rejected")
	design.close()
	g.players[0].position = Vector3(4.97,0.03,5.29)
	g.players[1].position = Vector3(6.02,0.03,5.29)
	await physics_frame
	g.act(0,"jump")
	g.decide(0,"grab")
	g.decide(1,"grab")
	g.tick(1.0/60)
	check(g.home.seated==[uid,uid] and g.home.seat_side[0]!=g.home.seat_side[1],"sit together")
	g.decide(1,"home/set,%d,0,600,325,0,0,1,5"%uid)
	check(g.home.layout.rev==5,"cannot move occupied sofa")
	g.decide(0,"jump")
	g.decide(1,"grab")
	g.decide(1,"strap")
	check(g.home.seated==[-1,-1] and space.night,"stand, change lights")
	var restored = g.Wallet.new()
	restored.path = g.book.path
	restored.load_book()
	check(restored.data.has("plot") and restored.data.plot==g.home.layout and restored.data.cash==1915,"restore plot, time and balance")
	var cash_before: int = g.book.data.cash
	g.decide(1,"home/set,0,34,-700,300,0,0,1,6")
	check(g.fitted(34) and g.book.data.cash==cash_before-125,"equipment active")
	g.configure_work(3,false)
	check(g.fitted(34),"workshop equipment persists on site")
	check(not space.visible and space.base.collision_layer==0,"deactivate lot")
	g.configure_work(6,false)
	check(space.night and space.visible and space.pieces.has(uid),"return home")
	g.decide(0,"home/set,%d,34,0,0,0,0,0,7"%(uid+1))
	check(not g.fitted(34),"stored equipment inactive")
	if failed==0:
		print("PASS 111 models, placement UI, revisions, joint funds, storage, undo, collisions, sitting, lights and reload")
	else:
		print("FAIL ",failed," home checks")
	quit(0 if failed==0 else 1)
