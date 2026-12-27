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
var seeking := -2
var span := Vector3.ZERO
var banner: Label
var chooser: Panel
var state := ""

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
	var strip: Panel = g.panel(335,8,610,35)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner = g.label_at(strip,"",12,6,15)
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chooser = g.panel(265,55,750,610)
	g.label_at(chooser,"싱글 테스트",28,18,25)
	g.label_at(chooser,"새 연습을 고르면 현재 연습은 끝나요. 온라인 마을은 바뀌지 않아요.",29,59,16)
	g.label_at(chooser,"장소 선택   ·   10만 코인",29,104,17,"936044")
	g.label_at(chooser,"차량 연습   ·   두 사람 모두 차 옆에서 시작",386,104,17,"936044")
	var options := [
		[g.Job.VILLAGE,"마을 산책과 의뢰"],[g.Job.MOVE,"소파 한 개 운반"],
		[g.Job.BIG_MOVE,"가구 20개 이사"],[g.Job.TEST_YARD,"굴삭기 · 지게차 시승장"],
		[g.Job.MACHINES,"사다리차 · 특수차 시승장"],[44,"야적장 공동 작업"]
	]
	for i in options.size():
		g.btn(chooser,options[i][1],28,139+i*50,334,g.open_practice.bind(options[i][0]))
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
		g.btn(chooser,item[2],386,139+i*50,336,g.open_practice.bind(item[0],item[1]))
	g.label_at(chooser,"F2로 바꿔도 운전자는 자리에 남아요.",30,466,15)
	g.label_at(chooser,"차량 연습에서는 따라오기가 꺼져 있어요.",30,490,15)
	g.btn(chooser,"계속하기   F5",28,546,694,chooser.hide)
	chooser.hide()
	refresh(g)

func refresh(g):
	banner.text = "싱글  %s  ·  F2 전환   F3 따라오기 %s   F4 운반 %s   F5 장소   %s"%[g.CREW[g.my],"켬" if follow else "끔","켬" if assist else "끔",state]

func key(g,code: int) -> bool:
	if chooser.visible:
		if code in [KEY_ESCAPE,KEY_F5]: chooser.hide()
		return true
	if not g.hand_available(): return false
	match code:
		KEY_F2:
			g.my = 1-g.my
			span = -span
			if g.roster.second: g.roster.second.my = g.my
			g.cam.start_view()
			trail.clear()
		KEY_F3:
			follow = not follow
			trail.clear()
		KEY_F4:
			assist = not assist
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
		detour.clear()
		trail.clear()
		coupled = false
	if g.life.outings.active(p) or g.life.outings.active(leader) or chooser.visible or g.wardrobe.visible() or g.current(p)!=u or u.seat[p] or u.hit[p]>0 or u.pulling.has(true) or u.with_pet(p) or u.playtime.passenger(p) or u.playtime.seated(u,p):
		trail.clear()
		detour.clear()
		return
	var a: Vector3 = u.players[leader].position
	var b: Vector3 = u.players[p].position
	if assist and not u.on_road(p) and not u.on_road(leader) and not u.finished:
		if help_carry(g,u,leader,p,a,b): return
	if seeking!=-2:
		seeking = -2
		detour.clear()
	if coupled: release(g,p)
	if not follow or u.seat[leader] or u.carrying_heavy(p) or u.grabbing[p]>=0 or u.held[p]>=0:
		trail.clear()
		detour.clear()
		return
	if detour.within_reach(u,p,a,b):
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
	if u.moving_job(): width = u.Catalog.DATA[item][2].z*.5
	elif u.field_job(): width = u.site.dims[item].z*.5
	if (b-middle).dot(outward)<flat(target-middle).length()-.1:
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
