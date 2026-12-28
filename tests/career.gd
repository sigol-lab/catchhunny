extends "res://net/cloud.gd"
## One synthetic pair plays each new occupation from the village square.
## Only the address of an isolated local gateway is accepted. The game's
## actual queue sends checkpoints, begins and receipts. Lose one reply
## after its transaction has reached the DB, including on the first day.
const Uniforms = preload("res://home/uniforms.gd")
const Exit = preload("res://tests/homeward.gd")
var problem := ""
var accepted := []
var payments := []
var dropped := {}
var seen_retry := false
var requests := 0
var snapshots := 0
var peak := 0
var revision_at_close := 0
var prior := []
var number := -1

func local_only() -> bool:
	var port := OS.get_environment("CH_QA_PORT")
	return port.is_valid_int() and Service.URL=="http://127.0.0.1:"+port and "--career" in OS.get_cmdline_user_args()

func query(method: String,params: Dictionary) -> Dictionary:
	if method!="commit" or not local_only():
		problem = "not an isolated server"
		return {"error":"network"}
	requests += 1
	var kind: String = params.p_event.get("kind","save")
	var action: int = params.p_event.get("id",-1)
	var state = params.p_state
	if state is Dictionary:
		peak = maxi(peak,JSON.stringify(state).to_utf8_buffer().size())
		if state.get("shifts",{}).has(str(number)) and state.has("visit"): snapshots += 1
	var reply := await super.query(method,params)
	if reply.has("error"):
		problem = str(reply.error)+" during "+kind
		return reply
	if kind=="begin": accepted.append(action)
	if kind in ["job","fuel"]:
		if dropped.is_empty():
			dropped = {"id":params.p_request,"result":reply.duplicate(true)}
			return {"error":"network"}
		if seen_retry or params.p_request!=dropped.id or reply!=dropped.result:
			problem = "changed or extra payment"
		seen_retry = true
		payments.append(action)
	if params.p_close: revision_at_close = int(reply.get("revision",0))
	return reply

func fail(reason: String):
	if problem.is_empty(): problem = reason
	trapped = true
	set_process(false)

func ready_for_work(t,n: int) -> bool:
	var g = t.g
	if not local_only() or g.cloud or not g.solo or not g.book.memory_only or g.link.active: return false
	var saved = JSON.parse_string(FileAccess.get_file_as_string("res://.tests/initial.json"))
	if not saved is Dictionary or not saved.has_all(["wallet","done","edition"]): return false
	if int(saved.edition)!=20 or not saved.done is Array or n in saved.done: return false
	number = n
	g.life.end()
	g.online = false
	g.solo.follow = false
	g.solo.assist = false
	g.album.enabled = false
	g.add_child(self)
	setup(g)
	token = OS.get_environment("CH_QA_TOKEN")
	town = OS.get_environment("CH_QA_TOWN")
	lease = OS.get_environment("CH_QA_LEASE")
	if token.is_empty() or not town or lease.length()!=64: return false
	revision = OS.get_environment("CH_QA_REVISION").to_int()
	heartbeat = Time.get_ticks_msec()+29000
	for j in saved.done: prior.append(int(j))
	confirmed = saved.wallet.rows.size()
	if not g.book.restore(saved.wallet): return false
	g.cloud = self
	g.book.cloud = self
	g.book.path = "res://.tests/unexpected_local_save"
	g.book.memory_only = false
	g.book.calendar = g.calendar
	g.calendar.restore(g.book.data.village_seconds)
	g.configure_work(g.Job.VILLAGE,true)
	if g.shifts.restore_outbound(g): return false
	g.controls_cab.Fuel.restore_unit(g)
	var cab = g.street().rigs[2].controls_cab
	if not cab.tag or absf(cab.fuel-float(g.book.data.get("tanks",{}).get(cab.tag,100.)))>.001: return false
	print("Opening tank ",cab.tag," ",cab.fuel)
	g.start_play()
	if not history(prior) or g.street().ticket>=0: return false
	# Use the actual notebook cards. A previous job opens its preview,
	# whereas a future outfit should still be inaccessible.
	for j in Uniforms.SETS.size():
		var w = g.wardrobe
		if w.visible(): return false
		var view = g.life.journal
		if 50+j not in prior:
			g.life.stylebook.trade(j)
			if w.visible(): return false
			continue
		t.key(KEY_N)
		view.select(12)
		view.offset = 3+j/4
		view.refresh()
		t.key([KEY_1,KEY_2,KEY_3,KEY_4][j%4])
		if not w.visible() or w.booth.mannequin.badge_id!=j or w.draft!=Uniforms.SETS[j]+[0]: return false
		t.key(KEY_ESCAPE)
		if w.visible() or view.visible: return false
	print("Wardrobe ",number," ready ",prior.size()," locked ",15-prior.size()," cash ",g.book.data.cash," seconds ",g.calendar.seconds)
	return true

func history(wanted: Array) -> bool:
	var s = game.book.standings()
	var costs := 0
	for row in game.book.data.rows:
		if row[3]>=0: continue
		if not "주유" in row[2]: return false
		costs -= int(row[3])
	if s.gross-costs!=game.book.data.cash or s.count!=wanted.size() or s.history.size()!=s.count: return false
	if s.level!=int(s.count>=3)+int(s.count>=8)+int(s.count>=15): return false
	for j in wanted:
		if s.history.get(j,0)!=1: return false
	var diary = game.life.diary.journal().f
	if (diary[0]>0)!=(s.count>0) or (diary[7]>0)!=(s.count>=10): return false
	return true

func drain(closing: bool) -> bool:
	var cutoff := Time.get_ticks_msec()+60000
	while (not queue.is_empty() or sending or finishing) and not trapped and not problem and Time.get_ticks_msec()<cutoff:
		# The playthrough uses --fixed-fps. Yield real time here for
		# the HTTP workers and the actual retry interval.
		OS.delay_msec(3)
		await get_tree().process_frame
	if trapped or problem or sending or finishing or not queue.is_empty():
		print("FAIL queue ",problem," remaining ",queue.size()," errors ",failures," confirmed ",confirmed)
		return false
	return (town=="")==closing and not pending_money()

func settle(t) -> bool:
	var g = t.g
	t.switch(0)
	if number>=50:
		if not g.finished or g.job!=number or not g.life.diary.flush(): return false
		if not await drain(false): return false
		if not seen_retry or accepted!=[number] or payments!=[number] or snapshots<1: return false
		if not await Exit.check_trip(g,null,true): return false
		prior.append(number)
	elif number==-2:
		if not await preload("res://tests/career_pump.gd").refuel(t): return false
		if not await drain(false) or not seen_retry or payments.size()!=1 or not accepted.is_empty(): return false
	if not g.calendar.flush(g) or not history(prior): return false
	if not await drain(false) or confirmed!=g.book.data.rows.size(): return false
	var balance: int = g.book.data.cash
	var level: int = g.book.standings().level
	g.life.end()
	finish()
	if not finishing or not await drain(true): return false
	g.book.memory_only = true
	g.cloud = null
	print("Career ",number," closed ",revision_at_close," entries ",confirmed," cash ",balance," level ",level+1," requests ",requests," snapshots ",snapshots," peak ",peak," retry ",seen_retry)
	return not g.link.active and revision_at_close>0
