extends "res://village/chapter.gd"
## Twelve open-air booths and nine hill-road discoveries. The original
## roads keep their parking bays, flat approaches and named map stops.
## All booths remain usable outside the featured month.
const B = preload("res://village/backroads.gd")
const Outlook = preload("res://village/lookouts.gd")
enum { ICE, BODY, TREE, BUNCH, LUNCH, VOW, FLOOD, VOLLEY, BUCKET, CHESTNUT, MARKET, FRUIT,
	FALLS, CABIN, SNACK, CHIMES, ISLET, BATH, MILL, BELL, CAVE }
const TOWN := [Vector2(-440,483),Vector2(-282,480),Vector2(-622,518),Vector2(-524,465)]
const NAMES := ["별빙판 컬링","굴려라 눈사람","반짝 성탄 트리","튤립 꽃다발","분홍 소풍","봄날의 약속",
	"물난리 수문지기","해변 공놀이","물벼락 통","단풍 캠프","등불 야시장","사과 수확제",
	"무지개 폭포","솔개 산장","별숲 휴게소","풍경 터널","쪽빛섬 전망경","구름 노천탕","물레방아","노을 종탑","야광 수정 동굴"]
const GUIDE := ["밀고 싶은 순간 한 번 더 누르세요. 얼음 위에서는 멀리 미끄러져요.",
	"눈을 뭉쳐 광장을 누비면 점점 커져요.","트리 아래 숨은 선물 세 개에 불을 밝혀요.",
	"여기저기 피어 있는 세 가지 색을 담아요.","피크닉 바구니를 열고, 둘러앉아 샌드위치를 나눠요.",
	"두 사람이 직접 반지를 맞바꾸는 작은 결혼식이에요.","세 수문을 닫아 돌길 위 물을 빼요.",
	"조개 벽에 공을 보내고 돌아올 때 세 번 받아 넘겨요.","새는 통보다 빠르게 펌프를 눌러 통을 뒤집어요.",
	"모닥불에 밤을 굽고 노릇해질 때 꺼내요.","세 노점에서 맛보는 가을밤의 간식 여행이에요.",
	"나무를 흔들고 그림자를 쫓아 사과 세 알을 받아요.",
	"깊은 협곡 너머 물안개 속에서 무지개를 찾아요.","솔숲에서 장작 난로를 피우고 몸을 녹여요.",
	"다음 고개를 넘기 전에 따뜻한 코코아 한 잔 어때요?","바람을 따라 맑게 흔들리는 조개 모빌이 있어요.",
	"갈매기가 도는 섬을 찾아 전망경을 돌려 보세요.","목장에서 이어지는 따뜻한 샘에 발을 담가요.",
	"물길을 열어 나무 바퀴를 돌려 보세요.","종소리가 들리면 둘만의 소원을 빌어요.",
	"동굴 안쪽에 닿으면 숨어 있던 빛이 피어나요."]
const HIT := ["","눈 굴리기","선물 열기","꽃 꺾기","바구니 열기","반지 건네기","수문 닫기","공 띄우기","펌프 누르기","밤 굽기","맛보기","사과 따기",
	"물보라","불 피우기","코코아 한 잔","풍경 울리기","전망경 돌리기","온천수 열기","물길 열기","종 울리기","수정 밝히기"]
const TAGS := ["눈꽃제","꽃소풍","해변제","단풍장"]
const HUES := ["5097b9","d27182","2e9992","cd7434"]
const SOUTH := 12
const COUNT := 21
var places := []
var bearings := []
var accents := []
var stands := []
var view := preload("res://village/season_art.gd").new()
var streaming := 0.
var cooldown := [0.,0.]
var beat := 0.
var dirty := false
var level := []
var remaining := []
var points := []
var charge := 0.
var home := Vector2(0,5.72)
var stone := Vector2(0,5.72)
var glide := Vector2.ZERO
var size0 := 0.
var rolling := [Vector2.INF,Vector2.INF]
var swing := -1
var ball := Vector3.ZERO
var momentum := Vector3.ZERO
var water := 0.
var apple := Vector2.ZERO
var drop := 0.
var tries := 0
var snow := 0.
var active_at := 0.
var backdrop := -1

func begin():
	places.resize(COUNT)
	places.fill(Vector2.INF)
	bearings.resize(COUNT)
	bearings.fill(0.)
	accents.resize(COUNT)
	stands.resize(COUNT)
	stands.fill(null)
	level.resize(COUNT)
	level.fill(0)
	remaining.resize(COUNT)
	remaining.fill(0.)
	points.resize(COUNT)
	points.fill(0)
	cooldown.fill(0.)
	rolling.fill(Vector2.INF)
	swing = -1
	stone = home
	glide = Vector2.ZERO
	ball = Vector3.ZERO
	momentum = Vector3.ZERO
	apple = Vector2.ZERO
	drop = 0.
	tries = 0
	snow = 0.
	size0 = 0.
	water = 0.
	beat = 0.
	dirty = false
	streaming = 0.
	active_at = 0.
	charge = 0.
	backdrop = -1

func stop():
	view.clear()
	super.stop()

func mount(s):
	super.mount(s)
	view.clear()
	if places.size()!=COUNT: begin()
	stands.fill(null)
	var half := Vector2(29,12)
	for season in 4:
		var center: Vector2 = TOWN[season]
		var f = game.life.outings
		var found := false
		# Relocate the three stalls together when restoring an older village.
		for radius in [0.,6.,12.,18.,29.,43.,61.,84.,117.,158.,226.,324.,427.]:
			for n in (1 if not radius else 48):
				var mid: Vector2 = TOWN[season]+Vector2.from_angle(n*TAU/48.)*radius
				if not B.inner(mid) or not f.fits(mid,half,TAGS[season]): continue
				var valid := true
				for x in [-1.,1.]:
					for z in [-1.,1.]:
						if not f.Coast.contains(mid+half*Vector2(x,z)): valid = false
				if valid:
					found = true
					center = mid
					break
			if found: break
		f.reserve(center,half*2.,TAGS[season])
		for k in 3:
			var i := season*3+k
			places[i] = center+Vector2(18.*(k-1.),0)
			accents[i] = HUES[season]
	var outlook := Outlook.new()
	for k in B.STOPS.size():
		var i := SOUTH+k
		var road: Vector2 = B.STOPS[k][1]
		var face := outlook.facing(road).orthogonal()*(-1. if k%2 else 1.)
		places[i] = road-face*15.8
		bearings[i] = atan2(face.x,face.y)
		accents[i] = outlook.TONES[k]
	# The host simulates solid walls even when geometry is not rendered.
	# Each stop stays out of the gravel road and the original parking area.
	for i in COUNT:
		var solid := StaticBody3D.new()
		area.add_child(solid)
		solid.name = "Fairground"+str(i)
		solid.transform = anchor(i)
		solid.collision_mask = 0
		view.obstacles(game,solid,i)
	streaming = 0.
	backdrop = -1

func anchor(i: int) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,bearings[i]),point(places[i],B.elevation(places[i])))

func target(i: int) -> Vector2:
	var at := Vector2(0,5.66 if i==ICE else 3.4 if i==VOLLEY else .88 if i<SOUTH else .1 if i in [CABIN,CAVE] else 1.42)
	return places[i]+at.rotated(-bearings[i])

func pos(p: int,i: int) -> Vector2:
	return (here(p)-places[i]).rotated(bearings[i])

func closest(p: int) -> int:
	if not can_walk(p) or not is_instance_valid(area) or game.life.outings.active(p): return -1
	var at := here(p)
	if not at.is_finite(): return -1
	for i in COUNT:
		if at.distance_squared_to(places[i])>76.: continue
		var v: Vector2 = (at-places[i]).rotated(bearings[i])
		if i in [ICE,VOLLEY]:
			if absf(v.x)<4.96 and v.y>-.76 and v.y<7.77 and (i==VOLLEY or v.y>3.54): return i
		elif i in [TREE,BUNCH,MARKET,FLOOD,FRUIT,BODY]:
			if absf(v.x)<6.33 and absf(v.y)<5.61: return i
		elif at.distance_squared_to(target(i))<10.05: return i
	return -1

func shelter(p: int) -> bool:
	if not is_instance_valid(area) or places.size()!=COUNT: return false
	for i in [CAVE,CABIN]:
		var at := pos(p,i)
		if absf(at.x)<3.34 and at.y> -4.73 and at.y<2.31: return true
	return false

func cards(ui):
	var now: int = game.calendar.season()
	var stamps: int = int(game.life.state().get("travel",0))
	var n := 0
	for i in COUNT: n += (stamps>>i)&1
	ui.describe("계절 여행   ·   "+TAGS[now],"지금은 "+game.calendar.SEASONS[now]+"이에요.  다른 계절의 행사장도 늘 열려 있어요.   ·   도장 %d / 21"%n,"축제는 남쪽 해안에, 아홉 개의 쉼터는 외곽 드라이브 코스에 있어요.")
	if places.size()!=COUNT or not places[0].is_finite(): return
	for j in COUNT:
		var i := (j+3*now)%SOUTH if j<SOUTH else j
		var section: String = TAGS[i/3] if i<SOUTH else B.STOPS[i-SOUTH][0]
		var label: String = section+"   ·   "+NAMES[i]
		ui.card("✓" if stamps&(1<<i) else "%02d"%(j+1),label,GUIDE[i],"길 찾기",ui.route.bind(target(i),NAMES[i]))

func stamp(p: int,i: int):
	var d: Dictionary = game.life.state().duplicate()
	var bit := 1<<i
	if not int(d.get("travel",0))&bit and game.life.edition>=18:
		d.travel = int(d.get("travel",0))|bit
		if game.life.commit(p,d):
			game.life.broadcast("여행 도장   ·   "+NAMES[i])
			return
	say(p,NAMES[i]+"   ·   "+("완료!" if i<SOUTH else "다시 온 걸 환영해요."))

func effect(p: int,i: int,life:=9.):
	level[i] = 8
	remaining[i] = life
	points[i] = mini(9999,points[i]+1)
	dirty = true
	stamp(p,i)

func marker(i: int,j: int) -> Vector2:
	var v := Vector2(-3.91+3.91*j,1.24 if j==1 else -.81)
	if i==BUNCH: v = Vector2(-4.16+4.1*j,2.62 if j==0 else -.91 if j==1 else 1.85)
	if i==FLOOD: v = Vector2(-3.98+3.98*j,1.39)
	if i==MARKET: v = Vector2(-4.36+4.36*j,.18)
	return v

func choice(i: int,rel: Vector2) -> int:
	for j in 3:
		if rel.distance_squared_to(marker(i,j))<3.15: return j
	return -1

func count3(mask: int) -> int:
	return (mask&1)+((mask>>1)&1)+((mask>>2)&1)

func peer_left(p: int):
	rolling[p] = Vector2.INF
	if level[VOW]!=8:
		level[VOW] = 0
		remaining[VOW] = 0.
	cooldown[p] = 0.
	dirty = true
