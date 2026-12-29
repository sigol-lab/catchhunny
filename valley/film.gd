extends "res://valley/star.gd"
## Five independently collectable traces per story. Each is a unique bit
## so two players on different shores can investigate at the same instant.
const Postcards = preload("res://valley/postcards.gd")
const M = preload("res://valley/range_map.gd")
const SPOTS := [Vector2(-485,-489),Vector2(-531,-489),Vector2(-439,-489),Vector2(228,-489),Vector2(481,-489),Vector2(619,-489),Vector2(-94,-410),Vector2(481,-410)]
const SHORE := Vector2(750,-183)
const HALT := Vector2(-740,-1050)
const TITLE := ["풀숲에 남은 스크린","물에 잠긴 승선장","바람골의 마지막 표"]
const WHERE := ["마을 북쪽 순환로","강변 도선 서쪽","바람골 간이역"]
const HINTS := [
	["반쪽 지붕과 두 사람의 그림자가 남았어요.","북쪽 순환로에서 옛 영화관으로 난 실밥이에요.","능선 아래 하얀 천과 벗겨진 붉은 지붕이 겹쳐요.","풀숲 속 전구가 영사실 쪽을 향하고 있어요.","“저기 맨 뒷자리. 그날은 영화를 한 장면도 못 봤어.”"],
	["강에 잠긴 간판과 다 젖은 표가 보여요.","도선에서 남쪽으로 두어 땀 내려가 볼래요?","물 위에 비친 줄무늬가 옛 매표소 모양이에요.","바랜 화살표에 ‘열차 손님은 이쪽’이라고 쓰여 있어요.","“그날 놓친 배 덕분에 두 사람이 한 지붕 아래서 비를 피했지.”"],
	["기차 창가에 젊은 두 사람이 나란히 앉아 있어요.","북서쪽 바람골의 두 갈래 길이 여기서 만나요.","간이역 처마에 승차권과 같은 별 모양이 있어요.","표 아래 작은 글씨가 보여요. ‘돌아올 때는 둘이서’","“마지막 기차엔 두 자리를 붙여서 예약했단다. 다음엔 네 차례야.”"]]
const LEADS := ["별자리 사진관","노을 수선실","눈높이 자국","낡은 이정표","기억의 자리"]
const ALIAS := ["솔","나래"]
const CLUE := ["필름","자수","구도","흔적","기억"]
const DATA := {"v":0,"bits":0,"last":-1}
var prints = Postcards.new()
var site := -1
var distant := {}
var pulse := .0
var tails := {}
var pet_memory := {}

static func valid(d) -> bool:
	return d is Dictionary and d.size()==3 and number(d.get("v"),1,2147483647) and number(d.get("bits"),1,32767) and number(d.get("last"),0,14) and int(d.bits)&(1<<int(d.last))!=0

func sheet() -> Dictionary:
	var d := record()
	return d if d else DATA

func known(k: int,i: int) -> bool:
	return bool(int(sheet().bits)&(1<<(k*5+i)))

func found(k: int) -> bool:
	return k>=0 and k<3 and known(k,4)

func cinema() -> Vector2: return footprints[0][0] if site>=0 and footprints else Vector2.INF

func main(k: int) -> Vector2:
	if not k: return cinema()
	if k==1: return SHORE
	return HALT+Vector2(6.,-9.6)

func at(k: int,i: int) -> Vector2:
	if i<2:
		var shop := 4 if not i else 3
		if game.life.commons.picked(shop/2):
			return game.life.commons.go(shop,Vector3(4.39,0,14.96))
		return Vector2(-93+i*14,-52)
	if i==2: return main(k)+[Vector2(0,11.8),Vector2(-13,5),Vector2(17.,.6)][k]
	if i==3: return main(k)+[Vector2(12.5,4.5),Vector2(-2,-13.),Vector2(-29.,-1.5)][k]
	return main(k)

func next(k: int,i: int) -> int:
	if i>=2: return k
	for j in 3:
		if not known(j,i) and not found(j): return j
	for j in 3:
		if not known(j,i): return j
	return -1

func begin():
	super.begin()
	pulse = 0.
	distant.clear()
	tails.clear()
	pet_memory.clear()

func mount(s):
	super.mount(s)
	distant.clear()
	tails.clear()
	site = choose_plot(SPOTS,Vector2(16.3,15.1))
	if site<0:
		for x in range(-610,625,12):
			if clear_plot(Vector2(x,-487),Vector2(16.3,15.1)):
				footprints.append([Vector2(x,-487),Vector2(16.3,15.1)])
				site = SPOTS.size()
				break
	for k in 3:
		for i in range(2,5):
			if at(k,i).is_finite(): footprints.append([at(k,i),Vector2(1.13,1.13)])
	for i in 2: footprints.append([at(0,i),Vector2(1.1,1.18)])
	refresh_scene()

func stop():
	distant.clear()
	tails.clear()
	super.stop()

func relic(n: Node3D,k: int,i: int):
	var s = game.street()
	if i<2:
		visitor(n,Vector3.ZERO,ALIAS[i],["bunny","fox"][i],i+3)
		var table := Shape.fixed(n,Vector3(1.13,.0,0))
		Shape.part(game,table,Vector3(0,.76,0),Vector3(1.02,.1,.7),"bc8151")
		for side in [-1,1]: Shape.part(game,table,Vector3(.37*side,.36,0),Vector3(.09,.73,.45),"825038")
		for j in 3:
			if i: game.box(n,Vector3(1.13,.875+.087*j,.0),Vector3(.74,.087,.55),["628c78","e9bc57","af644d"][j],.035)
			else: game.cylinder(n,Vector3(1.13,.88+.114*j,0),.302,.096,"535856")
	elif i==2:
		n.rotation.y = (main(k)-at(k,i)).angle_to(Vector2.DOWN)
		for side in [-1,1]:
			game.box(n,Vector3(.134*side,.038,0),Vector3(.132,.043,.318),"eec157",.021)
			Shape.beam(game,n,Vector3(.28*side,.063,.31),Vector3(0,.063,.586),.074,"fff4bf")
		var glint = game.cylinder(n,Vector3(0,.079,.55),.061,.045,"effbc4")
		tails[k*5+i] = glint
	elif i==3:
		var pole := Shape.fixed(n)
		Shape.part(game,pole,Vector3(0,.842,0),Vector3(.128,1.68,.133),"926140")
		Shape.plaque(s,n,Vector3(0,1.49,.0),["시네마","강물표","두 자리"][k],1.67,.49,"4d7465",.21)
		var star = game.box(n,Vector3(0,1.93,0),Vector3(.182,.182,.18),"ffca63",.035)
		star.rotation.z = PI*.25
		tails[k*5+i] = star
		for j in 7:
			Shape.beam(game,n,Vector3(.08*j-.3,0,.131),Vector3(.139*j-.414,.28+sin(j)*.158,.079),.067,"83a560")
	elif k==0:
		# The old light booth stays clear of the screen, parking and aisle.
		for x in [-1.,1.]:
			game.box(n,Vector3(6.+x*.88,1.54,-4.),Vector3(2.06,.14,2.41),"be5745",.051).rotation.z = -.39*x
		var stand := Shape.fixed(n)
		Shape.part(game,stand,Vector3(6.,.65,-4.),Vector3(3.31,1.3,2.36),"a7755a")
		if DisplayServer.get_name()!="headless":
			# Lit ticket hatch in the old booth, flush with its existing wall.
			var glass = game.box(n,Vector3(6.,.798,-2.799),Vector3(2.36,.68,.075),"ffc474",.036)
			glass.material_override = game.lens("ffc474",.65)
			for j in [-1.,0.,1.]: game.box(n,Vector3(6.+1.15*j,.822,-2.74),Vector3(.074,.769,.098),"604132",.023)
			game.box(n,Vector3(6.,.437,-2.739),Vector3(2.775,.103,.42),"8c4836",.044)
			game.box(n,Vector3(6.,1.184,-2.738),Vector3(2.595,.139,.26),"faf0c1",.041)
			game.box(n,Vector3(6.,1.901,-3.999),Vector3(.206,.151,2.48),"8b4935",.054)
			for d in [-1.,1.]:
				game.box(n,Vector3(6.+1.423*d,.547,-2.787),Vector3(.089,1.074,.114),"f5be76",.029)
		for j in 16:
			game.box(n,Vector3(j*.452-3.21,.08,-2.),Vector3(.12,.21+sin(j)*.144,.093),"759052",.021).rotation.z = sin(j)
		Shape.plaque(s,n,Vector3(0,.846,-.52),"달빛 자동차극장",2.54,.528,"725044")
		game.box(n,Vector3(0,.409,-.52),Vector3(.108,.8,.115),"855843")
	elif k==1:
		for x in [-1,1]: game.cylinder(n,Vector3(1.98*x,.848,0),.124,1.7,"8b6551")
		Shape.beam(game,n,Vector3(-2.27,1.13,.0),Vector3(2.18,.824,.0),.148,"467674",.292)
		game.cylinder(n,Vector3(.46,1.5,.0),.356,.126,"d56a41").rotation.x = PI*.5
		game.cylinder(n,Vector3(.46,1.5,.0),.21,.14,"f7d397").rotation.x = PI*.5
	else:
		var table := Shape.fixed(n)
		Shape.part(game,table,Vector3(0,.654,-.5),Vector3(1.1,1.31,.657),"a6443b",.083)
		game.box(n,Vector3(0,1.,-.152),Vector3(.75,.126,.049),"3e3a3d",.017)
		game.box(n,Vector3(0,.97,.018),Vector3(.32,.029,.325),"ffdfa4",.009).rotation.x = .264
		Shape.plaque(s,n,Vector3(0,1.582,-.486),"마지막 표",1.68,.452,"315c5a")
	game.detail_ranges(n)

func refresh_scene():
	if not roads(): return
	for j in 15:
		var k := j/5
		var i := j%5
		if i<2 and k>0: continue
		var pos := at(k,i)
		if not pos.is_finite(): continue
		if distant.has(j):
			if not closest(pos,84. if i!=4 else 132.):
				remove(distant[j])
				distant.erase(j)
				tails.erase(j)
		elif closest(pos,72. if i!=4 else 121.):
			var node = game.group(area,world(pos))
			distant[j] = node
			relic(node,k,i)

func sniff():
	var s = game.street()
	if not s or not s.pets: return
	var pets = s.pets
	for p in 2:
		var id: int = game.life.companions.owners[p]
		if id<0 or id>=pets.animals.size(): continue
		var a: Dictionary = pets.animals[id]
		if id in pets.carried or not is_instance_valid(a.node): continue
		for key in distant:
			var j: int = key%5
			if j<2 or known(key/5,j): continue
			if a.pos.distance_squared_to(at(key/5,j))>19.36: continue
			a.node.head.rotation.x = .391+sin(pulse*7.)*.116
			a.node.head.rotation.z = .115*sin(pulse*5.)
			if pet_memory.get(id,-1)!=key:
				pet_memory[id] = key
				if p==game.my: game.album.announce("킁킁… 근처에 오래된 흔적이 있어요.")
			break

func advance(dt: float):
	if not roads(): return
	wake -= dt
	pulse += dt
	if wake<=0.:
		wake = .378
		refresh_scene()
	if distant.is_empty(): return
	for key in tails:
		var t: Node3D = tails[key]
		t.rotation.y = pulse*1.6
		t.visible = not known(key/5,key%5) or key%5==3
	if not tails.is_empty(): sniff()

func nearest(p: int) -> int:
	if not roads() or not vacant(p): return -1
	for k in 3:
		for i in [4,3,2,1,0]:
			if known(k,i) or (i<2 and k!=next(k,i)): continue
			if near(p,at(k,i),2.81): return k*5+i
	return -1

func aligned(p: int,k: int,dir: Vector2) -> bool:
	return dir.length()>.8 and absf((main(k)-here(p)).angle_to(dir))<.2182

func cue(p: int) -> String:
	var key := nearest(p)
	if key<0: return ""
	if key%5==2:
		if not aligned(p,key/5,flat(-game.cam.global_basis.z)): return "발자국에서 지붕과 능선을 맞춰 보세요."
		return "좌클릭   ·   옛 사진과 겹쳐 보기"
	return "좌클릭   ·   "+LEADS[key%5]+"   ·   "+TITLE[key/5]

func local_action(p: int,key: String) -> String:
	if key!="grab": return ""
	var j := nearest(p)
	if j<0: return ""
	var look := flat(-game.cam.global_basis.z)
	if j%5==2 and not aligned(p,j/5,look): return "miss/%d"%j
	return "inspect/%d/%d"%[j,roundi(look.angle()*1000)]

func act(p: int,a: PackedStringArray):
	if a.size()!=3 or a[0]!="inspect" or not whole(a[1],0,14) or not whole(a[2],-3142,3142) or not roads(): return
	var j := int(a[1])
	var k := j/5
	var i := j%5
	if not vacant(p) or not near(p,at(k,i),2.98) or known(k,i): return
	if i<2 and k!=next(k,i): return
	if i==2 and not aligned(p,k,Vector2.from_angle(int(a[2])*.001)): return
	var d := sheet().duplicate(true)
	d.bits = int(d.bits)|(1<<j)
	d.last = j
	if save(p,d): game.life.broadcast(ALIAS[i]+"   ·   "+HINTS[k][i] if i<2 else HINTS[k][i])

func print_card(k: int,map: bool):
	var ui = game.life.journal
	ui.close_drawing()
	var paper := Control.new()
	ui.drawing = paper
	paper.size = Vector2(1280,720)
	paper.mouse_filter = Control.MOUSE_FILTER_STOP
	ui.add_child(paper)
	ui.block(Rect2(0,0,1280,720),"192c32ed",0,paper)
	ui.block(Rect2(199,54,882,613),"fff1cf",12,paper)
	var t := TextureRect.new()
	t.texture = prints.still(k,map)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.position = Vector2(218,73)
	t.size = Vector2(844,475)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.add_child(t)
	ui.note(paper,("노을 수선실     ✽   " if map else "별자리 사진관     ·   ")+TITLE[k],234,565,656,21,"523d33")
	ui.note(paper,HINTS[k][1 if map else 0],234,606,652,17,"705640")
	game.btn(paper,"덮기",916,579,119,ui.close_drawing)

func cards(ui):
	if hint_off(ui): return
	var last: int = sheet().last
	var tip: String = HINTS[last/5][last%5] if last>=0 else "별자리 사진관 앞 솔에게 빌릴 수 있어요."
	ui.describe(title,"필름 속 두 사람의 이야기를 모아요. 자수와 옛 사진은 소장품 없이 빌려 볼 수 있어요.",tip)
	if not roads():
		ui.card("외출","사진관과 수선실","마을에서 흔적을 조사할 수 있어요.","닫기",ui.close)
		return
	for i in 2:
		if next(0,i)>=0: route_card(ui,"사본",LEADS[i],["필름 한 장에 담긴 기억을 빌려요.","낡은 자수에서 지워진 길을 찾아요."][i],at(0,i))
	for k in 3:
		var start := known(k,0) or known(k,1) or known(k,2) or known(k,3)
		if found(k):
			route_card(ui,"발견",TITLE[k],HINTS[k][4],main(k))
		elif start:
			var target := at(k,3 if known(k,1) or known(k,2) else 2)
			if known(k,3): target = at(k,2)
			if known(k,2) and known(k,3): target = main(k)
			route_card(ui,"탐색",WHERE[k],"낡은 자국과 빛나는 나무 팻말이 남아 있어요.",target)
		for i in 4:
			if known(k,i): ui.card(CLUE[i],TITLE[k],HINTS[k][i],"사본 보기" if i<2 else "",print_card.bind(k,i==1))
