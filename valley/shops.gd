extends "res://valley/chapter.gd"
## Four independently owned businesses. Wholesale crates are single physical
## tickets. Stock and salaries move on completed visits, never on wall time.
const F = preload("res://valley/finds.gd")
const Decor = preload("res://valley/storefront.gd")
const Plan = preload("res://valley/floor_plan.gd")
const COST := [1350,1650,2180,1780]
const WHOLESALE := [110,235,268,144]
const INCOME := [83,151,183,106]
const UNIT := ["원두","생활 소품","정비 부품","세정제"]
const SERVICE := ["커피 내리기","포장하기","엔진 점검","거품 세차"]
const WAGES := [105,153,192,147]
const SIZE0 := Vector3(1.21,.974,.969)
const FIRST := 15
const CASES := 4
const MAX_STOCK := 12
const TOTAL := 4
enum { OWN, COLOR0, OPEN_AT, CLOSE_AT, STOCK, STAFF, ORDER, PX, PZ, ORDERS, DOORS, HIRES }
enum { NONE, ENTER, WAIT, WORK, LEAVE }
const RANGE0 := [[0,1],[0,5],[0,23],[0,23],[0,12],[0,6],[0,1],[-228000,228000],[-150000,150000],[0,9999999],[0,1],[0,999999]]
const GRID := [[0,11],[-310,310],[-237,237],[0,3],[1,1]]
const TIMES := [[6,18],[8,22],[18,6],[0,0]]
var parcels := {}
var warehouse: Node3D
var choices := -1
var last_idx := -1
var dirty := false
var timeout := .0
var interval := .0
var next_save := .0
var visitors := []
var path := {}
var queued := {}
var default0 := empty()
var widget_version := -1

static func vacant_row(j: int) -> Array:
	return [0,j,6,18,0,0,0,0,0,0,0,0]

static func empty() -> Dictionary:
	var data := {"v":0,"stores":[],"names":[],"rooms":[]}
	for j in TOTAL:
		data.stores.append(vacant_row(j))
		data.names.append(Decor.DEFAULT[j])
		data.rooms.append([])
	return data

static func safe_label(label) -> bool:
	if not label is String or label.is_empty() or label.length()>12 or label.strip_edges()!=label: return false
	for i in label.length():
		var rune: int = label.unicode_at(i)
		if rune>=48 and rune<=57 or rune>=65 and rune<=90 or rune>=97 and rune<=122 or rune>=44032 and rune<=55203 or rune>=12593 and rune<=12643: continue
		if label[i] not in [" ","-",".","·","&","!"]: return false
	return true

static func fits(rows: Array) -> bool:
	var rects := []
	var half := Decor.AREA*.5
	for row in rows:
		var prop: Array = Decor.PIECES[row[0]]
		var span := Vector2(prop[1],prop[2]) if int(row[3])%2==0 else Vector2(prop[2],prop[1])
		var center := Vector2(row[1],row[2])
		var box := Rect2(center-span*.5,span)
		if not Rect2(-half,Decor.AREA).encloses(box): return false
		for other in rects:
			if other.intersects(box): return false
		rects.append(box)
	return true

static func valid(d) -> bool:
	if not d is Dictionary or d.size()!=4 or not number(d.get("v"),1,2147483647): return false
	if not d.get("rooms") is Array or d.rooms.size()!=TOTAL or not d.get("names") is Array or d.names.size()!=TOTAL: return false
	if not rows_ok(d.get("stores"),TOTAL,RANGE0) or d.stores.size()!=TOTAL: return false
	for j in TOTAL:
		if not safe_label(d.names[j]) or not rows_ok(d.rooms[j],18,GRID) or not fits(d.rooms[j]): return false
		var row: Array = d.stores[j]
		if not row[OWN] and (to_ints(row)!=vacant_row(j) or not d.rooms[j].is_empty() or d.names[j]!=Decor.DEFAULT[j]): return false
		if row[ORDER] and row[STOCK]>MAX_STOCK-CASES: return false
		if not row[ORDER] and (row[PX] or row[PZ]): return false
		if row[STAFF] and not row[HIRES]: return false
	return true

func book() -> Dictionary:
	var d := record()
	return default0 if d.is_empty() else d

func definition(slot: int,k: int) -> Array:
	return [UNIT[k]+" 입고 상자",SIZE0,[53,124,155,83][k],0] if slot==k+FIRST and k>=0 and k<TOTAL else []

func dress(n: Node3D,k: int,_look: int):
	Decor.order_case(game,n,k)

static func bay(k: int) -> Vector2:
	return Decor.STRIP+Vector2(-5.4+3.6*k,2.14)

static func dock(k: int) -> Vector2:
	return Decor.PLOTTED[k]+Decor.PAD

func location(k: int) -> Vector2:
	var b = game.life.haul.body(k+FIRST)
	if b: return flat(b.position)
	var row: Array = book().stores[k]
	return Vector2(row[PX],row[PZ])*.01 if row[ORDER] else bay(k)

func counter(k: int) -> Vector2:
	return Decor.PLOTTED[k]+flat(Decor.CENTER)

func begin():
	parcels.clear()
	visitors.clear()
	for k in TOTAL:
		visitors.append({"phase":0,"t":0.,"patron":0,"epoch":0,"service":-1,"piece":-1,"cool":3.2+k*.3})
	path.clear()
	queued.clear()
	last_idx = -1
	choices = -1
	interval = 0.
	next_save = 20.
	timeout = 0.
	dirty = false

func mount(s):
	super.mount(s)
	warehouse = null
	parcels.clear()
	path.clear()
	interval = 0.
	last_idx = -1
	if not authority() and not queued.is_empty(): read(queued)

func stop():
	warehouse = null
	visitors.clear()
	path.clear()
	queued.clear()
	parcels.clear()
	super.stop()

func resume():
	interval = 0.
	if not authority() and not queued.is_empty(): read(queued)

func hour() -> int:
	var c = game.calendar
	var t: float = c.offset()
	if t<c.DAY: return 6+floori(t*12./c.DAY)
	return (18+floori((t-c.DAY)*12./c.NIGHT))%24

func open(row: Array) -> bool:
	if not row[OWN] or not row[DOORS]: return false
	var start: int = row[OPEN_AT]
	var end: int = row[CLOSE_AT]
	var h := hour()
	return start==end or (h>=start and h<end if start<end else h>=start or h<end)

func displayed() -> int:
	var docs: Array = game.life.finds.sheet().rows
	for i in docs.size():
		if docs[i][F.PLACE]==F.DISPLAY: return i
	return -1

func position_crate(k: int,d: Dictionary) -> bool:
	var row: Array = d.stores[k]
	if not row[ORDER]: return false
	var b = game.life.haul.body(FIRST+k)
	if not b or not b.position.is_finite() or not game.life.bounded(flat(b.position)): return false
	var x := roundi(b.position.x*100.)
	var z := roundi(b.position.z*100.)
	if absi(row[PX]-x)+absi(row[PZ]-z)<9: return false
	row[PX] = x
	row[PZ] = z
	return true

func checkpoint_now():
	if not roads() or not authority() or record().is_empty(): return
	var next := book().duplicate(true)
	var changed := false
	for k in TOTAL:
		if position_crate(k,next): changed = true
	if changed: save(0,next)

func protect():
	var idx = game.village.index
	if not idx or last_idx==idx.get_instance_id(): return
	last_idx = idx.get_instance_id()
	for row in idx.fixed:
		if row[2]=="가게 앞 하역장을 비워 주세요": return
	idx.reserve(Decor.STRIP,Vector2(18.6,12.5),"가게 앞 하역장을 비워 주세요")
	for p in Decor.PLOTTED: idx.reserve(p+Vector2(.96,1.),Vector2(17.72,15.02),"가게 앞 하역장을 비워 주세요")

func restock(k: int):
	var row: Array = book().stores[k]
	var h = game.life.haul
	var id := FIRST+k
	var b = h.body(id)
	if not row[ORDER]:
		if b: h.erase(id)
		return
	var pos := location(k)
	if not b:
		if closest(pos,57.): h.make(id,k,k,point(pos,.674))
		return
	if h.pinned(id) or game.life.rigging.tied(0,id+200): return
	if not closest(pos,118.) and b.linear_velocity.length_squared()<.01:
		checkpoint_now()
		if location(k).distance_to(Vector2(book().stores[k][PX],book().stores[k][PZ])*.01)<.17: h.erase(id)
		return
	if dock(k).distance_to(pos)>2.38 or b.position.y>1.25 or b.linear_velocity.length()>1.1: return
	for p in 2:
		if not near(p,dock(k),7.1): continue
		var d := book().duplicate(true)
		d.stores[k][STOCK] += CASES
		d.stores[k][ORDER] = 0
		d.stores[k][PX] = 0
		d.stores[k][PZ] = 0
		if save(p,d):
			h.erase(id)
			h.publish()
			game.life.broadcast(d.names[k]+"  ·  "+UNIT[k]+" 4개 입고")
		return

func stock_art(k: int,row: Array,store: Dictionary):
	var idx := displayed() if k==1 else -1
	var stamp := [row[STOCK],row[OWN],idx]
	if idx>=0: stamp.append(game.life.finds.sheet().rows[idx][F.DYE])
	if store.stock==stamp: return
	store.stock = stamp
	remove(store.goods)
	var n = game.group(store.root,Vector3(-3.667,.639,3.296))
	store.goods = n
	if not row[OWN]: return
	if idx>=0:
		var scale0 := minf(1.,minf(3.42/F.A.SIZE[idx].x,2.02/F.A.SIZE[idx].z))
		var parent = game.group(n,Vector3.UP*F.A.SIZE[idx].y*.5*scale0)
		parent.scale = Vector3.ONE*scale0
		game.life.finds.dress(parent,idx,31|(stamp[3]<<5))
	else:
		for j in row[STOCK]:
			var at := Vector3((j%4-1.5)*.788,.179,(j/4-1)*.68)
			match k:
				0:
					game.box(n,at,Vector3(.339,.37,.37),"c88856",.049)
					game.box(n,at+Vector3.BACK*.188,Vector3(.229,.148,.029),"fff1de",.013)
				1:
					game.box(n,at,Vector3(.631,.358,.502),Decor.COATS[j%6],.038)
					game.box(n,at+Vector3.BACK*.23,Vector3(.213,.064,.082),"f5d080",.026)
				2:
					game.cylinder(n,at,.267,.34,"353736")
					Shape.surface(game,game.cylinder(n,at+Vector3.UP*.164,.159,.026,"979d95"),"979d95",.56,.28)
				_:
					game.cylinder(n,at,.183,.358,"6ea9be")
					game.cylinder(n,at+Vector3.UP*.204,.096,.082,"37516d")
	game.batch_props(n)
	game.detail_ranges(n)

func storefront(k: int):
	var s = game.street()
	var store: Dictionary = parcels[k]
	var d := book()
	var row: Array = d.stores[k]
	var status := int(open(row)) if row[OWN] else -1
	var style := [status,d.names[k],row[COLOR0]]
	if store.style!=style:
		store.style = style
		Decor.signboard(s,store,k,row[COLOR0],d.names[k],status)
	var hide_upper := near(game.my,Decor.PLOTTED[k],9.45)
	store.awning.visible = not hide_upper
	store.roof.visible = not hide_upper
	store.glass.visible = not hide_upper
	store.within = closest(Decor.PLOTTED[k],31.)
	store.staff.visible = status==1 and row[STAFF]>0
	if store.layout!=d.rooms[k]:
		store.layout = d.rooms[k].duplicate(true)
		Decor.layout(game,store,store.layout)
	stock_art(k,row,store)

func stream():
	protect()
	var s = game.street()
	var built := false
	if not is_instance_valid(warehouse) and closest(Decor.STRIP,71.):
		warehouse = game.group(area,point(Decor.STRIP))
		Decor.wholesale(s,warehouse)
		built = true
	if is_instance_valid(warehouse) and not closest(Decor.STRIP,124.):
		remove(warehouse)
		warehouse = null
	for k in TOTAL:
		if authority(): restock(k)
		if parcels.has(k):
			if not closest(Decor.PLOTTED[k],119.):
				remove(parcels[k].root)
				parcels.erase(k)
				path.erase(k)
				continue
			storefront(k)
			continue
		if not built and closest(Decor.PLOTTED[k],64.):
			if is_instance_valid(s.avenue):
				s.avenue.clear_patch(code+str(k),Decor.PLOTTED[k]+Vector2(.91,1.34),Vector2(8.23,6.81))
			parcels[k] = Decor.front(s,area,k)
			storefront(k)
			built = true
	interval = .043 if built else .289

func available_order(k: int) -> bool:
	var row: Array = book().stores[k]
	return open(row) and (row[STOCK]>0 or (k==1 and displayed()>=0))

func phase(k: int,next: int):
	var a: Dictionary = visitors[k]
	a.phase = next
	a.t = 0.
	a.epoch = (a.epoch+1)%10000000
	if next==NONE:
		a.cool = 13.9+float((k*13+int(a.epoch))%11)
		a.service = -1
		a.piece = -1
	elif next==ENTER:
		a.patron = (a.patron+1+2*k)%7
		a.piece = displayed() if k==1 else -1
	dirty = true

func tender(p: int,k: int,e: int):
	var a: Dictionary = visitors[k]
	if a.epoch!=e or a.phase!=WAIT or not available_order(k): return
	if p==2 and not book().stores[k][STAFF]: return
	if p<2 and (not vacant(p) or not near(p,counter(k),3.22)): return
	a.service = p
	phase(k,WORK)
	flush_live()

func sell(k: int) -> bool:
	var a: Dictionary = visitors[k]
	var p: int = a.service if a.service<2 else 0
	if not available_order(k) or p<0: return false
	if a.piece>=0:
		var finds = game.life.finds
		var i: int = a.piece
		if k!=1 or displayed()!=i: return false
		var sheet: Dictionary = finds.sheet().duplicate(true)
		var row: Array = sheet.rows[i]
		row[F.PLACE] = F.SOLD
		row[F.DAY] = finds.day()
		var price0: int = finds.price(i)*118/100
		if not finds.save(p,sheet,"counter",i,"가구점 · "+F.A.LABEL[i],price0): return false
		game.life.broadcast("가구점 판매  ·  "+F.A.LABEL[i]+"  +%d코인"%price0)
		return true
	var d := book().duplicate(true)
	var row: Array = d.stores[k]
	if row[STOCK]<=0 or (a.service==2 and row[STAFF]<=0): return false
	row[STOCK] -= 1
	row[ORDERS] += 1
	if a.service==2: row[STAFF] -= 1
	if not save(p,d,"sale",k+(4 if a.service==2 else 0),Decor.TITLES[k]+" · 매출",INCOME[k]): return false
	game.life.broadcast(d.names[k]+"  ·  매출  +%d코인"%INCOME[k])
	return true

func customer(k: int,dt: float):
	var a: Dictionary = visitors[k]
	var efficient: bool = parcels.has(k) and parcels[k].within
	if a.phase==NONE:
		if not efficient or not authority() or not available_order(k): return
		a.cool -= dt
		if a.cool<=0.: phase(k,ENTER)
		return
	if not efficient: return
	a.t += dt
	if not authority(): return
	if a.phase!=LEAVE and (not available_order(k) or (k==1 and displayed()!=a.piece)):
		phase(k,LEAVE)
		return
	match a.phase:
		ENTER:
			if a.t>=4.46: phase(k,WAIT)
		WAIT:
			if a.t>=2.7 and book().stores[k][STAFF]>0: tender(2,k,a.epoch)
			elif a.t>44.: phase(k,LEAVE)
		WORK:
			if a.t>=[1.78,1.288,3.36,3.49][k]:
				if not sell(k): say(0,"주문을 마무리하지 못해 재고를 보존했어요.")
				phase(k,LEAVE)
				interval = 0.
		LEAVE:
			if a.t>=4.46: phase(k,NONE)

func show_person(k: int):
	var a: Dictionary = visitors[k]
	var store: Dictionary = parcels[k]
	if not store.within: return
	if store.staff.visible: store.staff.pose(game.life.pulse,6.)
	if a.phase==NONE:
		if path.has(k):
			remove(path[k].root)
			path.erase(k)
		return
	if path.has(k) and path[k].id!=a.patron:
		remove(path[k].root)
		path.erase(k)
	if not path.has(k):
		var node = game.group(store.root)
		var actor = Decor.actor(game.street(),node,a.patron,"손님",Vector3.ZERO)
		var bag = game.group(actor.hands[0],Vector3(.1,-.26,0))
		game.box(bag,Vector3.ZERO,Vector3(.423,.407,.245),Decor.COATS[k],.046)
		for side in [-1.,1.]:
			Shape.beam(game,bag,Vector3(side*.116,.188,0),Vector3(side*.116,.383,0),.032,"8b6938")
		Shape.beam(game,bag,Vector3(-.116,.38,0),Vector3(.116,.38,0),.028,"8b6938")
		path[k] = {"root":node,"npc":actor,"id":a.patron,"bag":bag}
		if k>=2: path[k].van = Decor.demo_car(game,node,k)
		if k==0:
			var cup = game.group(node,Vector3(.057,1.289,3.02))
			game.cylinder(cup,Vector3.ZERO,.121,.23,"efce95")
			game.cylinder(cup,Vector3.UP*.127,.129,.058,"554139")
			path[k].cup = cup
		game.detail_ranges(node)
	var piece: Dictionary = path[k]
	var person = piece.npc
	var walking: bool = a.phase==ENTER or a.phase==LEAVE
	var d0 := clampf(a.t/4.46,0.,1.)
	if a.phase==LEAVE: d0 = 1.-d0
	elif a.phase!=ENTER: d0 = 1.
	var z := lerpf(12.232,4.082,d0)
	person.position = Vector3(.391+.78*sin(PI*d0),.076,z)
	person.rotation.y = PI if a.phase!=LEAVE else 0.
	person.walk = float(walking)
	person.pose(game.life.pulse*.89+float(k),3.,a.t*8.52)
	piece.bag.visible = a.phase==LEAVE and a.service>=0
	if piece.has("cup"): piece.cup.visible = a.phase==WORK
	if k>=2:
		var car: Dictionary = piece.van
		car.body.position.z = lerpf(10.79,-.71,smoothstep(0.,.73,d0))
		var working := smoothstep(0.,1.,a.t) if a.phase==WORK else 0.
		car.body.position.y = .21+(.827*working if k==2 else 0.)
		car.foam.visible = a.phase!=LEAVE and (k==3 or working==0.)
		if a.phase==WORK and k==3:
			var t: float = a.t
			car.foam.scale = Vector3.ONE*maxf(.081,1.-smoothstep(1.,3.3,t))
			car.foam.position.y = .255*(1.+sin(t*6.))
		if k==2:
			var hood = car.art.part("hood") if car.art.model else null
			if hood: hood.rotation.x = -working*.79

func pack() -> Dictionary:
	var active := dirty
	for a in visitors:
		if a.phase!=NONE: active = true
	if not active: return {}
	var data := []
	for a in visitors:
		data.append([a.phase,a.epoch,clampi(roundi(a.t*20.),0,1200),a.patron,a.service,a.piece])
	return {"orders":data}

func read(d: Dictionary):
	if number(d.get("show"),0,3):
		look(int(d.show))
		return
	if not rows_ok(d.get("orders"),4,[[0,4],[0,9999999],[0,1200],[0,6],[-1,2],[-1,11]]) or d.orders.size()!=4: return
	queued = d
	if visitors.size()!=4: return
	for k in 4:
		var a: Array = d.orders[k]
		var v: Dictionary = visitors[k]
		v.phase = int(a[0])
		v.epoch = int(a[1])
		v.t = a[2]*.05
		v.patron = int(a[3])
		v.service = int(a[4])
		v.piece = int(a[5])

func flush_live():
	if dirty:
		send()
		dirty = false
		timeout = 3.

func advance(dt: float):
	if not roads(): return
	interval -= dt
	if interval<=0.: stream()
	next_save -= dt
	if next_save<=0.:
		checkpoint_now()
		next_save = 18.
	if parcels.is_empty() or record().is_empty(): return
	timeout -= dt
	var working := false
	for k in parcels:
		customer(k,dt)
		show_person(k)
		if visitors[k].phase!=NONE and parcels[k].within: working = true
	if authority():
		if working and timeout<=0.: dirty = true
		flush_live()

func allow_loose(_id: int) -> bool:
	return false

func plan_data(k: int) -> Array:
	if not roads() or not near(game.my,Decor.PLOTTED[k],10.1) or not book().stores[k][OWN]: return []
	return [book().names[k]+"  ·  안쪽 매장",Decor.PIECES,Decor.AREA,book().rooms[k]]

func move_prop(d: Dictionary,k: int,id: int,row: Array) -> bool:
	var list: Array = d.rooms[k]
	if id< -1 or id>=list.size(): return false
	if row.is_empty():
		if id<0: return false
		list.remove_at(id)
	elif not row_ok(row,GRID): return false
	elif id==-1:
		if list.size()>=18: return false
		list.append(row)
	else: list[id] = row
	return fits(list)

func legal_plan(k: int,id: int,row: Array) -> bool:
	return move_prop(book().duplicate(true),k,id,row)

func write_plan(k: int,stamp: int,id: int,row: Array):
	request("plan/%d/%d/%d"%[stamp,k,id]+("/"+"/".join(PackedStringArray(row)) if not row.is_empty() else ""))

func edit(k: int):
	Plan.new().start(game.life.journal,self,k)

func showcase(p: int,k: int,hide_item: bool):
	if game.life.finds.sale>=0 or not book().stores[1][OWN] or not near(p,Decor.PLOTTED[1],9.): return
	var f = game.life.finds
	var d: Dictionary = f.sheet().duplicate(true)
	var row: Array = d.rows[k]
	if hide_item:
		if row[F.PLACE]!=F.DISPLAY: return
		row[F.PLACE] = F.STOCK
	else:
		if displayed()>=0 or row[F.PLACE]!=F.STOCK: return
		row[F.PLACE] = F.DISPLAY
	if f.save(p,d): interval = 0.

func sign_text(text: String,k: int,stamp: int) -> String:
	if not safe_label(text): return "한글과 영문, 숫자를 포함해 12자까지 적을 수 있어요."
	var token := Marshalls.utf8_to_base64(text).replace("/","_")
	request("name/%d/%d/%s"%[stamp,k,token])
	return ""

func rename(k: int):
	game.life.journal.begin_text("가게 이름","간판에 올릴 이름을 입력하세요.",book().names[k],12,sign_text.bind(k,rev()))

func set_hours(text: String,k: int,stamp: int) -> String:
	var parts := text.replace(" ","").split("-")
	if parts.size()!=2 or not whole(parts[0],0,23) or not whole(parts[1],0,23): return "0부터 23까지 두 시간을 8-18처럼 적어 주세요."
	request("hours/%d/%d/%d/%d"%[stamp,k,int(parts[0]),int(parts[1])])
	return ""

func change_hours(k: int):
	var row: Array = book().stores[k]
	game.life.journal.begin_text("가게 영업시간","24시간 기준  ·  9-18, 20-4, 종일 열 때는 0-0","%d-%d"%[row[OPEN_AT],row[CLOSE_AT]],7,set_hours.bind(k,rev()))

func look(k: int):
	choices = k
	var ui = game.life.journal
	if ui.visible: ui.select(game.life.modules.find(self))
	else: show_tab()

func by_shop(p: int,k: int) -> bool:
	return roads() and vacant(p) and near(p,Decor.PLOTTED[k],10.1)

func act(p: int,a: PackedStringArray):
	if not authority() or not roads() or not vacant(p) or a.size()<3 or not whole(a[2],0,3) or not whole(a[1],0,2147483647): return
	var k := int(a[2])
	if a[0]=="tender" and a.size()==3:
		tender(p,k,int(a[1]))
		return
	if a[0]=="view" and a.size()==3:
		if by_shop(p,k): view_local(p,k)
		return
	if a[0] in ["list","take"] and a.size()==4 and k==1 and whole(a[3],0,11) and int(a[1])==game.life.finds.rev():
		showcase(p,int(a[3]),a[0]=="take")
		return
	if int(a[1])!=rev():
		say(p,"가게에 변동이 있어요. 새 재고와 도면을 확인해 주세요.")
		return
	var d := book().duplicate(true)
	var row: Array = d.stores[k]
	if not row[OWN] and a[0]!="buy": return
	if a[0]=="order":
		if not near(p,bay(k),4.17) or row[ORDER] or row[STOCK]>MAX_STOCK-CASES or a.size()!=3: return
		row[ORDER] = 1
		row[PX] = roundi(bay(k).x*100.)
		row[PZ] = roundi(bay(k).y*100.)
		if save(p,d,"order",k,Decor.TITLES[k]+" · 매입",-WHOLESALE[k]):
			restock(k)
			game.life.haul.publish()
		return
	if not by_shop(p,k): return
	match a[0]:
		"buy":
			if row[OWN] or a.size()!=3: return
			row[OWN] = 1
			row[STOCK] = 1
			if save(p,d,"buy",k,Decor.TITLES[k]+" · 인수",-COST[k]):
				game.life.broadcast(d.names[k]+"  ·  새 간판을 달았어요.")
				interval = 0.
			return
		"hire":
			if row[STAFF] or a.size()!=3: return
			row[STAFF] = 6
			row[HIRES] += 1
			if save(p,d,"hire",k,Decor.TITLES[k]+" · 급여",-WAGES[k]): interval = 0.
			return
		"open":
			if a.size()!=3: return
			row[DOORS] = 1-row[DOORS]
		"sign":
			if a.size()!=3: return
			row[COLOR0] = (row[COLOR0]+1)%Decor.COATS.size()
		"hours":
			if a.size()!=5 or not whole(a[3],0,23) or not whole(a[4],0,23): return
			row[OPEN_AT] = int(a[3])
			row[CLOSE_AT] = int(a[4])
		"name":
			if a.size()!=4 or a[3].length()>50: return
			var safe := a[3].replace("_","/")
			if safe.length()%4 or safe.is_empty(): return
			for rune in safe:
				if not rune in "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/=": return
			var label0 := Marshalls.base64_to_utf8(safe)
			if not safe_label(label0): return
			d.names[k] = label0
		"plan":
			if a.size() not in [4,9] or not whole(a[3],-1,17): return
			var item := []
			for j in range(4,a.size()):
				if not whole(a[j],GRID[j-4][0],GRID[j-4][1]): return
				item.append(int(a[j]))
			if not move_prop(d,k,int(a[3]),item): return
		"recall":
			if not row[ORDER] or a.size()!=3 or game.life.haul.pinned(k+FIRST) or game.life.rigging.tied(0,200+k+FIRST) or closest(location(k),11.): return
			row[PX] = roundi(bay(k).x*100.)
			row[PZ] = roundi(bay(k).y*100.)
		_: return
	if d==book() or not save(p,d): return
	if a[0]=="recall": game.life.haul.erase(k+FIRST)
	interval = 0.

func view_local(p: int,k: int):
	if p==game.my or game.solo: local_dialog(p,look.bind(k))
	else: send({"show":k})

func counter_for(p: int) -> int:
	if not roads() or not vacant(p): return -1
	for k in parcels:
		if near(p,counter(k),3.15): return k
	return -1

func cue(p: int) -> String:
	var k := counter_for(p)
	if k>=0:
		if visitors[k].phase==WAIT: return "좌클릭  ·  "+SERVICE[k]
		return "좌클릭  ·  "+(book().names[k] if book().stores[k][OWN] else Decor.TITLES[k]+" 매매")
	if roads() and vacant(p) and near(p,Decor.STRIP,9.): return "{수첩}  우리 가게  ·  재고 발주"
	return ""

func local_action(p: int,key: String) -> String:
	if key!="grab": return ""
	var k := counter_for(p)
	if k==-1: return ""
	if visitors[k].phase==WAIT: return "tender/%d/%d"%[visitors[k].epoch,k]
	return "view/%d/%d"%[rev(),k]

func cards(ui):
	if hint_off(ui): return
	var d := book()
	var p: int = game.my
	if choices<0:
		ui.describe(title,"들녘 상점가  ·  지금은 마을 시각 %02d시  ·  영업 중인 점포만 손님을 받아요."%hour(),"가게를 비우면 일도 쉬어요. 접속하지 않는 동안 비용은 없어요.")
		for j in TOTAL:
			var status: String = "빈 상가  ·  %d코인"%COST[j] if not d.stores[j][OWN] else ("영업 중" if open(d.stores[j]) else "준비 중")+"  ·  재고 %d"%d.stores[j][STOCK]
			ui.card(["카페","가구","정비","세차"][j],d.names[j],status,"살펴보기",look.bind(j))
		return
	var k := choices
	var row: Array = d.stores[k]
	var token := "/%d/%d"%[rev(),k]
	var access := by_shop(p,k)
	var at_bay := near(p,bay(k),4.17)
	var time0: String = "종일" if row[OPEN_AT]==row[CLOSE_AT] else "%02d–%02d시"%[row[OPEN_AT],row[CLOSE_AT]]
	var active := open(row)
	var weekday: String = "영업 중" if active else "영업시간 외" if row[DOORS] else "닫힘"
	ui.describe(d.names[k] if row[OWN] else Decor.TITLES[k],"%s  ·  %s  ·  %s  ·  재고 %d  ·  일반 주문 %d건"%[Decor.TITLES[k],weekday,time0,row[STOCK],row[ORDERS]],"재고 매입과 급여, 매출은 공용 가계부에 자동으로 기록돼요.")
	if row[OWN] and row[ORDER]:
		var crate_route := location(k) if not near(p,location(k),5.7) else dock(k)
		ui.card("운송",UNIT[k]+"  ·  입고 대기","상자 한 개에 4개가 들어 있어요. 세워 둔 차에서 꺼내 땅에 내려놓아요.","상자 위치" if crate_route!=dock(k) else "하역장으로",ui.route.bind(crate_route,UNIT[k]))
	if not access: ui.card("길","상점가로 가기","가게 앞에서 간판과 실내, 영업시간을 바꿀 수 있어요.","길 찾기",ui.route.bind(Decor.PLOTTED[k]+Vector2(0,8),d.names[k]))
	if not row[OWN]:
		ui.card("매매",Decor.TITLES[k]+"  ·  인수비 %d코인"%COST[k],"첫 주문 한 건을 받을 수 있는 재고가 포함돼요.","인수",request.bind("buy"+token) if access else Callable())
	else:
		if visitors.size()==TOTAL and visitors[k].phase==WAIT:
			ui.card("응대",SERVICE[k],"계산대에서 손님의 주문을 받아요.","시작",request.bind("tender/%d/%d"%[visitors[k].epoch,k]) if near(p,counter(k),3.2) else Callable())
		if not row[ORDER]:
			var can_buy: bool = row[STOCK]<=MAX_STOCK-CASES
			ui.card("도매",UNIT[k]+" 4개  ·  %d코인"%WHOLESALE[k],"도매 창고에서 직접 실어요. 일반 주문 매출은 건당 %d코인."%INCOME[k],"창고 가득" if not can_buy else "매입" if at_bay else "창고로",Callable() if not can_buy else request.bind("order"+token) if at_bay else ui.route.bind(bay(k),"들녘 도매 창고"))
		ui.card("영업","영업 스위치  ·  "+weekday,"영업시간 안에만 손님이 와요. 문을 닫으면 쉬어 갈 수 있어요.","문 닫기" if row[DOORS] else "문 열기",request.bind("open"+token) if access else Callable())
		ui.card("직원",Decor.STAFF[k]+"  ·  "+("일반 주문 %d건 남음"%row[STAFF] if row[STAFF] else "급여 %d코인"%WAGES[k]),"일반 주문 여섯 건의 급여를 선불로 지급해요. 복원품 응대는 추가로 도와줘요.","근무 중" if row[STAFF] else "고용",request.bind("hire"+token) if access and not row[STAFF] else Callable())
		if k==1:
			var i := displayed()
			var f = game.life.finds
			if i>=0: ui.card("전시",F.A.LABEL[i]+"  ·  %d코인"%(f.price(i)*118/100),"손님이 오면 먼저 팔아요. 회수하면 공용 창고로 돌아가요.","회수하기",request.bind("take/%d/1/%d"%[f.rev(),i]) if access else Callable())
			else:
				for j in F.COUNT:
					if f.sheet().rows[j][F.PLACE]==F.STOCK:
						ui.card("위탁",F.A.LABEL[j],"꽃비 제안보다 18% 더 받아요. 진열 중에는 경매할 수 없어요.","진열",request.bind("list/%d/1/%d"%[f.rev(),j]) if access else Callable())
				ui.card("복원","고물상 창고","직접 복원한 물건 한 점을 골라 전시할 수 있어요.","보러 가기",f.show_tab)
		ui.card("매장","인테리어  ·  %d / 18"%d.rooms[k].size(),"안쪽 매장의 가구를 직접 놓아요. 손님이 지나는 곳은 비워 둬요.","도면 열기",edit.bind(k) if access else Callable())
		ui.card("이름",d.names[k],"상점 이름을 바꾸면 간판에도 반영돼요.","이름 짓기",rename.bind(k) if access else Callable())
		ui.card("간판","색상  %d / 6"%(row[COLOR0]+1),"간판과 차양을 함께 바꿔요.","다음 색",request.bind("sign"+token) if access else Callable())
		ui.card("시각","영업시간  ·  "+time0,"지금은 마을 시각 %02d시예요. 자정을 넘겨 문을 열어도 돼요."%hour(),"시간 변경",change_hours.bind(k) if access else Callable())
		if row[ORDER]: ui.card("회수","잃어버린 입고 상자","붙잡거나 고정한 상자는 옮기지 않아요.","창고로 회수",request.bind("recall"+token) if access else Callable())
	ui.card("점포","다른 가게","네 점포의 운영 상황을 함께 살펴봐요.","목록으로",look.bind(-1))
