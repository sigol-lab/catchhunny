extends "res://tests/road.gd"
## Search stays local and selects a topic only after going to the NPC.
## There must be no way to vote, spend money or issue equipment here.
const Actors = preload("res://village/directory.gd")
const Roads = preload("res://village/addresses.gd")
var book
var cycles := 0

func search_keys():
	for down in [true,false]:
		var e := InputEventKey.new()
		e.keycode = KEY_F
		e.ctrl_pressed = true
		e.pressed = down
		root.push_input(e,true)

func type_word(text: String):
	book.query.grab_focus()
	book.query.select_all()
	for i in text.length():
		for down in [true,false]:
			var e := InputEventKey.new()
			var ch := text.unicode_at(i)
			e.keycode = ch if ch<128 else KEY_UNKNOWN
			e.unicode = ch
			e.pressed = down
			root.push_input(e,true)
	await process_frame
	await process_frame
	check(book.query.text==text,"widget received "+text+" got "+book.query.text)

func field_open():
	return book.visible and book.query.visible and book.query.has_focus()

func no_vote(id: int):
	check(not g.roster.busy(g) and g.job==41 and g.street().ticket==-1 and g.book.data.cash==100000 and g.book.data.rows.is_empty() and g.votes==[-1,-1],"just a route "+str(id))

func start():
	await town()
	book = g.life.journal
	var finder = book.finder
	key(KEY_N)
	key(KEY_RIGHT)
	key(KEY_RIGHT)
	var section: int = book.section
	check(book.visible and book.offset==2,"keep page")
	search_keys()
	await frames(2)
	check(field_open() and finder.found.size()==63 and book.records.size()==63,"Ctrl+F all")
	if not field_open(): return await end("did not open")
	var original: Vector3 = g.players[0].position
	key(KEY_F2)
	key(KEY_F5)
	key(KEY_4)
	check(g.my==0 and not g.solo.chooser.visible and g.street().ticket<0 and field_open() and g.players[0].position.distance_to(original)<.01,"typing isolates shortcuts")
	for term in ["ㅍㅇㄴ","피아노","보리 ㅍㅇㄴ","계단 피아노","52번지","052","52번","다락방"]:
		await type_word(term)
		check(finder.found==[51],"find piano "+term+" "+str(finder.found.slice(0,4)))
	if "--pictures" in OS.get_cmdline_user_args(): await shot("search20piano")
	await type_word("없는의뢰999")
	check(book.records.is_empty() and book.left.disabled and book.right.disabled and "없어요" in book.blurb.text,"empty result")
	await type_word("신규")
	check(finder.found.size()==15 and finder.found[0]==50,"recent first")
	if "--pictures" in OS.get_cmdline_user_args(): await shot("search20")
	key(KEY_ENTER)
	await frames(1)
	check(book.visible and not book.query.has_focus(),"Enter stops text")
	key(KEY_RIGHT)
	check(book.offset==1,"keyboard paging")
	key(KEY_ESCAPE)
	check(book.visible and not book.query.visible and book.offset==2 and book.section==section,"restore section and page")
	key(KEY_ESCAPE)
	for id in Roads.LOTS:
		var p: int = id%2
		switch(p)
		key(KEY_N)
		if p:
			await process_frame
			click(book.find_button.get_global_rect().get_center())
		else: search_keys()
		if not field_open():
			check(false,"show field "+str(id))
			break
		await type_word("%d번지"%(id+1))
		var person := Actors.resident(id)
		var actor: Array = Actors.FOLK[person]
		check(finder.found==[id] and book.records.size()==1 and book.rows[0][2].text.contains(Roads.M.TITLE[id]),"number "+str(id))
		check(book.rows[0][3].get_line_count()<=2 and book.rows[0][3].get_visible_line_count()==book.rows[0][3].get_line_count(),"description fits")
		if p: click(book.rows[0][4].get_global_rect().get_center())
		else:
			key(KEY_ENTER)
			key(KEY_1)
		check(not book.visible and g.street().goal==Chapter.point(actor[2]) and not g.board.visible,"guide only "+str(id))
		no_vote(id)
		check(finder.conversation(1-p,g.street(),person,-1)==-1,"separate hero")
		check(finder.conversation(p,g.street(),(person+1)%Actors.FOLK.size(),-1)==-1,"different neighbour")
		g.players[p].position = g.site.residents[person].position+Vector3.BACK*1.43
		g.players[p].velocity = Vector3.ZERO
		g.players[p].reset_physics_interpolation()
		check(g.talk_here() and g.dialogue.job==id and g.dialogue.friend==person,"requested topic "+str([id,g.dialogue.job]))
		no_vote(id)
		g.dialogue.cancel()
		check(finder.conversation(p,g.street(),person,-1)==-1,"preference consumed")
		cycles += 1
		if errors: break
	finder.remember(g.my,g.street(),51)
	finder.target[g.my][2] -= 300001
	check(finder.conversation(g.my,g.street(),Actors.resident(51),3)==3,"expired preference")
	check(cycles==63 and g.book.data.cash==100000,"all addresses")
	await end("find 63 neighbours' offers by number, Korean consonants, keyboard and mouse, no booking, money or stale preference")
