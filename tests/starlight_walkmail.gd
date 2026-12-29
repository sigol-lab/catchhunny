extends "res://tests/starlight_market.gd"
## Change service through visible controls. The first outbound leg is
## shortened. Return the entire way holding the parcel, without the rack.
var book
func button0(control: Button):
	if not control.is_visible_in_tree() or control.disabled:
		check(false,"button "+control.text)
		return
	click(control.get_global_rect().get_center())
	await frames(4)

func route_button(action: String,what: String):
	for i in book.records.size():
		var row: Array = book.records[i]
		if row[3]!=action or not row[1].begins_with(what): continue
		var page: int = i/book.PAGE
		for k in 4:
			if page==book.offset: break
			await button0(book.left if book.offset>page else book.right)
		check(page==book.offset and book.rows[i%book.PAGE][4].text==action,"travel page "+what)
		await button0(book.rows[i%book.PAGE][4])
		return
	check(false,"no visible route "+str([action,what,book.section,book.records]))

func start():
	await first()
	if errors: return await end("")
	g.calendar.restore(2390.+2400.*30.)
	book = g.life.journal
	var cash: int = g.book.data.cash
	var count: int = g.book.data.rows.size()
	var photos: int = g.album.file_list.size()
	switch(0)
	key(KEY_N)
	await frames(4)
	check(book.visible and book.leaf.visible,"seated with notebook")
	if errors: return await end("")
	await button0(book.leaf)
	check(book.leaf.text.contains("별빛"),"new page")
	await button0(book.leaf)
	await button0(book.tabs[g.life.modules.find(j)])
	if errors: return await end("")
	await route_button("선택","야간 우편")
	check(j.sheet().mode==3,"postal service selected")
	await route_button("종 울리기","야간 우편")
	await run_for(16)
	check(j.postal() and not book.visible and j.mail() and g.book.data.cash==cash,"one departing mail train")
	if errors: return await end("")
	switch(1)
	key(KEY_F)
	await run_for(17)
	check(not c.sitting(1) and c.aboard(1),"2P leaves seat")
	if h.locate(1,2.5)!=56: await walk_to(1,Vector3(.0,.0,-4.481))
	click()
	await run_for(15)
	check(h.grip[1]==56 and h.units[56].rig<0,"hold using ordinary LMB "+str([c.local_pos(1),c.deck.to_local(j.mail().global_position),h.grip,c.cue(1)]))
	if errors: return await end("")
	await walk_to(1,Vector3(.0,.0,-1.63))
	var steps0 := 0
	var inside := 0
	var edge0 := .0
	var slow := 0
	var earliest := -1
	var peak := 0
	var prev: Vector3 = c.local_pos(1)
	while rail.running and steps0<22400:
		await step()
		steps0 += 1
		if not rail.running: break
		if h.grip[1]!=56 or not c.aboard(1) or not c.sitting(0) or h.units[56].rig>=0:
			check(false,"dropped at "+str([steps0,rail.meters,c.seats,c.local_pos(1),h.grip,rail.pack(),j.sheet()]))
			break
		if not steps0%19:
			var item: Vector3 = c.deck.to_local(j.mail().global_position)
			if j.delivered(): inside += 1
			edge0 = maxf(edge0,absf(item.x))
			peak = maxi(peak,g.live_frame().size())
			if rail.obstructed: slow += 1
			if j.sheet().hurt and earliest<0: earliest = steps0
			prev = c.local_pos(1)
			if not steps0%3800: print("Return parcel ",steps0," m ",rail.meters," at ",item," carrier ",prev)
	await run_for(12)
	print("Mail ticks ",steps0," inside ",inside," lateral ",edge0," delayed ",slow," first shock ",earliest," frame ",peak," coins ",g.book.data.cash-cash)
	check(rail.dock==0 and not rail.running and steps0>19200 and slow==0 and inside>900 and peak<=1076,"entire through trip")
	check(g.book.data.rows.size()==count+1 and g.book.data.cash==cash+235 and not j.mail() and not h.busy(1),"paid held parcel exactly once, free hands")
	check(g.album.file_list.size()==photos and j.sheet().trips==[1,0,0,1],"ticket and album")
	await end("5.0 seated notebook, visual page controls, night parcel in one hand all the way home, sunrise, no rack")
