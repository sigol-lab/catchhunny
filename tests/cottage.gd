extends "res://tests/road.gd"
const Plan = preload("res://home/beach_plan.gd")
const I = Plan.I
var v
var m
var e
var ui
var images := "--pictures" in OS.get_cmdline_user_args()

func select_tile(k: int,right:=false):
	var pt: Vector2 = g.cam.unproject_position(m.root.to_global(Plan.pos(k)))
	mouse(true,pt,MOUSE_BUTTON_RIGHT if right else MOUSE_BUTTON_LEFT)
	mouse(false,pt,MOUSE_BUTTON_RIGHT if right else MOUSE_BUTTON_LEFT)
	await frames(4)

func open_book():
	key(KEY_N)
	ui.select(13)
	key(KEY_RIGHT)
	await frames(2)

func start():
	await town()
	g.album.enabled = false
	v = g.life.voyage
	m = v.house
	e = v.editor
	ui = g.life.journal
	check(m.dais.visible and not m.built and not v.built(),"vacant site")
	place(0,I.COTTAGE+Vector2.DOWN*11.68)
	place(1,I.COTTAGE+Vector2.RIGHT*12.18)
	await frames(9)
	g.life.ask("isle/build/0")
	check(v.revision()==0,"requires paid work")
	check(g.book.record(0,-1,64,803.),"fixture salary")
	await frames(6)
	check(v.settled,"newest employment record")
	var balance: int = g.book.data.cash
	place(1,I.COTTAGE+Vector2.RIGHT*1.)
	await frames(5)
	g.life.ask("isle/build/0")
	check(not v.built(),"occupant block")
	place(1,I.COTTAGE+Vector2.RIGHT*12.18)
	var r = g.street().rigs[2]
	var home: Transform3D = r.transform
	r.position = Plan.GROUND
	r.force_update_transform()
	g.life.ask("isle/build/0")
	check(not v.built(),"vehicle block")
	r.transform = home
	r.force_update_transform()
	await frames(5)
	await open_book()
	key(KEY_1)
	await frames(6)
	check(v.revision()==1 and v.built() and m.built and m.roof.visible,"reopen work certificate "+str(v.info()))
	if errors: return await end("house unlock")
	key(KEY_2)
	await frames(6)
	check(m.bodies.size()==Plan.SAMPLE.size() and v.revision()==2,"holiday template")
	key(KEY_1)
	await frames(3)
	if not e.open:
		check(false,"editor")
		return await end("editor")
	check(not m.roof.visible and not g.hud.visible and not ui.visible,"house x-ray")
	if images: await shot("layout20")
	var other: Node3D = m.bodies[3]
	await select_tile(0)
	check(v.revision()==2 and m.bodies.size()==12,"no replacement")
	await select_tile(0,true)
	check(v.revision()==3 and m.bodies[3]==other and not m.bodies.has(0),"one local update")
	key(KEY_R)
	await select_tile(0)
	check(v.revision()==4 and v.info().r[-1]==[0,0,1,0],"rotation and placement "+str(v.info().r[-1]))
	g.life.command(1,"life/10/isle/erase/3/0")
	check(m.bodies.has(0) and v.revision()==4,"no stale erase")
	g.life.command(1,"life/11/isle/paint/4/3/4")
	check(v.revision()==4,"equal paint")
	g.life.command(1,"life/12/isle/paint/4/3/5")
	await frames(3)
	check(v.revision()==5 and m.theme[3]==5,"second player edit")
	e.undo()
	check(v.revision()==5,"cannot undo partner edit")
	click(e.layers[2].get_global_rect().get_center())
	await frames(3)
	click(e.tones[1].get_global_rect().get_center())
	click(e.paint.get_global_rect().get_center())
	await frames(8)
	check(e.floor_menu==2 and m.theme[0]==1 and m.roof.visible and v.revision()==6,"exterior paint")
	if images: await shot("paint20")
	e.undo()
	await frames(4)
	check(v.revision()==7 and m.theme[0]==2,"own undo")
	key(KEY_ESCAPE)
	await frames(5)
	check(not e.open and g.hud.visible and g.cam.projection==Camera3D.PROJECTION_PERSPECTIVE,"normal input restored")
	place(0,I.COTTAGE+Vector2.DOWN*.21)
	await frames(3)
	check(not m.roof.visible and not m.facade.visible,"cutaway")
	var rec: Dictionary = v.info().duplicate(true)
	for bad in [{"r":[[2,0,0,0],[2,3,0,0]]},{"v":true},{"v":-1},{"skin":[-1,0,0,0,0]},{"r":[[0,0,0,null]]},{"flags":31}]:
		var doc: Dictionary = rec.duplicate()
		doc.merge(bad,true)
		check(not g.life.valid({"isle":doc}),"bad cottage "+str(bad))
	check(g.life.valid(JSON.parse_string(JSON.stringify(g.life.state()))),"save round-trip")
	g.life.end()
	g.life.start()
	await frames(8)
	check(v.info()==rec and v.house.bodies.size()==rec.r.size(),"stay after rejoin")
	if images:
		g.ui.hide()
		await shot("inside20",m.root.global_position+Vector3(0,1.26,-3.472),m.root.global_position+Vector3(-8.,5.946,4.484))
	place(0,I.COTTAGE+Vector2.DOWN*12.7)
	await frames(8)
	if images: await shot("house20",m.root.global_position+Vector3(0,2.,-.83),m.root.global_position+Vector3(14.,9.34,24.47))
	if images: g.ui.show()
	for i in Plan.PIECES.size():
		if Plan.index_of(v.info().r,i)>=0: g.life.ask("isle/erase/%d/%d"%[v.revision(),i])
		g.life.ask("isle/put/%d/%d/%d/%d/%d"%[v.revision(),i,i,i%4,i%7])
		await frames(2)
	check(m.bodies.size()==36 and g.book.data.cash==balance,"every furniture type, no wallet impact %d"%m.bodies.size())
	print("Holiday body count ",m.bodies.size()," revision ",v.revision()," size ",JSON.stringify(v.info()).length())
	await end("holiday home, 36 cells, shell, sample, cutaway, both users, lost updates, save/restore")
