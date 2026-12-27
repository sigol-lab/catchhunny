extends "res://village/chapter.gd"
## Permanent destinations, two removable camps and a shared field guide.
const Plot = preload("res://village/layout.gd")
const Coast = preload("res://village/coast.gd")
const Site = preload("res://village/backroads.gd")
enum { WHEEL, CAROUSEL, ARCADE, BOWL, PICNIC, CAMP, COOK, STARS, SPARKS, KAYAK, SWAN, FISH, DEEP, SWIM, CASTLE, KART, SLED, PHOTO, PITCH, CAMPER }
const SITES := [[-101,474,24,22],
	[-76,478,22,23],
	[-49,476,16,18],
	[-29,467,14,27],
	[-5,467,14,14],
	[7,465,8,9],
	[15,463,7,8],
	[-52,492,12,8],
	[28,470,13,15],
	[50,492,6,8],
	[50,506,6,8],
	[49,471,8,7],
	[31,565,13,11],
	[43,561,8,9],
	[93,459,18,16],
	[262,486,99,53],
	[-326,510,20,68],
	[-48,460,9,9]]
const NAMES := ["노을 대관람차","빙글 회전목마","두더지 오락실","소라 볼링장","소풍 담요","별숲 야영장","야외 부엌","별자리 망원경","바닷가 불꽃놀이","둘이 타는 카약","오리 페달 보트","강태공 나루","갯바위 바다낚시","해수욕장","모래성 만들기","갈매기 카트장","솔잎 썰매장","오늘의 네 컷","우리 텐트","작은 캠핑카"]
const GUIDE := ["같은 칸에 타고 가장 높은 곳에서 마을 내려다보기","마음에 드는 말에 올라 리듬을 맞춰 봐요","반짝이는 두더지가 가운데 왔을 때 톡","한 레인씩 맡아 방향을 정하고 힘을 실어 굴려요","과일과 샌드위치를 꺼내 둘만의 식탁을 차려요","장작불에 마시멜로를 구워 나눠 먹어요","물고기를 가져오면 생선 요리도 만들 수 있어요","망원경을 돌려 반짝이는 별을 하나씩 이어요","불씨를 모아 두 사람의 색으로 밤하늘을 물들여요","노를 저어 물살을 가르는 2인승 카약","둘이 나란히 앉아 페달을 밟아 봐요","강물에 찌를 띄우고 물결을 살펴보세요","강과 다른 바닷물고기가 살아요","물에 뛰어들어 부표를 돌고 수영해요","물이 들어오기 전에 탑 위에 깃발을 올려요","코너를 돌아 두 바퀴를 먼저 달려요","비탈에서 다섯 쌍의 깃발 사이를 통과해요","직접 한 컷씩 찍어 앨범에 한 장으로 저장","빈 잔디밭에 텐트를 펴요","캠핑카와 접이식 테이블을 펼쳐요"]
const SPECIES := ["피라미","붕어","쏘가리","강준치","잉어","금빛 송어","전갱이","노래미","돌돔","갈치","참돔","은빛 농어"]
const PLATES := ["딸기 샌드위치","모닥불 꼬치","버섯 크림수프","허브 생선구이","바닷가 스튜","별사탕 토스트"]
const RIVER := [KAYAK,SWAN,FISH]
const SURF := [Vector2(46,593),Vector2(58,591),Vector2(67,606),Vector2(49,612),Vector2(34,605),Vector2(27,597)]
const SEATED := [WHEEL,CAROUSEL,PICNIC,CAMP,KAYAK,SWAN,FISH,DEEP,KART,SLED,PITCH,CAMPER]
const BUOYS := [Vector2(59,454),Vector2(66,462),Vector2(58,479),Vector2(66,488),Vector2(59,503),Vector2(66,510)]
var sites := []
var control := [-1,-1]
var stamp := [0,0]
var game_time := 0.
var camps := [[],[]]
var private_photos := [[],[]]
var taking := false
var layout_id := 0
var prepared := false
var duties := []
var destinations := []
var layout_timer := 0.
var signs := []
var visual := preload("res://village/promenade.gd").new()
var bowling := preload("res://village/lanes.gd").new()

static func clean(v: Dictionary) -> bool:
	if not number(v.get("fish",0),0,4095) or not number(v.get("dishes",0),0,63): return false
	if not number(v.get("datebook",0),0,1048575): return false
	if not v.has("camp"): return true
	if not v.camp is Array or v.camp.size()!=2: return false
	for a in v.camp:
		if not a is Array or (not a.is_empty() and (not ints(a,2,-2899,2899) or absf(a[1])>=2400)): return false
	return true

func active(p: int) -> bool:
	return control[p]>=0

func seated(p: int) -> bool:
	return control[p] in SEATED

func directed(p: int) -> bool:
	return control[p] in [ARCADE,BOWL,KART,SLED,STARS]

func begin():
	control.fill(-1)
	stamp.fill(0)
	private_photos = [[],[]]
	taking = false
	sites.resize(NAMES.size())
	destinations.resize(NAMES.size())
	signs.resize(NAMES.size())
	for i in NAMES.size():
		sites[i] = Vector2(SITES[i][0],SITES[i][1]) if i<SITES.size() else Vector2.INF
		destinations[i] = entry(i)
	layout_id = -1
	prepared = false
	game_time = 0.
	duties = [{},{}]
	camps = [[],[]]

func stop():
	for p in 2:
		if active(p) and authority(): detach(p)
	bowling.clear()
	visual.clear()
	control.fill(-1)
	private_photos = [[],[]]
	layout_id = -1
	prepared = false
	super.stop()

func entry(i: int) -> Vector2:
	if not sites[i].is_finite(): return Vector2.INF
	return sites[i]+Vector2(0,[3.5,6.6,2.,11.,2.6,3.,2.6,2.,3.,.0,.0,0.,-2.,.0,4.,22.5,-30.,2.8,2.6,2.6][i])

func fits(pos: Vector2,half: Vector2,tag: String) -> bool:
	var idx = game.village.index
	for o in idx.fixed:
		if o[2]==tag: continue
		if absf(pos.x-o[0].x)>=half.x+o[1].x or absf(pos.y-o[0].y)>=half.y+o[1].y: continue
		return false
	for cell in idx.cells.values():
		for row in cell:
			if Plot.intersects(pos,half,0,Plot.point(row),Plot.extent(row),Plot.yaw(row)): return false
	return true

func reserve(pos: Vector2,size: Vector2,tag: String):
	var idx = game.village.index
	for row in idx.fixed:
		if row[2]==tag:
			row[0] = pos
			row[1] = size*.5
			return
	idx.reserve(pos,size,tag)

func mount(s):
	super.mount(s)
	if sites.is_empty(): begin()
	bowling.clear()
	visual.clear()
	signs.fill(null)
	for i in SITES.size():
		var origin := Vector2(SITES[i][0],SITES[i][1])
		var extent := Vector2(SITES[i][2],SITES[i][3])
		sites[i] = origin
		# Retain older decorations, keeping water sports against the bank.
		var found := false
		for r in [0.,5.,9.,14.,22.,32.,45.,65.,84.]:
			for j in (1 if r==0 else 16):
				var center: Vector2 = origin+Vector2.RIGHT.rotated(TAU*j/16.)*r
				if i in RIVER and (absf(center.x-origin.x)>.01 or center.y>509 or center.y<449): continue
				if i==DEEP and (absf(center.y-origin.y)>.01 or center.x>38): continue
				if i==SWIM and (absf(center.y-origin.y)>5 or center.x>52): continue
				if not Coast.contains(center) or not Site.inner(center) or not fits(center,extent*.5,NAMES[i]): continue
				sites[i] = center
				found = true
				break
			if found: break
		reserve(sites[i],extent,NAMES[i])
		destinations[i] = entry(i)
	layout_id = -1
	prepared = true
	refresh_camp()

func refresh_camp():
	var state: Dictionary = game.life.state()
	var revision: int = state.get("rev",0)
	if layout_id==revision: return
	layout_id = revision
	var snapshot: Array = state.get("camp",[[],[]])
	for c in 2:
		var i: int = PITCH+c
		if camps[c]==snapshot[c] and (snapshot[c].is_empty() or is_instance_valid(signs[i])): continue
		camps[c] = snapshot[c].duplicate()
		if is_instance_valid(signs[i]):
			signs[i].queue_free()
			signs[i] = null
		if camps[c].is_empty():
			for row in game.village.index.fixed.duplicate():
				if row[2]==NAMES[i]: game.village.index.fixed.erase(row)
			sites[i] = Vector2.INF
		else:
			sites[i] = Vector2(camps[c][0],camps[c][1])*.25
			reserve(sites[i],Vector2(7.6,7.2),NAMES[i])
		destinations[i] = entry(i)

func camp(p: int,i: int,moving: bool):
	if active(p) or not can_walk(p) or i not in [PITCH,CAMPER] or not prepared: return
	var c := i-PITCH
	var data: Dictionary = game.life.state().duplicate()
	data.camp = camps.duplicate(true)
	if not moving:
		if control.has(i) or not near(p,sites[i],8.): say(p,"야영장을 비우고 근처에서 접어 주세요.")
		else:
			data.camp[c] = []
			if game.life.commit(p,data): refresh_camp()
		return
	if sites[i].is_finite(): return
	var pos := (here(p)+Vector2.UP*3.).snapped(Vector2.ONE*.25)
	if not pos.is_finite(): return
	var found := false
	for shifted in [Vector2.ZERO,Vector2(3,0),Vector2(-3,0),Vector2(0,-3),Vector2(0,4),Vector2(4,3),Vector2(-4,3),Vector2(4,-3),Vector2(-4,-3)]:
		var at: Vector2 = pos+shifted
		if absf(at.x-62.)>=13. and fits(at,Vector2(3.8,3.6),NAMES[i]):
			pos = at
			found = true
			break
	if not found:
		say(p,"도로와 강에서 조금 더 떨어진 빈 땅이 좋아요.")
		return
	for side in [Vector2(-4,-4),Vector2(4,-4),Vector2(4,4),Vector2(-4,4)]:
		if not Site.inner(pos+side) or not Coast.contains(pos+side):
			say(p,"평평한 마을 땅에 자리를 잡아 주세요.")
			return
	data.camp[c] = [roundi(pos.x*4.),roundi(pos.y*4.)]
	if game.life.commit(p,data):
		refresh_camp()
		game.life.broadcast(NAMES[i]+" 준비 끝! 수첩에서 길을 찾을 수 있어요.")

func card_camp(i: int):
	game.life.ask("dates/"+("fold" if sites[i].is_finite() else "pitch")+"/"+str(i))

func cards(ui):
	var d: Dictionary = game.life.state()
	ui.describe("오늘 어디 갈까?","남쪽 해안에서 나란히 앉거나 한 명씩 즐겨 보세요.  ·  왼쪽 클릭으로 시작","게임을 떠나도 둘이 발견한 물고기와 레시피는 남아요.")
	if sites.size()!=NAMES.size(): return
	for i in NAMES.size():
		var played := bool(int(d.get("datebook",0))&(1<<i))
		var tag := "✓" if played else "%02d"%(i+1)
		if i>=PITCH:
			ui.card(tag,NAMES[i],GUIDE[i],"여기 펼치기" if not sites[i].is_finite() else "접어 두기",card_camp.bind(i))
			if not sites[i].is_finite(): continue
		ui.card(tag,NAMES[i],GUIDE[i],"길 찾기",ui.route.bind(destinations[i],NAMES[i]))
	for j in 2:
		var records := []
		for k in 6:
			var id: int = j*6+k
			records.append(SPECIES[id] if int(d.get("fish",0))&(1<<id) else "?")
		ui.card("강" if j==0 else "바다","우리의 낚시 도감","  ·  ".join(records),"낚시하러",ui.route.bind(destinations[FISH+j],NAMES[FISH+j]))
	var tried := []
	for k in PLATES.size(): tried.append(PLATES[k] if int(d.get("dishes",0))&(1<<k) else "?")
	ui.card("맛","함께 만든 요리","  ".join(tried),"요리하러",ui.route.bind(destinations[COOK],NAMES[COOK]))

func detach(_p: int):
	pass
