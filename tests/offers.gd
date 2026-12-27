extends "res://tests/road.gd"
## Measure all real resident offers, including the longer resume/partner states.
const D = preload("res://village/directory.gd")
const Lots = preload("res://village/addresses.gd")
var offers := 0
var wraps := 0
var longest := 0
var narrowest := 25

func width(cell: Label) -> float:
	return cell.get_theme_font("font").get_string_size(cell.text,HORIZONTAL_ALIGNMENT_LEFT,-1,cell.get_theme_font_size("font_size")).x

func check_width(cell: Label, limit: int):
	var w := width(cell)
	check(w<=limit, "width %d/%d %s"%[w,limit,cell.text])

func slip(name: String,size_px: int,limit: int):
	var px := g.waybill.catalogue(name,size_px,limit)
	narrowest = mini(narrowest,px)
	check(g.font.get_string_size(name,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x<=limit,"slip "+name)

func start():
	await town()
	var card = g.dialogue
	for id in Lots.LOTS:
		var resident := D.resident(id)
		var title: String = Lots.M.TITLE[id]
		slip(title,17,182)
		for which in ["A","B"]: slip(which+"    "+title,15,191)
		for gear in Lots.kits(id): slip(gear,14,100)
		for kind in Lots.vehicles(id): slip(Lots.V.NAMES[kind],13,90)
		for mode in (3 if id in g.Shifts.JOBS else 2):
			if mode==2: g.shifts.cards[id] = [0,14399]
			card.start(resident,id,mode==1)
			await process_frame
			check(card.job==id and card.panel.visible and card.primary.visible and card.instant.visible==(mode!=1),"resident %d mode %d"%[id,mode])
			check(card.foot.text.contains("선택 대여") or Lots.kits(id).is_empty(),"optional list "+card.foot.text)
			check_width(card.nameplate,818)
			check_width(card.title,380)
			check_width(card.fee,430)
			check_width(card.foot,818)
			longest = maxi(longest,ceili(width(card.foot)))
			if card.line.get_line_count()>1: wraps += 1
			check(card.line.get_line_count()<=2 and card.line.get_line_count()==card.line.get_visible_line_count(),"lines "+card.line.text)
			check(card.line.get_global_rect().end.y<=card.foot.get_global_rect().position.y,"no overlap "+title)
			var buttons: Array[Rect2] = []
			for b in [card.primary,card.next,card.back,card.fresh,card.instant]:
				if not b.visible: continue
				var rect: Rect2 = b.get_global_rect()
				check(card.panel.get_global_rect().encloses(rect) and rect.position.y>card.foot.get_global_rect().end.y, "control "+b.text)
				for prior in buttons: check(not rect.intersects(prior),"crossed "+b.text)
				buttons.append(rect)
			if "--pictures" in OS.get_cmdline_user_args() and id in [56,60,64] and mode==2:
				await shot("offer20"+str(id))
			offers += 1
			card.reset()
		g.shifts.cards.erase(id)
	# A real dispatch is clickable until another menu takes the pointer.
	g.players[0].position = g.site.residents[0].position+Vector3.BACK*1.6
	check(g.talk_here(),"moving NPC")
	await frames(2)
	click(card.instant.get_global_rect().get_center())
	await frames(4)
	check(g.waybill.visible,"active slip")
	for code in [KEY_N,KEY_F5]:
		key(code)
		await frames(3)
		check(not g.waybill.visible,"modal hides slip %d"%code)
		key(KEY_ESCAPE)
		await frames(3)
		check(g.waybill.visible,"closing modal restores slip %d"%code)
	await end("resident offers %d / %d locations, two-line %d, widest %d, smallest catalogue type %d, modal pointer isolation"%[offers,Lots.LOTS.size(),wraps,longest,narrowest])
