extends "res://village/chapter.gd"
## Recover progress from the real ledger (including jobs finished in 1.2).
## A new order need not be completed twice if a partner worked ahead.
const D = preload("res://village/directory.gd")
const Jobs = preload("res://jobs/manifest.gd")
const Resident = preload("res://village/resident.gd")
const Plot = preload("res://village/layout.gd")
const TASKS := [[15,36,9,19],[24,34,32,45],[29,8,13,47]]
const NAMES := ["아빠의 간판","물빛 야시장","다시 달리는 목장 버스"]
const DOORS := ["콩이네 노을식당","파도와 조개의 야시장","은방울 정류장"]
const WHERE := [Vector2(178,74),Vector2(80,122),Vector2(-181,-117)]
const GREET := [
	["아빠가 직접 쓴 간판은 꼭 살리고 싶어. 식당을 비우는 날이야.","콩이의 간판도 의자와 함께 고칠게. 글씨는 남겨 줘.","해변 식당에도 이 창틀이 어울리겠지? 여관을 먼저 열자.","콩이네에 놓을 식탁도 이렇게 맞춰 보자. 첫 손님은 너희래!"],
	["물속에 잠긴 야시장 간판을 본 것 같아. 반짝이는 거 보여?","조개가 간판을 찾았대. 물건을 실어 나를 배가 필요해.","관람차에 불이 들어오면 멀리서도 포구가 보일 거야.","시장으로 가는 골목이 어둡지? 오늘은 별을 달아 보자."],
	["목장에 버스가 다니려면 송아지가 도로로 못 나오게 해야 해.","오래 세워 둔 차들부터 살리자. 버스 기사님도 기다리고 있어.","버스가 지날 길을 비울 수 있게 해안도로에 남은 차를 부탁해.","마지막 고비야. 난간만 세우면 목장 버스가 다시 다닐 수 있어."]]
const HOSTS := [7,17,14]
const INK := ["bb5a36","2c7871","466888"]
var progress := [0,0,0]
var destination := WHERE.duplicate()
var sites := [null,null,null]
var extras := []
var render_keys := [-1,-1,-1]
var age := 0.
var next_rebuild := 0.
var dinner := [0.,0.,0.]
var audience := [-1,-1]
var invite_time := [0.,0.]

func begin():
	progress.fill(0)
	dinner.fill(0.)
	audience.fill(-1)
	refresh()

func peer_left(p: int):
	audience[p] = -1
	invite_time[p] = 0.

func refresh():
	var completed: Dictionary = game.book.standings().history
	for i in TASKS.size():
		var old: int = progress[i]
		var step := 0
		while step<4 and completed.has(TASKS[i][step]): step += 1
		progress[i] = step
		if old>0 and old<step and game.life.bound:
			game.life.notice(game.my,"새 소식  ·  "+NAMES[i]+"   "+str(step)+" / 4")

func finish_count() -> int:
	return int(game.life.state().get("seen",0))

func arrived(idx: int) -> bool:
	return (finish_count()&(1<<idx))!=0

func place_ok(p: Vector2) -> bool:
	var idx = game.village.index
	for b in idx.nearby(p):
		if Plot.intersects(p,Vector2(5.75,4.4),0,Plot.point(b),Plot.extent(b),Plot.yaw(b)): return false
	for o in idx.fixed:
		if o[2] in DOORS: continue
		if Plot.intersects(p,Vector2(5.75,4.4),0,o[0],o[1],0): return false
	return true

func reserve_spot(i: int):
	destination[i] = WHERE[i]
	# A decorated 1.2 town keeps every purchased object. Find an open
	# stretch within sight before adding any new shop geometry.
	for radius in [0.,9.,16.,25.,38.,53.,78.]:
		var found := false
		for j in (1 if radius==0 else 18):
			var at: Vector2 = WHERE[i]+Vector2.RIGHT.rotated(TAU*j/18.)*radius
			if place_ok(at):
				destination[i] = at
				found = true
				break
		if found: break
	var known := false
	for f in game.village.index.fixed:
		if f[2]==DOORS[i]:
			known = true
			f[0] = destination[i]
			break
	if not known: game.village.index.reserve(destination[i],Vector2(11.5,8.8),DOORS[i])

func mount(s):
	for i in TASKS.size(): reserve_spot(i)
	reopen(s)

func reopen(s):
	super.mount(s)
	render_keys.fill(-1)
	sites.fill(null)
	extras.clear()
	next_rebuild = 0.

func advance(dt: float):
	if not is_instance_valid(area): return
	age += dt
	next_rebuild -= dt
	if next_rebuild<=0.:
		next_rebuild = .22
		for i in 3:
			var target: int = progress[i]+(8 if arrived(i) else 0)
			if render_keys[i]!=target:
				build(i,target)
				render_keys[i] = target
				break
	for j in extras.size():
		var obj = extras[j]
		if not is_instance_valid(obj[0]): continue
		var k: int = obj[1]
		if not is_instance_valid(sites[k]): continue
		var nearby := near(game.my,destination[k],53.)
		if obj[2]=="bus":
			var bus = obj[0]
			# The short shuttle rolls in, stops to pick up its passengers,
			# then leaves for the farm. The clock is shared on both clients.
			var cycle := fposmod(float(game.calendar.seconds),64.)
			bus.visible = nearby and cycle<33.
			if not bus.visible: continue
			var travel := smoothstep(0.,8.,cycle)-1.+smoothstep(25.,33.,cycle)
			bus.position.x = 4.2+travel*11.
			bus.scale = Vector3.ONE*clampf(minf(cycle,33.-cycle)*.67,.001,1.)
			obj[3].position.x = 1.21-smoothstep(8.,9.,cycle)+smoothstep(24.,25.,cycle)
		elif obj[2]=="guest":
			if not nearby:
				obj[0].hide()
				continue
			obj[0].show()
			var unit = obj[0]
			var t: float = sin(game.calendar.seconds*.31+k)
			var ease := smoothstep(-.73,.69,t)
			unit.walk = 1.-absf(2.*ease-1.)
			unit.position = Vector3(-2.66-.59*ease,.163,1.68+3.51*ease)
			unit.rotation.y = lerp_angle(unit.rotation.y,0.15 if cos(game.calendar.seconds*.31+k)>0. and ease<.98 else 2.83,dt*4.)
			unit.pose(age,6.)
		elif obj[2]=="meal":
			obj[0].visible = dinner[k]>age
		else:
			obj[0].rotation.y = sin(age*.84)*.12
	for p in 2:
		if audience[p]>=0 and (invite_time[p]<age or not near(p,destination[audience[p]],6.)):
			audience[p] = -1

func check_layout():
	if not is_instance_valid(area) or not game.street() or not game.street().avenue.art: return
	# If the first full layout follows the initial view, reserve the same
	# free plot as the host. Only invalidate affected geometry.
	for i in 3:
		if place_ok(destination[i]): continue
		var before: Vector2 = destination[i]
		reserve_spot(i)
		if before!=destination[i]: render_keys[i] = -1

func build(i: int,stage: int):
	if is_instance_valid(sites[i]): sites[i].queue_free()
	extras = extras.filter(func(e):return e[1]!=i)
	var s = game.street()
	var base = s.group(point(destination[i]),area)
	sites[i] = base
	var ledge = s.group(Vector3.ZERO,base)
	var c: String = INK[i]
	var complete: bool = stage>=8
	if stage==0:
		# Vacant lot, marked with a small hand-painted permit.
		for x in [-.74,.74]:
			s.box(ledge,Vector3(x,.59,0),Vector3(.11,1.18,.11),s.PLANK)
		s.box(ledge,Vector3(0,1.27,0),Vector3(2.23,.76,.14),"e7ce9f",.06)
		s.sign_at(base,Vector3(0,1.3,.15),NAMES[i],c,.006)
		return
	s.avenue.clear_patch(DOORS[i],destination[i],Vector2(4.61,3.75))
	var body := StaticBody3D.new()
	base.add_child(body)
	body.collision_layer = 1
	body.collision_mask = 0
	for j in 11:
		s.box(ledge,Vector3(-4.+.8*j,.061,-.35),Vector3(.791,.12,6.38),"ca975f" if j%2 else "d7a976",.021)
	for side in [-1,1]:
		for z in [-3.,.35]:
			var spot := Vector3(side*3.89,1.55,z)
			s.post(ledge,spot,.125,3.1,"8a5535")
			game.solid(body,spot,Vector3(.29,3.1,.29))
	if stage>=2:
		s.box(ledge,Vector3(0,1.49,-3.07),Vector3(7.89,2.99,.25),"f5e1b8")
		game.solid(body,Vector3(0,1.4,-3.07),Vector3(7.9,3,.26))
		for x in [-2.57,0,2.57]:
			s.box(ledge,Vector3(x,1.86,-2.85),Vector3(2.,1.4,.17),"875739")
			s.box(ledge,Vector3(x,1.87,-2.75),Vector3(1.81,1.19,.06),"f5c671" if complete else "809aa2")
			s.box(ledge,Vector3(x,1.86,-2.69),Vector3(.085,1.28,.08),s.OAT)
	if stage>=3:
		for k in 15:
			var x := (k-7)*.61
			s.box(ledge,Vector3(x,3.28,-1.21),Vector3(.625,.23,4.75),c if k%2 else s.OAT,.082).rotation.x = .115
			s.box(ledge,Vector3(x,2.92,1.13),Vector3(.612,.42,.14),c if k%2 else s.OAT,.07)
			if complete and k%2==1:
				var lamp = s.orb(base,Vector3(x,2.53,1.14),Vector3(.32,.41,.32),"ffd47d")
				lamp.material_override = game.lens("ffd479",1.65)
	s.box(ledge,Vector3(0,3.45,1.31),Vector3(4.5,.84,.18),"613d30",.085)
	s.box(ledge,Vector3(0,3.45,1.37),Vector3(4.35,.72,.14),c,.06)
	var sign_node = s.sign_at(base,Vector3(0,3.45,1.47),DOORS[i] if complete else NAMES[i],c,.009)
	sign_node.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	if stage>=4:
		s.box(ledge,Vector3(0,.573,-.85),Vector3(6.15,.92,.95),"79523f",.115)
		s.box(ledge,Vector3(0,1.11,-.85),Vector3(6.43,.19,1.12),"f0cb8b",.082)
		game.solid(body,Vector3(0,.62,-.85),Vector3(6.35,1.2,1.02))
		for j in 4:
			var loc := Vector3(-1.98+1.32*j,0,1.05)
			s.post(ledge,loc+Vector3.UP*.4,.11,.73,s.IRON)
			s.post(ledge,loc+Vector3.UP*.75,.38,.13,c)
		for j in 2:
			var dish = s.group(Vector3(j*1.5-.75,1.25,-.66),base)
			s.post(dish,Vector3.ZERO,.39,.07,"fff9eb")
			for k in 5:
				var fruit = s.orb(dish,Vector3(sin(k*2.4)*.18,.13,cos(k*2.4)*.18),Vector3(.21,.17,.21),[s.GOLD,s.RED,s.MINT][(k+i)%3])
				fruit.rotation.x = .2*k
			extras.append([dish,i,"meal"])
			dish.hide()
	if stage>=3:
		dress_counter(s,base,ledge,i,stage)
	if complete:
		for j in 2:
			var guest := Resident.new()
			base.add_child(guest)
			guest.create(s,HOSTS[i] if j==0 else (i+1)*3)
			guest.position = Vector3(0,.15,-2.11) if not j else Vector3(-2.4,.16,1.66)
			if j: extras.append([guest,i,"guest"])
		var door = s.group(Vector3(3.2,1.93,1.27),base)
		for j in 4:
			s.box(door,Vector3((j-1.5)*.28,.16-.057*(j%2),0),Vector3(.27,.79,.066),c)
		extras.append([door,i,"banner"])
	game.batch_props(ledge)
	game.detail_ranges(base)

func dress_counter(s,base,ledge,i: int,stage: int):
	var c: String = INK[i]
	var stamp = s.art.collection
	if stage>=4:
		var stock: Array = [["coffee_press","bread_bin","flower_pail"],["fruit_crate","honey_crate","cake_stand"],["bread_bin","cash_box","flower_pail"]][i]
		for j in 3:
			var x: float = [-2.54,1.92,2.65][j]
			stamp.stamp(base,"merchants",stock[j],Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.84),Vector3(x,1.207,-.91)),49.)
	for side in [-1,1]:
		s.box(ledge,Vector3(side*4.07,.281,1.75),Vector3(.61,.47,1.74),"955d41",.035)
		for n in 3:
			s.orb(ledge,Vector3(side*4.06,.593,1.2+n*.55),Vector3(.61,.48,.63),["44815b","52864c","7cac59"][n])
			for j in 3:
				s.orb(ledge,Vector3(side*4.06+cos(n+j)*.127,.825,1.21+n*.55+sin(j*3.7)*.156),Vector3(.156,.149,.137),s.GOLD if j==2 else "fa9379")
	if i==0:
		var menu = s.group(Vector3(3.09,.81,2.12),ledge)
		menu.rotation.x = -.17
		s.box(menu,Vector3.ZERO,Vector3(1.,1.56,.14),"af7445",.074)
		s.box(menu,Vector3(0,0,.075),Vector3(.86,1.368,.085),"2a4e48")
		for n in 4: s.box(menu,Vector3(0,.06-.19*n,.124),Vector3(.64-.07*(n%2),.033,.011),"f2d696")
		s.orb(menu,Vector3(0,.381,.129),Vector3(.36,.31,.027),s.GOLD)
		for n in 5:
			s.box(menu,Vector3(.16*cos(n*1.26),.381+.16*sin(n*1.26),.14),Vector3(.071,.057,.018),s.OAT)
	elif i==1:
		for n in 9:
			var loc := Vector3((n-4)*.97,2.39+absf(n-4)*.12,1.48)
			s.post(ledge,loc+Vector3.UP*.28,.021,.58,s.INK)
			s.orb(ledge,loc,Vector3(.41,.43,.41),s.RED if n%2 else s.GOLD)
			s.post(ledge,loc+Vector3.DOWN*.22,.132,.067,"72442c")
			s.post(ledge,loc+Vector3.DOWN*.38,.033,.27,"f1bc58")
	else:
		var pole := Vector3(3.5,1.45,2.2)
		s.post(ledge,pole,.079,2.89,s.IRON)
		s.post(ledge,pole+Vector3.UP*1.26,.499,.12,c).rotation.x = PI/2.
		var label = s.sign_at(base,pole+Vector3(0,1.26,.084),"B",c,.012)
		label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		if stage<8: return
		var bus = s.group(Vector3(4.2,0,6.4),base)
		s.box(bus,Vector3(0,1.24,0),Vector3(5.6,1.949,2.21),c,.32)
		s.box(bus,Vector3(0,2.,0),Vector3(5.677,1.018,2.24),"2c404c",.24)
		s.box(bus,Vector3(0,2.55,0),Vector3(5.67,.371,2.31),s.OAT,.17)
		for side in [-1,1]:
			for n in 6:
				s.box(bus,Vector3((n-2.5)*.878,2.,side*1.107),Vector3(.784,.73,.064),"87b4bc",.043)
			s.box(bus,Vector3(0,1.34,1.111*side),Vector3(5.38,.136,.064),"edbc5b")
			for x in [-1.72,1.72]:
				s.post(bus,Vector3(x,.484,1.052*side),.485,.233,s.INK).rotation.x = PI/2.
				s.post(bus,Vector3(x,.484,1.18*side),.283,.06,s.OAT).rotation.x = PI/2.
			s.box(bus,Vector3(side*2.81,1.98,0),Vector3(.094,.791,1.94),"7299a0",.031)
			s.box(bus,Vector3(side*2.81,.587,0),Vector3(.12,.205,2.17),s.IRON)
			for z in [-.82,.82]:
				s.box(bus,Vector3(side*2.81,.952,z),Vector3(.138,.289,.349),"ffeaaf" if side==1 else s.RED,.053)
		var door = s.group(Vector3(1.21,1.356,-1.19),bus)
		s.box(door,Vector3.ZERO,Vector3(1.,2.,.079),"cad8c8")
		s.box(door,Vector3(0,.377,-.05),Vector3(.84,.923,.079),"486877")
		extras.append([bus,i,"bus",door])

func remark(p: int,id: int,friend: int) -> String:
	if friend<0 or id<0: return ""
	var contact = game.street().contacts if game.street() else null
	if contact and contact.users.size()>contact.residents+friend:
		var body = contact.users[contact.residents+friend]
		if body.recovery>.04 or body.lean.length()>.17: return "앗, 깜짝이야! 다친 곳은 없어?"
	if game.life.help.times(friend)>0: return "지난번에 도와준 일, 아직도 고마워."
	var outfit = game.dolls[p].look
	if outfit is Array and outfit.size()==11:
		if outfit[0] and outfit[0]==game.dolls[1-p].look[0]: return "둘이 옷을 맞춰 입었네. 잘 어울린다!"
		if outfit[2] and (id+friend)%3==0: return "그 모자, 너한테 잘 어울리는걸!"
	return ""

func station(p: int) -> int:
	if not can_walk(p): return -1
	for i in 3:
		if progress[i]>=4 and near(p,destination[i],3.55): return i
	return -1

func cue(p: int) -> String:
	var i := station(p)
	if i<0: return ""
	if not arrived(i): return "좌클릭   "+["간판 불 켜기","야시장 열기","첫 버스 환영하기"][i]
	if dinner[i]>age: return "둘만의 첫 상  ·  편히 쉬었다 가세요"
	return "좌클릭   "+("함께 먹기" if audience[1-p]==i else "두 사람의 저녁 초대")

func local_action(p: int,key: String) -> String:
	if key!="grab": return ""
	var i := station(p)
	if i<0: return ""
	return ("eat/" if arrived(i) else "open/")+str(i)

func act(p: int,args: PackedStringArray):
	if args.size()!=2 or not args[1].is_valid_int(): return
	var k := int(args[1])
	if k<0 or k>=3 or k!=station(p): return
	if args[0]=="open" and not arrived(k):
		var state: Dictionary = game.life.state().duplicate()
		state.seen = finish_count()|(1<<k)
		if game.life.commit(p,state):
			game.life.broadcast(DOORS[k]+"의 불이 켜졌어요! 둘이 첫 상을 받아 보세요.")
			next_rebuild = 0
	if args[0]!="eat" or not arrived(k) or dinner[k]>age: return
	audience[p] = k
	invite_time[p] = age+40.
	if audience[1-p]!=k or not near(1-p,destination[k],4.5):
		say(p,"먼저 와서 자리를 잡았어요. 친구도 식탁 앞에서 초대에 답할 수 있어요.")
		if not game.solo: say(1-p,DOORS[k]+"에 저녁이 준비됐대요.")
	else:
		dinner[k] = age+30.
		audience.fill(-1)
		game.sound.cue("click",-15.)
		game.life.broadcast(["따뜻한 첫 저녁  ·  아빠의 간판, 오래오래 불 밝힐게!","등대가 보이는 야시장  ·  오늘은 과일 꼬치!","목장 나들이  ·  방금 짠 우유와 갓 구운 빵!"][k])
	send()

func pack() -> Dictionary:
	var servings := []
	for until in dinner: servings.append(maxi(0,ceili(until-age)))
	return {"a":audience,"d":servings}

func read(data: Dictionary):
	if not ints(data.get("a"),2,-1,2) or not ints(data.get("d"),3,0,30): return
	audience = to_ints(data.a)
	for i in 2: invite_time[i] = age+40.
	for i in 3: dinner[i] = age+int(data.d[i])

func story_line(id: int,standard: String) -> String:
	for j in 3:
		var k: int = progress[j]
		if k<4 and TASKS[j][k]==id: return GREET[j][k]
		if arrived(j) and id in TASKS[j]:
			return ["간판에 불이 들어왔어. 콩이가 너희 자리는 꼭 비워 둔대.","오늘 밤 야시장에도 들러 줘. 관람차 불빛이 예뻐.","목장 정류장에 간식도 준비해 뒀어."][j]
	return standard

func cards(ui):
	var past: Dictionary = game.book.standings().history
	var completed := 0
	for k in Jobs.NEW_TRADES:
		if past.has(k): completed += 1
	ui.describe("다음에 만날 이웃","이웃 이야기 세 편   ·   새 직업 %d개 중 %d개 완료"%[Jobs.NEW_TRADES.size(),completed],"← →   쪽 넘기기      1~4   길 표시      의뢰는 이웃에게 직접 받아요.")
	for i in 3:
		var k: int = progress[i]
		var dest: Vector2 = destination[i]
		var status: String = DOORS[i]+"  ·  "+("둘이 식사하기" if arrived(i) else "마지막으로 불을 밝혀 주세요")
		var button := "찾아가기"
		if k<4:
			var id: int = TASKS[i][k]
			var resident: Array = D.FOLK[D.resident(id)]
			status = resident[0]+"  ·  "+Jobs.TITLE[id]
			dest = resident[2]
			button = "이웃 찾기"
		ui.card("완료" if arrived(i) else "%d/4"%[k],NAMES[i],status,button,ui.route.bind(dest,status))
	var aim: Vector2 = game.life.cursor[1-game.my]
	if aim.is_finite():
		ui.card("♥","친구가 찍은 곳",D.district(point(aim))+"  ·  내 경로에 표시할 수 있어요.","길 찾기",ui.route.bind(aim,"친구의 표시"))
	else:
		ui.card("길","우리 둘의 약속 장소","휠 클릭 표시  ·  꾹 눌러 도움 요청  ·  Shift로 경로 공유","내 위치 알림",mark)

	# Keep a stable page and position even if a receipt arrives while the
	# player is reading. A click only traces a route to the resident.
	for id in Jobs.NEW_TRADES:
		var person: Array = D.FOLK[D.resident(id)]
		var badge := "완료" if past.has(id) else "새 일"
		var name0: String = person[0]+"  ·  "+Jobs.TITLE[id]
		ui.card(badge,name0,Jobs.NOTE[id-Jobs.FIRST],"이웃 찾기",ui.route.bind(person[2],name0,id),Jobs.REWARD[id])

func mark():
	var at := here(game.my)
	if at.is_finite():
		game.life.ask("pin/point/%d/%d"%[roundi(at.x*4),roundi(at.y*4)])
		game.life.journal.close()
