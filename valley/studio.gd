extends "res://valley/chapter.gd"
## Shared design for the original house, garage and main workshop.
## 3.0 furniture retains its ID, receipt and storage in the original planner.
const K = preload("res://valley/build_kit.gd")
const Frame = preload("res://valley/structure.gd")
const Items = preload("res://valley/makers.gd")
const Basement = preload("res://valley/cellar.gd")
const Machinery = preload("res://valley/equipment.gd")
const Editor = preload("res://valley/studio_view.gd")
const LIMIT_US := 3200
var editor = Editor.new()
var gear := Machinery.new()
var lower := Basement.new()
var indoors: Node3D
var pieces := {}
var todo := []
var cache := -1
var lot := -1
var observed := {}
var memory0 := [[],[]]
var wading := [false,false]
var seated := [0,0]
var places := [0,0]
var touch := [0,0]
var shared := {}
var state_serial := 0
var match_serial := -1
var shifts := {}
var hinge_timer := .0
var lids := {}
var watch := .0
var cut := false
var assembled := 0
var burst := 0
var rebuilds := 0

static func valid(d) -> bool:
	return K.valid(d)

func plan() -> Dictionary:
	var d := record()
	return K.NEW if d.is_empty() else d

func rows() -> Array:
	return plan().rows

func home() -> bool:
	return is_instance_valid(game) and game.job==game.Job.HOME and is_instance_valid(game.home.space)

func busy(p: int) -> bool:
	return seated[p]>0 or gear.carried(p)

func begin():
	clear()
	memory0 = [[],[]]
	observed.clear()
	shared.clear()
	state_serial = 0
	match_serial = -1
	assembled = 0
	rebuilds = 0
	burst = 0

func stop():
	begin()
	super.stop()

func unmount():
	if editor.open: editor.close()
	for p in 2:
		if seated[p] and is_instance_valid(game) and game.players.size()>p and is_instance_valid(game.players[p]):
			game.players[p].collision_layer = 8
	seated.fill(0)
	places.fill(0)
	wading.fill(false)
	lids.clear()
	shifts.clear()
	touch.fill(0)

func clear():
	unmount()
	pieces.clear()
	nearby_lights.clear()
	pools.clear()
	masked.clear()
	hidden_level = 9
	roof_mask = 0
	todo.clear()
	gear.reset()
	lower.close(game.home.space if home() else null)
	if is_instance_valid(indoors): remove(indoors)
	if home(): game.truck.show()
	indoors = null
	cache = -1
	lot = -1
	cut = false

func set_enabled(active0: bool):
	if not is_instance_valid(indoors): return
	indoors.process_mode = Node.PROCESS_MODE_INHERIT if active0 else Node.PROCESS_MODE_DISABLED
	indoors.visible = active0
	if not active0:
		unmount()
		gear.reset()
		for item in pieces.values():
			if item.kind in K.MACHINES: gear.open(item)
			if item.kind in K.JOINTS: set_hinge(item,.0)
			if item.kind>=120 and item.kind<130: lamp(item,true)
		shared.clear()
		cut = false
		cache = -1
		if game.home.space: hide_surface(false)

func peer_left(p: int):
	if not authority() or not home(): return
	if seated[p]: stand(p)
	gear.abandon(game,p)
	for t in gear.tools.values(): t.held.erase(p)
	push()

func mount(_s):
	if is_instance_valid(indoors) and indoors.visible: set_enabled(false)

func status(p: int,message: String):
	if not message: return
	if p==game.my or game.solo:
		if editor.open: editor.message(message)
		else: say(p,message)
	else: send({"hint":message.left(76)})

func push():
	gear.dirty = false
	if game.solo: return
	send(pack())

func pack() -> Dictionary:
	if not home() or not available(): return {}
	state_serial += 1
	var toggled := []
	for id in lids:
		if lids[id]: toggled.append(id)
	return {"seq":state_serial,"round":game.round_id,"v":rev(),"gear":gear.pack(),"open":toggled,
		"seat":seated.duplicate(),"side":places.duplicate(),"touch":touch.duplicate()}

func read(d: Dictionary):
	if d.get("hint") is String and d.hint.length()<=76:
		status(game.my,d.hint)
		return
	if not number(d.get("seq"),0,2147483647) or d.seq<=match_serial or not number(d.get("v"),0,2147483647): return
	if not number(d.get("round"),0,2147483647) or not Machinery.legal(d.get("gear")): return
	if not ints(d.get("seat"),2,0,9999999) or not ints(d.get("side"),2,0,3) or not ints(d.get("touch"),2,0,2147483647): return
	if not d.get("open") is Array or d.open.size()>K.MAX or not ints(d.open,d.open.size(),1,9999999): return
	match_serial = int(d.seq)
	shared = d
	pull()

func pull():
	if shared.is_empty() or not home() or cache!=rev() or not todo.is_empty(): return
	var d := shared
	if d.round!=game.round_id or d.v!=cache:
		if d.round<game.round_id or d.v<cache: shared = {}
		return
	shared = {}
	var wanted := {}
	for id in d.open:
		if pieces.has(int(id)): wanted[int(id)] = true
	for id in lids.keys():
		if lids[id] and not wanted.has(id): toggle(id,false)
	for id in wanted:
		if not lids.get(id,false): toggle(id,true)
	gear.read(d.gear)
	touch = to_ints(d.touch)
	places = to_ints(d.side)
	for p in 2:
		var uid := int(d.seat[p])
		if not pieces.has(uid) or not K.is_seat(pieces[uid].kind): uid = 0
		if seated[p] and not uid and not game.seat[p] and game.home.seated[p]<0: game.players[p].collision_layer = 8
		seated[p] = uid
		if uid: anchor(p)
	# Reliable lift reports can be received between game ticks. Apply the
	# deck and its riders in that same phase, including after reconnect.
	after_render()

func add_model(data: Array,ghost:=false) -> Dictionary:
	return (Frame.new() if data[K.MODEL]<60 else Items.new()).start(game,indoors,data,ghost)

func rebuild():
	if not home(): return
	if not is_instance_valid(indoors) or indoors.get_parent()!=game.home.space:
		# A first snapshot can arrive before the room itself.
		var waiting := shared
		clear()
		shared = waiting
		indoors = game.group(game.home.space)
		indoors.name = "SharedBuild"
		cache = -1
	if cache==rev() and lot==game.home.layout.wings: return
	var targets := {}
	todo.clear()
	for row in rows():
		var id: int = row[K.ID]
		targets[id] = row
		if not pieces.has(id) or pieces[id].row!=row:
			if row[K.MODEL] in K.MACHINES+K.STEPS or row[K.MODEL]<=32: todo.push_front(row)
			else: todo.append(row)
	for id in pieces.keys():
		if targets.has(id) and targets[id]==pieces[id].row: continue
		var item = pieces[id]
		if item.kind in K.MACHINES: gear.tools.erase(id)
		for p in 2:
			if seated[p]==id: stand(p)
		lids.erase(id)
		shifts.erase(id)
		Shape.drop(item.root)
		pieces.erase(id)
	nearby_lights.clear()
	pools.clear()
	wading.fill(false)
	roof_mask = 0
	hidden_level = 9
	for rec in pieces.values(): index_piece(rec)
	lower.update(game,indoors,game.home.space,rows())
	lot = game.home.layout.wings
	cache = rev()
	rebuilds += 1
	if editor.open: editor.refresh()

func build_pending():
	if todo.is_empty(): return
	var started := Time.get_ticks_usec()
	var count := 0
	while not todo.is_empty():
		var row: Array = todo.pop_front()
		var item := add_model(row)
		pieces[item.id] = item
		index_piece(item)
		hidden_level = 9
		if item.kind in K.MACHINES: gear.open(item)
		if item.kind in [90,91,92,93,94]: lamp(item,false)
		assembled += 1
		count += 1
		if count>=8 or Time.get_ticks_usec()-started>=LIMIT_US: break
	burst = maxi(burst,count)
	if todo.is_empty(): watch = 0.

func set_hinge(item: Dictionary,v: float):
	item.pose = v
	for j in item.joints:
		var f := minf(v*j.get("roll",1.),1.)
		j.node.position = j.pos+j.move*f
		j.node.rotation = j.angle*f

func lamp(item: Dictionary,on: bool):
	for l in item.lamps: l.visible = on
	if is_instance_valid(item.bulb): item.bulb.visible = on

func toggle(id: int,on: bool):
	if not pieces.has(id): return
	var item: Dictionary = pieces[id]
	lids[id] = on
	item.target = 1. if on else 0.
	if item.kind in K.JOINTS: shifts[id] = true
	if item.kind>=120 and item.kind<130: lamp(item,not on)
	if item.kind>=90 and item.kind<=94: lamp(item,on)

func moves_through(item: Dictionary,v: float) -> bool:
	var t: Transform3D = item.root.transform
	for j in item.joints:
		var progress := minf(v*j.get("roll",1.),1.)
		var m := t*Transform3D(Basis.from_euler(j.angle*progress),j.pos+j.move*progress)
		for shape in j.node.get_children():
			if not shape is CollisionShape3D: continue
			var hull: Transform3D = m*shape.transform
			var size: Vector3 = shape.shape.size
			var half := (hull.basis.x.abs()*size.x+hull.basis.y.abs()*size.y+hull.basis.z.abs()*size.z)*.5
			for p in 2:
				if game.seat[p]: continue
				var torso: Vector3 = game.players[p].position+Vector3.UP*.826
				if (torso-hull.origin).abs().x>half.x+.37 or absf(torso.z-hull.origin.z)>half.z+.37 or absf(torso.y-hull.origin.y)>half.y+.753: continue
				for y in [-.44,.0,.44]:
					var center: Vector3 = hull.affine_inverse()*(torso+Vector3.UP*y)
					if center.distance_squared_to(center.clamp(-size*.5,size*.5))<.113: return true
			var a: Vector3 = game.truck.position+Vector3.UP*1.153
			if a.distance_squared_to(hull.origin)<(half.length()+3.541)**2 and Shape.overlap(a,Machinery.BAY,game.truck.rotation.y,hull.origin,half*2.,.0,.026): return true
	return false

func tick_hinges(dt: float):
	if shifts.is_empty(): return
	for id in shifts.keys():
		if not pieces.has(id):
			shifts.erase(id)
			continue
		var item: Dictionary = pieces[id]
		var v := move_toward(item.pose,item.target,dt*(.572 if item.kind==12 else 2.443))
		if authority() and moves_through(item,v):
			if not item.get("backing",false):
				item.backing = true
				toggle(id,not lids.get(id,false))
				game.life.broadcast("문 앞을 조금 비워 주세요.")
				push()
			continue
		set_hinge(item,v)
		if v==item.target:
			shifts.erase(id)
			item.backing = false

func anchor(p: int):
	if not seated[p] or not pieces.has(seated[p]): return
	var item: Dictionary = pieces[seated[p]]
	var actor = game.players[p]
	actor.transform = item.root.transform*seat(item,places[p])
	actor.collision_layer = 0
	actor.velocity = Vector3.ZERO
	game.hit[p] = .0
	game.impulses[p] = Vector3.ZERO

func seats(k: int) -> int:
	return 4 if k==68 else 3 if k==69 else 2 if k in [61,64] else 1

func seat(item: Dictionary,which: int) -> Transform3D:
	var n := seats(item.kind)
	var k: int = item.kind
	var center := (which+.5-n*.5)*float(item.row[K.W])*.01/n
	return Transform3D(Basis.IDENTITY,Vector3(center,.103 if k==63 else .026,.031 if k!=67 else .371))

func stand(p: int):
	if not seated[p]: return
	var id: int = seated[p]
	seated[p] = 0
	touch[p] += 1
	if not is_instance_valid(game) or not home(): return
	var actor: CharacterBody3D = game.players[p]
	actor.collision_layer = 8
	var frame: Transform3D = actor.transform
	for d in [.932,1.439,2.18]:
		for i in 8:
			var next := frame.translated_local(Vector3(0,.182,d).rotated(Vector3.UP,i*PI*.25))
			if not game.bounds.grow(-.451).has_point(K.axis(next.origin)): continue
			if game.clear_pose(actor,next):
				actor.transform = next
				actor.reset_physics_interpolation()
				return
	restore_pos(p)

func restore_pos(p: int):
	if not home() or game.seat[p]: return
	if game.home.seated[p]>0: game.home.stand(p)
	seated[p] = 0
	game.playtime.finish(game,p)
	game.pulling.fill(false)
	game.impulses[p] = Vector3.ZERO
	var actor: CharacterBody3D = game.players[p]
	actor.position = Vector3(game.SIDES[p]*.98,.131,3.2)
	actor.velocity = Vector3.ZERO
	actor.collision_layer = 8
	actor.reset_physics_interpolation()

func nearby(p: int) -> String:
	if game.seat[p] or game.hit[p]>.14 or game.home.seated[p]>0: return ""
	var pos: Vector3 = game.players[p].position
	var best := 1.564
	var action := ""
	for id in pieces:
		var item: Dictionary = pieces[id]
		var k: int = item.kind
		var row: Array = item.row
		if absf(K.floor_y(item.level)-pos.y)>1.1: continue
		var local: Vector3 = item.root.transform.affine_inverse()*pos
		var len0: float = row[K.W]*.005
		var d0: float = row[K.D]*.005
		if absf(local.x)>len0+1.94 or absf(local.z)>d0+1.94: continue
		if K.is_seat(k):
			for j in seats(k):
				if seated[1-p]==id and places[1-p]==j: continue
				var v: Vector3 = seat(item,j).origin
				v.z += .21
				var distance := v.distance_to(local)
				if distance<best and local.z>-.11:
					best = distance
					action = "sit/%d/%d/%d"%[id,j,touch[p]]
		elif k in K.JOINTS or (k>=120 and k<130):
			if k in K.JOINTS and k>=80 and local.z<.0 and k not in [87,92,139]: continue
			if k==12: len0 = minf(2.03,len0)
			var da := Vector2(maxf(.0,absf(local.x)-len0),maxf(.0,absf(local.z)-d0)).length()
			if da<best:
				action = "open/%d/%d"%[id,int(not lids.get(id,false))]
				best = da
	return action

func local_action(p: int,key: String) -> String:
	if not home() or pieces.is_empty(): return ""
	if seated[p]: return "stand/%d/%d"%[seated[p],touch[p]] if key in ["jump","ride","grab","recover","escape"] else ""
	var eq := gear.local_action(game,p,key)
	if eq: return eq
	if key=="grab" and not game.playtime.kind[p] and gear.driving!=p: return nearby(p)
	return ""

func cue(p: int) -> String:
	if not home() or pieces.is_empty(): return ""
	if seated[p]: return "좌클릭  ·  일어나기"
	if gear.driving==p: return "WASD 대차 이동  ·  좌클릭 인양 또는 하강  ·  Q 종료"
	var which := gear.local_action(game,p,"strap")
	if which:
		var t: Dictionary = gear.tools[int(which.get_slice("/",1))]
		if t.rec.kind==K.CRANE: return "Q  ·  천장 크레인 조작"
		if t.y!=float(t.goal): return "이동 중  ·  아래쪽 공간을 비워 주세요."
		if t.rec.kind==K.DECK: return "Q  ·  지하 차고" if not t.goal else "Q  ·  지상으로"
		return "Q  ·  정비 리프트 올리기" if not t.goal else "Q  ·  차 내리기"
	var what := local_action(p,"grab")
	if what.begins_with("sit/"): return "좌클릭  ·  앉기"
	if what.begins_with("open/"):
		var k: int = pieces[int(what.get_slice("/",1))].kind
		return "좌클릭  ·  전등" if k>=120 and k<130 else "좌클릭  ·  "+("열기" if what.ends_with("/1") else "닫기")
	return ""

func use(p: int,a: PackedStringArray):
	var token := "/".join(a)
	if token!=local_action(p,"grab") and token!=local_action(p,"strap") and token!=local_action(p,"ride"): return
	if a.size()<2 or not whole(a[1],1,9999999): return
	var id := int(a[1])
	match a[0]:
		"sit":
			touch[p] += 1
			seated[p] = id
			places[p] = int(a[2])
			game.footing[p].reset()
			game.pulling.fill(false)
			game.acting[p] = false
			anchor(p)
		"stand": stand(p)
		"open":
			if shifts.has(id): return
			toggle(id,int(a[2])==1)
		"stop","operate","move": status(p,gear.use(game,p,a))
		_: return
	game.life.update_ui = 0.
	push()

func safe(row: Array,removing: bool) -> String:
	var model: int = row[K.MODEL]
	var base := K.floor_y(row[K.FLOOR])
	if gear.busy(row[K.ID]) or (row[K.ID]>0 and row[K.ID] in seated) or shifts.has(row[K.ID]): return "사용 중인 물건이에요."
	if K.shaft(row) and removing:
		if game.truck.position.y< -1.2: return "트럭을 먼저 마당으로 올려 주세요."
		for p in 2:
			if K.in_basement(game.players[p].position): return "두 사람 모두 지상으로 나온 뒤 철거해 주세요."
	if model in K.MARKS or K.deck(model) and row[K.FLOOR]<=0: return ""
	for p in 2:
		if game.seat[p]: continue
		var pos: Vector3 = game.players[p].position
		if pos.y<base-1.684 or pos.y>base+maxf(1.927,row[K.H]*.01)+.383: continue
		if K.contact(row,K.axis(pos),.396): return "누군가 이 자리에 있어요."
	var truck: Transform3D = game.truck.transform
	if absf(base-truck.origin.y)<2.422 and not K.deck(model):
		if Shape.overlap(K.origin(row),K.span(row),K.yaw(row),truck.origin,Machinery.BAY,game.truck.rotation.y,.023):
			if model not in K.MACHINES: return "트럭을 잠시 빼 주세요."
			if absf(game.speed)>.07 or game.driver>=0 or gear.lock!=-1: return "차량을 멈추고 내려 주세요."
			var rel := K.transform(row).affine_inverse()*truck
			if absf(rel.basis.x.z)>.032 or absf(rel.origin.x)>row[K.W]*.005-1.862 or absf(rel.origin.z)>row[K.D]*.005-2.751:
				return "트럭을 발판 가운데에 맞춰 주세요."
	return ""

func inspect(previous: Array,next: Array) -> String:
	if next.size()>K.MAX: return "한 집에 240개까지 놓을 수 있어요."
	var before := {}
	var after := {}
	for r in previous: before[r[K.ID]] = r
	for r in next: after[r[K.ID]] = r
	for id in before:
		if after.get(id)==before[id]: continue
		var removed := safe(before[id],true)
		if removed: return removed
	for id in after:
		var r: Array = after[id]
		if not K.supports_floor(r,next): return "위층에는 먼저 바닥을 깔아 주세요."
		if before.get(id)==r: continue
		var note := K.caution(r,next,game.home.layout)
		if note: return note
		note = safe(r,false)
		if note: return note
	return ""

func sample(first: int) -> Array:
	var data := []
	for v in [[40,8.,-5.05,0,0],[43,8.,2.01,-1,0],[44,3.57,2.01,-1,0],[41,-1.,1.78,-1,0],[42,-7.15,1.33,-1,0],
		[108,-6.,-5.03,-1,0],[122,-8.7,-4.,-1,0],[12,3.,-4.65,-1,0],[121,10.974,-6.61,-1,0],[80,-7.91,-6.,-1,0]]:
		data.append(K.row(v[0],Vector2(v[1],v[2]),v[3],v[4],first+data.size()))
	return data

func commit_plan(p: int,now: Dictionary,editing:=true,undoing:=false) -> bool:
	var before := rows()
	var changed := {}
	if editing:
		var note := inspect(before,now.rows)
		if note:
			status(p,note)
			return false
		var previous := {}
		for r in before: previous[r[K.ID]] = r
		for r in now.rows:
			var id: int = r[K.ID]
			if previous.get(id)!=r: changed[id] = true
			previous.erase(id)
		for id in previous: changed[id] = true
		if changed.is_empty(): return false
	if not save(p,now):
		status(p,"설계도 저장을 마치지 못했어요.")
		return false
	if editing and not undoing:
		var list: Array = memory0[p]
		if list and list.back()[0]!=rev()-1: list.clear()
		list.append([rev(),before])
		if list.size()>14: list.pop_front()
	for id in changed: observed[id] = rev()
	rebuild()
	build_pending()
	status(p,"공유 설계도에 반영했어요." if editing else "새 가구와 시공 내역을 함께 보관했어요.")
	push()
	return true

func act(p: int,a: PackedStringArray):
	if not home() or a.is_empty() or not authority(): return
	if a[0] in ["open","sit","stand","move","stop","operate"]:
		use(p,a)
		return
	if game.seat[p] or busy(p) or game.home.seated[p]>=0: return
	if a[0]=="out":
		restore_pos(p)
		return
	if a.size()<2 or not whole(a[1],0,rev()): return
	var doc := plan().duplicate()
	var old: Array = rows()
	doc.rows = old.duplicate()
	var latest := int(a[1])==rev()
	if not latest and a[0] not in ["put","erase"]:
		status(p,"동료가 도면을 바꿨어요. 다시 확인해 주세요.")
		return
	match a[0]:
		"save","load":
			if a.size()!=3 or not whole(a[2],0,2): return
			var slot := int(a[2])
			if a[0]=="save":
				if old.is_empty(): return
				doc.plans = doc.plans.duplicate()
				doc.plans[slot] = old
				commit_plan(p,doc,false)
				return
			if doc.plans[slot].is_empty(): return
			doc.rows = doc.plans[slot].duplicate()
		"example":
			if not old.is_empty(): return
			doc.rows = sample(doc.next)
			doc.next += doc.rows.size()
		"undo":
			var list: Array = memory0[p]
			if list.is_empty() or list.back()[0]!=rev():
				status(p,"내가 마지막에 편집한 내용만 되돌려요.")
				return
			doc.rows = list.back()[1]
			if commit_plan(p,doc,true,true):
				list.pop_back()
				if not list.is_empty(): list.back()[0] = rev()
			return
		"put","erase":
			if not todo.is_empty():
				status(p,"집을 펼친 다음에 놓아 주세요.")
				return
			if a.size()!=(3 if a[0]=="erase" else K.WIDTH+2): return
			if not whole(a[2],0,9999999): return
			var id := int(a[2])
			if not latest and (not id or not observed.has(id) or observed[id]>int(a[1])):
				status(p,"먼저 반영된 수정이 있어요. 자리를 다시 골라 주세요.")
				return
			var slot := K.find(old,id)
			if id>0 and slot<0: return
			if a[0]=="erase":
				if slot<0: return
				doc.rows.remove_at(slot)
			else:
				var r := []
				for value in a.slice(2):
					if not whole(value,-2000,9999999): return
					r.append(int(value))
				if not K.placeable(r,true): return
				if id:
					if r[K.MODEL]!=old[slot][K.MODEL]: return
					doc.rows[slot] = r
				else:
					r[K.ID] = doc.next
					doc.next += 1
					doc.rows.append(r)
		_: return
	commit_plan(p,doc)


func cards(ui):
	if hint_off(ui): return
	ui.describe("우리 집 건축","마당과 본채, 작업장을 한 도면에 같이 설계해요.  %d / %d"%[rows().size(),K.MAX],"Ctrl + B  건축   ·   B  기존 가구와 벽 보관   ·   자재는 다시 쓸 수 있어요.")
	if not home():
		ui.card("집","마을에서 집으로","둘이 집에 들어가면 설계도를 펼칠 수 있어요.","집에서 열기")
		return
	var me: int = game.my
	var can: bool = not (game.seat[me] or busy(me) or game.home.seated[me]>=0)
	ui.card("건축","지하실에서 옥상까지","벽과 창문, 계단, 가구와 차고 설비 160종을 놓아요.","편집하기" if can else "일어서기",editor.begin.bind(game) if can else Callable())
	if rows().is_empty():
		ui.card("예시","지하 정비소 한 채","빈 도면에 승강기와 지하 차고를 놓아요. 트럭 옆에서 Q를 눌러요.","놓기",request.bind("example/%d"%rev()) if can else Callable())
	ui.card("복사","설계도 세 칸","편집기에서 자재와 배치를 저장해요. 기존에 산 가구는 유지돼요.","편집하기",editor.begin.bind(game) if can else Callable())
	ui.card("출구","갇혔을 때 마당으로","새 벽이나 가구에 갇혔다면 내 캐릭터만 현관으로 옮겨요.","현관으로",outside if can else Callable())

func outside():
	game.life.journal.close()
	request("out")

var hidden_level := 9
var legacy_stamp := -1
var masked := {}
var nearby_lights := []
var pools := []
var roof_mask := 0

func index_piece(item: Dictionary):
	var k: int = item.kind
	if k in K.WELLS: pools.append(item)
	if not item.lamps.is_empty(): nearby_lights.append(item)
	if item.level>0 and K.deck(k) or k in [35,36,41,42]:
		var box := K.cover(item.row)
		for j in 3:
			if box.intersects([Rect2(-11.67,-8.97,8.12,7.34),Rect2(-3.45,-9.18,8.01,7.42),Rect2(4.79,-8.97,6.81,9.02)][j]):
				roof_mask |= 1<<j

func hide_surface(hidden: bool):
	if not is_instance_valid(game) or not is_instance_valid(game.home.space): return
	var space = game.home.space
	lower.reveal(hidden)
	for id in space.pieces:
		space.pieces[id].visible = not hidden and not space.faded.has(id)
	if space.foundation: space.foundation.visible = not hidden
	cut = hidden
	legacy_stamp = space.pieces.size()

func cover_piece(item,level: int) -> bool:
	if item.kind==K.DECK: return true
	if level==3: return true
	if editor.open and item.level!=level: return false
	if item.level>level: return false
	if item.level==level and item.kind in [35,36] and not editor.open: return false
	return true

func cutaway():
	if not home() or not is_instance_valid(indoors): return
	var space = game.home.space
	var level := 3
	var pos: Vector3 = game.truck.position if game.seat[game.my] else game.players[game.my].position
	if editor.open: level = editor.floor_k
	elif not (space.decorating or game.life.annex.editor.open):
		if K.in_basement(pos): level = -1
		elif pos.y>5.91: level = 2
		elif pos.y>2.67: level = 1
		elif K.L.land(space.wings).grow(.24).has_point(K.axis(pos)): level = 0
	var hidden := level==-1 and lower.on
	if cut!=hidden or hidden and space.pieces.size()!=legacy_stamp: hide_surface(hidden)
	var shaft_motion: bool = gear.lock>=0 and gear.tools[gear.lock].rec.kind==K.DECK
	game.truck.visible = shaft_motion or K.in_basement(game.truck.position)==hidden
	if editor.open or hidden:
		for p in 2:
			var at: Vector3 = game.players[p].position
			if K.in_basement(at)!=hidden or (editor.open and absf(at.y-K.floor_y(level))>1.941): game.dolls[p].root.hide()
	if hidden or editor.open or roof_mask&1: space.attic.hide()
	if hidden or editor.open or roof_mask&2: space.barn_roof.hide()
	if hidden or editor.open or roof_mask&4: space.rafters.hide()
	if hidden or editor.open:
		space.welcome.hide()
		if hidden:
			for n in space.pieces.values():
				if n.visible: n.hide()
	if level!=hidden_level:
		hidden_level = level
		masked.clear()
		for item in pieces.values(): item.root.visible = cover_piece(item,level)
	if editor.open or space.decorating or pieces.is_empty() or not game.hud.visible: return
	var blocked := {}
	var eye: Vector3 = game.cam.position
	if eye.distance_squared_to(pos)<441.:
		var ray := PhysicsRayQueryParameters3D.create(eye,pos+Vector3.UP*1.289,1)
		var skip: Array[RID] = []
		for i in 7:
			ray.exclude = skip
			var hit = space.get_world_3d().direct_space_state.intersect_ray(ray)
			if hit.is_empty(): break
			var node: CollisionObject3D = hit.collider
			skip.append(node.get_rid())
			if not node.has_meta("studio"): continue
			var id: int = node.get_meta("studio")
			if not pieces.has(id): continue
			var item: Dictionary = pieces[id]
			if item.kind in K.MACHINES or item.kind in K.WELLS or item.kind in K.STEPS: continue
			if K.deck(item.kind) and K.floor_y(item.level)<=pos.y+.55: continue
			if item.row[K.H]<115 and not K.deck(item.kind): continue
			item.root.hide()
			blocked[id] = true
	for id in masked:
		if blocked.has(id) or not pieces.has(id): continue
		pieces[id].root.visible = cover_piece(pieces[id],level)
	masked = blocked

func local_detail():
	var eye: Vector3 = game.cam.position if editor.open else game.players[game.my].position
	var nearest := []
	for rec in nearby_lights:
		var state: bool = lids.get(rec.id,false)
		var on := state if rec.kind in [90,91,92,93,94] else not state
		var d := eye.distance_squared_to(rec.root.position)
		if on and d<168. and not editor.open and rec.root.visible:
			var at := nearest.size()
			while at and nearest[at-1][0]>d: at -= 1
			if at<6:
				nearest.insert(at,[d,rec.id])
				if nearest.size()>6: nearest.pop_back()
	for rec in nearby_lights:
		var lit := false
		for pair in nearest:
			if pair[1]==rec.id: lit = true
		for source in rec.lamps: source.visible = lit
	for p in 2:
		wading[p] = false
		var foot: Vector3 = game.players[p].position
		if foot.y< -5.3 and foot.x> -14. and authority() and not game.seat[p]:
			restore_pos(p)
			continue
		if game.seat[p]: continue
		for pool in pools:
			var y := foot.y-K.floor_y(pool.level)
			if y< -.22 or y>pool.bathe-.038 or not K.contact(pool.row,K.axis(foot),-.127): continue
			wading[p] = true
			break

func after_render():
	if not home() or pieces.is_empty(): return
	for t in gear.tools.values():
		if t.cargo or not t.held.is_empty(): gear.guide(game,t)
	for p in 2:
		if seated[p]: anchor(p)

func advance(dt: float):
	if not home():
		if editor.open: editor.close()
		return
	rebuild()
	build_pending()
	pull()
	if not pieces.is_empty():
		gear.tick(game,dt,authority())
		if gear.dirty and authority(): push()
		tick_hinges(dt)
		for p in 2:
			if seated[p]: anchor(p)
		watch -= dt
		if watch<=.0:
			watch = .126
			local_detail()
	if editor.open: editor.update(dt)
