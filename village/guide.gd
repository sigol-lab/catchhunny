extends Label
## The guide observes the selected assignment, never votes or moves a player.
const Roads = preload("res://village/addresses.gd")
var mode := 0
var cooldown := 0.
var worst := 0.

func setup(g):
	g.hud.add_child(self)
	mouse_filter = MOUSE_FILTER_IGNORE
	position = Vector2(330,59)
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	size = Vector2(620,60)
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_theme_font_override("font",g.font)
	add_theme_font_size_override("font_size",16)
	add_theme_color_override("font_color",Color("fff4dd"))
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("153630df")
	bg.set_corner_radius_all(12)
	bg.set_content_margin_all(9)
	add_theme_stylebox_override("normal",bg)
	hide()

func cycle():
	mode = (mode+1)%3
	cooldown = 0
	worst = 0
	hide()

func refresh(g,dt: float):
	if not mode: return
	visible = g.hand_available() and not g.minimap.enlarged
	if not visible: return
	worst = maxf(worst,dt)
	cooldown -= dt
	if cooldown>0: return
	cooldown = .25
	if mode==1:
		var unit = g.current(g.my)
		if trade_at_hand(unit,g.my):
			var tally: String = unit.site.tally(g.my)
			# A balloon already reports the rebound ride key, even when it is F.
			if unit.site.code!="balloon": tally = g.binds.describe(tally)
			text = "%s    ·    Shift + F1  진단 보기\n%s\n%s"%[unit.site.main_title,next_task(g),tally]
		else:
			text = "첫 출동    ·    Shift + F1  진단 보기\n"+next_task(g)
	else:
		var transport: String = g.quality if g.quality else "연결 측정 대기"
		var gap := "   ·   최근 수신 %d ms 전"%maxi(0,Time.get_ticks_msec()-g.last_frame) if not g.solo and g.my==1 and g.last_frame else ""
		text = "%d FPS   ·   최대 프레임 %.1f ms   ·   물리 %.1f ms   ·   Shift + F1 닫기\n%s%s   ·   그리기 %d회"%[Engine.get_frames_per_second(),worst*1000,Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000,transport,gap,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]
	worst = 0
	size.y = maxf(60.,get_minimum_size().y)

func trade_at_hand(unit,p: int) -> bool:
	return Roads.M.NEW_TRADES.has(unit.job) and unit.site and (not unit.street_plot or unit.at_site(p)) and not unit.finished and unit.visit.waiting_for<0

func next_task(g) -> String:
	var here = g.current(g.my)
	if trade_at_hand(here,g.my): return Roads.M.NOTE[here.job-Roads.M.FIRST]
	if g.solo and not g.street() and Roads.M.NEW_TRADES.has(here.job):
		return "정산 완료! F5에서 다음 연습을 고르세요." if here.finished else "정산 중"
	if g.job==g.Job.HOME: return "집 안에서 "+g.binds.label("build")+"로 가구를 배치해 보세요."
	if not g.roster.busy(g):
		return "노란 느낌표가 뜬 주민에게 다가가 좌클릭하세요. 지도는 "+g.binds.label("town")+" 키예요."
	var unit = g.waybill.selected()
	var s = unit.street()
	if not s or s.ticket<0: return "길 안내를 따라 현장으로 가세요."
	if unit.finished: return "정산 완료! "+g.binds.label("book")+" 키로 가계부와 창고 재건 현황을 확인해 보세요."
	if unit.at_site(g.my):
		if unit.visit.waiting_for>=0: return "정산 중"
		if unit.moving_job(): return "작은 짐은 좌클릭과 Ctrl + 좌클릭으로 양손에, 무거운 짐은 둘이 함께 드세요."
		if s.job_id()>=Roads.M.FIRST: return Roads.M.NOTE[s.job_id()-Roads.M.FIRST].left(43)
		return Roads.M.TITLE[s.job_id()]+"   ·   가까이 다가가 좌클릭으로 작업해 보세요."
	if s.recoverable_case(g.my)>=0: return g.binds.label("recover")+" 키로 떨어진 장비를 회수하세요."
	var kits: Array = s.kits()
	for k in kits.size():
		if s.delivered(k): continue
		var j: int = s.FIRST_KIT+k
		if s.state[j]!=s.CARGO:
			if s.travelled(k) and s.parked_at_gate(k): return kits[k]+" 상자를 들고 접수대로 가세요."
			return "현장으로 바로 가도 돼요. "+Roads.V.NAMES[s.required_kind(k)]+" 지원은 출동 창고에서 선택하세요."
		if not s.travelled(k) or not s.parked_at_gate(k):
			return g.binds.label("ride")+" 키로 탑승해 현장 앞에 주차하세요. 장비를 접고 멈춘 뒤 내리세요."
		return "적재함에서 "+kits[k]+" 상자를 내려 접수대에 인계하세요."
	return Roads.address(s.job_id())+" 입구로 이동하세요. 상대가 도착하기 전에 시작할 수 있어요."
