extends RefCounted
## A tap still boards. A hold opens the panel without changing seats.
const DELAY := 0.38
const SLOTS := [
	["start","brake","lights","horn"],["auto","p","r","n","d"],
	["door0","glass0","glass1","door1"],["wipe","station","volume"],
	["switch","tail"],["hood","refill","repair"],["jack","wheel","push"]]
var g
var menu: Panel
var heading: Label
var values: Label
var note: Label
var buttons := {}
var held := false
var seconds := 0.0
var current
var visit := -1
var inside := false

func setup(game):
	g = game
	menu = g.panel(28,99,474,478)
	menu.hide()
	heading = g.label_at(menu,"",20,14,22)
	g.btn(menu,"닫기  E",358,13,96,close)
	values = g.label_at(menu,"",21,53,16,"8b4a31")
	note = g.label_at(menu,"",21,375,15,"754631")
	for row in SLOTS.size():
		var line: Array = SLOTS[row]
		var w := int(440/line.size())
		for k in line.size():
			var name: String = line[k]
			var b = g.btn(menu,"",20+k*w,92+(row if row<5 else row-2)*54,w-7,select.bind(name))
			b.add_theme_font_size_override("font_size",14 if row==2 else 15)
			b.set_meta("line",row)
			var disabled := StyleBoxFlat.new()
			disabled.bg_color = Color("e8e1d3")
			disabled.set_corner_radius_all(11)
			b.add_theme_stylebox_override("disabled",disabled)
			buttons[name] = b

func begin() -> bool:
	current = g.current(g.my).cockpit(g.my)
	if not current:
		return false
	held = true
	inside = g.current(g.my).seat[g.my]
	visit = g.current(g.my).round_id
	seconds = 0
	return true

func end():
	if not held:
		return
	held = false
	if seconds<DELAY and g.hand_available() and visit==g.current(g.my).round_id and inside==g.current(g.my).seat[g.my]:
		g.request("ride")

func advance(dt: float):
	if not held:
		return
	if not g.hand_available() or visit!=g.current(g.my).round_id or current!=g.current(g.my).cockpit(g.my):
		held = false
		return
	seconds += dt
	if seconds>=DELAY:
		held = false
		g.cam.release_cursor()
		g.mouse_hand = false
		g.motion[g.my] = Vector2.ZERO
		g.acting[g.my] = false
		g.minimap.enlarged = false
		menu.show()
		update()

func close():
	held = false
	current = null
	if menu:
		menu.hide()

func select(key: String):
	if menu.visible and current and current.allow(g.current(g.my),g.my,key):
		g.request("dash/%d/%d/%d/%s"%[visit,current.id(),int(inside),key])
		if key=="push":
			close()
		else:
			update()

func caption(key: String) -> String:
	var c = current
	var r = c.rig
	match key:
		"start": return "시동 끄기" if c.ignition else "시동 걸기"
		"brake": return "주차 해제" if c.brake or (r and r.brake) else "주차 잠금"
		"lights": return "전조등 끄기" if c.lights and (not r or r.light) else "전조등 켜기"
		"horn": return "경적"
		"auto": return "자동"
		"p": return "P 주차"
		"r": return "R 후진"
		"n": return "N 중립"
		"d": return "D 전진"
		"door0","door1":
			var k := int(key.right(1))
			return ("왼쪽 문 " if k==0 else "오른쪽 문 ")+("닫기" if c.hinge&(1<<k) else "열기")
		"glass0","glass1":
			var k := int(key.right(1))
			return ("왼 창 " if k==0 else "오른 창 ")+("파손" if c.damage(g)&(1<<k) else "올리기" if c.down&(1<<k) else "내리기")
		"wipe": return "와이퍼 "+c.WIPERS[c.wipe]
		"station": return "♫  "+c.TRACKS[c.channel]
		"volume": return "음량  %d / 3"%c.level
		"switch": return "운전석 교대"
		"tail":
			if r and r.kind==r.MINI:
				return "뒷자리 펴기" if r.open else "뒷자리 접기"
			if r and r.kind==r.VAN:
				return "리프트 올리기" if r.open else "리프트 내리기"
			return "적재함 닫기" if r and r.open else "적재함 열기"
		"hood": return "보닛 닫기" if c.service else "보닛 열기"
		"refill": return "비상 주유"
		"repair": return "유리 교체"
		"jack": return "잭 내리기" if c.raised else "잭 올리기"
		"wheel": return "타이어 교체"
		"push": return "차 밀기"
	return ""

func update():
	if not menu.visible:
		return
	var p: int = g.my
	if not g.online or g.votes[1-p]>=0 or visit!=g.current(g.my).round_id or inside!=g.current(g.my).seat[p] or g.current(g.my).cockpit(p)!=current or g.board.visible or g.ledger.visible or g.album.screen.visible:
		close()
		return
	var c = current
	var r = c.rig
	var drive: bool = c.pilot(g.current(g.my))==p
	heading.text = (r.NAMES[r.kind] if r else "중고트럭")+"   ·   "+("운전석" if drive else "조수석" if inside else "외부 정비")
	values.text = "%s   %d km/h    연료 %d%%   %s"%[c.GEARS[c.gear],roundi(absf(c.speed_now(g.current(g.my)))*3.6),ceili(c.fuel),c.label() if c.label()!=c.GEARS[c.gear] else ""]
	var occupied: bool = c.pilot(g.current(g.my))>=0
	var glass: bool = not c.doors.is_empty()
	for key in buttons:
		var b: Button = buttons[key]
		var line: int = b.get_meta("line")
		b.visible = (inside and line<5) or (not inside and (line>=5 or line==2 or key=="tail"))
		if (line==2 or key in ["wipe","repair","hood","jack","wheel"]) and not glass:
			b.hide()
		if key=="tail" and not c.has_tail():
			b.hide()
		if not b.visible:
			continue
		if not inside:
			b.position.y = 91 if line==2 else 145 if line==5 else 199 if line==6 else 253
		else:
			b.position.y = 92+line*54
		b.disabled = not c.allow(g.current(g.my),p,key)
		b.text = caption(key)
		var chosen: bool = line==1 and key==SLOTS[1][c.gear]
		b.get_theme_stylebox("normal").bg_color = Color("b85532" if chosen else "226b64")
		b.add_theme_color_override("font_disabled_color",Color("fff3de" if chosen else "745f56"))
		if chosen:
			b.add_theme_stylebox_override("disabled",b.get_theme_stylebox("normal"))
		else:
			b.add_theme_stylebox_override("disabled",buttons["horn"].get_theme_stylebox("disabled"))
	note.position.y = 371 if inside else 314
	if inside:
		if c.raised or c.service or c.fuel<=0.0 or c.flat:
			note.text = "둘 다 내린 뒤 차 옆에서 E를 길게 누르면 정비할 수 있어요."
		elif drive:
			note.text = "정차 후 변속    ·    전진 W    후진 S\n자동은 양방향으로 달려요.  N에서 내려 차를 밀 수 있어요."
		else:
			note.text = "오른쪽 창을 열거나 둘이 들을 음악을 골라 보세요."
	else:
		note.text = "두 사람이 내리면 정비할 수 있어요." if occupied else "중립에서 앞뒤로 밀 수 있어요.  타이어 교체 전에는 잭을 올려요."
	menu.size.y = 434 if inside else 358
