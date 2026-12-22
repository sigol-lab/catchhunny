extends RefCounted
## A resident only talks about their own work. The traveller by their side
## proposes a visit, the other player receives a copy wherever they are.
const D = preload("res://village/directory.gd")
const Atlas = preload("res://jobs/manifest.gd")
const Roads = D.Roads
const Resume = preload("res://shifts.gd").RESUME
var g
var panel: Panel
var nameplate: Label
var line: Label
var title: Label
var fee: Label
var foot: Label
var primary: Button
var next: Button
var fresh: Button
var back: Button
var friend := -1
var job := -1
var from_partner := false
var waiting := false
var replay_confirm := false
var pending := 0
var stamp := -1
var ignore_until := 0

func setup(game):
	g = game
	panel = g.panel(202,409,876,224)
	g.board = panel
	panel.hide()
	nameplate = g.label_at(panel,"",29,16,20,"22786c")
	title = g.label_at(panel,"",29,52,25)
	fee = g.label_at(panel,"",538,46,21,"ac552e")
	fee.size.x = 305
	fee.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line = g.label_at(panel,"",29,94,19)
	line.size = Vector2(819,43)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	foot = g.label_at(panel,"",29,132,15,"925635")
	primary = g.btn(panel,"같이 갈까?",635,165,213,accept)
	back = g.btn(panel,"다음에",26,165,132,cancel)
	next = g.btn(panel,"다른 이야기",174,165,188,cycle)
	fresh = g.btn(panel,"처음부터",437,165,177,restart)

func reset():
	panel.hide()
	friend = -1
	job = -1
	waiting = false
	from_partner = false
	replay_confirm = false
	pending = 0
	ignore_until = 0

func start(j: int,id: int,invite:=false):
	g.minimap.enlarged = false
	g.cam.release_cursor()
	g.mouse_hand = false
	g.motion[g.my] = Vector2.ZERO
	stamp = g.site.version if g.job==Atlas.VILLAGE else -1
	friend = j
	job = id
	waiting = false
	from_partner = invite
	pending = 0
	replay_confirm = false
	panel.show()
	paint()

func talk() -> bool:
	if g.job!=g.Job.VILLAGE:
		return false
	var j: int = g.site.nearby_resident(g.my)
	if j<0:
		return false
	if g.site.ticket>=0:
		return false
	var choices: Array = D.FOLK[j][5]
	var choice: int = choices[0]
	for c in choices:
		if g.shifts.cards.has(c):
			choice = c
			break
	start(j,choice)
	return true

func task():
	if panel.visible:
		cancel()
	elif g.job==g.Job.VILLAGE and g.site.ticket<0:
		g.toggle_map()
	else:
		start(-1,Atlas.VILLAGE)

func cancel():
	if from_partner or waiting or pending:
		g.request("decline")
	reset()
	ignore_until = Time.get_ticks_msec()+400

func cycle():
	if friend<0 or waiting or from_partner:
		return
	var list: Array = D.FOLK[friend][5]
	job = list[(list.find(job)+1)%list.size()]
	replay_confirm = false
	paint()

func restart():
	if not from_partner and not waiting:
		replay_confirm = not replay_confirm
		paint()

func accept():
	if waiting or job<0 or pending:
		return
	var vote := job
	if from_partner:
		vote = g.votes[1-g.my]
		if vote<0 or vote%Resume!=job:
			reset()
			return
	elif g.shifts.cards.has(job) and not replay_confirm:
		vote += Resume
	pending = Time.get_ticks_msec()+1100
	g.request("vote"+str(vote))
	if job>=0:
		paint()

func paint():
	if job<0:
		return
	var home := job==Atlas.VILLAGE
	var away: bool = home and g.job==Atlas.VILLAGE and g.site.ticket>=0
	var list: Array = D.FOLK[friend][5] if friend>=0 else []
	var has_save: bool = g.shifts.cards.has(job)
	var who: String = "둘이 함께" if home else "%s  ·  %s"%[D.FOLK[friend][0],D.FOLK[friend][1]]
	nameplate.text = ("동행 신청이 왔어요     " if from_partner else "")+who
	nameplate.add_theme_color_override("font_color",Color("23655f" if home else D.HUES[D.FOLK[friend][3]]).darkened(0.21))
	title.text = Atlas.TITLE[job]
	fee.text = "+ %s 코인"%Atlas.REWARD[job] if Atlas.REWARD[job] else "함께 떠나기"
	line.text = D.STORIES[job]
	next.visible = not (from_partner or waiting or replay_confirm or pending>0) and list.size()>1
	if next.visible:
		next.text = "다른 이야기   %d / %d"%[list.find(job)+1,list.size()]
	fresh.visible = has_save and not (from_partner or waiting or pending>0)
	fresh.text = "이어서 하기" if replay_confirm else "처음부터"
	primary.disabled = pending>0 or waiting
	primary.text = "같이 갈게!" if from_partner else "동행 신청"
	back.text = "거절" if from_partner else "취소" if waiting else "다음에"
	foot.text = "함께 우리 집으로 들어가요."
	if Roads.LOTS.has(job):
		foot.text = Roads.address(job)+"    ·    "+Roads.list_text(job)
		primary.text = "함께 수락" if from_partner else "의뢰 제안"
	if away:
		title.text = "출동을 취소할까요?"
		fee.text = "공용 코인 변동 없음"
		line.text = Atlas.TITLE[g.site.job_id()]+" 준비를 멈추고 장비를 반납해요. 두 사람은 지금 자리에 남아요."
		foot.text = "저장한 이전 작업은 그대로 유지해요."
		primary.text = "취소에 동의" if from_partner else "취소 제안"
		back.text = "계속 준비하기"
	elif home and g.street_plot:
		title.text = "의뢰를 닫을까요?"
		fee.text = "마을과 현장은 언제든 오갈 수 있어요"
		line.text = "작업을 멈추려면 작업물을 내려놓고 현장 밖에서 동의해 주세요. 서로 멀리 있어도 돼요."
		foot.text = "작업 도중 나가면 진행 상황이 저장돼요." if g.job in g.Shifts.JOBS and not g.finished else "주차장에서 차를 타고 다음 곳으로 떠나요."
		if g.job in [0,1,2] and not g.finished:
			foot.text = "짧은 의뢰는 다음에 다시 시작해요."
		primary.text = "의뢰 닫기 동의" if from_partner else "의뢰 닫기 제안"
		back.text = "계속 일하기"
		g.visit.mark_exit(g)
	elif home:
		foot.text = "진행 상황을 저장하고 돌아가요." if g.job in g.Shifts.JOBS and not g.finished else "마을로 함께 돌아가요."
	elif has_save:
		var resume: bool = (g.votes[1-g.my]>=Resume) if from_partner else not replay_confirm
		if resume:
			var seconds: int = g.shifts.cards[job][1]
			foot.text = "%02d분 %02d초 진행    ·    "%[seconds/60,seconds%60]+Roads.address(job)+"    ·    "+Roads.list_text(job)
			primary.text = "이어서 함께하기"
		else:
			foot.text = "현장에 입장할 때 이전 작업 기록이 지워져요.   ·   "+Roads.address(job)
			primary.text = "처음부터 함께하기"
	if pending or waiting:
		primary.text = "답장 기다리는 중"
		back.text = "신청 취소"
		foot.text = "상대에게 제안했어요." if home else foot.text

func update():
	if g.legacy_test or not g.online:
		return
	if panel.visible and g.job==Atlas.VILLAGE and stamp!=g.site.version:
		reset()
		return
	var other: int = g.votes[1-g.my]
	var own: int = g.votes[g.my]
	var now := Time.get_ticks_msec()
	if other>=0 and other%Resume<Atlas.TITLE.size() and other%Resume<D.STORIES.size() and now>=ignore_until:
		var id := other%Resume
		var sender := D.resident(id)
		if sender<0 and id!=Atlas.VILLAGE:
			return
		if not from_partner or job!=id or not panel.visible:
			if g.ledger.visible or g.album.screen.visible:
				return
			start(sender,id,true)
		if pending>0 and now>pending:
			pending = 0
			paint()
		return
	if not panel.visible:
		return
	if from_partner:
		reset()
		return
	if own>=0 and not waiting:
		waiting = true
		pending = 0
		paint()
	elif own<0 and waiting:
		reset()
		g.album.announce("동행 신청이 끝났어요")
	elif pending and now>pending:
		pending = 0
		paint()
	if friend>=0 and (g.job!=Atlas.VILLAGE or g.site.nearby_resident(g.my)!=friend):
		cancel()
