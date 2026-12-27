extends Control
## The journal only offers a route to a resident. Starting a paid job is
## always handled by the resident panel with the normal range checks.
const INK := "353a42"
const BLUE := "235d59"
const SPICE := "a34729"
const PAGE := 4
var game
var section := 0
var offset := 0
var tabs := []
var rows := []
var records := []
var page_label: Label
var tip: Label
var heading: Label
var blurb: Label
var left: Button
var right: Button
var launched := -1
var again := 0.
var reserved := {}
var fallback: Button
var prompt: Control
var draft: LineEdit
var confirm_text: Callable
var prompt_title: Label
var prompt_tip: Label

func block(where: Rect2,fill: String,rad:=12,par: Control=self) -> Control:
	var p := Panel.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(fill)
	s.set_corner_radius_all(rad)
	p.add_theme_stylebox_override("panel",s)
	p.position = where.position
	p.size = where.size
	p.mouse_filter = MOUSE_FILTER_IGNORE
	par.add_child(p)
	return p

func note(par: Control,txt: String,x: int,y: int,width: int,sz: int,ink: String) -> Label:
	var l: Label = game.label_at(par,txt,x,y,sz,ink)
	l.size = Vector2(width,sz+9)
	l.clip_text = true
	l.mouse_filter = MOUSE_FILTER_IGNORE
	return l

func button(text: String,x: int,y: int,w: int,h: int,fn: Callable,sz:=16) -> Button:
	var b: Button = game.btn(self,text,x,y,w,fn)
	b.size.y = h
	b.add_theme_font_size_override("font_size",sz)
	return b

func tint(b: Button,color: String,ink: String):
	var s := StyleBoxFlat.new()
	s.bg_color = Color(color)
	s.set_corner_radius_all(11)
	b.add_theme_stylebox_override("normal",s)
	b.add_theme_color_override("font_color",Color(ink))

func setup(g):
	game = g
	game.ui.add_child(self)
	size = Vector2(1280,720)
	hide()
	fallback = game.btn(game.album.panel_buttons,"수첩   N",301,6,130,open)
	fallback.add_theme_font_size_override("font_size",15)
	fallback.size.y = 44
	block(Rect2(0,0,1280,720),"121d2a99",0)
	block(Rect2(119,62,1042,616),"1f34359a",30)
	block(Rect2(115,54,1042,616),"fff9eb",26)
	block(Rect2(115,54,246,616),"f2e8d4",26)
	block(Rect2(338,54,23,616),"f2e8d4",0)
	var art := Control.new()
	art.position = Vector2(134,75)
	art.size = Vector2(206,104)
	art.mouse_filter = MOUSE_FILTER_IGNORE
	art.draw.connect(draw_town.bind(art))
	add_child(art)
	note(self,"마을 수첩",143,182,182,26,BLUE)
	var step_y := mini(45,414/maxi(1,game.life.modules.size()))
	for j in game.life.modules.size():
		var b := button(game.life.modules[j].title,137,232+j*step_y,202,step_y-5,select.bind(j),16 if step_y>32 else 14)
		tabs.append(b)
	heading = note(self,"",396,80,554,29,INK)
	blurb = note(self,"",396,128,709,16,"70645a")
	tip = note(self,"",394,604,569,15,"785635")
	tint(button("닫기   Esc",1013,79,110,39,close,15),"eadeca",INK)
	for i in PAGE:
		var y := 177+i*103
		var tile := block(Rect2(392,y,733,94),"edf2e8",17)
		var index := note(tile,"",17,16,55,16,BLUE)
		var subject := note(tile,"",65,13,470,20,INK)
		var detail := note(tile,"",65,49,492,15,"475957")
		var b := button("",957,y+23,149,46,perform.bind(i),15)
		rows.append([tile,index,subject,detail,b])
	page_label = note(self,"",1002,606,72,15,BLUE)
	page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left = button("‹",949,599,44,36,turn.bind(-1),21)
	right = button("›",1080,599,44,36,turn.bind(1),21)
	for b in [left,right]: tint(b,"e0ebd9",BLUE)

	# Text entry stays inside the journal. Gameplay keys must never leak
	# through the IME when editing Korean names or number plates.
	prompt = block(Rect2(0,0,1280,720),"152c37b4",0)
	prompt.mouse_filter = MOUSE_FILTER_STOP
	prompt.hide()
	var form := block(Rect2(391,234,498,250),"fff9eb",25,prompt)
	prompt_title = note(form,"",31,27,436,23,BLUE)
	prompt_tip = note(form,"",32,64,435,15,"646353")
	draft = LineEdit.new()
	form.add_child(draft)
	draft.position = Vector2(30,103)
	draft.size = Vector2(438,49)
	game.style_input(draft)
	draft.add_theme_font_size_override("font_size",20)
	draft.text_submitted.connect(accept_text)
	var cancel: Button = game.btn(form,"취소",174,178,115,end_text)
	tint(cancel,"eadeca",INK)
	game.btn(form,"저장",309,178,158,func(): accept_text(draft.text))

func begin_text(title: String,hint: String,first: String,limit: int,fn: Callable):
	if not visible: return
	confirm_text = fn
	prompt_title.text = title
	prompt_tip.text = hint
	draft.max_length = limit
	draft.text = first
	prompt.show()
	draft.grab_focus()
	draft.select_all()

func end_text():
	prompt.hide()
	draft.release_focus()
	confirm_text = Callable()

func accept_text(txt: String):
	if not prompt.visible or not confirm_text.is_valid(): return
	var msg: String = confirm_text.call(txt.strip_edges())
	if msg.is_empty():
		end_text()
		refresh()
	else: prompt_tip.text = msg

func draw_town(a: Control):
	var hill := Color("8db69a")
	var sky := Color("badeda")
	a.draw_circle(Vector2(105,60),55,sky)
	a.draw_circle(Vector2(142,37),22,Color("ffba54"))
	for i in 3:
		var x := 23.+i*80
		a.draw_colored_polygon([Vector2(x-12,100),Vector2(x+18,33+i%2*23),Vector2(x+64,100)],hill)
	for i in 4:
		var x := 11+i*49
		var y := 58+10*(i%2)
		a.draw_rect(Rect2(x,y,34,102-y),Color("fff8dc"))
		a.draw_colored_polygon([Vector2(x-6,y), Vector2(x+17,y-24), Vector2(x+40,y)],Color("df7554" if i%2==0 else BLUE))
		a.draw_rect(Rect2(x+10,y+9,14,26),Color("805843"))
		a.draw_circle(Vector2(x+20,y+18),2,Color("ffe196"))
	a.draw_line(Vector2(1,103),Vector2(205,103),Color(BLUE),5,true)

func open(start:=0):
	if visible or not game.hand_available() or not game.online or game.closing: return
	game.cam.release_cursor()
	game.mouse_hand = false
	game.key_hand = false
	game.motion[game.my] = Vector2.ZERO
	launched = game.my
	move_to_front()
	show()
	select(start)

func close():
	end_text()
	hide()
	records.clear()
	reserved.clear()
	launched = -1

func select(i: int):
	if i<0 or i>=tabs.size(): return
	section = i
	offset = 0
	for j in tabs.size():
		tint(tabs[j],BLUE if j==i else "f2e8d4","ffffff" if j==i else "61554b")
	refresh()

func describe(title: String,desc: String,foot: String):
	heading.text = title
	blurb.text = desc
	tip.text = foot

func card(kicker: String,subject: String,detail: String,action: String,fn: Callable=Callable()):
	records.append([kicker,subject,detail,action,fn])

func route(dest: Vector2,label: String):
	var s = game.current(game.my).street()
	if not s:
		tip.text = "마을로 돌아온 뒤 경로를 찍을 수 있어요."
		return
	s.goal = Vector3(dest.x,0,dest.y)
	game.album.announce(label+"  ·  길을 표시했어요")
	close()

func refresh():
	if not visible: return
	again = .45
	records.clear()
	game.life.modules[section].cards(self)
	offset = mini(offset,maxi(0,(records.size()-1)/PAGE))
	page_label.text = "%d / %d"%[offset+1,maxi(1,ceili(float(records.size())/PAGE))]
	left.disabled = offset==0
	right.disabled = (offset+1)*PAGE>=records.size()
	for i in rows.size():
		var n := offset*PAGE+i
		var r: Array = rows[i]
		r[0].visible = n<records.size()
		r[4].visible = r[0].visible
		if not r[0].visible: continue
		var data: Array = records[n]
		for j in 4:
			var cell = r[j+1]
			cell.text = data[j]
			if j<3: cell.tooltip_text = data[j]
		r[4].disabled = not data[4].is_valid()

func turn(dir: int):
	var page := offset+dir
	if page<0 or page*PAGE>=records.size(): return
	offset = page
	refresh()

func perform(i: int):
	if prompt.visible: return
	var k := offset*PAGE+i
	if k<0 or k>=records.size(): return
	var cb: Callable = records[k][4]
	if cb.is_valid(): cb.call()
	if visible: refresh()

func step(dt: float):
	if not visible: return
	if not game.online or game.my!=launched or not game.hud.visible or game.board.visible:
		close()
		return
	again -= dt
	if again<=0: refresh()

func key(e: InputEventKey):
	if not e.pressed or e.echo: return
	match game.binds.code(e):
		KEY_ESCAPE,KEY_N: close()
		KEY_LEFT,KEY_PAGEUP: turn(-1)
		KEY_RIGHT,KEY_PAGEDOWN: turn(1)
		KEY_UP: select(posmod(section-1,tabs.size()))
		KEY_DOWN,KEY_TAB: select((section+1)%tabs.size())
		KEY_1,KEY_2,KEY_3,KEY_4: perform(game.binds.code(e)-KEY_1)
