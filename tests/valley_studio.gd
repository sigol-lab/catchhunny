extends "res://tests/road.gd"

const K = preload("res://valley/build_kit.gd")

func world(x: float,z: float,y:=.0) -> Vector2:
	return g.cam.unproject_position(Vector3(x,y,z))

func ctrl(k: Key):
	for down in [true,false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.ctrl_pressed = true
		e.pressed = down
		root.push_input(e,true)

func at(btn: Button):
	click(btn.get_global_rect().get_center())

func select(where: Vector2):
	mouse(true,where,MOUSE_BUTTON_RIGHT)
	mouse(false,where,MOUSE_BUTTON_RIGHT)

func start():
	await town(6)
	var s = g.life.studio
	var e = s.editor
	var original: Dictionary = g.home.layout.duplicate(true)
	var funds: int = g.book.data.cash
	check(s.home() and s.cache==0 and s.rows().is_empty(),"empty studio")
	ctrl(KEY_B)
	await frames(4)
	check(e.open and not g.hud.visible and g.home.space.decorating,"open studio")
	if not e.open:
		await end("opening")
		return
	at(e.page_buttons[2])
	at(e.ups[0])
	at(e.downs[2])
	at(e.samples[6])
	key(KEY_E)
	await frames(2)
	var spot := world(6.5,5.4)
	var motion := InputEventMouseMotion.new()
	motion.position = spot
	root.push_input(motion,true)
	await frames(2)
	check(e.selected.size()==K.WIDTH and is_instance_valid(e.cursor),"cursor "+str(e.selected))
	check(e.point(spot).distance_to(Vector2(6.5,5.4))<.002,"project position")
	await shot("38-home")
	click(spot)
	await frames(3)
	check(s.rev()==1 and s.rows()==[[1,2,0,650,540,1,325,22,335,6]],"first wall "+str([s.rows(),e.status.text,e.selected]))
	if s.rows().is_empty():
		await end("first")
		return
	select(spot)
	check(not e.selected.is_empty() and e.selected[K.ID]==1,"right click")
	at(e.rotate_button)
	click(world(6,4))
	await frames(2)
	check(s.rev()==2 and s.rows()[0][K.TURN]==19,"move / turn "+str([s.rows(),e.status.text]))
	var before: Dictionary = s.plan().duplicate(true)
	s.act(1,"erase/1/1".split("/"))
	check(before==s.plan(),"delayed other player delete")
	ctrl(KEY_Z)
	await frames(3)
	check(s.rev()==3 and s.rows()[0][K.TURN]==1,"undo move")
	click(e.panel.position+Vector2(88,615))
	await frames(3)
	check(s.plan().plans[0]==s.rows(),"store first slot")
	select(spot)
	key(KEY_DELETE)
	await frames(2)
	check(s.rows().is_empty() and s.pieces.size()==0,"erase selected")
	at(e.apply_slot)
	check(s.rows().is_empty(),"confirm before overwrite")
	at(e.apply_slot)
	await frames(2)
	check(s.rows().size()==1,"load plan")
	var copy: Dictionary = s.plan().duplicate(true)
	s.act(1,("put/%d/"%s.rev()+"/".join(K.row(71,Vector2(6.5,5.4)))).split("/"))
	check(s.plan()==copy,"overlap blocked")
	select(spot)
	key(KEY_DELETE)
	await frames(2)
	at(e.select_group)
	at(e.codes[9])
	at(e.page_buttons[1])
	await frames(1)
	click(world(8.,5.01))
	await frames(3)
	check(s.rows().size()==1 and s.rows()[0][K.MODEL]==91,"fridge selected on page 10 "+str(s.rows()))
	key(KEY_ESCAPE)
	await frames(4)
	check(not e.open and g.hud.visible and not g.home.space.decorating,"close studio")
	if errors:
		await end("cabinet")
		return
	place(0,Vector2(8.,6.601))
	await frames(4)
	var id: int = s.rows()[0][K.ID]
	click()
	await frames(42)
	check(s.lids.get(id,false) and s.pieces[id].pose==1.,"left click double doors "+str([s.lids,s.pieces[id].pose]))
	s.act(1,("erase/%d/%d"%[s.rev(),id]).split("/"))
	await frames(4)
	check(s.pieces.is_empty(),"partner can remove free cabinet")
	place(0,Vector2(1,3.2))
	g.life.ask("studio/example/%d"%s.rev())
	await frames(12)
	print("CHECK sample ",s.rows().size()," ",s.inspect([],s.sample(106)))
	check(s.pieces.size()==10 and s.gear.tools.size()==3 and s.lower.on,"starter garage")
	check(g.home.layout==original and g.book.data.cash==funds,"preserve paid inventory and ledger")
	ctrl(KEY_B)
	await frames(3)
	at(e.levels[0])
	await frames(3)
	await shot("38-plan")
	at(e.levels[1])
	key(KEY_ESCAPE)
	await frames(3)
	await end("3.8 Ctrl+B viewport, 5-degree rotation/dimensions, stale conflict, undo, confirmation blueprint, animated fridge + new underground sample")
