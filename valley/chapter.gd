extends "res://village/chapter.gd"
## Shared streets use absolute X/Z throughout. Never store instance IDs or
## a player's account in a saved town. Only the host can spend or settle.
const Ground = preload("res://village/backroads.gd")
const Rig = preload("res://jobs/rig.gd")
const Shape = preload("res://valley/shape.gd")

func available() -> bool:
	return game.life.extended

# A warmed street keeps its immutable meshes while the players visit home.
# Derived scripts may snapshot their simulation before the street is parked.
func checkpoint_now():
	pass

func resume():
	pass

func record() -> Dictionary:
	return game.life.state().get(code,{})

func rev() -> int:
	return int(record().get("v",0))

func save(p: int,doc: Dictionary,purpose:="",item:=0,memo:="",coins:=0,register_car:=-1) -> bool:
	if not authority() or not available() or not game.online or not game.life.bound: return false
	var data: Dictionary = game.life.state().duplicate()
	doc.v = rev()+1
	data[code] = doc
	if not game.life.valid(data,game.life.state()): return false
	# Never coalesce a physical handoff with the next settlement.
	var event := {"kind":"valley","by":p,"cmd":code+"."+purpose,"id":item} if purpose else {"kind":"save"}
	if coins and event.is_empty(): return false
	if not game.life.commit(p,data,event,memo,coins,register_car): return false
	game.life.update_ui = 0.
	return true

func request(cmd: String):
	game.life.ask(code+"/"+cmd)

func show_tab():
	var ui = game.life.journal
	if ui.visible:
		ui.select(game.life.modules.find(self))
	else:
		ui.open(game.life.modules.find(self))

func hint_off(ui) -> bool:
	if available(): return false
	ui.describe(title,"이 마을의 저장 서버에서 아직 지원하지 않는 기능이에요.","기존 의뢰와 저장된 물건은 계속 이용할 수 있어요.")
	ui.card("연습","두 사람 연습 또는 싱글에서 체험","이 기능은 새 마을 저장 규칙을 사용해요. 연습은 온라인 지갑과 분리됩니다.","닫기",ui.close)
	return true

func vacant(p: int) -> bool:
	return can_walk(p) and game.current(p).hit[p]<.3 and not game.life.outings.active(p) and not game.life.haul.busy(p)

func where(p: int) -> Vector3:
	if not game.street(): return Vector3.INF
	return game.street().scenery.to_local(game.current(p).players[p].global_position)

func roads() -> bool:
	return is_instance_valid(area) and area.is_inside_tree() and not area.is_queued_for_deletion() and game.street()!=null

func closest(xz: Vector2,max_distance: float) -> bool:
	for p in 2:
		var at := here(p)
		if at.is_finite() and at.distance_squared_to(xz)<max_distance*max_distance: return true
	return false

static func whole(v,lo: int,hi: int) -> bool:
	return v is String and v.length()<=10 and v.is_valid_int() and int(v)>=lo and int(v)<=hi

static func row_ok(a: Variant,limits: Array) -> bool:
	if not a is Array or a.size()!=limits.size(): return false
	for j in limits.size():
		if not number(a[j],limits[j][0],limits[j][1]): return false
	return true

static func rows_ok(rows: Variant,max_size: int,limits: Array,unique_col:=-1) -> bool:
	if not rows is Array or rows.size()>max_size: return false
	var seen := {}
	for row in rows:
		if not row_ok(row,limits): return false
		if unique_col>=0:
			var key := int(row[unique_col])
			if seen.has(key): return false
			seen[key] = true
	return true

static func flat(v: Vector3) -> Vector2:
	return Vector2(v.x,v.z)

func remove(n):
	if not is_instance_valid(n) or n.is_queued_for_deletion(): return
	if n is Node3D: n.hide()
	if n is CollisionObject3D:
		n.collision_layer = 0
		n.collision_mask = 0
	n.process_mode = Node.PROCESS_MODE_DISABLED
	n.queue_free()

# A solo command temporarily runs as the host. Opening the notebook inside
# that window would assign it to player 0 and close it on player 1's frame.
func local_dialog(p: int,action: Callable):
	if game.solo and p!=game.my:
		present_after_switch.call_deferred(p,action)
	elif p==game.my:
		action.call()

func present_after_switch(p: int,action: Callable):
	if not is_instance_valid(game) or not game.online or not game.solo or not game.life.bound or p!=game.my: return
	if action.is_valid(): action.call()
