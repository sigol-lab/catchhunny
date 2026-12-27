extends "res://village/chapter.gd"
## Gifts are invitations. No branch writes the other player's wardrobe.
const Clothes = preload("res://home/outfit.gd")
const NOTES := ["도와줘서 고마워","오늘도 고생했어","내가 운전할게","작업은 잠깐 쉬자","다음 여행도 같이 가자","좋아해"]
const TOKENS := ["튤립 한 다발","수고한 날의 도넛","작은 자동차","따뜻한 코코아","종이비행기","마음 초콜릿"]
const TINT := ["ef8581","d59558","5380b2","ac826b","7bc0b1","e2678d"]
const PLAY = preload("res://jobs/playful.gd")
var parcel := [-1,-1]
var opened := [false,false]
var stamp := [0,0]
var decor := [null,null]
var shown := [-1,-1]
var last := [-10.,-10.]
var flash := [.0,.0]
var pulse := 0.

func begin():
	for p in 2: clear(p)
	stamp.fill(0)
	last.fill(-10.)
	pulse = 0.

func clear(p: int):
	parcel[p] = -1
	opened[p] = false
	shown[p] = -1
	flash[p] = 0.
	if is_instance_valid(decor[p]): decor[p].queue_free()
	decor[p] = null

func stop():
	for p in 2: clear(p)
	super.stop()

func cards(ui):
	var p: int = game.my
	var j := 1-p
	var n: int = parcel[p]
	ui.describe("작은 선물","상대를 위한 깜짝 선물이나 코디를 골라 보세요. 보내고 나면 상대가 직접 열 수 있어요.","둘이 가까이 있으면 직접 건네요. 옷은 받은 사람이 입어 보고 저장해요.")
	if n<0:
		ui.card("편지","도착한 선물이 없어요",game.CREW[j]+"에게 한 발 먼저 마음을 전해 보세요.","기다리는 중")
	elif not opened[p]:
		ui.card("도착",game.CREW[j]+"의 깜짝 선물","리본을 풀면 내용물을 볼 수 있어요.","열어 보기",open_one.bind(p,stamp[p]))
	elif n<TOKENS.size():
		ui.card("나",TOKENS[n],"“"+NOTES[n]+"”  ·  "+game.CREW[j],"답례하기",give.bind((n+1)%TOKENS.size()))
	else:
		ui.card("옷",Clothes.SET_NAMES[n-TOKENS.size()],"내 캐릭터 색은 그대로 두고 옷만 미리 입어요.","입어 보기",preview.bind(n-TOKENS.size()))
	for k in TOKENS.size():
		ui.card("선물",TOKENS[k],NOTES[k],"포장하기",give.bind(k))
	for k in Clothes.SETS.size():
		ui.card("코디",Clothes.SET_NAMES[k],game.CREW[j]+"에게 잘 어울릴 오늘의 옷차림","추천하기",give.bind(TOKENS.size()+k))

func open_one(p: int,id: int):
	if p==game.my:
		game.life.ask("together/open/"+str(id))

func give(n: int):
	var j: int = 1-game.my
	game.life.ask("together/gift/%d/%d"%[n,stamp[j]])

func preview(n: int):
	var p: int = game.my
	if not opened[p] or n<0 or n>=Clothes.SETS.size() or parcel[p]!=TOKENS.size()+n: return
	game.life.journal.close()
	game.wardrobe.open()
	if game.wardrobe.visible(): game.wardrobe.choose(n)

func act(p: int,parts: PackedStringArray):
	if parts.size()<2 or not parts[1].is_valid_int(): return
	var n := int(parts[1])
	var j := 1-p
	if parts[0]=="open" and n==stamp[p] and parcel[p]>=0 and not opened[p]:
		opened[p] = true
		flash[p] = 9.
		say(p,NOTES[parcel[p]] if parcel[p]<TOKENS.size() else "내 옷장에서 미리 입을 수 있어요.")
		say(j,game.CREW[p]+"가 선물을 열었어요!")
		send()
		return
	if parts[0]!="gift" or parts.size()!=3 or not parts[2].is_valid_int() or int(parts[2])!=stamp[j]: return
	if n<0 or n>=TOKENS.size()+Clothes.SETS.size() or pulse-last[p]<1.16: return
	if parcel[j]>=0 and not opened[j]:
		say(p,"아직 포장된 선물이 남아 있어요.")
		return
	last[p] = pulse
	clear(j)
	parcel[j] = n
	stamp[j] += 1
	say(p,game.CREW[j]+"에게 선물을 보냈어요.")
	say(j,"깜짝 선물이 왔어요!  ·  {수첩}  작은 선물")
	var u = game.current(p)
	if u==game.current(j) and not u.playtime.kind[p] and not u.playtime.kind[j]:
		u.playtime.do_action(u,p,PLAY.Act.STYLE if n>=TOKENS.size() else PLAY.Act.PRESENT)
	send()

func pack() -> Dictionary:
	return {"g":parcel,"r":stamp,"o":[int(opened[0]),int(opened[1])]}

func read(data: Dictionary):
	if not ints(data.get("g"),2,-1,TOKENS.size()+Clothes.SETS.size()-1) or not ints(data.get("r"),2,0,2147483647) or not ints(data.get("o"),2,0,1): return
	for p in 2:
		if data.r[p]<stamp[p]: continue
		if data.r[p]!=stamp[p]: clear(p)
		parcel[p] = int(data.g[p])
		stamp[p] = int(data.r[p])
		if data.o[p] and not opened[p]: flash[p] = 9.
		opened[p] = bool(data.o[p])

func advance(dt: float):
	pulse += dt
	for p in 2:
		if parcel[p]<0: continue
		flash[p] -= dt
		var u = game.current(p)
		var mode: int = -1 if not opened[p] else parcel[p]
		if not is_instance_valid(decor[p]) or decor[p].get_parent()!=u or shown[p]!=mode:
			if is_instance_valid(decor[p]): decor[p].queue_free()
			decor[p] = game.group(u)
			shown[p] = mode
			wrap_gift(decor[p],mode)
		var node: Node3D = decor[p]
		node.visible = not u.seat[p] and not game.life.outings.active(p) and (flash[p]>0. or not opened[p] and p==game.my)
		if not node.visible: continue
		node.position = u.players[p].position+Vector3(.768,2.114+.106*sin(pulse*3.12),0.)
		node.rotation.y = pulse*2.29
		node.scale = Vector3.ONE*(1.03 if flash[p]>0. else .67)

func wrap_gift(n,k: int):
	if k<0:
		game.box(n,Vector3.ZERO,Vector3(.44,.33,.37),"e8656f")
		game.box(n,Vector3.UP*.14,Vector3(.489,.115,.417),"f2a592")
		for side in [-1,1]:
			game.box(n,Vector3.ZERO,Vector3(.071,.407,.427),"fad891").rotation.y = side*PI*.25+PI*.25
			game.ball(n,Vector3(side*.067,.244,0),Vector3(.173,.126,.086),"f9e49f").rotation.z = side*.42
		return
	if k>=TOKENS.size():
		game.box(n,Vector3.ZERO,Vector3(.329,.423,.198),"e7c498")
		for side in [-1,1]: game.box(n,Vector3(side*.21,.104,0),Vector3(.144,.216,.193),"e7c498").rotation.z = side*.53
		return
	var tint: String = TINT[k]
	match k:
		0:
			for side in [-1,0,1]:
				game.box(n,Vector3(side*.053,0,0),Vector3(.029,.467,.023),"559069").rotation.z = -side*.302
				game.ball(n,Vector3(side*.119,.258,.052*side),Vector3(.166,.231,.153),tint if side!=1 else "ffc455")
		1:
			for j in 14: game.ball(n,Vector3(.192*sin(j*TAU/14.),.192*cos(j*TAU/14.),0),Vector3.ONE*.142,tint if j%2 else "f69c7e")
		2:
			game.box(n,Vector3.ZERO,Vector3(.47,.185,.257),tint)
			game.box(n,Vector3.UP*.11,Vector3(.32,.171,.235),"8ccfd3")
			for x in [-.14,.14]:
				for z in [-.13,.13]: game.ball(n,Vector3(x,-.093,z),Vector3.ONE*.137,"374451")
		3:
			game.cylinder(n,Vector3.ZERO,.162,.353,"f9e3d4")
			game.cylinder(n,Vector3.UP*.181,.14,.014,tint)
			game.ball(n,Vector3(.187,0,0),Vector3(.117,.199,.087),"f9e3d4")
		4:
			for side in [-1,1]: game.box(n,Vector3(side*.11,0,0),Vector3(.244,.044,.471),tint).rotation.y = -side*.42
		5:
			for side in [-1,1]: game.ball(n,Vector3(side*.082,0,0),Vector3(.254,.399,.204),tint).rotation.z = -side*.71
