extends RefCounted
const Play = preload("res://jobs/playful.gd")
var g
var menu: Panel
var note: Label
var toggle: Button
var buttons := []

func setup(game):
	g = game
	menu = g.panel(182,102,916,515)
	menu.hide()
	g.label_at(menu,"우리 둘의 동작",24,18,24)
	toggle = g.btn(menu,"장난 켜짐",491,16,135,g.request.bind("gentle"))
	g.btn(menu,"동작 멈추기",639,16,138,choose.bind(0))
	g.btn(menu,"닫기  X",790,16,101,close)
	for i in Play.LABELS.size()-1:
		var n := i+1
		var btn: Button = g.btn(menu,Play.LABELS[n],25+i%5*175,71+i/5*53,164,choose.bind(n))
		if n in Play.PAIR:
			btn.get_theme_stylebox("normal").bg_color = Color("ae5266")
		elif n in Play.ROUGH:
			btn.get_theme_stylebox("normal").bg_color = Color("96542e")
		btn.add_theme_font_size_override("font_size",16)
		buttons.append(btn)
	note = g.label_at(menu,"",26,454,16,"754631")

func open():
	if g.current(g.my).seat[g.my]:
		g.album.announce("내린 뒤에 동작을 고를 수 있어요")
		return
	if g.current(g.my).playtime.passenger(g.my):
		g.request("pose/0")
		return
	g.cam.release_cursor()
	g.mouse_hand = false
	g.motion[g.my] = Vector2.ZERO
	g.acting[g.my] = false
	g.minimap.enlarged = false
	menu.show()
	update()

func update():
	if not menu.visible:
		return
	if g.votes[1-g.my]>=0 or not g.online:
		close()
		return
	var s = g.current(g.my).playtime
	var me: int = g.my
	var other: int = 1-me
	toggle.text = "장난 끄기" if not s.gentle[me] else "장난 켜기"
	var u = g.current(me)
	var p: Vector3 = u.players[me].position
	var q: Vector3 = u.players[other].position
	var free: bool = s.free_hands(u,me)
	var duo: bool = p.distance_to(q)<2.33 and absf(p.y-q.y)<0.64 and g.current(other)==g.current(me) and s.free_hands(g.current(me),other) and u.in_reach(p,q)
	note.text = "분홍은 둘이 가까이서 하는 동작이에요. 목마에 탄 채로 Space를 누르면 뛰어올라요."
	if not free:
		note.text = "자리에서 일어나고 두 손을 비워 주세요."
	elif s.gentle.has(true):
		note.text = "장난이 꺼져 있어요. 분홍색 동작은 둘이 가까이에서 함께할 수 있어요."
	for i in buttons.size():
		var n := i+1
		buttons[i].disabled = not free or (n in Play.PAIR and not duo) or (n in Play.ROUGH and s.gentle.has(true))

func choose(i: int):
	g.request("pose/%d"%i)
	close()

func close():
	if menu:
		menu.hide()
