extends RefCounted
## A tap still boards. A hold opens the panel without changing seats.
const DELAY := 0.38
const SLOTS := [
	["start","brake","lights","horn"],["auto","p","r","n","d"],
	["door0","glass0","glass1","door1"],["wipe","station","volume"],
	["switch","tail","belts"],["hood","refill","repair"],["jack","wheel","push"]]
var g
var menu: Panel
var heading: Label
var values: Label
var note: Label
var buttons := {}
var held := false
var seconds := 0.0
var current
var quote := {}
var navigate: Button
var dismiss: Button
var details: Button
var visit := -1
var inside := false

func setup(game):
	g = game
	menu = g.panel(28,99,474,478)
	menu.hide()
	heading = g.label_at(menu,"",20,14,22)
	dismiss = g.btn(menu,"닫기",358,13,96,close)
	values = g.label_at(menu,"",21,53,16,"8b4a31")
	note = g.label_at(menu,"",21,375,15,"754631")
	note.size.x = 431
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	navigate = g.btn(menu,"",20,364,433,find_pump)
	navigate.add_theme_font_size_override("font_size",15)
	navigate.hide()
	details = g.btn(menu,"바퀴 · 엔진 · 견인봉",20,413,433,show_chassis)
	details.add_theme_font_size_override("font_size",15)
	details.hide()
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

func show_chassis():
	if not current or not g.life.extended or not g.life.bound: return
	var desk = g.life.motor
	close()
	desk.show_tab()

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
		var ride: String = g.binds.label("ride")
		dismiss.text = "닫기  "+(ride if ride.length()<=3 else "Esc")
		menu.show()
		update()

func close():
	held = false
	current = null
	if menu:
		menu.hide()

func find_pump():
	if not current or quote.is_empty() or not quote.point.is_finite():
		return
	var town = g.current(g.my).street()
	if town:
		town.goal = Vector3(quote.point.x,0,quote.point.y)
		town.path.update(town,g.my)
	close()

func action(key: String) -> String:
	if key=="belts" and current and current.rig:
		return "secure" if current.rig.site.tie_down.free_count(current.rig)>0 else "loosen"
	return "rescue" if key=="refill" and not quote.get("here",false) else key

func select(key: String):
	key = action(key)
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
		"belts": return "짐 다시 묶기" if action(key)=="secure" else "짐 고정 풀기"
		"tail":
			if r and r.kind==r.MINI:
				return "뒷자리 펴기" if r.open else "뒷자리 접기"
			if r and r.kind==r.VAN:
				return "리프트 올리기" if r.open else "리프트 내리기"
			return "적재함 닫기" if r and r.open else "적재함 열기"
		"hood": return "보닛 닫기" if c.service else "보닛 열기"
		"refill":
			if not quote.here:
				return "비상 주유"
			if c.reserve()>=1001:
				return "주유 완료"
			return "주유  %d 코인"%quote.units if quote.units else "잔액 부족"
		"repair": return "차체 수리" if c.dent else "유리 교체"
		"jack": return "잭 내리기" if c.raised else "잭 올리기"
		"wheel": return "타이어 교체"
		"push": return "차 밀기"
	return ""

func update():
	if is_instance_valid(details) and menu.visible: details.visible = g.life.bound and g.life.extended and current and current.rig and current.rig.axles!=null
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
	values.text = "%s   %d km/h    연료 %.1f%%   %s"%[c.GEARS[c.gear],roundi(absf(c.speed_now(g.current(g.my)))*3.6),(c.reserve()-1)*0.1,c.label() if c.label()!=c.GEARS[c.gear] else ""]
	quote = c.pump.quote(g.current(g.my),c)
	var occupied: bool = c.pilot(g.current(g.my))>=0 or (r!=null and r.rider>=0)
	var glass: bool = not c.doors.is_empty()
	for key in buttons:
		var b: Button = buttons[key]
		var line: int = b.get_meta("line")
		b.visible = (inside and line<5) or (not inside and (line>=5 or line==2 or key in ["tail","belts"]))
		if (line==2 or key in ["wipe","repair","hood","jack","wheel"]) and not glass and not (key=="repair" and c.dent):
			b.hide()
		if key=="belts" and (not r or r.site.tie_down.count(r)==0): b.hide()
		if key=="tail" and not c.has_tail():
			b.hide()
		if not b.visible:
			continue
		if not inside:
			b.position.y = 91 if line==2 else 145 if line==5 else 199 if line==6 else 253
		else:
			b.position.y = 92+line*54
		b.disabled = not c.allow(g.current(g.my),p,action(key))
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
			note.text = "둘 다 내린 뒤 차 옆에서 "+g.binds.label("ride")+" 키를 길게 누르면 정비할 수 있어요."
		elif r and r.site.tie_down.free_count(r)>0:
			note.text = "짐이 고정되지 않았어요.\n급가속하거나 뒤판을 열면 짐이 떨어질 수 있어요."
		elif r and r.site.tie_down.tightening(r):
			note.text = "고정끈으로 짐을 제자리에 당기고 있어요."
		elif drive:
			note.text = "정차 후 변속\n자동은 양방향으로 달려요.  N에서 내려 차를 밀 수 있어요."
		else:
			note.text = "오른쪽 창을 열거나 둘이 들을 음악을 골라 보세요."
	else:
		note.text = "두 사람이 내리면 정비할 수 있어요." if occupied else "중립에서 앞뒤로 밀 수 있어요.  타이어 교체 전에는 잭을 올려요."
	navigate.visible = quote.point.is_finite() and not quote.here
	if navigate.visible:
		navigate.text = "가까운 "+quote.name+"   ·   %d m     길 안내"%ceili(quote.metres)
		navigate.position.y = 421 if inside else 377
	if not occupied and not inside:
		if quote.here:
			note.text = "%s  ·  공용 %d 코인\n1%%당 1코인으로 계산하고 소수점은 올림해요."%[quote.name,g.book.data.cash]
			if quote.units>0 and quote.units*10<1001-c.reserve():
				note.text = "%s  ·  공용 %d 코인\n잔액에 맞춰 %d%%만 주유해요."%[quote.name,g.book.data.cash,quote.units]
		elif quote.more:
			note.text = "비상 주유  ·  %.1f%%까지만 무료로 채워요.\n다시 탑승한 뒤 시동을 걸어 주세요."%quote.goal
		elif c.fuel<12:
			note.text = "비상 주유는 연료가 0.5% 이하이고\n가까운 주유소까지 갈 수 없을 때만 가능해요."
	if inside and drive and quote.here:
		note.text = "%s  ·  정차한 뒤 차에서 내려 주유할 수 있어요."%quote.name
	menu.size.y = (484 if inside else 439) if navigate.visible else (434 if inside else 381)
