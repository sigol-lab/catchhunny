extends "res://tests/road.gd"
## Exercise the real shelf, interior sun angles, lamp handover and original
## home after jumping several days. The practice ledger is never charged.
const L = preload("res://home/layout.gd")
const Shelf = preload("res://home/catalogue.gd")

func light(t: float):
	g.calendar.seconds = t
	g.calendar.needs_render = true
	g.animate(.03)
	g.home.space.daylight.update(g.home.space,g,true)

func mouse_at(point: Vector2):
	var event := InputEventMouseMotion.new()
	event.position = point
	event.global_position = point
	root.push_input(event,true)

func start():
	await town(6)
	var h = g.home.space
	var m = h.daylight
	var ctrl = g.planner
	var coins: int = g.book.data.cash
	var initial: Dictionary = g.home.layout.duplicate(true)
	check(m.windows.size()==7 and m.screens.size()==21,"window registry "+str(m.windows.size()))
	var atlas := Image.load_from_file(Shelf.FILE)
	check(atlas!=null and atlas.get_size()==Vector2i(1344,1120),"12 by 10 previews")
	ctrl.open()
	light(855.)
	check(m.cover.visible and m.count==0,"cover the cellar only in floor plan")
	check(not g.solo.strip.visible and not g.tags[1].visible,"keep plan header clear")
	var seen := {}
	for page in L.KINDS.size():
		ctrl.category(page)
		for row in L.KINDS[page].size():
			var k: int = L.KINDS[page][row]
			var b: Button = ctrl.buttons[row]
			var tile := Shelf.icon(k)
			if not tile:
				check(false,"missing item preview "+str(k))
				continue
			seen[tile.region.position] = true
			var used := atlas.get_region(Rect2i(tile.region)).get_used_rect()
			check(used.has_area() and maxi(used.size.x,used.size.y)>=82 and Rect2i(1,1,110,110).encloses(used),"thumbnail "+str(k))
			mouse_at(b.get_global_rect().get_center())
			check(b.is_hovered(),"pointer reaches shelf "+str(k))
			var badge: Label = ctrl.catalogue.fees[row]
			var stock := L.stock(g.home.layout,k)
			var fee := "보관 %d"%stock if stock else "%d 코인"%L.price(k)
			check(badge.text==fee and badge.get_minimum_size().x<=badge.size.x and badge.position.x+badge.size.x<b.size.x,"legible cost "+str(k))
			var ink := badge.get_theme_color("font_color").srgb_to_linear().get_luminance()
			var skin: StyleBoxFlat = b.get_theme_stylebox("hover")
			var bg := skin.bg_color.srgb_to_linear().get_luminance()
			check((ink+.05)/(bg+.05)>=4.5,"hover price contrast "+str(k))
			var pop: Panel = ctrl.catalogue.pop
			check(b.visible and b.icon==tile and b.text==L.title(k) and pop.visible and ctrl.catalogue.card.texture==tile and ctrl.catalogue.title.text==b.text,"hover "+str(k))
			check(ctrl.catalogue.measure.get_minimum_size().x<200 and ctrl.catalogue.title.get_minimum_size().x<199,"label bounds "+str(k))
			if k==47: await shot("29-preview")
			mouse_at(Vector2(1260,580))
			check(not pop.visible,"leave")
	check(seen.size()==111,"all shelf regions are distinct")
	ctrl.category(6)
	click(ctrl.buttons[3].global_position+Vector2(16,13))
	check(not ctrl.selection.is_empty() and ctrl.selection[L.KIND]==54,"thumbnail hit selects the true item")
	key(KEY_ESCAPE)
	ctrl.close()
	place(0,Vector2(-6.3,-4.8))
	place(1,Vector2(-7.44,-6.5))
	await frames(5)
	g.ui.hide()
	light(870.)
	check(not m.cover.visible and g.book.data.cash==coins and initial==g.home.layout,"no accidental purchase or layout change")
	if g.field_art.enabled:
		check(m.count>0 and m.count<=8,"sun at noon "+str(m.count))
		check(h.barn_roof.has_node("Village_room_pendant") and h.rafters.has_node("Village_room_batten"),"workshop hardware")
		var noon: Vector3 = m.axis
		light(1768.)
		check(m.count>0 and not m.axis.is_equal_approx(noon),"late angle")
		h.sightline(g.players[0].position)
		await shot("29-room",Vector3(-9.,1.15,-5.74),Vector3(-6.1,2.3,-2.95))
		light(2021.)
		check(m.count==0 and m.lit,"night handover")
		h.sightline(Vector3(0,0,5))
		await shot("29-workshop",Vector3(3.52,1.84,-3.7),Vector3(1.9,1.42,6.3))
	var sample := {"v":1,"rev":0,"wings":0,"rows":[],"night":true}
	for i in 13:
		sample.rows.append([i+1,46,i*160-960,525,0,i%7,1,0])
	h.apply(sample)
	check(m.fixtures.size()==13 and h.lamps.size()==8 and m.screens.is_empty() and m.windows.is_empty(),"registry replacement")
	for i in [0,12,3,8,12,0,9]:
		place(0,Vector2(i*1.6-9.6,4.))
		m.update(h,g,true)
		check(h.lamps.has(i+1) and h.lamps.size()==8,"nearest of thirteen "+str(i))
		for id in h.lamps:
			var item: OmniLight3D = h.lamps[id]
			check(item.get_parent()==h.pieces[id] and item.visible,"only current lamps are owned")
	sample.rows[9][L.OUT] = 0
	h.apply(sample)
	check(not h.lamps.has(10) and h.lamps.size()==8 and m.fixtures.size()==12,"replace removed light")
	h.apply(initial)
	light(3086.)
	check(h.lamps.size()==1 and not m.lit and m.fixtures.size()==1,"restore lamps")
	check(initial==g.home.layout and coins==g.book.data.cash,"read-only preview and visual test")
	await end("111 cards, real click and cancel, rotating sunlight, workshop, 13/8 lamp takeover and removal")
