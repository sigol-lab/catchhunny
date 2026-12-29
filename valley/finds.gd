extends "res://valley/chapter.gd"
## A numbered find can be a world rigid body, on the work pad, in stock,
## installed at home, or sold. These states are exclusive.
const A = preload("res://valley/antiques.gd")
const Yard = preload("res://valley/salvage_yard.gd")
const COUNT := 12
enum { FIELD, PAD, STOCK, HOUSE, SOLD, DISPLAY }
enum { PLACE, BITS, DYE, ASK, ROUND, X, Z, ROT, DAY, Y, LEN }
const LIMITS := [[0,5],[0,31],[0,7],[0,6],[0,999999],[-228000,228000],[-150000,150000],[-3142,3142],[0,999999],[ -500,35000]]
const OFFERS := [100,108,115,94,103,117,127]
var blocks := {}
var workshop := {}
var pane: StaticBody3D
var hatch: StaticBody3D
var last_area := 0.
var display: Node3D
var viewed := -1
var sale := -1
var high_bid := 0
var active_bid := 0.
var colors := [0,0]
var bench: Node3D
var room_id := 0
var home_items := {}
var changed := -1
var decor_time := 0.
var checkpoint := 0.
var registered := -1
var pulses := []

static func valid(d) -> bool:
	if not d is Dictionary or not number(d.get("v"),1,2147483647): return false
	if not number(d.get("broken",0),0,3) or not number(d.get("seen",0),0,4095): return false
	if not d.get("rows") is Array or d.rows.size()!=COUNT or not rows_ok(d.rows,COUNT,LIMITS): return false
	var display_count := 0
	var pads := 0
	for k in COUNT:
		var row: Array = d.rows[k]
		var stage := int(row[PLACE])
		if stage==PAD: pads += 1
		if stage==DISPLAY: display_count += 1
		var bits := int(row[BITS])
		if stage!=FIELD and not int(d.get("seen",0))&(1<<k): return false
		if bits&A.TASKS[k]!=bits or (stage>=STOCK)!=(bits==A.TASKS[k]): return false
		if stage<STOCK and (row[ASK]!=0 or (stage==FIELD and bits!=0)): return false
		if stage==HOUSE and (absi(int(row[X]))>7300 or absi(int(row[Z]))>6500): return false
	return pads<=1 and display_count<=1

static func spawn(k: int) -> Vector3:
	var pos: Vector3 = Yard.LOC[k]
	return point(Yard.SETS[Yard.HOMES[k]])+pos+Vector3.UP*A.SIZE[k].y*.5

static func found(k: int,generation:=0) -> Array:
	var at := spawn(k)
	return [FIELD,0,(k+generation)%8,0,generation,roundi(at.x*100),roundi(at.z*100),0,0,roundi(at.y*100)]

static func initial() -> Dictionary:
	var rows := []
	for i in COUNT: rows.append(found(i))
	return {"seen":0,"broken":0,"rows":rows}

var blank := initial()
func sheet() -> Dictionary:
	var current := record()
	return blank if current.is_empty() else current

func active_pad() -> int:
	var rows: Array = sheet().rows
	for i in COUNT:
		if rows[i][PLACE]==PAD: return i
	return -1

func day() -> int:
	return floori(game.calendar.seconds/game.calendar.PERIOD)

func definition(slot: int,model: int) -> Array:
	if slot<0 or slot>=COUNT or slot!=model: return []
	return [A.LABEL[slot],A.SIZE[slot],A.KG[slot],A.FABRIC[slot]]

func dress(n: Node3D,i: int,look: int):
	A.paint(game,n,i,look)

func begin():
	colors.fill(0)
	registered = -1
	changed = -1
	sale = -1
	high_bid = 0
	active_bid = 0.
	last_area = 0.
	checkpoint = 0.

func mount(s):
	super.mount(s)
	blocks.clear()
	workshop.clear()
	bench = null
	pane = null
	hatch = null
	last_area = 0.
	viewed = -1
	pulses.clear()
	registered = -1

func stop():
	home_items.clear()
	remove(display)
	display = null
	blocks.clear()
	workshop.clear()
	pulses.clear()
	bench = null
	super.stop()

static func position_of(r: Array) -> Vector3:
	return Vector3(r[X],r[Y],r[Z])*.01

func pos(i: int) -> Vector3:
	var b = game.life.haul.body(i)
	return b.position if b else position_of(sheet().rows[i])

func book_spots():
	# One reservation per spatial index, including a restored home cache.
	var idx = game.village.index
	if not idx or registered==idx.get_instance_id(): return
	registered = idx.get_instance_id()
	for row in idx.fixed:
		if row[2]=="고물상 진입로를 비워 주세요": return
	idx.reserve(Yard.SHOP,Vector2(16,14),"고물상 진입로를 비워 주세요")
	for i in Yard.SETS.size():
		var a: Vector2 = Yard.SETS[i]
		idx.reserve(a+Vector2.DOWN*(3. if i==1 else 0.),Vector2(9.45,16 if i==1 else 9.74),"복원할 물건이 있어요")

func unload():
	# Hysteresis keeps vehicles crossing a cell boundary from rebuilding it.
	# A body in flight, hung on a rope, carried, or in a truck stays alive.
	var freight = game.life.haul
	if not workshop.is_empty() and not closest(Yard.SHOP,104.) and pulses.is_empty():
		remove(bench)
		bench = null
		remove(workshop.node)
		workshop.clear()
		viewed = -1
	var occupied := {}
	for k in freight.units.keys():
		if k>=COUNT: continue
		var b = freight.body(k)
		if not b: continue
		var xz0 := flat(b.position)
		var active: bool = not b.sleeping or freight.pinned(k) or game.life.rigging.tied(0,200+k)
		if authority() and not active and not closest(xz0,112.):
			var saved := position_of(sheet().rows[k])
			if saved.distance_squared_to(b.position)<.36:
				freight.erase(k)
				continue
		for h in blocks:
			if xz0.distance_squared_to(Yard.SETS[h])<121.: occupied[h] = true
	for i in blocks.keys():
		if occupied.has(i) or closest(Yard.SETS[i],121.): continue
		remove(blocks[i])
		blocks.erase(i)
		if i==1:
			pane = null
			hatch = null

func build_next() -> bool:
	var s = game.street()
	if workshop.is_empty() and closest(Yard.SHOP,64.):
		if is_instance_valid(s.avenue): s.avenue.clear_patch(code,Yard.SHOP,Vector2(7.43,5.96))
		workshop = Yard.store(s,area)
		viewed = -1
		return true
	for i in Yard.SETS.size():
		if blocks.has(i) or not closest(Yard.SETS[i],68.): continue
		var n = s.group(point(Yard.SETS[i]),area)
		Yard.setting(s,n,i)
		blocks[i] = n
		if i==1:
			if not sheet().broken&1: pane = Yard.pane(s,n)
			if not sheet().broken&2: hatch = Yard.hatch(s,n)
		return true
	return false

func update_places():
	if not roads(): return
	var data := sheet()
	if data.broken&1 and is_instance_valid(pane):
		remove(pane)
		pane = null
	if data.broken&2 and is_instance_valid(hatch):
		remove(hatch)
		hatch = null
	if not authority(): return
	var added := false
	var freight = game.life.haul
	for i in COUNT:
		var row: Array = data.rows[i]
		if row[PLACE]!=FIELD:
			if freight.body(i): freight.erase(i)
			continue
		var at := position_of(row)
		if i==0 and not is_instance_valid(hatch) and at.y>3. and not data.broken&2: continue
		if not freight.body(i) and not added and closest(flat(at),59.):
			var b = freight.make(i,i,int(row[DYE])<<5,at,Vector3(0,row[ROT]*.001,0))
			if b:
				added = true
				last_area = 0.
		if freight.body(i) and not (data.seen&(1<<i)) and closest(flat(freight.body(i).position),5.6):
			var copy := data.duplicate(true)
			copy.seen |= 1<<i
			if save(0,copy):
				game.life.broadcast("발견  ·  "+A.LABEL[i]+"   "+"★%d"%A.STARS[i])
				data = sheet()

func dock(p: int,i: int) -> bool:
	var b = game.life.haul.body(i)
	if not b or game.life.haul.pinned(i) or game.life.rigging.tied(0,200+i): return false
	if active_pad()!=-1 or not flat(b.position).is_finite() or flat(b.position).distance_to(Yard.SHOP)>2.69: return false
	if b.position.y>A.SIZE[i].y*.65+.63 or b.linear_velocity.length()>1.08: return false
	if not vacant(p) or not near(p,Yard.SHOP,5.96): return false
	var doc := sheet().duplicate(true)
	if doc.rows[i][PLACE]!=FIELD: return false
	doc.seen |= 1<<i
	doc.rows[i][PLACE] = PAD
	if not save(p,doc): return false
	game.life.haul.erase(i)
	game.life.haul.publish()
	game.life.broadcast(A.LABEL[i]+"  ·  표시등이 켜진 작업대를 사용할 수 있어요.")
	return true

func checkpoint_now():
	secure_checkpoint(true)

func resume():
	last_area = 0.
	registered = -1
	if sale>=0 and active_bid<=0.: active_bid = .35

func secure_checkpoint(force:=false):
	if not authority() or not roads() or game.life.haul.units.is_empty(): return
	var doc := {}
	for k in game.life.haul.units:
		if k>=COUNT or (not force and (game.life.haul.pinned(k) or game.life.rigging.tied(0,200+k))): continue
		var b = game.life.haul.body(k)
		if not b or (not force and b.linear_velocity.length_squared()>.028): continue
		var v: Vector3 = b.position
		if not v.is_finite() or v.y<0 or v.y>300 or not game.life.bounded(flat(v)): continue
		var r: Array = sheet().rows[k]
		if r[PLACE]!=FIELD or position_of(r).distance_squared_to(v)<.36: continue
		if doc.is_empty(): doc = sheet().duplicate(true)
		r = doc.rows[k]
		r[X] = roundi(v.x*100)
		r[Z] = roundi(v.z*100)
		r[Y] = maxi(roundi(A.SIZE[k].y*50)+2,roundi(v.y*100))
		r[ROT] = roundi(b.rotation.y*1000)
	if not doc.is_empty(): save(0,doc)

func pad_look():
	if workshop.is_empty(): return
	var i := active_pad()
	var key := -2 if i<0 else i*1024+int(sheet().rows[i][BITS])+int(sheet().rows[i][DYE])*32
	if viewed==key: return
	viewed = key
	remove(bench)
	bench = null
	for j in 5: workshop.lights[j].visible = i>=0 and (A.TASKS[i]&(1<<j))!=0 and not (sheet().rows[i][BITS]&(1<<j))
	if i<0: return
	bench = Shape.fixed(area,point(Yard.SHOP,A.SIZE[i].y*.5+.233))
	Shape.shape(bench,Vector3.ZERO,A.SIZE[i])
	var skin = game.group(bench)
	dress(skin,i,key%1024)
	game.detail_ranges(skin)

func animate_task(kind: int,dye: int):
	if not roads() or workshop.is_empty() or not closest(Yard.SHOP,28.): return
	if pulses.size()>=4: return
	var n = game.group(area,point(Yard.SHOP,1.5))
	var spark := kind==2
	for j in 11:
		var m = game.ball(n,Vector3.ZERO,Vector3(.072,.065,.137),["aadaee","ead3a5","ffbc5a",A.DYE[dye],"e8d595"][kind],8)
		if spark: m.material_override = game.lens("ffb450",3.)
	pulses.append([n,0.,kind])

func advance(dt: float):
	if not available(): return
	checkpoint -= dt
	if game.job==game.Job.HOME:
		decor_time -= dt
		if decor_time<=0.:
			decor_time = .24
			show_house()
		return
	if not roads(): return
	if registered!=game.village.index.get_instance_id(): book_spots()
	if not workshop.is_empty() and closest(Yard.SHOP,39.):
		workshop.keeper.pose(game.calendar.seconds,0.)
	if not pulses.is_empty():
		for row in pulses.duplicate():
			row[1] += dt
			if row[1]>.74:
				remove(row[0])
				pulses.erase(row)
				continue
			var t: float = row[1]
			for j in row[0].get_child_count():
				var m: Node3D = row[0].get_child(j)
				m.position = Vector3(sin(j*7.)*(.38+t*1.52),t*(1.17+j*.35)-5.8*t*t,cos(j*7.)*(.38+t*1.52))
				if row[2] in [0,3]:
					var from := point(Yard.TOOLS[row[2]],-.27)
					var travel := clampf((t-.019*j)*2.01,0.,1.)
					m.position = from.lerp(Vector3.ZERO,travel)+m.position*travel*.58
					m.visible = travel>0.
					m.rotation = Vector3(0,atan2(from.x,from.z),0)
					m.scale.z = .41*(1.2-travel)
				else: m.rotation.x = t*(j+2)
	if authority() and sale>=0:
		active_bid -= dt
		if active_bid<=0.: bid_step()
	last_area -= dt
	if last_area>0.: return
	unload()
	var building := build_next()
	last_area = .045 if building else .19
	update_places()
	pad_look()
	if not authority(): return
	if checkpoint<=0.:
		checkpoint = 4.
		secure_checkpoint()
	if workshop.is_empty() or active_pad()>=0: return
	for k in game.life.haul.units:
		if k>=COUNT: continue
		var who := 0 if near(0,Yard.SHOP,5.96) else 1
		if dock(who,k) or dock(1-who,k): return

func break_part(p: int,id: int):
	if not roads() or not vacant(p) or id not in [1,2] or sheet().broken&id: return
	var shape = pane if id==1 else hatch
	if not is_instance_valid(shape): return
	var who = game.current(p).players[p]
	var at: Vector3 = shape.to_local(who.global_position+Vector3.UP*.88)
	if at.length()>(3.64 if id==1 else 3.31): return
	var d := sheet().duplicate(true)
	d.broken |= id
	if save(p,d):
		update_places()
		say(p,"유리가 깨졌어요." if id==1 else "낡은 바닥이 내려앉았어요.")

func do_work(p: int,k: int,t: int,dye: int):
	if active_pad()!=k or not vacant(p) or not near(p,Yard.SHOP+Yard.TOOLS[t],2.29): return
	var d := sheet().duplicate(true)
	var row: Array = d.rows[k]
	var flag := 1<<t
	if not flag&A.TASKS[k] or row[BITS]&flag: return
	row[BITS] |= flag
	if t==3: row[DYE] = dye
	var complete: bool = (row[BITS]&A.TASKS[k])==A.TASKS[k]
	if complete: row[PLACE] = STOCK
	if not save(p,d): return
	animate_task(t,dye)
	send({"fx":t,"dye":dye})
	pad_look()
	if complete: game.life.broadcast("복원 완료  ·  "+A.LABEL[k]+"   꽃비에게 말을 걸어 보세요.")
	else: say(p,Yard.WORK[t]+" 완료")

func trade_near(p: int) -> bool:
	return vacant(p) and near(p,Yard.SHOP+Yard.OWNER,3.46)

func price(i: int) -> int:
	return int(A.VALUE[i])*int(OFFERS[sheet().rows[i][ASK]])/100

func transact(p: int,k: int,what: String):
	if not trade_near(p) or sale>=0: return
	var d := sheet().duplicate(true)
	var row: Array = d.rows[k]
	if row[PLACE]!=STOCK: return
	match what:
		"offer":
			if row[ASK]>=3: return
			row[ASK] += 1
			if save(p,d):
				var saying: String = ["","오래된 도장까지 살렸네. 8% 더 줄게요.","마지막 제안이에요. 단골 값까지 쳤어요.","그 가격은 어려워요. 경매로 가볼까요?"][row[ASK]]
				say(p,"꽃비  ·  "+saying)
		"auction":
			if row[ASK]>=4: return
			sale = k
			high_bid = 0
			active_bid = .4
			send()
		"sell":
			row[PLACE] = SOLD
			row[DAY] = day()
			if save(p,d,"sale",k,"고물상 · "+A.LABEL[k],price(k)):
				game.life.broadcast("판매 완료  ·  "+A.LABEL[k]+"  +%d코인"%price(k))

func bid_step():
	if sale<0 or sale>=COUNT: return
	var d := sheet().duplicate(true)
	var row: Array = d.rows[sale]
	if row[PLACE]!=STOCK:
		sale = -1
		send()
		return
	var stop_at: int = 4+((sale*7+row[ROUND]*5+day())%3)
	if high_bid<stop_at:
		high_bid = maxi(4,high_bid+1)
		active_bid = 1.82
		game.life.broadcast(["금빛서점","아침여관","솔개상회"][high_bid-4]+"  ·  %d코인 부를게요!"%(A.VALUE[sale]*OFFERS[high_bid]/100))
	else:
		row[ASK] = stop_at
		save(0,d)
		sale = -1
		high_bid = 0
	send()

func pack() -> Dictionary:
	return {"lot":sale,"bid":high_bid}

func read(v: Dictionary):
	if number(v.get("fx"),0,4) and number(v.get("dye"),0,7):
		animate_task(int(v.fx),int(v.dye))
	elif number(v.get("lot"),-1,COUNT-1) and number(v.get("bid"),0,6):
		sale = int(v.lot)
		high_bid = int(v.bid)

func place_home(p: int,k: int,stow: bool):
	if game.job!=game.Job.HOME or not game.home.space or sale==k: return
	var d := sheet().duplicate(true)
	var row: Array = d.rows[k]
	if row[PLACE]!=(HOUSE if stow else STOCK): return
	if stow:
		row[PLACE] = STOCK
	else:
		var actor: CharacterBody3D = game.players[p]
		var half: Vector3 = A.SIZE[k]*.5
		var at := actor.position+actor.basis.z*(half.z+1.17)
		at.y = half.y+.123
		if not game.home.space.area.grow(-half.length()-.35).has_point(flat(at)): return
		for i in COUNT:
			var other: Array = d.rows[i]
			if other[PLACE]!=HOUSE: continue
			if Shape.overlap(at,A.SIZE[k],actor.rotation.y,position_of(other),A.SIZE[i],int(other[ROT])*.001,.045):
				say(p,"먼저 놓인 물건이 있어요.")
				return
		var probe := PhysicsShapeQueryParameters3D.new()
		var box := BoxShape3D.new()
		box.size = A.SIZE[k]+Vector3.ONE*.055
		probe.shape = box
		probe.transform = Transform3D(Basis(Vector3.UP,actor.rotation.y),game.to_global(at))
		probe.collision_mask = 1|2|4|8|32
		if not game.get_world_3d().direct_space_state.intersect_shape(probe,1).is_empty():
			say(p,"여유 공간이 조금 더 필요해요.")
			return
		row[PLACE] = HOUSE
		row[X] = roundi(at.x*100)
		row[Y] = roundi(at.y*100)
		row[Z] = roundi(at.z*100)
		row[ROT] = roundi(actor.rotation.y*1000)
	if save(p,d): show_house()

func show_house():
	if not game.home.space or not game.home.space.visible: return
	if room_id!=game.home.space.get_instance_id():
		room_id = game.home.space.get_instance_id()
		changed = -1
		home_items.clear()
	if rev()==changed: return
	if not is_instance_valid(display) or display.get_parent()!=game.home.space:
		remove(display)
		display = game.group(game.home.space)
	changed = rev()
	for i in COUNT:
		var row: Array = sheet().rows[i]
		if home_items.has(i):
			var prev: Array = home_items[i]
			if prev[1]==row and is_instance_valid(prev[0]): continue
			remove(prev[0])
			home_items.erase(i)
		if row[PLACE]!=HOUSE: continue
		var n = Shape.fixed(display,position_of(row))
		n.rotation.y = row[ROT]*.001
		Shape.shape(n,Vector3.ZERO,A.SIZE[i])
		dress(game.group(n),i,int(row[BITS])+32*int(row[DYE]))
		home_items[i] = [n,row.duplicate()]

func interaction(p: int) -> int:
	if not roads() or not vacant(p): return -1
	if not workshop.is_empty() and near(p,Yard.SHOP,10.):
		if active_pad()>=0:
			var best := 2.03
			var j := -1
			for i in 5:
				var distance := here(p).distance_to(Yard.SHOP+Yard.TOOLS[i])
				if distance<best:
					best = distance
					j = i
			if j>=0: return j
		if near(p,Yard.SHOP+Yard.OWNER,2.32): return 5
	var pos0 := where(p)+Vector3.UP*.93
	if is_instance_valid(pane) and pos0.distance_to(pane.position+point(Yard.SETS[1]))<3.05: return 6
	if is_instance_valid(hatch) and pos0.distance_to(hatch.position+point(Yard.SETS[1]))<2.75: return 7
	return -1

func cue(p: int) -> String:
	var spot := interaction(p)
	if spot==5: return "꽃비   ·   좌클릭  매입과 경매"
	if spot==6: return "금이 간 유리   ·   G"
	if spot==7: return "흔들리는 마룻장   ·   Q"
	if spot<0: return ""
	if not workshop.lights[spot].visible: return Yard.WORK[spot]+"  ·  다른 작업대를 살펴보세요."
	var tint: String = "   Q  "+A.COLORS[colors[p]] if spot==3 else ""
	return "좌클릭  "+Yard.WORK[spot]+tint

func tag(k: int) -> String:
	var row: Array = sheet().rows[k]
	return "%d/%d/%d/%d/%d"%[k,row[ROUND],row[PLACE],row[ASK],row[BITS]]

func local_action(p: int,key: String) -> String:
	if key not in ["grab","punch","strap"]: return ""
	var spot := interaction(p)
	if spot==5 and key=="grab":
		show_tab()
		return "hello"
	if spot==6 and key=="punch": return "break/1"
	if spot==7 and key=="strap": return "break/2"
	if spot<0 or spot>4: return ""
	var k := active_pad()
	if spot==3 and key=="strap":
		colors[p] = (colors[p]+1)%8
		return "swatch"
	if key=="grab" and workshop.lights[spot].visible:
		return "polish/"+tag(k)+"/%d/%d"%[spot,colors[p]]
	return ""

func act(p: int,a: PackedStringArray):
	if not authority() or a.is_empty(): return
	if a.size()==2 and a[0]=="break" and a[1] in ["1","2"]:
		break_part(p,int(a[1]))
		return
	if a.size() not in [6,8] or not whole(a[1],0,COUNT-1): return
	var k := int(a[1])
	if "/".join(a.slice(1,6))!=tag(k): return
	if a[0]=="polish":
		if a.size()==8 and whole(a[6],0,4) and whole(a[7],0,7):
			do_work(p,k,int(a[6]),int(a[7]))
		return
	if a.size()!=6: return
	match a[0]:
		"sell","offer","auction": transact(p,k,a[0])
		"home","stow": place_home(p,k,a[0]=="stow")
		"reset":
			if not trade_near(p) or sale>=0: return
			var d := sheet().duplicate(true)
			var row: Array = d.rows[k]
			if row[PLACE]!=SOLD or day()<=row[DAY]: return
			d.rows[k] = found(k,int(row[ROUND])+1)
			save(p,d)
		"rescue":
			if not trade_near(p) or game.life.haul.pinned(k) or game.life.rigging.tied(0,200+k): return
			var d := sheet().duplicate(true)
			var row: Array = d.rows[k]
			if row[PLACE]!=FIELD or not int(d.seen)&(1<<k): return
			var b = game.life.haul.body(k)
			if b and (b.linear_velocity.length()>.55 or closest(flat(b.position),3.)): return
			d.rows[k] = found(k,row[ROUND])
			if save(p,d):
				game.life.haul.erase(k)
				game.life.haul.publish()
				game.life.broadcast("발견한 장소로 되돌렸어요.")

func cards(ui):
	if hint_off(ui): return
	var p: int = game.my
	var doc := sheet()
	var stock := 0
	var amount := 0
	for i in COUNT:
		if doc.rows[i][PLACE]==STOCK: stock += 1
		if doc.seen&(1<<i): amount += 1
	var k := active_pad()
	var how := "고물상 황동 선 안에 물건을 내려놓으면 복원을 시작해요."
	if sale>=0:
		how = A.LABEL[sale]+" 경매 중   ·   최고가 %d코인"%(A.VALUE[sale]*OFFERS[high_bid]/100)
	elif k>=0:
		var todo := []
		for t in 5:
			if (A.TASKS[k]&~int(doc.rows[k][BITS]))&(1<<t): todo.append(Yard.WORK[t])
		how = A.LABEL[k]+"   ·   남은 일   "+", ".join(todo)
	ui.describe(title,how,"공용 창고  %d점    ·    집에서 이 페이지를 열고 복원품을 놓아요."%stock)
	ui.card("꽃비","꽃비의 고물상   ·   발견 %d / %d"%( [amount,COUNT] ),"표시등이 켜진 공구를 직접 사용해요. 매입 제안은 주인 곁에서 받아요.","길 찾기",ui.route.bind(Yard.SHOP+Vector2(0,6),"꽃비 고물상"))
	for i in COUNT:
		var row: Array = doc.rows[i]
		var star: String = "★%d"%A.STARS[i]
		var name: String = A.LABEL[i]
		var key := tag(i)
		if row[PLACE]==STOCK:
			if game.job==game.Job.HOME:
				ui.card(star,name,"바라보는 쪽의 빈 땅에 놓아요.","여기 전시",request.bind("home/"+key))
			elif trade_near(p):
				ui.card(star,name+"    ·    %d코인"%price(i),"현재 제안으로 판매하면 공용 장부에 한 번 기록돼요.","판매",request.bind("sell/"+key) if sale<0 else Callable())
				if row[ASK]<3: ui.card("흥정",name+" 매입가 협상","너무 밀어붙이면 제안을 거둘지도 몰라요.","다시 제안",request.bind("offer/"+key) if sale<0 else Callable())
				if row[ASK]<4: ui.card("경매",name+" 공개 경매","이웃들이 입찰해요. 끝나면 매입가를 확인하고 직접 결정해요.","경매 시작",request.bind("auction/"+key) if sale<0 else Callable())
			else:
				ui.card(star,name,"복원 완료   ·   매입 제안 또는 우리 집 전시","꽃비에게",ui.route.bind(Yard.SHOP+Yard.OWNER,"꽃비"))
		elif row[PLACE]==DISPLAY: ui.card(star,name,"중고 가구점에 진열 중이에요.","매장 보기",game.life.shops.look.bind(1))
		elif row[PLACE]==HOUSE: ui.card(star,name,"우리 집에 전시 중이에요.","창고 보관",request.bind("stow/"+key) if game.job==game.Job.HOME else Callable())
		elif row[PLACE]==SOLD and day()>row[DAY] and trade_near(p):
			ui.card("소식",name+"   ·   새 물건","마을 시간이 하루 지나 다른 매물이 나왔어요.","위치 알아보기",request.bind("reset/"+key))
	for i in COUNT:
		var row: Array = doc.rows[i]
		if row[PLACE]!=FIELD: continue
		var known: bool = (doc.seen&(1<<i))!=0
		var secret := i in [5,10] and not known
		var label: String = "갈대가 키를 넘는 오두막의 소문" if secret else A.LABEL[i]
		var info: String = "북쪽 호숫가에 살던 우체부의 이야기" if secret else "%s  ·  %d kg  ·  오염 %d%% · 마모 %d%%"%[Yard.MARKS[Yard.HOMES[i]],A.KG[i],A.dirt(i),A.wear(i)]
		ui.card("?" if secret else "★%d"%A.STARS[i],label,info,"발견 전" if secret else "길 찾기",Callable() if secret else ui.route.bind(flat(pos(i)),label))
		if known and trade_near(p): ui.card("회수",label,"운반 중이거나 다른 사람이 가까이 있으면 옮길 수 없어요.","처음 자리로",request.bind("rescue/"+tag(i)))
