extends "res://tests/road.gd"
## Use the fonts and line breaks of the actual game. A tooltip does not
## count as a readable reward. Measure the entire menu, not just tab one.
var pages := 0
var cards := 0
var wages := 0
var wrap_count := 0

func fits(cell: Label):
	if not cell.is_visible_in_tree() or cell.text.is_empty(): return
	var size := cell.get_theme_font_size("font_size")
	var width := cell.get_theme_font("font").get_string_size(cell.text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	if cell.autowrap_mode==TextServer.AUTOWRAP_OFF:
		if width>cell.size.x+.5:
			print("Overflow ",size," ",width," of ",cell.size.x," ",cell.text)
			check(false,"label cut off")
	else:
		if cell.get_line_count()>1: wrap_count += 1
		if cell.get_line_count()>2 or cell.get_visible_line_count()<cell.get_line_count():
			print("Wrap ",cell.get_line_count()," / ",cell.get_visible_line_count()," ",cell.text)
			check(false,"vertical clipping")

func start():
	await town()
	key(KEY_N)
	var book = g.life.journal
	for tab in book.tabs.size():
		book.select(tab)
		var count := ceili(float(book.records.size())/book.PAGE)
		for n in maxi(count,1):
			if n: book.turn(1)
			await frames(2)
			check(book.visible and book.section==tab and book.offset==n,"active page")
			pages += 1
			for cell in [book.heading,book.blurb,book.tip,book.page_label]: fits(cell)
			for row in book.rows:
				if not row[0].visible: continue
				cards += 1
				var b: Button = row[4]
				var area: Rect2 = row[0].get_global_rect()
				check(area.encloses(b.get_global_rect()) and b.get_minimum_size().x<=151.,"button "+b.text)
				for j in [1,2,3,5]:
					var text: Label = row[j]
					if text.visible:
						fits(text)
						check(area.encloses(text.get_global_rect()) and not text.get_global_rect().intersects(b.get_global_rect()),"within card "+text.text)
				if row[5].visible:
					wages += 1
					check(tab==0 and n>0,"cost carried into unrelated menu")
				else:
					check(b.size.y==46. and b.position.y-row[0].position.y==23.,"centred action")
	check(wages==15 and pages>=26 and cards>=90,"book coverage")
	print("Book ",book.tabs.size()," tabs ",pages," pages ",cards," cards ",wages," wages ",wrap_count," wrapped")
	await end("notebook prices, bounds and wrapping")
