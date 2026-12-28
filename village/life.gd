extends RefCounted
## Room-scoped, host-authored changes use an ordered stream. The guest can
## request verbs but cannot publish account data, scores or save documents.
const Chapter = preload("res://village/chapter.gd")
const L = preload("res://village/layout.gd")
const D = L.Town
var g
const Notebook = preload("res://village/notebook.gd")
var journal: Notebook
var stories := preload("res://village/stories.gd").new()
var help := preload("res://village/helping.gd").new()
var rigging := preload("res://village/rigging.gd").new()
var outings := preload("res://village/outings.gd").new()
var together := preload("res://village/together.gd").new()
var annex := preload("res://home/annex.gd").new()
var companions := preload("res://village/companions.gd").new()
var preferences := preload("res://village/preferences.gd").new()
var tuning := preload("res://village/tuning.gd").new()
var workshop := preload("res://village/workshop.gd").new()
var roadtrip := preload("res://village/roadtrip.gd").new()
var diary := preload("res://village/diary.gd").new()
var stylebook := preload("res://village/stylebook.gd").new()
var voyage := preload("res://village/voyages.gd").new()
var modules := []
var registry := {}
var focus := -1
var serial := 0
var accepted := -1
var request_id := 0
var last_request := [-1,-1]
var edition := 20
var bound := false
var stage_id := 0
var resting_id := 0
var resting_index := 0
var resting_areas := {}
var notice_line: Label
var notice_time := 0.
var personal_for := -1
var cursor := [Vector2.INF,Vector2.INF]
const Calls = preload("res://village/team_call.gd")
var radio: Calls
var ping_at := [-10.,-10.]
var flags := [null,null]
var pulse := 0.
var update_ui := 0.
var cached_hint := ""
var action_cue: Label
var packed_at := 0
var cache_rows := -1

func setup(game):
	g = game
	register(stories,"letters","이웃의 이야기")
	register(help,"help","길 위의 소식")
	register(rigging,"tools","물리 공구함")
	register(outings,"dates","둘이 놀러 가기")
	register(together,"together","작은 선물")
	register(annex,"annex","별채 설계도")
	register(companions,"pets","반려동물")
	register(preferences,"view","화면과 물리 효과")
	register(workshop,"shop","중고차와 정비")
	register(tuning,"tune","내 차 꾸미기")
	register(roadtrip,"fair","계절 여행")
	register(diary,"diary","둘이 쓴 일기")
	register(stylebook,"looks","코디 보관함")
	register(voyage,"isle","달조개섬")
	notice_line = banner(65,"263a3bf5","fff6cc")
	action_cue = banner(540,"173635dc","fff9e0")
	journal = Notebook.new()
	journal.setup(g)
	radio = Calls.new()
	radio.setup(g)

func register(feature,id: String,name: String):
	feature.setup(g,id,name)
	modules.append(feature)
	registry[id] = feature

func banner(y: int,fill: String,ink: String) -> Label:
	var n: Label = g.label_at(g.ui,"",0,y,16,ink)
	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(15)
	style.set_content_margin_all(10)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.bg_color = Color(fill)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.add_theme_stylebox_override("normal",style)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.hide()
	return n

func present(node: Label,msg: String):
	if "{수첩}" in msg: msg = msg.replace("{수첩}",g.binds.label("notebook"))
	if node.text!=msg:
		node.text = msg
		node.reset_size()
		node.position.x = roundf(640.-node.size.x*.5)
	node.show()

func notice(p: int,note: String,personal:=false):
	if g.solo or p==g.my:
		if is_instance_valid(notice_line):
			personal_for = p if personal and g.solo else -1
			present(notice_line,note)
			notice_time = 3.4
	elif g.my==0 and g.online:
		send("note",{"text":note.left(100)})

func broadcast(text: String):
	notice(0,text)
	if not g.solo: notice(1,text)

func start():
	if not g: return
	if not bound:
		bound = true
		accepted = -1
		cache_rows = -1
		for item in modules: item.begin()
	# The guest process may be brand new after reconnecting with the same code.
	last_request.fill(-1)
	request_id = 0
	if g.my==0: full()

func disconnect_peer():
	if not g or not bound: return
	for item in modules: item.peer_left(1)
	if is_instance_valid(radio): radio.reset()
	cursor[1] = Vector2.INF
	ping_at[1] = -20.

func end():
	if not g: return
	for item in modules: item.stop()
	if is_instance_valid(journal): journal.close()
	clear_land()
	drop_resting_areas()
	if is_instance_valid(radio): radio.reset()
	cursor.fill(Vector2.INF)
	ping_at.fill(-10.)
	if is_instance_valid(notice_line):
		notice_line.hide()
		action_cue.hide()
	notice_time = 0.
	bound = false
	edition = 20
	serial = 0
	accepted = -1
	request_id = 0
	last_request.fill(-1)

# Only the exact disabled street kept by rest_at_home can resume its
# venues. The nodes stay under that street, outside the physics space.
# Detach every live chapter reference so no outdoor simulation runs inside.
func park_venues():
	var town = g.visit.resting_town
	if not is_instance_valid(town) or town.get_instance_id()!=stage_id: return
	drop_resting_areas()
	resting_id = stage_id
	resting_index = g.village.index.get_instance_id()
	outings.bowling.clear()
	workshop.bay.close()
	voyage.day.stop()
	for item in [outings,workshop,roadtrip,voyage]:
		if not is_instance_valid(item.area): continue
		resting_areas[item.code] = item.area
		item.area = null

func drop_resting_areas():
	for node in resting_areas.values():
		if is_instance_valid(node): node.queue_free()
	resting_areas.clear()
	resting_id = 0
	resting_index = 0

func clear_land():
	# A parked street can still be in the tree while everyone is indoors.
	# Invalidate the chapter roots immediately, including between physics
	# steps in one frame. Keep account, inventory and household logic alive.
	for item in modules:
		if is_instance_valid(item.area): item.area.queue_free()
		item.area = null
	for n in flags:
		if is_instance_valid(n): n.queue_free()
	flags.fill(null)
	stage_id = 0

func mount():
	var s = g.street()
	if not is_instance_valid(s) or not s.is_inside_tree() or not s.scenery.is_inside_tree():
		if stage_id:
			if g.solo or g.my==0:
				for p in 2: outings.leave(p)
				if help.moving!=[-1,-1]:
					help.moving.fill(-1)
					help.send()
			if g.job==g.Job.HOME: park_venues()
			clear_land()
		return
	if stage_id==s.get_instance_id(): return
	clear_land()
	stage_id = s.get_instance_id()
	# Visit.before already checked the town revision, fleet and paints.
	# Also require the original spatial index and room. Story fronts and
	# live events must be rebuilt from the current ledger on each return.
	var resume: bool = resting_id==stage_id and resting_index==g.village.index.get_instance_id()
	for item in modules:
		var node = resting_areas.get(item.code) if resume else null
		if is_instance_valid(node) and not node.is_queued_for_deletion() and node.get_parent()==s.scenery:
			resting_areas.erase(item.code)
			item.area = node
			if item==outings:
				outings.layout_timer = 0.
				outings.refresh_camp()
			elif item==roadtrip:
				roadtrip.streaming = 0.
			elif item==voyage:
				voyage.resume()
		elif resume and item==stories:
			stories.reopen(s)
		else:
			item.mount(s)
	drop_resting_areas()
	for p in 2: display_ping(p)

func tick(dt: float):
	if not g or not g.online or not g.started: return
	if not bound: start()
	pulse += dt
	mount()
	if cache_rows!=g.book.data.rows.size():
		cache_rows = g.book.data.rows.size()
		stories.refresh()
	for item in modules: item.advance(dt)
	for p in 2:
		if is_instance_valid(flags[p]):
			if pulse-ping_at[p]>16.:
				flags[p].queue_free()
				flags[p] = null
			else:
				flags[p].position.y = flags[p].get_meta("y")+sin(pulse*3.4)*.15

func hud(dt: float):
	if not g: return
	if g.online and g.hud.visible and not g.album.busy:
		preferences.sample_frame(dt)
	radio.tick(dt)
	journal.step(dt)
	if personal_for>=0 and personal_for!=g.my: notice_time = 0.
	notice_time -= dt
	notice_line.visible = notice_time>0. and g.online and g.hud.visible and not g.ledger.visible and not g.album.screen.visible and not journal.visible and not g.wardrobe.visible() and not (g.motor_desk and g.motor_desk.menu and g.motor_desk.menu.visible)
	if not g.online or not g.hand_available() or g.minimap.enlarged:
		action_cue.hide()
		return
	update_ui -= dt
	if update_ui<=0.:
		update_ui = .11
		cached_hint = rigging.cue(g.my)
		for item in modules:
			if not cached_hint.is_empty(): break
			if item!=rigging: cached_hint = item.cue(g.my)
	if cached_hint.is_empty():
		action_cue.hide()
	else:
		present(action_cue,cached_hint)
		action_cue.position.y = 537 if not g.compact else 589

# Small stable numbers only. The user's private login, photos and full book
# never ride with a town snapshot.
func state() -> Dictionary:
	return g.book.data.get("life",{})

func snapshot() -> Dictionary:
	return {"edition":edition,"life":state(),"pings":ping_rows()}

func commit(p: int,data: Dictionary,event: Dictionary={},title: String="",coins:=0,register_car:=-1) -> bool:
	if (not g.solo and g.my!=0) or not g.online or not g.book.writable: return false
	if edition<13:
		notice(p,"이 기능은 새 마을 서버에서 이용할 수 있어요.")
		return false
	if coins<0 and g.book.data.cash< -coins:
		notice(p,"공용 코인이 부족해요.")
		return false
	var next: Dictionary = g.book.data.duplicate()
	data.rev = int(state().get("rev",0))+1
	next.life = data
	if register_car>=0:
		var fleet = preload("res://village/fleet.gd")
		if not fleet.legal(register_car) or event.get("kind")!="register": return false
		var garage: Array = next.get("garage",fleet.INITIAL).duplicate()
		if int(garage[0])&(1<<register_car): return false
		garage[0] = int(garage[0])|(1<<register_car)
		next.garage = garage
	if coins!=0:
		next.cash += coins
		next.rows = next.rows.duplicate()
		next.rows.push_front([Time.get_datetime_string_from_system(false,true),p,title,coins,next.cash])
	if not g.book.save(next,event):
		notice(p,"저장할 수 없어요. 잠시 뒤 다시 시도하세요.")
		return false
	if register_car>=0 and g.street(): g.street().purchases = next.garage[0]
	if coins!=0: g.sync_book(1)
	send("state",snapshot())
	return true

func send(id: String,info: Dictionary):
	if not g or g.solo or g.my!=0 or not g.online: return
	serial += 1
	var b := JSON.stringify({"type":"life","k":id,"n":serial,"data":info}).to_utf8_buffer()
	if b.size()>96000:
		push_error("Oversized shared town section "+id)
		return
	packed_at += b.size()
	g.link.send("W",b)

func full():
	if g.solo or not g.online or g.my!=0: return
	send("state",snapshot())
	for item in modules:
		var d: Dictionary = item.pack()
		if not d.is_empty(): send(item.code,d)

func receive(d: Dictionary):
	if not g or g.my!=1 or not g.online or not Chapter.number(d.get("n"),0,2147483647) or d.n<=accepted: return
	if not d.get("k") is String or not d.get("data") is Dictionary: return
	var a: Dictionary = d.data
	match d.k:
		"state":
			if not Chapter.number(a.get("edition"),0,100) or not a.get("life") is Dictionary: return
			if not valid(a.life): return
			edition = int(a.edition)
			restore_numbers(a.life)
			g.book.data.life = a.life
			read_pings(a.get("pings"))
		"pin": read_pings(a.get("pings"))
		"call":
			if is_instance_valid(radio): radio.receive(a.get("rows"))
		"note":
			if a.get("text") is String and a.text.length()<=100: notice(1,a.text)
		_:
			if not registry.has(d.k): return
			registry[d.k].read(a)
	accepted = int(d.n)

# JSON.parse_string restores every number as a float. The persistence
# contract for the notebook uses canonical integer counters and grid
# coordinates, including nested inventory rows. Keep the decimal parts of
# the external clock, tank and physics packets untouched.
static func restore_numbers(doc,depth:=0):
	if depth>12: return
	for k in (doc.keys() if doc is Dictionary else range(doc.size())):
		var a = doc[k]
		if a is float:
			if absf(a)<=9007199254740991. and a==int(a): doc[k] = int(a)
		elif a is Dictionary or a is Array: restore_numbers(a,depth+1)

static func valid(v: Variant) -> bool:
	if not v is Dictionary: return false
	if not Chapter.number(v.get("rev",0),0,2147483647): return false
	if not Chapter.number(v.get("seen",0),0,7) or not Chapter.number(v.get("last",-1),-1,2147483647): return false
	if not Chapter.number(v.get("travel",0),0,2097151): return false
	if v.has("isle") and not preload("res://home/beach_plan.gd").valid(v.isle): return false
	if v.has("diary") and not preload("res://village/diary.gd").valid(v.diary): return false
	if not preload("res://village/datebook.gd").clean(v): return false
	if v.has("house") and not preload("res://home/blueprint.gd").clean(v.house): return false
	if v.has("market") and not preload("res://village/motor_book.gd").clean(v.market): return false
	if not Chapter.number(v.get("tune_v",0),0,9999999): return false
	if v.has("trims") and not preload("res://village/motor_book.gd").valid_trim(v.trims): return false
	if v.has("pets") and not preload("res://village/family_pet.gd").clean(v.pets): return false
	if v.has("aids") and not Chapter.ints(v.aids,10,0,99999999): return false
	return true

func ask(body: String):
	if not g.online or body.is_empty(): return
	request_id += 1
	var key := "life/%d/%s"%[request_id,body]
	if key.length()<=126: g.request(key)

func command(p: int,key: String):
	if not bound or not g.online or key.length()>126: return
	var a := key.split("/")
	if a.size()<4 or a.size()>20 or not a[1].is_valid_int(): return
	var seq := int(a[1])
	if seq<=last_request[p] or seq>2147483647: return
	last_request[p] = seq
	if a[2]=="call":
		if is_instance_valid(radio): radio.command(p,a)
		return
	if a[2]=="pin":
		if a[3]=="point" and a.size()==6 and a[4].is_valid_int() and a[5].is_valid_int():
			var dest := Vector2(int(a[4]),int(a[5]))*.25
			if dest.distance_to(stories.here(p))<140.: ping(p,dest)
		elif a[3]=="route" and a.size()==6 and a[4].is_valid_int() and a[5].is_valid_int():
			ping(p,Vector2(int(a[4]),int(a[5]))*.25)
		return
	if outings.active(p) and a[2] not in ["dates","together"]: return
	if registry.has(a[2]): registry[a[2]].act(p,a.slice(3))

func intercept(key: String) -> bool:
	if not bound: return false
	for item in ([rigging] if rigging.armed(g.my) else modules):
		var token: String = item.local_action(g.my,key)
		if not token.is_empty():
			ask(item.code+"/"+token)
			return true
	return false

func point_at(mouse: Vector2,route: bool):
	if not g.street(): return
	var dest: Vector2
	var town = g.current(g.my).street()
	if not town: return
	if route and town.goal.is_finite():
		dest = town.flat(town.goal)
	else:
		var cam: Camera3D = g.cam
		var pos := cam.project_ray_origin(mouse)
		var ray := cam.project_ray_normal(mouse)
		if ray.y>=-.025:
			dest = stories.here(g.my)
		else:
			var at: Vector3 = pos+ray*clampf((g.current(g.my).players[g.my].global_position.y-pos.y)/ray.y,0.,115.)
			dest = town.flat(g.current(g.my).to_local(at)+town.datum)
		route = false
	if dest.is_finite():
		ask("pin/%s/%d/%d"%["route" if route else "point",roundi(dest.x*4),roundi(dest.y*4)])

func ping(p: int,at: Vector2,announce:=true):
	if not bounded(at) or pulse-ping_at[p]<.45: return
	cursor[p] = at
	ping_at[p] = pulse
	display_ping(p)
	send("pin",{"pings":ping_rows()})
	if not announce: return
	notice(p,"여기에 표시했어요.  ·  수첩에서 경로를 공유할 수 있어요.")
	if not g.solo: notice(1-p,g.CREW[p]+"의 표시  ·  수첩에서 길 찾기")

static func bounded(at: Vector2) -> bool:
	return at.is_finite() and absf(at.x)<D.LIMIT.x and absf(at.y)<D.LIMIT.y

func ping_rows() -> Array:
	var pins := []
	for p in 2:
		pins.append([roundi(cursor[p].x*4),roundi(cursor[p].y*4)] if bounded(cursor[p]) else [])
	return pins

func read_pings(rows):
	if not rows is Array or rows.size()!=2: return
	for p in 2:
		if not Chapter.ints(rows[p],2,-10000,10000): continue
		var dest := Vector2(rows[p][0],rows[p][1])*.25
		if not bounded(dest) or dest==cursor[p]: continue
		cursor[p] = dest
		ping_at[p] = pulse
		display_ping(p)

func display_ping(p: int):
	if is_instance_valid(flags[p]): flags[p].queue_free()
	if not stage_id or not bounded(cursor[p]) or pulse-ping_at[p]>16.: return
	var s = g.street()
	if not is_instance_valid(s) or s.get_instance_id()!=stage_id: return
	var y: float = L.B.level(cursor[p])+2.6 if not L.B.inner(cursor[p]) else 2.6
	var tip = s.group(Chapter.point(cursor[p],y),s.scenery)
	s.box(tip,Vector3.ZERO,Vector3(.53,.53,.16),g.COATS[p]).rotation.z = PI*.25
	s.orb(tip,Vector3(0,.06,.08),Vector3(.18,.18,.15),g.MILK)
	var marker = s.sign_at(tip,Vector3.UP*.64,"여기!",g.COATS[p],.009)
	marker.visibility_range_end = 118
	for detail in tip.get_children():
		if detail is VisualInstance3D: preload("res://village/viewfinder.gd").guide(detail)
	tip.set_meta("y",y)
	flags[p] = tip
