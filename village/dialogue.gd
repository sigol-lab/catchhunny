extends RefCounted
## Only the player visiting this resident can take a new contract.
## A proposal is optional. Closing a shared contract still needs both players.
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
var instant: Button
var secondary := false
var primary: Button
var next: Button
var fresh: Button
var alternate: Button
var different: Button
var back: Button
var friend := -1
var job := -1
var from_partner := false
var waiting := false
var replay_confirm := false
var pending := 0
var stamp := -1
var active_count := 0
var ignore_until := 0

func setup(game):
	g = game
	panel = g.panel(202,399,876,234)
	g.board = panel
	panel.hide()
	nameplate = g.label_at(panel,"",29,16,20,"22786c")
	title = g.label_at(panel,"",29,52,25)
	fee = g.label_at(panel,"",413,53,18,"ac552e")
	fee.size.x = 430
	fee.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line = g.label_at(panel,"",29,88,18)
	line.size = Vector2(819,51)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	foot = g.label_at(panel,"",29,141,15,"925635")
	primary = g.btn(panel,"같이 갈까?",635,175,213,accept)
	back = g.btn(panel,"다음에",26,175,132,cancel)
	next = g.btn(panel,"다른 이야기",170,175,177,cycle)
	fresh = g.btn(panel,"처음부터",359,175,132,restart)
	alternate = g.btn(panel,"변주로 맡기",359,175,132,variation)
	alternate.tooltip_text = "기존 의뢰에 새로운 출발지와 운송 목표를 더해요. 순서는 자유예요."
	instant = g.btn(panel,"바로 맡기",666,175,182,take)
	different = g.btn(panel,"현장 변주",359,175,119,field_variant)

func field_variant():
	if not panel.visible or not different.visible or not g.life.heirloom.variants.offered(g,job): return
	g.life.ask("heirloom/change/%d/%d"%[job,g.life.heirloom.rev()])
	reset()

func reset():
	panel.hide()
	friend = -1
	job = -1
	secondary = false
	waiting = false
	from_partner = false
	replay_confirm = false
	pending = 0
	ignore_until = 0

func start(j: int,id: int,invite:=false,branch:=false):
	g.minimap.enlarged = false
	g.cam.release_cursor()
	g.mouse_hand = false
	g.motion[g.my] = Vector2.ZERO
	secondary = branch
	active_count = g.roster.count(g)
	var slot = unit()
	stamp = slot.street().ticket if id==Atlas.VILLAGE and slot and slot.street() else -1
	friend = j
	job = id
	waiting = false
	from_partner = invite
	pending = 0
	replay_confirm = false
	panel.show()
	paint()

func talk() -> bool:
	if not g.in_village(g.my):
		return false
	var j: int = g.street().nearby_resident(g.my)
	if j<0:
		return false
	var choices: Array = D.FOLK[j][5]
	var choice: int = choices[0]
	for c in choices:
		if not g.roster.find_job(g,c):
			choice = c
			break
	for c in choices:
		if g.shifts.cards.has(c) and not g.roster.find_job(g,c):
			choice = c
			break
	choice = g.life.journal.finder.conversation(g.my,g.street(),j,choice)
	start(j,choice)
	return true

func task():
	if panel.visible:
		cancel()
	elif g.job==g.Job.VILLAGE and not g.roster.busy(g):
		g.toggle_map()
	else:
		start(-1,Atlas.VILLAGE,false,g.roster.selected(g,g.my)!=g)

func unit():
	return g.roster.second if secondary else g

func take():
	if not instant.visible or instant.disabled or not panel.visible or friend<0:
		return
	if g.roster.find_job(g,job):
		g.request("track/"+str(job))
	elif Roads.LOTS.has(job):
		g.request("take/"+str(job+(Resume if g.shifts.cards.has(job) and not replay_confirm else 0)))
	reset()

func variation():
	if not alternate.visible or not panel.visible or friend<0 or g.life.routes.open_slot(job)<0: return
	g.life.ask("routes/order/%d/%d"%[job,g.life.routes.rev()])
	reset()

func cancel():
	if from_partner or waiting or pending:
		g.request("decline")
	reset()
	ignore_until = Time.get_ticks_msec()+400

func cycle():
	if waiting or from_partner or pending:
		return
	if friend<0:
		if g.roster.count(g)==2:
			start(-1,Atlas.VILLAGE,false,not secondary)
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
	if waiting or job<0 or pending or primary.disabled:
		return
	var vote: int = g.roster.CLOSE_B if secondary else job
	if from_partner:
		vote = g.votes[1-g.my]
		if vote<0 or (vote!=g.roster.CLOSE_B if secondary else vote%Resume!=job):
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
	var slot = unit()
	if not slot:
		reset()
		return
	var away: bool = home and slot.job==Atlas.VILLAGE and slot.site.ticket>=0
	var active = g.roster.find_job(g,job) if not home else null
	var list: Array = D.FOLK[friend][5] if friend>=0 else []
	var has_save: bool = g.shifts.cards.has(job) and not active
	var who: String = "둘이 함께" if home else "%s  ·  %s"%[D.FOLK[friend][0],D.FOLK[friend][1]]
	if friend>=0 and Roads.LOTS.has(job):
		who += "   ·   "+g.book.standings().trust(list,g.life.help.times(friend))
	var comment: String = g.life.stories.remark(g.my,job,friend) if not from_partner and not home else ""
	nameplate.text = ("동행 신청이 왔어요     " if from_partner else "")+who+("    •    "+comment if comment else "")
	nameplate.clip_text = true
	nameplate.size.x = 818
	nameplate.add_theme_color_override("font_color",Color("23655f" if home else D.HUES[D.FOLK[friend][3]]).darkened(0.21))
	title.text = Atlas.TITLE[job]
	fee.text = "+ %s 코인"%Atlas.REWARD[job] if Atlas.REWARD[job] else "함께 떠나기"
	line.text = g.life.stories.story_line(job,D.STORIES[job])
	next.visible = not (from_partner or waiting or replay_confirm or pending>0) and list.size()>1
	if next.visible:
		next.text = "다른 이야기   %d / %d"%[list.find(job)+1,list.size()]
	fresh.visible = has_save and not (from_partner or waiting or pending>0)
	fresh.text = "이어서 하기" if replay_confirm else "처음부터"
	instant.visible = Roads.LOTS.has(job) and not from_partner and not waiting and not pending
	alternate.visible = instant.visible and not fresh.visible and g.life.routes.open_slot(job)>=0
	different.visible = alternate.visible and g.life.heirloom.variants.offered(g,job)
	alternate.text = "추가 배송" if different.visible else "변주로 맡기"
	if different.visible:
		line.text = "현장 변주   ·   "+g.life.heirloom.variants.WORDS[job]
		different.tooltip_text = line.text
		alternate.position.x = 368
		alternate.size.x = 123
		different.position.x = 243
		back.size.x = 89
		next.position.x = 119
		next.size.x = 121
		next.text = "다른 이야기"
	else:
		alternate.position.x = 359
		alternate.size.x = 132
		back.size.x = 132
		next.position.x = 170
		next.size.x = 177
	instant.disabled = not active and active_count>=2
	instant.text = "길 표시" if active else ("이어서 맡기" if has_save and not replay_confirm else "바로 맡기")
	primary.position.x = 503 if instant.visible else 635
	primary.custom_minimum_size.x = 0
	primary.size.x = 150 if instant.visible else 213
	primary.disabled = pending>0 or waiting or (not home and (active!=null or active_count>=2 or (job==g.Job.HOME and active_count>0)))
	primary.text = "같이 갈게!" if from_partner else "동행 신청"
	back.text = "거절" if from_partner else "취소" if waiting else "다음에"
	foot.text = "함께 우리 집으로 들어가요."
	if Atlas.REWARD[job]>0:
		fee.text = "%d 코인   ·   %s 안에 끝내면 +%d"%[Atlas.REWARD[job],Atlas.time_text(Atlas.target_seconds(job)),Atlas.bonus(job,0)]
	if Roads.LOTS.has(job):
		foot.text = Roads.address(job)+"    ·    "+Roads.list_text(job)
		primary.text = "함께 수락" if from_partner else "동행 제안"
	if not Atlas.available(job,g.life.edition):
		primary.disabled = true
		instant.disabled = true
		foot.text = "마을 서버가 업데이트되면 받을 수 있어요. 싱글 연습에서 먼저 만나 보세요."
	if away:
		title.text = ("B" if secondary else "A")+"  ·  출동을 취소할까요?"
		fee.text = "공용 코인 변동 없음"
		line.text = Atlas.TITLE[slot.site.job_id()]+" 준비를 멈추고 장비를 반납해요. 두 사람은 지금 자리에 남아요."
		foot.text = "저장한 이전 작업은 그대로 유지해요."
		primary.text = "취소에 동의" if from_partner else "취소 제안"
		back.text = "계속 준비하기"
	elif home and slot.street_plot:
		title.text = ("B" if secondary else "A")+"  ·  "+Atlas.TITLE[slot.job]+" 닫기"
		fee.text = "다른 의뢰는 계속할 수 있어요"
		line.text = "작업을 멈추려면 작업물을 내려놓고 현장 밖에서 동의해 주세요. 서로 멀리 있어도 돼요."
		foot.text = "작업 도중 나가면 진행 상황이 저장돼요." if slot.job in g.Shifts.JOBS and not slot.finished else "주차장에서 차를 타고 다음 곳으로 떠나요."
		if slot.job in [0,1,2] and not slot.finished:
			foot.text = "짧은 의뢰는 다음에 다시 시작해요."
		primary.text = "의뢰 닫기 동의" if from_partner else "의뢰 닫기 제안"
		back.text = "계속 일하기"
		slot.visit.mark_exit(slot)
	elif home:
		foot.text = "진행 상황을 저장하고 돌아가요." if slot.job in g.Shifts.JOBS and not slot.finished else "마을로 함께 돌아가요."
	elif has_save:
		var resume: bool = (g.votes[1-g.my]>=Resume) if from_partner else not replay_confirm
		if resume:
			var seconds: int = g.shifts.cards[job][1]
			foot.text = "%02d분 %02d초 진행    ·    "%[seconds/60,seconds%60]+Roads.address(job)+"    ·    "+Roads.list_text(job)
			primary.text = "이어서 함께하기" if from_partner else "동행 제안"
		else:
			foot.text = "현장에 입장할 때 이전 작업 기록이 지워져요.   ·   "+Roads.address(job)
			primary.text = "처음부터 함께하기" if from_partner else "동행 제안"
	if active:
		foot.text = "이미 맡은 의뢰예요. 길을 표시하고 언제든 도우러 갈 수 있어요."
		primary.text = "진행 중"
	elif home and active_count==2 and not from_partner and not waiting and not pending:
		next.visible = true
		next.text = "다른 의뢰 보기"
	elif not home and primary.disabled and not waiting and not pending:
		foot.text = "진행 중인 의뢰를 모두 닫고 집에 들어갈 수 있어요." if job==g.Job.HOME else "두 건을 진행 중이에요. 한 건을 마치거나 닫으면 더 맡을 수 있어요."
	if instant.visible and g.life.routes.index_of(job)>=0:
		foot.text = "변주 의뢰  ·  수첩에서 출발지와 도착지를 확인하세요. 현장과 운송 완료 후 정산해요."
		if not active: instant.text = "변주 이어서 맡기"
	if pending or waiting:
		primary.text = "답장 기다리는 중"
		back.text = "신청 취소"
		foot.text = "상대에게 제안했어요." if home else foot.text

func update():
	if g.legacy_test or not g.online:
		return
	if panel.visible:
		# A host can accept before the guest sees the intermediate vote.
		# Close just the outstanding offer, not a later directions request.
		if (pending or waiting) and friend>=0 and g.roster.find_job(g,job):
			reset()
			return
		if job==Atlas.VILLAGE and stamp>=0 and (not unit() or not unit().street() or stamp!=unit().street().ticket):
			reset()
			return
		if active_count!=g.roster.count(g):
			active_count = g.roster.count(g)
			paint()
	var other: int = g.votes[1-g.my]
	var own: int = g.votes[g.my]
	var now := Time.get_ticks_msec()
	var branch: bool = other==g.roster.CLOSE_B
	var id: int = Atlas.VILLAGE if branch else other%Resume
	if other>=0 and id<Atlas.TITLE.size() and id<D.STORIES.size() and now>=ignore_until:
		var sender := D.resident(id)
		if sender<0 and id!=Atlas.VILLAGE:
			return
		if not from_partner or job!=id or branch!=secondary or not panel.visible:
			if g.ledger.visible or g.album.screen.visible or g.wardrobe.visible() or g.life.journal.visible:
				return
			start(sender,id,true,branch)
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
	if friend>=0 and (not g.in_village(g.my) or g.street().nearby_resident(g.my)!=friend):
		cancel()
