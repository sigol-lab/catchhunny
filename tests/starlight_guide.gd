extends "res://tests/starlight_walkmail.gd"
## Navigate from the courtyard with the user-facing page buttons. No jobs,
## purchases, photos or calendar changes are required to set a route.
const OUT := "res://.tests/starlight/gallery/"

func show_new():
	key(KEY_N)
	await frames(4)
	check(book.visible and book.leaf.text.contains("새로 온 소식"),"first leaf "+book.leaf.text)
	if not book.visible: return
	await button0(book.leaf)
	check(book.leaf.text.contains("별빛 마을"),"second leaf")
	await button0(book.leaf)

func start():
	if DisplayServer.get_name()=="headless":
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(OUT)
	await town()
	g.solo.assist = false
	var initial: bool = g.day_badge.fps_on
	key(KEY_F8)
	await frames(4)
	check(g.day_badge.fps_on!=initial,"F8 independent")
	key(KEY_F8)
	await frames(4)
	check(g.day_badge.fps_on==initial,"F8 restored")
	var cash: int = g.book.data.cash
	var taken: int = g.album.file_list.size()
	book = g.life.journal
	await show_new()
	if errors: return await end("")
	var visited := 0
	var total := 0
	var sections := []
	for i in range(book.STAR_LEAF,book.tabs.size()):
		await button0(book.tabs[i])
		check(book.section==i and not book.records.is_empty(),"page "+str(i))
		if errors: return await end("")
		var id: String = g.life.modules[i].code
		sections.append(id)
		for k in 12:
			var used := 0
			for row in book.rows:
				if row[0].visible:
					used += 1
					var bounds: Rect2 = row[4].get_global_rect()
					check(not row[4].visible or Rect2(0,0,1280,720).encloses(bounds),"control on screen "+id)
			total += used
			if not k and id in ["heirloom","film","rail","journey","works"]:
				for j0 in 3: await RenderingServer.frame_post_draw
				check(root.get_texture().get_image().save_png(OUT+"guide_"+id+".png")==OK,"render "+id)
			if book.right.disabled: break
			await button0(book.right)
			check(book.offset==k+1,"next page "+id)
		visited += 1
	await button0(book.tabs[g.life.modules.find(g.life.rail)])
	var initial_goal: Vector3 = g.street().goal
	await button0(book.rows[0][4])
	var road: Vector3 = g.street().goal
	check(not book.visible and road.is_finite() and not road.is_equal_approx(initial_goal),"route selected")
	switch(1)
	await frames(5)
	check(g.my==1 and g.day_badge.fps_on==initial and not book.visible,"role swap")
	check(visited==9 and g.book.data.cash==cash and not g.album.busy and g.album.file_list.size()==taken,"no side effects")
	print("Tabs ",sections," cards ",total," route ",road)
	await end("5.0 open N, two leaves, all pages by mouse, no money or photos, active route, F2, F8")
