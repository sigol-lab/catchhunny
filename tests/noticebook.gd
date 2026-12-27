extends "res://tests/road.gd"
## A marker points to the person, never straight to a reserved site.
const D = preload("res://village/directory.gd")
const Jobs = preload("res://jobs/manifest.gd")

func start():
	await town()
	var book = g.life.journal
	var cash: int = g.book.data.cash
	for p in 2:
		switch(p)
		for id in Jobs.NEW_TRADES:
			var k: int = id-50
			var row: int = k%4
			key(KEY_N)
			for page in (1+k/4): key(KEY_RIGHT)
			check(book.visible and book.offset==1+k/4 and book.records.size()==19,"page %d"%id)
			var actor: Array = D.FOLK[D.resident(id)]
			check(book.rows[row][2].text==actor[0]+"  ·  "+Jobs.TITLE[id] and Jobs.NOTE[id-Jobs.FIRST] in book.rows[row][3].text,"blurb %d"%id)
			var wage: Label = book.rows[row][5]
			check(wage.is_visible_in_tree() and wage.text=="기본 %d코인"%Jobs.REWARD[id],"wage %d"%id)
			if id==64:
				key(KEY_RIGHT)
				key(KEY_4)
				check(book.visible and book.offset==4 and not book.rows[3][4].visible,"last empty row")
			if p==0 and id in [50,64]: await shot("jobs20"+str(id))
			if p==0: key(KEY_1+row)
			else: click(book.rows[row][4].get_global_rect().get_center())
			await frames(1)
			check(not book.visible and g.street().goal==Chapter.point(actor[2]),"actor %d route %d"%[p,id])
			check(g.street().ticket==-1 and g.job==41 and g.book.data.cash==cash and not g.board.visible,"no booking %d"%id)
	await end("15 resident routes by key and mouse, empty fourth row, no reservation or cost")
