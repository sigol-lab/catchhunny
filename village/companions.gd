extends "res://village/chapter.gd"
## A pet has one street body. Leashes and games are temporary while
## names and favourite beds belong to the pair, even after swapping seats.
const Family = preload("res://village/family_pet.gd")
const C = Family.Critters
const Ground = C.B
const BALL := 1
const BRING := 2
const SHOW := 3
var selected := 0
var owners := [-1,-1]
var leash := [false,false]
var mode := [0,0]
var ages := [0.,0.]
var source := [Vector2.ZERO,Vector2.ZERO]
var target := [Vector2.ZERO,Vector2.ZERO]
var returned := [0,0]
var last_good := [0.,0.]
var last_gap := [INF,INF]
var lines := [[],[]]
var balls := []
var last_stamp := -1
var beds: Node3D
var sleeping := []
var night_pose := 0.
var ui_wait := 0.
var cached_ids: Dictionary = {}
var revision_at := -1

func rows() -> Array:
	return game.life.state().get("pets",{}).get("r",Family.NONE)

func rev() -> int:
	return int(game.life.state().get("pets",{}).get("v",0))

func begin():
	owners.fill(-1)
	leash.fill(false)
	mode.fill(0)
	ages.fill(0.)
	returned.fill(0)
	selected = 0
	last_stamp = -1
	revision_at = -1
	cached_ids.clear()

func stop():
	forget_home()
	lines = [[],[]]
	balls.clear()
	super.stop()

func forget_home():
	if is_instance_valid(beds): beds.queue_free()
	beds = null
	sleeping.clear()

func mount(s):
	super.mount(s)
	last_stamp = -1
	lines = [[],[]]
	balls = []
	for p in 2:
		for k in 7: lines[p].append(s.cord(area,"c14232" if p else "3e7ba8",.028))
		var ball: Node3D = game.group(area)
		game.ball(ball,Vector3.ZERO,Vector3.ONE*.277,"faa544" if p else "62b2f4",16)
		game.ball(ball,Vector3.ZERO,Vector3(.074,.282,.282),"fffaea",16)
		balls.append(ball)
		ball.hide()

func near_pet(p: int) -> int:
	var s = game.street()
	if not s or not game.in_village(p): return -1
	if s.pets.carried[p]>=0: return s.pets.carried[p]
	if s.pets.stroking[p]>=0: return s.pets.stroking[p]
	return s.pets.nearest(s,p)

func lookup(k: int) -> int:
	var a = rows()[k]
	if not a.is_empty(): return int(a[0])
	var id := near_pet(game.my)
	if id>=0 and C.species(id)==k: return id
	return k if k<3 else k+12

func cards(ui):
	var p: int = game.my
	var list := rows()
	var a: Array = list[selected]
	var id := lookup(selected)
	var name0: String = C.NAMES[selected]
	var label0: String = name0 if a.is_empty() else a[1]
	var s = game.street()
	var by := near_pet(p)
	var at: Vector2 = s.pets.animals[id].pos if s and s.pets.animals.size()>id else C.HOMES[id]
	var walking: bool = owners[p]==id
	var someone: bool = owners[1-p]==id
	var foot := "▲ ▼  주제   ·   ◀ ▶  다음 장     외출하지 않는 날에도 건강하게 지내요."
	ui.describe("반려동물   ·   "+label0,"종마다 한 친구를 맞이할 수 있어요. 집 앞 방석에서 쉬고 마을에 데려갈 수 있어요.",foot)
	ui.card("가족","%s   %d / 5     %s"%[name0,selected+1,"함께 살아요" if not a.is_empty() else "새 친구"],"다음 친구   ·   "+C.NAMES[(selected+1)%5],"다음 친구",cycle)
	if by>=0 and list[C.species(by)].is_empty():
		ui.card("첫날","곁에 있는 "+C.NAMES[C.species(by)],"이름과 옷, 집은 언제든 바꿀 수 있어요.","가족 맞이",submit.bind("adopt",by,rev()))
	elif a.is_empty(): ui.card("첫날","마을에서 인사해요","가까이 다가가거나 안고 이 수첩을 열어 보세요.","발자국 찾기",ui.route.bind(at,label0))
	else:
		var status := "함께 산책 중" if walking else "짝꿍과 산책 중" if someone else "마을로 부르기"
		ui.card("산책",status,"안고 차에 타면 빈자리에 앉아요. 사람 자리는 언제나 비워요.","쉬기" if walking else "불러오기",submit.bind("rest" if walking else "call",id,rev()) if not someone else Callable())
	if a.is_empty():
		ui.card("찾기","다섯 동네 친구들","강아지 · 고양이 · 너구리 · 토끼 · 오리","길 찾기",ui.route.bind(at,name0))
		return
	ui.card("산책","느슨한 산책줄" if walking and leash[p] else "나란히 걷기","산책 중에는 손을 비우고 줄을 풀어도 따라와요.","줄 풀기" if walking and leash[p] else "줄 채우기",submit.bind("leash",id,rev()) if walking else Callable())
	ui.card("놀이","내 쪽으로 공 가져오기   ·   %d회"%returned[p],"캐릭터가 보는 쪽으로 던져요. 길이 막히면 멈춰요.","공 던지기",submit.bind("throw",id,rev()) if walking else Callable())
	ui.card("이름",label0,"두 사람 모두 부르는 이름이에요.","이름 바꾸기",rename_pet.bind(id,label0,rev()))
	ui.card("옷",Family.OUTFITS[int(a[2])],"스카프부터 꿀벌 옷까지 여덟 가지 차림을 골라요.","갈아입기",submit.bind("wear",id,rev()))
	ui.card("침대",Family.NESTS[int(a[3])],"집 앞 산책로에 방석이나 작은 집을 놓아요.","바꿔 놓기",submit.bind("bed",id,rev()))
	ui.card("기념","고개를 갸웃해 볼까?","산책 중에 손짓하면 재롱을 보여요. 사진은 직접 찍어요.","손짓하기",submit.bind("trick",id,rev()) if walking else Callable())
	ui.card("사진","우리 집 "+label0,"가까이 있을 때 수첩을 닫고 지금 화면을 한 장만 간직해요.","사진 찍기",photograph.bind(id,label0))
	ui.card("위치",label0+" 만나기","친구가 마지막으로 산책한 곳이에요.","길 찾기",ui.route.bind(at,label0))
	if owners[p]>=0:
		ui.card("산책","오늘 데리고 나온 친구","짝꿍에게 넘길 수 있도록 산책을 마쳐요.","산책 끝",submit.bind("rest",owners[p],rev()))

func cycle():
	selected = (selected+1)%5
	game.life.journal.offset = 0

func submit(verb: String,id: int,stamp: int):
	if verb=="adopt": selected = C.species(id)
	game.life.ask(code+"/%s/%d/%d"%[verb,id,stamp])
	if verb in ["throw","trick","call","leash","rest"]: game.life.journal.close()

func rename_pet(id: int,txt: String,stamp: int):
	game.life.journal.begin_text("친구의 이름","한글, 영문, 숫자와 띄어쓰기 열 글자까지",txt,10,save_name.bind(id,stamp))

func save_name(txt: String,id: int,stamp: int) -> String:
	if not Family.proper(txt): return "완성된 한글, 영문, 숫자로 열 글자 안에서 적어 주세요."
	game.life.ask(code+"/name/%d/%d/%s"%[id,stamp,txt.to_utf8_buffer().hex_encode()])
	return ""

func photograph(id: int,who: String):
	var s = game.street()
	var p: int = game.my
	var home: bool = game.job==game.Job.HOME and is_instance_valid(beds)
	if not home and (not s or s.pets.carried[p]!=id and not near(p,s.pets.animals[id].pos,7.)):
		game.life.journal.tip.text = "친구 가까이에서 찍을 수 있어요."
		return
	game.life.journal.close()
	game.album.capture(who+"와 함께")

func act(p: int,a: PackedStringArray):
	if a.size()<3 or not a[1].is_valid_int() or not a[2].is_valid_int(): return
	var cmd := a[0]
	var id := int(a[1])
	if id<0 or id>16 or a.size()!=(4 if cmd=="name" else 3): return
	var k := C.species(id)
	if int(a[2])!=rev():
		say(p,"짝꿍이 방금 수정했어요. 수첩을 한 번 더 봐 주세요.")
		return
	var list := rows()
	var row: Array = list[k]
	var s = game.street()
	if cmd!="adopt" and (row.is_empty() or int(row[0])!=id): return
	if cmd in ["adopt","name","wear","bed"]:
		if game.life.edition<16:
			say(p,"반려동물은 1.6 마을부터 함께 살 수 있어요.")
			return
		var edited: Array = row.duplicate()
		match cmd:
			"adopt":
				if not row.is_empty() or near_pet(p)!=id: return
				edited = [id,Family.CALLS[k],0,0]
			"name":
				var txt := Family.name_from_hex(a[3])
				if txt.is_empty(): return
				edited[1] = txt
			"wear": edited[2] = (int(row[2])+1)%8
			"bed": edited[3] = (int(row[3])+1)%4
		var data: Dictionary = game.life.state().duplicate()
		var next := list.duplicate()
		next[k] = edited
		data.pets = {"v":rev()+1,"r":next}
		if not game.life.commit(p,data): return
		if cmd=="adopt":
			game.life.broadcast(edited[1]+"도 이제 우리 가족이에요!")
			assign(p,id)
		return
	if cmd=="rest" and owners[p]==id:
		release(p)
		return
	if not s or not game.in_village(p) or owners[1-p]==id or s.pets.carried[1-p]==id or s.pets.stroking[1-p]==id: return
	if game.life.outings.active(p) or game.current(p).playtime.kind[p]: return
	if cmd=="call":
		if s.pets.carried[p]>=0 and s.pets.carried[p]!=id: return
		if assign(p,id) and here(p).distance_to(s.pets.animals[id].pos)>8.: return_to(s,p,id)
		return
	if owners[p]!=id: return
	if cmd=="leash":
		leash[p] = not leash[p]
		send()
		return
	if s.pets.carried[p]>=0 or id in s.pets.stroking or mode[p]!=0: return
	if cmd=="trick":
		mode[p] = SHOW
		ages[p] = 0.
		send()
	elif cmd=="throw":
		var face: float = game.current(p).players[p].rotation.y
		var base := here(p)
		var aim := Vector2(sin(face),cos(face))
		var distance := 0.
		for j in range(1,47):
			if not s.pets.clear_at(s,base+aim*(j*.2)): break
			distance = j*.2
		if distance<2.8:
			say(p,"앞에 공을 던질 자리가 없어요.")
			return
		source[p] = base
		target[p] = base+aim*distance
		mode[p] = BALL
		ages[p] = 0.
		leash[p] = false
		last_gap[p] = INF
		send()

func assign(p: int,id: int) -> bool:
	if owners[1-p]==id: return false
	owners[p] = id
	mode[p] = 0
	ages[p] = 0.
	leash[p] = false
	last_gap[p] = INF
	last_good[p] = game.life.pulse
	send()
	return true

func peer_left(p: int):
	if owners[p]>=0: release(p)

func release(p: int):
	var s = game.street()
	if s and owners[p]>=0 and owners[p]<s.pets.animals.size():
		var a: Dictionary = s.pets.animals[owners[p]]
		a.home = a.pos
		a.left = 1.5
		a.dir = Vector2.ZERO
	owners[p] = -1
	leash[p] = false
	mode[p] = 0
	send()

func return_to(s,p: int,id: int):
	if id in s.pets.carried or id in s.pets.stroking: return
	var a: Dictionary = s.pets.animals[id]
	var pos := here(p)
	var body = s.contacts.users[s.traffic.N+id]
	for k in 34:
		var where := pos+Vector2.RIGHT.rotated(2.4*k)*(1.52+k*.078)
		if not s.pets.clear_at(s,where): continue
		var origin := point(where,Ground.elevation(where)+.043)
		if not game.clear_pose(body,Transform3D(Basis.IDENTITY,origin-s.datum)): continue
		body.retire()
		a.pos = where
		a.home = where
		a.dir = Vector2.ZERO
		a.pace = 0.
		a.yaw = atan2(pos.x-where.x,pos.y-where.y)
		mode[p] = 0
		last_gap[p] = INF
		last_good[p] = game.life.pulse
		send()
		return

# A dog can be dropped directly in front of a boot, or stand in the
# owner's return path after a U-turn. Pick the clear shoulder of that
# path. Keep the same physical body and normal turning/acceleration.
func make_room(s,p: int,a: Dictionary,gap: Vector2) -> bool:
	var direction: Vector2 = game.current(p).motion[p]
	if direction.length_squared()<.016: return false
	direction = direction.normalized()
	var ahead := -gap.dot(direction)
	if ahead<-.36: return false
	var shoulder := direction.orthogonal()
	var sideways := -gap.dot(shoulder)
	if absf(sideways)>1.08: return false
	if absf(sideways)<.105:
		var other := here(1-p)
		if other.is_finite() and other.distance_squared_to(a.pos)<12.25:
			if (other-a.pos).dot(shoulder)>0.: shoulder = -shoulder
		elif p: shoulder = -shoulder
	elif sideways<0.: shoulder = -shoulder
	for i in 2:
		var q := shoulder if i==0 else -shoulder
		if s.pets.clear_at(s,a.pos+q*.305) and s.pets.clear_at(s,a.pos+q*.802):
			a.dir = q
			last_good[p] = game.life.pulse
			last_gap[p] = INF
			return true
	return false

func lead(s,id: int) -> float:
	var p := owners.find(id)
	if p<0: return -1.
	var a: Dictionary = s.pets.animals[id]
	var origin := here(p)
	if not origin.is_finite() or game.current(p).seat[p]: return -1.
	var aim: Vector2 = target[p] if mode[p]==BALL else origin
	var gap: Vector2 = aim-a.pos
	var reach := .683 if mode[p]==BALL else 1.26 if mode[p]==BRING else 1.63 if leash[p] else 2.02
	var distance := gap.length()
	if mode[p]==0 and distance<2.16 and make_room(s,p,a,gap): return 3.19
	if distance<reach or mode[p]==SHOW:
		if mode[p]==BRING:
			returned[p] = mini(99999,returned[p]+1)
			mode[p] = SHOW
			ages[p] = 0.
			send()
		elif mode[p]==BALL and ages[p]>.77:
			mode[p] = BRING
			ages[p] = 0.
			last_gap[p] = INF
			send()
		a.dir = Vector2.ZERO
		a.yaw = lerp_angle(a.yaw,atan2(gap.x,gap.y),.09)
		last_gap[p] = INF
		last_good[p] = game.life.pulse
		return 0.
	if distance<last_gap[p]-.09:
		last_gap[p] = distance
		last_good[p] = game.life.pulse
	var dir := gap.normalized()
	if not s.pets.clear_at(s,a.pos+dir*.49) or not s.pets.clear_at(s,a.pos+dir*.21):
		dir = s.pets.escape(s,a.pos,gap)
	a.dir = dir
	return minf(7.61,maxf(1.54,(distance-reach)*2.71))

func advance(dt: float):
	night_pose += dt
	var s = game.street()
	if game.job==game.Job.HOME and is_instance_valid(game.home.space):
		if not is_instance_valid(beds) or revision_at!=rev():
			forget_home()
			revision_at = rev()
			beds = game.group(game.home.space)
			for k in 5:
				var row = rows()[k]
				if row.is_empty(): continue
				var n := Family.den(game,beds,k,int(row[3]))
				var pet := C.Pet.new()
				n.add_child(pet)
				pet.build(game,k)
				pet.position = Vector3(0,.302,.082)
				pet.rotation.y = 0.
				n.rotation.y = PI
				pet.scale *= .88
				Family.wear(game,pet,int(row[2]))
				sleeping.append(pet)
		ui_wait -= dt
		if ui_wait<=0.:
			for pet in sleeping:
				pet.pose(.058,night_pose+pet.species,0.,.235*sin(night_pose))
				pet.head.rotation.x += .215
			ui_wait = .058
		if authority():
			for p in 2:
				if owners[p]>=0: release(p)
		return
	if is_instance_valid(beds): forget_home()
	if not s or not is_instance_valid(area) or s.pets.animals.size()!=C.HOMES.size(): return
	s.pets.family = self
	if last_stamp!=rev():
		last_stamp = rev()
		cached_ids.clear()
		for row in rows():
			if row.is_empty(): continue
			var id := int(row[0])
			cached_ids[id] = row[1]
			Family.wear(game,s.pets.animals[id].node,int(row[2]))
	for p in 2:
		var id: int = owners[p]
		if id<0: continue
		ages[p] += dt
		if not authority(): continue
		if not here(p).is_finite() or s.pets.carried[1-p]==id or game.life.outings.active(p):
			release(p)
			continue
		if id in s.pets.carried or game.current(p).seat[p]:
			if mode[p] or leash[p]:
				mode[p] = 0
				leash[p] = false
				send()
			if not id in s.pets.carried: release(p)
			continue
		if (mode[p]==SHOW and ages[p]>1.84) or (mode[p]!=0 and ages[p]>9.6):
			mode[p] = 0
			ages[p] = 0.
			send()
		if mode[p]!=BALL and here(p).distance_squared_to(s.pets.animals[id].pos)>900.:
			return_to(s,p,id)
		elif leash[p] and game.life.pulse-last_good[p]>3.33 and here(p).distance_squared_to(s.pets.animals[id].pos)>42.:
			return_to(s,p,id)

func render(s):
	if not is_instance_valid(area) or balls.size()!=2: return
	for p in 2:
		var id: int = owners[p]
		for link in lines[p]: link.hide()
		balls[p].hide()
		if id<0 or id in s.pets.carried or not here(p).is_finite(): continue
		var pet = s.pets.animals[id].node
		if not pet.visible: continue
		var end: Vector3 = pet.position+Vector3.UP*.51
		var me = game.current(p).players[p]
		var origin: Vector3 = area.to_local(me.global_position)+Vector3.UP*.758+me.basis.x*.315
		if leash[p] and origin.distance_squared_to(end)<81.:
			var droop := maxf(.071,.479-.072*origin.distance_to(end))
			var previous := origin
			for i in 7:
				var t := (i+1.)/7.
				var now := origin.lerp(end,t)-Vector3.UP*sin(t*PI)*droop
				s.stretch(lines[p][i],previous,now)
				previous = now
		if mode[p]==BALL:
			var t := minf(1.,ages[p]/.749)
			var where: Vector2 = source[p].lerp(target[p],t)
			var h := .141+.815*(1.-t)+4.*t*(1.-t)*1.886
			if ages[p]>.749: h += .412*absf(sin((ages[p]-.749)*11.))*exp(-4.6*(ages[p]-.749))
			balls[p].position = point(where,Ground.elevation(where)+h)
			balls[p].rotation.z = ages[p]*12.
			balls[p].show()
		elif mode[p]==BRING:
			balls[p].position = area.to_local(pet.head.to_global(Vector3(0,-.152,.411)))
			balls[p].show()
		elif mode[p]==SHOW:
			var h := maxf(0.,sin(ages[p]*TAU*1.25))
			pet.body.position.y += h*.298
			pet.head.rotation.z = .389*sin(ages[p]*TAU)
			pet.love(1.1-absf(.86-ages[p]))

func pack() -> Dictionary:
	var rows0 := []
	for p in 2:
		rows0.append([int(owners[p]),int(leash[p]),mode[p],roundi(minf(10.,ages[p])*100.),roundi(source[p].x*10),roundi(source[p].y*10),roundi(target[p].x*10),roundi(target[p].y*10),returned[p]])
	return {"p":rows0}

func read(a: Dictionary):
	if not a.get("p") is Array or a.p.size()!=2: return
	for row in a.p:
		if not ints(row,9,-30000,99999) or not number(row[0],-1,16) or not number(row[1],0,1) or not number(row[2],0,SHOW) or not number(row[3],0,1000) or row[8]<0: return
	if a.p[0][0]>=0 and a.p[0][0]==a.p[1][0]: return
	for p in 2:
		var row: Array = a.p[p]
		owners[p] = int(row[0])
		leash[p] = bool(row[1])
		mode[p] = int(row[2])
		ages[p] = float(row[3])*.01
		source[p] = Vector2(row[4],row[5])*.1
		target[p] = Vector2(row[6],row[7])*.1
		returned[p] = int(row[8])
