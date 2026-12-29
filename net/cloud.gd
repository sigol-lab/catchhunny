extends Node
## Tokens stay on the originating PC. Only one-use room proofs cross the link.
## One ordered writer per pair, with retry-safe request IDs and revision checks.
const Service = preload("res://net/service.gd")
const NOTES := {
	"format":"아이디는 한글·영문·숫자·밑줄 3~20자, 비밀번호는 8자 이상으로 정해 주세요.",
	"login":"아이디나 비밀번호를 다시 확인해 주세요.",
	"unavailable":"이미 등록된 아이디예요. 로그인하거나 다른 아이디를 사용해 주세요.",
	"session":"로그인 시간이 만료됐어요. 다시 로그인해 주세요.",
	"rate":"시도가 많아요. 잠시 후 다시 시도해 주세요.",
	"network":"저장 서버에 연결하지 못했어요. 인터넷 연결을 확인해 주세요.",
	"same":"한 계정으로 두 자리를 쓸 수 없어요. 각자 다른 계정으로 로그인해 주세요.",
	"different":"이 방에서 같이하던 계정으로만 돌아올 수 있어요.",
	"busy":"이 마을이 다른 방에서 열려 있어요. 방을 닫거나 2분 뒤 다시 시도해 주세요.",
	"ticket":"입장권이 만료됐어요. 초대 코드를 다시 입력해 주세요.",
	"stale":"다른 방에서 마을을 열었거나 연결이 만료됐어요. 마지막 저장부터 다시 시작해 주세요.",
	"storage":"저장된 마을을 읽을 수 없어요. 원본은 그대로 보관했어요.",
	"conflict":"거래 확인이 중단됐어요. 다시 입장하면 서버의 마지막 저장을 불러옵니다.",
	"valley":"마을의 새 활동을 저장하지 못했어요. 마지막 저장 지점에서 다시 시작해 주세요.",
	"edition":"온라인 서버와 실행판의 버전이 달라요. 업데이트 전에는 DuoTest에서 둘이 연습할 수 있어요.",
	"version":"두 사람 모두 최신 버전으로 업데이트해 주세요."
}
var game
var token := ""
var handle := ""
var town := ""
var lease := ""
var challenge := ""
const EDITION := 20
var valley := 0
var starlight := 0
var phase := ""
var round_no := 0
var deadline := 0
var revision := 0
var writer_generation := 0
var confirmed := 0
var queue: Array[Dictionary] = []
var encoders: Array[Thread] = []
var sending := false
var finishing := false
var next_send := 0
var heartbeat := 0
var failures := 0
var trapped := false
var begun := {}
var random := Crypto.new()
var progress: Label
var closing_panel: Panel
var closing_note: Label
var abandon: Button
var retry: Button

func setup(g):
	game = g
	progress = game.label_at(g.ui,"",23,669,14,"fff8db")
	progress.add_theme_color_override("font_outline_color",Color("183736"))
	progress.add_theme_constant_override("outline_size",6)
	progress.hide()
	closing_panel = g.panel(372,260,536,192)
	closing_panel.z_index = 90
	closing_note = game.label_at(closing_panel,"",30,27,18,"245a53")
	closing_note.size = Vector2(477,90)
	closing_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	retry = g.btn(closing_panel,"다시 연결",30,119,182,retry_now)
	abandon = g.btn(closing_panel,"마지막 저장까지만 유지",224,119,282,discard)
	closing_panel.hide()

# The head of the save queue already owns a deep copy. Only this copy
# is read here. Moving a lamp or a vehicle must not change an in-flight
# payload. Small saves and heartbeats do not need a thread.
static func encode_commit(params: Dictionary) -> String:
	return JSON.stringify(params)

func pack_commit(params: Dictionary) -> String:
	var state = params.get("p_state")
	if not state is Dictionary or not is_inside_tree():
		return encode_commit(params)
	var rows: int = state.get("village",{}).get("rows",[]).size()+state.get("plot",{}).get("rows",[]).size()
	if rows<192 and not state.has("side") and not state.has("visit"):
		return encode_commit(params)
	var mark := writer_generation
	var worker := Thread.new()
	if worker.start(encode_commit.bind(params))!=OK:
		return encode_commit(params)
	encoders.append(worker)
	var tree := get_tree()
	await tree.process_frame
	while worker.is_started() and worker.is_alive():
		await tree.process_frame
	if not worker.is_started(): return ""
	var body: String = worker.wait_to_finish()
	encoders.erase(worker)
	return body if mark==writer_generation else ""

func _exit_tree():
	writer_generation += 1
	for worker in encoders:
		if worker.is_started(): worker.wait_to_finish()
	encoders.clear()

func query(method: String, params: Dictionary) -> Dictionary:
	var body: String = await pack_commit(params) if method=="commit" else JSON.stringify(params)
	if body.is_empty(): return {"error":"cancelled"}
	var http := HTTPRequest.new()
	http.timeout = 12.0
	http.max_redirects = 0
	http.body_size_limit = 3800000
	add_child(http)
	var headers := PackedStringArray(["Content-Type: application/json","apikey: "+Service.PUBLISHABLE])
	var status := http.request(Service.URL+"/rest/v1/rpc/ch_"+method,headers,HTTPClient.METHOD_POST,body)
	if status!=OK:
		http.queue_free()
		return {"error":"network"}
	var done: Array = await http.request_completed
	http.queue_free()
	if done[0]!=HTTPRequest.RESULT_SUCCESS or done[1]!=200:
		return {"error":"network"}
	var result = JSON.parse_string(done[3].get_string_from_utf8())
	return result if result is Dictionary else {"error":"network"}

func key() -> String:
	return random.generate_random_bytes(32).hex_encode()

func request_id() -> String:
	var bytes := random.generate_random_bytes(16)
	bytes[6] = (bytes[6]&15)|64
	bytes[8] = (bytes[8]&63)|128
	return bytes.hex_encode()

func peer_up():
	round_no += 1
	deadline = Time.get_ticks_msec()+70000
	game.wait_title.text = "두 사람의 마을을 찾고 있어요"
	game.wait_text.text = "계정을 확인한 뒤 마지막 저장을 불러와요."
	game.copy_button.hide()
	game.code_label.text = ""
	if game.my==1:
		phase = "offer"
		return
	phase = "request"
	var mark := round_no
	var res := await query("offer",{"p_token":token})
	if interrupted(mark,res):
		return
	# Never claim an old town lease with a client that can write new
	# furniture, garage and occupation data. Check before either town opens.
	if res.get("edition",12)!=EDITION:
		deny("edition")
		return
	challenge = res.challenge
	phase = "ticket"
	game.link.send("U",("C"+challenge).to_ascii_buffer())

func peer_down():
	round_no += 1
	phase = ""
	deadline = 0
	challenge = ""

func interrupted(mark: int,res: Dictionary) -> bool:
	if mark!=round_no or not game.started or finishing:
		return true
	if res.has("error"):
		deny(res.error)
		return true
	return false

func deny(reason: String):
	if not game.started:
		return
	game.link.send("U",("!"+reason).to_ascii_buffer())
	if game.my==0 and reason in ["different","ticket","same"]:
		reject_peer()
	else:
		game.leave_room(reason)

func reject_peer():
	# An unexpected account must never be able to evict the waiting host.
	phase = "rejected"
	deadline = 0
	var mark := round_no
	await get_tree().create_timer(0.8).timeout
	if game.started and not game.online and mark==round_no and phase=="rejected":
		game.link.send("X")

func receive(body: PackedByteArray):
	if not game.started or game.online or phase=="" or body.size()>98:
		return
	var text := body.get_string_from_ascii()
	if phase=="rejected":
		return
	if text.begins_with("!"):
		if game.my==0:
			reject_peer()
			return
		var reason := text.substr(1)
		game.leave_room(reason if reason in NOTES and reason!="session" else "ticket")
		return
	if phase=="ready" and text=="OK" and game.my==1:
		phase = ""
		deadline = 0
		game.start_play()
		return
	if text.length()!=65 or not text.substr(1).is_valid_hex_number(false):
		return
	var mark := round_no
	if phase=="offer" and text[0]=="C" and game.my==1:
		phase = "accepting"
		var res := await query("accept",{"p_token":token,"p_challenge":text.substr(1)})
		if interrupted(mark,res):
			return
		phase = "ready"
		game.link.send("U",("A"+res.ticket).to_ascii_buffer())
	elif phase=="ticket" and text[0]=="A" and game.my==0:
		phase = "loading"
		open_pair(mark,text.substr(1))

func open_pair(mark: int,ticket: String):
	var proof := lease if town else key()
	var args := {"p_token":token,"p_challenge":challenge,"p_ticket":str(EDITION)+":"+ticket,"p_lease":proof,"p_existing":town}
	var d := await query("open",args)
	if d.get("error","")=="network" and mark==round_no:
		d = await query("open",args)
	if mark!=round_no and d.has("town") and not d.get("resumed",false):
		release(d.town,proof,int(d.revision))
	if interrupted(mark,d):
		return
	if not d.get("resumed",false):
		if d.get("edition",12)!=EDITION:
			release(d.town,proof,int(d.revision))
			deny("edition")
			return
		var rows: Array = d.rows
		while rows.size()<d.count:
			deadline = Time.get_ticks_msec()+70000
			var older := await query("history",{"p_token":token,"p_town":d.town,"p_before":int(d.count)-rows.size()+1})
			if mark!=round_no or older.get("rows",[]).is_empty():
				release(d.town,proof,int(d.revision))
				if mark==round_no:
					deny("network")
				return
			rows.append_array(older.rows)
		var wallet: Dictionary = d.state
		wallet.rows = rows
		wallet.cash = d.cash
		if not game.book.restore(wallet):
			release(d.town,proof,int(d.revision))
			deny("storage")
			return
		town = d.town
		lease = proof
		revision = int(d.revision)
		confirmed = int(d.count)
		heartbeat = Time.get_ticks_msec()+29000
		begun.clear()
		valley = int(d.get("valley",0))
		starlight = int(d.get("starlight",0))
		game.life.edition = int(d.get("edition",12))
		game.book.cloud = self
		game.book.calendar = game.calendar
		game.calendar.restore(wallet.village_seconds)
		game.configure_work(game.Job.VILLAGE,true)
		game.shifts.restore_outbound(game)
		game.decorate()
		for unit in [game,game.roster.second]:
			if unit:
				unit.controls_cab.Fuel.restore_unit(unit)
			if unit and not unit.finished:
				if unit.street() and unit.street().ticket>=0:
					begin(unit.street().ticket%100)
				elif unit.job in game.shifts.JOBS:
					begin(unit.job)
	phase = ""
	deadline = 0
	game.link.send("U","OK".to_ascii_buffer())
	game.start_play()

func release(world: String,proof: String,rev: int):
	await query("commit",{"p_token":token,"p_town":world,"p_lease":proof,"p_revision":rev,
		"p_request":request_id(),"p_event":{"kind":"release"},"p_state":null,"p_close":true})

func begin(job: int):
	if not begun.has(job) and job>=0 and job<game.book.PAY.size() and game.book.PAY[job]>0:
		if enqueue(game.book.data,{"kind":"begin","id":job}):
			begun[job] = true

func enqueue(value: Dictionary,event: Dictionary={},last:=false) -> bool:
	# Reserve one closing checkpoint even if a long outage fills the queue.
	if town=="" or finishing or trapped or (not last and queue.size()>=220):
		return false
	var state := value.duplicate()
	state.erase("cash")
	state.erase("rows")
	var kind: String = event.get("kind","save")
	var item := {"state":state.duplicate(true),"event":event.duplicate(true),"last":last,"id":request_id()}
	# Coalesce successive position/time checkpoints, never player actions or
	# a request that might already have reached the server.
	if kind=="save" and queue.size()>1 and queue.back().event.is_empty():
		# Each new street fixture must reach the server in sequence, even
		# the complimentary ones with no payment event.
		var prior: int = queue.back().state.get("village",{}).get("last",0)
		if prior==state.get("village",{}).get("last",0):
			queue.pop_back()
	queue.append(item)
	if kind=="job":
		begun.erase(event.id)
	return true

func pending_money() -> bool:
	return town!="" and game.book.data.rows.size()>confirmed

func units(v) -> bool:
	return (v is int or v is float) and is_finite(v) and v==int(v)

func acknowledge(d: Dictionary,event: Dictionary) -> bool:
	# Validate the entire receipt before advancing the write revision or
	# replacing a provisional row. Amounts can be JSON numbers or local ints.
	var op: String = event.get("kind","save")
	if not units(d.get("revision")): return false
	if op=="ping": return int(d.revision)==revision
	if int(d.revision)!=revision+1 or not d.get("rows") is Array or not units(d.get("count")) or not units(d.get("cash")) or d.cash<0: return false
	var actual: Array = d.rows
	if confirmed+actual.size()!=int(d.count) or actual.size()>2: return false
	var ledger: Array = game.book.data.rows
	var index := ledger.size()-confirmed-1
	if index< -1: return false
	if actual.is_empty():
		if op not in ["save","begin","rescue","motor","register","valley"]: return false
		var settled: int = ledger[index+1][4] if confirmed else (ledger[index][4]-ledger[index][3] if index>=0 else game.book.data.cash)
		if settled!=int(d.cash): return false
		revision += 1
		return true
	if index<0 or op in ["save","begin","rescue","register"]: return false
	for row in actual:
		if not row is Array or row.size()!=5 or not row[0] is String or not row[2] is String: return false
		if not units(row[1]) or int(row[1]) not in [0,1] or not units(row[3]) or not units(row[4]) or row[4]<0: return false
	if int(ledger[index][3])!=int(actual[-1][3]) or int(ledger[index][1])!=int(actual[-1][1]): return false
	if int(actual[0][4])!=int(d.cash) or int(actual[-1][4])!=int(ledger[index][4]): return false
	if actual.size()==2:
		if op!="fair" or actual[0][1]!=actual[1][1] or actual[1][3]>=0 or actual[0][3]!=-2*actual[1][3] or actual[0][4]!=actual[1][4]+actual[0][3]: return false
	if event.get("by",0)!=int(actual[-1][1]): return false
	if op=="fair":
		if not event.has_all(["by","id","choice","stake","room"]) or event.stake!=-actual[-1][3]: return false
		if not d.get("roll") is Array or not game.fair.valid_draw(event.id,event.choice,d.roll): return false
		var dice: Array = d.roll.map(func(v): return int(v))
		var won: bool = game.fair.won(event.id,event.choice,dice)
		if won!=(actual.size()==2) or not d.get("won") is bool or d.won!=won: return false
	revision += 1
	var provisional: bool = ledger[index]!=actual[-1]
	ledger[index] = preload("res://wallet.gd").whole_row(actual[-1].duplicate())
	if actual.size()==2:
		ledger.insert(index,preload("res://wallet.gd").whole_row(actual[0].duplicate()))
	confirmed = int(d.count)
	var funds := int(d.cash)
	for j in range(index-1,-1,-1):
		funds += int(ledger[j][3])
		ledger[j][4] = funds
	var changed: bool = game.book.data.cash!=funds
	game.book.data.cash = funds
	if not finishing and game.started:
		if game.online and confirmed==ledger.size():
			game.sync_book()
		elif provisional or changed:
			game.book_changed.emit()
		if op=="fair":
			game.fair.send(game,{"type":"fair","by":event.by,"mode":event.id,"choice":event.choice,
				"stake":event.stake,"room":event.room,"roll":d.roll})
	return true

func finish():
	peer_down()
	if not town or finishing or trapped:
		return
	enqueue(game.book.data,{},true)
	finishing = true
	closing_note.text = "두 사람의 마을과 가계부를 저장하고 있어요."
	closing_panel.show()
	retry.hide()
	abandon.hide()
	game.menu.hide()
	progress.hide()

func clear_pair():
	writer_generation += 1
	sending = false
	queue.clear()
	town = ""
	lease = ""
	begun.clear()
	next_send = 0
	failures = 0
	trapped = false
	finishing = false
	game.book.cloud = null
	game.book.writable = false
	progress.hide()
	closing_panel.hide()

func retry_now():
	next_send = 0
	retry.disabled = true
	closing_note.text = "마지막 저장을 다시 확인하고 있어요."

func discard():
	if not sending:
		fail("conflict")

func fail(reason: String):
	trapped = true
	if game.started:
		game.book.writable = false
		game.leave_room(reason)
	if town:
		release(town,lease,revision)
	clear_pair()
	game.closing = false
	game.show_menu(reason)

func send_head():
	if sending or queue.is_empty() or not town: return
	var generation := writer_generation
	sending = true
	var entry: Dictionary = queue.front()
	var d := await query("commit",{"p_token":token,"p_town":town,"p_lease":lease,"p_revision":revision,
		"p_request":entry.id,"p_state":entry.state,"p_event":entry.event,"p_close":entry.last})
	if writer_generation!=generation: return
	sending = false
	if d.get("error","")=="network":
		failures += 1
		next_send = Time.get_ticks_msec()+mini(8000,1000*failures)
		if finishing:
			closing_note.text = "저장 서버와 연결이 끊겼어요. 자동으로 다시 시도합니다.\n지금 나가면 확인되지 않은 변경은 사라질 수 있어요."
			retry.show()
			retry.disabled = false
			abandon.show()
		return
	if d.has("error") or not acknowledge(d,entry.event):
		var why: String = d.get("error","conflict")
		fail(why if why in NOTES else "conflict")
		return
	failures = 0
	next_send = 0
	heartbeat = Time.get_ticks_msec()+29000
	queue.pop_front()
	if entry.last:
		clear_pair()
		if not game.closing:
			game.menu.show()

func _process(_dt: float):
	var now := Time.get_ticks_msec()
	if deadline and now>deadline and game.started:
		deny("ticket")
	if not town:
		return
	if failures and not finishing:
		progress.text = "저장 연결 재시도 중  ·  확인 전에는 종료하지 마세요"
		progress.show()
	else:
		progress.visible = not finishing and pending_money() and game.online
		progress.text = "공용 지갑 확인 중…"
	if not sending and now>=next_send:
		if queue.is_empty() and now>=heartbeat:
			queue.append({"event":{"kind":"ping"},"last":false,"id":request_id(),"state":null})
		if not queue.is_empty():
			send_head()
