extends RefCounted
# The selected player owns the camera, never the network role.
const Layout = preload("res://net/practice.gd")
var follow := true
var assist := true
var trail: Array[Vector3] = []
var detour := preload("res://net/follow_route.gd").new()
var last_room := 0
var last_job := -1
var coupled := false
var street_help := preload("res://net/haul_assist.gd").new()
var seeking := -2
var span := Vector3.ZERO
var banner: Label
var banner_until := 0.
var strip: Panel
var shown_mode := -1
var shown_hint := ""
var chooser: Panel
var trades: Panel
var state := ""
var post := Vector3.INF
var post_ring: MeshInstance3D
var post_job := -1
var post_room := 0

func setup(g):
	g.book.memory_only = true
	g.book.data.cash = 100000
	g.book.calendar = g.calendar
	g.started = true
	g.online = true # Enables shared-room gameplay, without opening a link.
	g.quality = "싱글 · 임시"
	if Layout.setup(g): follow = false
	g.outfits.practice(g)
	g.decorate()
	g.enter()
	g.refresh_book()
	strip = g.panel(335,8,610,35)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner = g.label_at(strip,"",12,6,15)
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var backdrop := ColorRect.new()
	backdrop.color = Color("30273557")
	backdrop.size = Vector2(1280,720)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.ui.add_child(backdrop)
	chooser = g.panel(265,55,750,610)
	chooser.visibility_changed.connect(func(): backdrop.visible = chooser.visible)
	g.foyer.sheet(chooser)
	g.foyer.emblem(chooser,1,28,97,31)
	g.foyer.emblem(chooser,2,386,97,31)
	brand(chooser)
	g.label_at(chooser,"싱글 연습장",28,18,25)
	g.label_at(chooser,"새 연습을 고르면 현재 연습은 끝나요. 온라인 마을은 바뀌지 않아요.",29,59,16)
	g.label_at(chooser,"장소 선택   ·   10만 코인",69,103,17,"936044")
	g.label_at(chooser,"차량 연습   ·   둘이 차 옆에서 시작",427,103,17,"936044")
	var options := [
		[g.Job.VILLAGE,"마을 산책과 의뢰"],[g.Job.MOVE,"소파 한 개 운반"],
		[g.Job.BIG_MOVE,"가구 이사 · 12개"],[g.Job.TEST_YARD,"굴삭기 · 지게차 시승장"],
		[g.Job.MACHINES,"사다리차 · 특수차 시승장"],[44,"야적장 공동 작업"]
	]
	for i in options.size():
		paint(g,g.btn(chooser,options[i][1],28,139+i*50,334,g.open_practice.bind(options[i][0])),3)
	var layouts := [
		[g.Job.TEST_YARD,Layout.FORK,"지게차로 경차 들어 올리기"],
		[g.Job.TEST_YARD,Layout.SWING,"굴삭기로 경차 밀기"],
		[g.Job.VILLAGE,Layout.TRANSFER,"크레인으로 덤프트럭에 싣기"],
		[g.Job.TEST_YARD,Layout.WINCH,"윈치로 다른 차 견인하기"],
		[g.Job.VILLAGE,Layout.CREST,"남쪽 산길에서 언덕 넘기"],
		[g.Job.VILLAGE,Layout.FREIGHT,"픽업 짐 묶기와 하역"],
		[g.Job.TEST_YARD,Layout.ROLL,"굴삭기로 짐 실은 카트 뒤집기"],
		[g.Job.VILLAGE,Layout.GATE,"차를 들고 현장 통과하기"]
	]
	for i in layouts.size():
		var item = layouts[i]
		paint(g,g.btn(chooser,item[2],386,139+i*50,336,g.open_practice.bind(item[0],item[1])),1)
	paint(g,g.btn(chooser,"새 직업 15곳 연습하기",28,442,334,show_trades.bind(g)),2)
	g.label_at(chooser,"F2로 바꿔도 운전자는 자리에 남아요.",30,494,14)
	g.label_at(chooser,"차량 연습에서는 따라오기가 꺼져 있어요.",30,516,14)
	paint(g,g.btn(chooser,"계속하기   F5",28,546,694,chooser.hide),0)
	chooser.hide()
	refresh(g)

func paint(g,b: Button,kind: int,h:=45):
	g.foyer.action(b,kind,h)
	b.focus_mode = Control.FOCUS_NONE

func brand(parent: Panel):
	if DisplayServer.get_name()=="headless": return
	var logo := TextureRect.new()
	logo.texture = preload("res://village/lettering.gd").title()
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.size = Vector2(142,38)
	logo.position = Vector2(582,13)
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(logo)

func show_trades(g):
	const Jobs = preload("res://jobs/manifest.gd")
	if not trades:
		trades = g.panel(0,0,750,610)
		trades.reparent(chooser,false)
		g.foyer.sheet(trades)
		brand(trades)
		trades.mouse_filter = Control.MOUSE_FILTER_STOP
		g.label_at(trades,"새 직업 연습장",28,18,25)
		g.label_at(trades,"현장부터 시작해요. 선택하면 지금 연습이 끝나고 10만 코인으로 새로 시작해요.",29,56,16)
		g.label_at(trades,"기본 보수와 S등급 기준 시간   ·   시간이 지나도 계속할 수 있어요.",29,89,15,"936044")
		var i := 0
		for id in Jobs.NEW_TRADES:
			var caption := "%s\n%d코인  ·  %s"%[Jobs.TITLE[id],Jobs.REWARD[id],Jobs.time_text(Jobs.target_seconds(id))]
			var choice: Button = g.btn(trades,caption,28+234*(i%3),126+80*(i/3),226,g.open_practice.bind(id))
			paint(g,choice,3 if i%2==0 else 1,69)
			choice.set_meta("practice_trade",id)
			i += 1
		paint(g,g.btn(trades,"장소 선택으로   Esc",28,546,694,back_to_places),0)
	for child in chooser.get_children(): child.visible = child==trades

func back_to_places():
	if trades and trades.visible:
		for child in chooser.get_children(): child.visible = child!=trades

func refresh(g):
	strip.visible = g.hand_available() and not (g.minimap.enlarged or g.life.studio.editor.open or g.life.annex.editor.open or g.life.voyage.editor.open)
	if not strip.visible: return
	var hint := state
	var room = g.current(g.my)
	if hint.is_empty() and room.field_job() and room.job!=room.Job.VILLAGE and not room.finished and not room.on_road(g.my) and not room.seat.has(true):
		hint = "Shift+F3 자리 맡기기"
	# Leave space for both response buttons. The call panel and this
	# strip are siblings, and F2 may change who sees the call in one tick.
	var pending: bool = is_instance_valid(g.life.radio) and is_instance_valid(g.life.radio.card) and g.life.radio.card.visible
	var mode: int = g.my+int(follow)*2+int(assist)*4+int(pending)*8
	if shown_mode==mode and shown_hint==hint:
		if g.compact and hint=="" and g.life.pulse>banner_until: strip.hide()
		return
	banner_until = g.life.pulse+7.
	shown_mode = mode
	shown_hint = hint
	# Size only on a text or layout change. Keep the space to the left of
	# the day badge available for F8 even if the FPS display is off.
	var left: float = g.life.radio.card.get_global_rect().end.x+16. if pending else 16.
	var right: float = g.day_badge.get_global_rect().position.x-122.
	var text: String = "%s · F2 전환  F3 동행 %s  F4 운반 %s  F5 장소"%[g.CREW[g.my],"켬" if follow else "끔","켬" if assist else "끔"]
	if not pending: text = "싱글  "+text
	if not hint.is_empty(): text += "   "+hint
	var px := 15
	while px>12 and g.font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x+24.>right-left:
		px -= 1
	banner.add_theme_font_size_override("font_size",px)
	banner.text = text
	banner.reset_size()
	strip.size.x = ceilf(banner.get_minimum_size().x)+24.
	strip.position.x = clampf(roundf(640.-strip.size.x*.5),left,maxf(left,right-strip.size.x))

# In a practice worksite, the leader can stand on a real pedal and
# ask the partner to take their place. Only motion goes into gameplay.
# No writes to positions, switches, counters, network data or save state.
func clear_post():
	post = Vector3.INF
	if is_instance_valid(post_ring):
		post_ring.queue_free()
	post_ring = null

func available(g,u) -> bool:
	if not u.field_job() or u.finished or u.seat.has(true) or g.current(0)!=u or g.current(1)!=u: return false
	if u.on_road(0) or u.on_road(1) or not u.site: return false
	for p in 2:
		if u.holding_work(p) or u.with_pet(p) or u.playtime.passenger(p) or u.playtime.seated(u,p) or g.life.outings.active(p): return false
	return not u.pulling.has(true)

func mark_post(g):
	var u = g.current(g.my)
	if not available(g,u) or u.hit[g.my]>0: return
	var at: Vector3 = u.players[g.my].position
	if absf(at.y-u.floor_at(at))>.46: return
	clear_post()
	follow = false
	post = at
	post_room = u.get_instance_id()
	post_job = u.job
	var torus := TorusMesh.new()
	torus.outer_radius = .55
	torus.inner_radius = .49
	torus.rings = 36
	torus.ring_segments = 6
	var color := StandardMaterial3D.new()
	color.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	color.albedo_color = Color(g.COATS[1-g.my]).lightened(.25)
	torus.material = color
	post_ring = MeshInstance3D.new()
	post_ring.mesh = torus
	post_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	u.add_child(post_ring)
	post_ring.position = at+Vector3.UP*.115

func to_post(g,u,p: int,b: Vector3):
	var gap := flat(post-b).length()
	if gap<.115 and absf(post.y-b.y)<.64:
		state = "자리 지키는 중"
		if detour.active() or detour.wait or detour.unreachable: detour.clear()
		return
	var next := detour.next(u,p,b,post,post)
	if detour.unreachable:
		state = "길이 막혔어요"
		return
	state = "표시로 이동"
	g.sprinting[p] = gap>3.5 and not detour.active()
	walk_to(g,p,next,.035)

func key(g,code: int,shift:=false) -> bool:
	if chooser.visible:
		if code==KEY_ESCAPE and trades and trades.visible:
			back_to_places()
		elif code in [KEY_ESCAPE,KEY_F5]:
			chooser.hide()
			back_to_places()
		return true
	if not g.hand_available(): return false
	match code:
		KEY_F2:
			clear_post()
			g.my = 1-g.my
			span = -span
			if g.roster.second: g.roster.second.my = g.my
			g.cam.start_view()
			trail.clear()
		KEY_F3:
			if shift:
				mark_post(g)
			else:
				clear_post()
				follow = not follow
			trail.clear()
		KEY_F4:
			assist = not assist
			if not assist: street_help.release(g.life.haul,1-g.my)
			if not assist and coupled: release(g,1-g.my)
		KEY_F5:
			g.cam.release_cursor()
			chooser.show()
		_: return false
	detour.clear()
	g.mouse_hand = false
	g.key_hand = false
	g.dashboard.end()
	for i in 2:
		g.motion[i] = Vector2.ZERO
		g.sprinting[i] = false
		g.acting[i] = false
	refresh(g)
	return true

func release(g,p: int):
	var u = g.current(p)
	if u.job==u.Job.MOVE and u.carried[p]:
		g.decide(p,"grab")
	elif u.moving_job() and u.grabbing[p]>=0:
		u.unhold(p)
	elif u.field_job() and u.site.hand[p]>=0:
		u.site.release(p,false)
	coupled = false

func flat(v: Vector3) -> Vector2:
	return Vector2(v.x,v.z)

func walk_to(g,p: int,goal: Vector3,stop: float):
	var v := flat(goal-g.current(p).players[p].position)
	if v.length()>stop:
		g.motion[p] = (v*4.).limit_length()

# When the player turns back, the helper may be standing right across
# their path. Follow only with ordinary movement. Avoid a blind sidestep
# into a box, a parked car or down the lip of the raised floor.
func give_way(g,u,leader: int,p: int,a: Vector3,b: Vector3):
	var input0: Vector2 = g.motion[leader]
	if input0.length_squared()<.019 or absf(a.y-b.y)>.49: return
	var axis := input0.normalized()
	var gap := flat(b-a)
	var ahead := gap.dot(axis)
	if ahead<.074: return
	var side := axis.orthogonal()
	var across := gap.dot(side)
	if absf(across)>.87: return
	if across<-.015 or absf(across)<=.015 and p==0: side = -side
	var actor: CharacterBody3D = u.players[p]
	var y0: float = u.floor_at(b)
	var pose := actor.global_transform.translated(Vector3.UP*.078)
	for n in 3:
		var dir: Vector2 = side if not n else (-side if n==1 else axis)
		var sweep := Vector3(dir.x,0.,dir.y)*(.63 if n==2 else .84)
		if absf(u.floor_at(b+sweep)-y0)>.38: continue
		if actor.test_move(pose,sweep): continue
		g.motion[p] = dir
		return

func update(g,leader: int):
	var p := 1-leader
	var u = g.current(leader)
	g.motion[p] = Vector2.ZERO
	g.acting[p] = false
	g.sprinting[p] = false
	state = ""
	if last_room!=u.get_instance_id() or last_job!=u.job:
		last_room = u.get_instance_id()
		last_job = u.job
		street_help.reset()
		detour.clear()
		trail.clear()
		coupled = false
	if post.is_finite() and (post_room!=u.get_instance_id() or post_job!=u.job or not is_instance_valid(post_ring) or not available(g,u)):
		clear_post()
		detour.clear()
	if g.life.outings.active(p) or g.life.outings.active(leader) or chooser.visible or g.wardrobe.visible() or g.current(p)!=u or u.seat[p] or u.hit[p]>0 or u.pulling.has(true) or u.with_pet(p) or u.playtime.passenger(p) or u.playtime.seated(u,p):
		trail.clear()
		detour.clear()
		return
	var a: Vector3 = u.players[leader].position
	var b: Vector3 = u.players[p].position
	if assist and g.life.extended and (street_help.paired>=0 or g.life.haul.grip[leader]>=0):
		if street_help.update(self,g,u,leader,p,a,b): return
	if assist and not u.on_road(p) and not u.on_road(leader) and not u.finished:
		if help_carry(g,u,leader,p,a,b): return
	if seeking!=-2:
		seeking = -2
		detour.clear()
	if coupled: release(g,p)
	if post.is_finite():
		to_post(g,u,p,b)
		return
	if not follow or u.seat[leader] or u.carrying_heavy(p) or u.grabbing[p]>=0 or u.held[p]>=0:
		trail.clear()
		detour.clear()
		return
	if detour.within_reach(u,p,a,b):
		give_way(g,u,leader,p,a,b)
		trail.clear()
		if detour.active() or detour.wait or detour.unreachable: detour.clear()
		return
	if trail.is_empty() or flat(trail.back()-a).length()>.55: trail.append(a)
	while trail.size()>1 and (flat(trail.front()-b).length()<.66 or trail.size()>120): trail.pop_front()
	var dest := detour.next(u,p,b,trail.front(),a)
	if detour.clear_trail: trail.clear()
	if detour.active():
		state = "우회 중"
	elif detour.unreachable:
		state = "길이 막혔어요"
		return
	g.sprinting[p] = flat(a-b).length()>3.5 and not detour.active()
	walk_to(g,p,dest,.035 if detour.active() else .26)

func help_carry(g,u,l: int,p: int,a: Vector3,b: Vector3) -> bool:
	var target: Vector3
	var middle: Vector3
	var together := false
	var can_grab := true
	var item := -1
	if u.job==u.Job.MOVE and u.carried[l]:
		middle = u.sofa.position
		target = u.handle_at(-u.carried[l])
		together = u.carried[p]!=0
	elif u.moving_job() and u.grabbing[l]>=0 and u.Catalog.heavy(u.grabbing[l]):
		item = u.grabbing[l]
		if u.grabbing[p]>=0 and u.grabbing[p]!=item: return false
		middle = u.loads[item].position
		target = u.grip_world(item,-u.grip_side[l])
		together = u.grabbing[p]==item
		if not together: can_grab = u.grip_cooldown[p]<=0 and flat(target-b).length()<1.3 and u.nearest(p)==item
	elif u.field_job() and u.site.hand[l]>=0 and u.site.heavy(u.site.hand[l]):
		var s = u.site
		item = s.hand[l]
		if s.hand[p]>=0 and s.hand[p]!=item: return false
		middle = s.goods[item].position
		target = s.grab_point(item,-s.grip_side[l])
		together = s.hand[p]==item
		if not together: can_grab = s.cooldown[p]<=0 and flat(target-b).length()<1.3 and s.nearest(p)==item
	else:
		return false
	trail.clear()
	var axis := flat(target-middle).normalized()
	var outward := Vector3(axis.x,0,axis.y)
	var goal := target+outward*.72
	if together:
		if seeking!=-2:
			seeking = -2
			detour.clear()
		if not coupled:
			# A fixed two-person stance avoids steering into the trailing handle.
			span = outward*(flat(target-middle).length()+.76)*2.
		coupled = true
		state = "함께 운반"
		g.sprinting[p] = g.sprinting[l]
		if u.moving_job() and u.raised[l]!=u.raised[p]: g.decide(p,"ride")
		var correction := (flat(a+span-b)*2.5).limit_length(.85)
		g.motion[l] = g.motion[l].limit_length(.87)
		g.motion[p] = (g.motion[l]+correction).limit_length()
		return true
	coupled = false
	if seeking!=item:
		seeking = item
		detour.clear()
	state = "합류 중"
	if can_grab and flat(goal-b).length()<.46 and flat(b-middle).dot(axis)>0 and u.in_reach(b,target):
		g.decide(p,"grab")
		return true
	var handle_goal := goal
	# Approach around the side when the load lies between the two players.
	var side := Vector3(-axis.y,0,axis.x)
	var lateral := (b-middle).dot(side)
	var width := .65
	var end_plane := flat(target-middle).length()-.1
	if u.moving_job(): width = u.Catalog.DATA[item][2].z*.5
	elif u.field_job():
		width = u.site.dims[item].z*.5
		# A grip is inside the box. A capsule that turns inward at that
		# point wedges against the corner of a broad, moving load. Let
		# the feet clear the end plus their radius before turning.
		end_plane = minf(flat(target-middle).length()+.59,u.site.dims[item].x*.5+.47)
	if (b-middle).dot(outward)<end_plane:
		goal += side*(width+.68)*(1 if lateral>=0 else -1)
		if absf(lateral)<width+.45:
			goal -= outward*(goal-b).dot(outward)
	var waypoint := detour.next(u,p,b,goal,handle_goal)
	if detour.active():
		state = "손잡이로 우회 중"
	elif detour.unreachable:
		state = "손잡이 쪽이 막혔어요"
		return true
	walk_to(g,p,waypoint,.035 if detour.active() else .12)
	return true
