extends "res://village/chapter.gd"
const B = preload("res://home/blueprint.gd")
var editor := preload("res://home/architect.gd").new()
var model := preload("res://home/annex_art.gd").new()
var history := [[],[]]
var cache := -1
var observed := {}
var wading := [false,false]
var next_step := 0.

func begin():
	history = [[],[]]
	cache = -1
	observed.clear()
	wading.fill(false)
	model.clear()
	if game.home.standby: model.mount(game)

func stop():
	editor.close()
	model.clear()
	super.stop()

func mount(_s):
	pass

func info() -> Dictionary:
	return game.life.state().get("house",{})

func rows() -> Array:
	return info().get("r",[])

func rev() -> int:
	return int(info().get("v",0))

func advance(dt: float):
	if game.job!=game.Job.HOME or not is_instance_valid(game.home.space):
		if editor.open: editor.close()
		if model.live: model.enable(false)
		wading.fill(false)
		return
	if cache!=rev() or not is_instance_valid(model.parent):
		model.update(game,rows())
		cache = rev()
		if editor.open:
			editor.refresh()
			editor.message("두 사람의 설계도에 반영했어요.")
	model.enable(true)
	editor.update(dt)
	var focus: Vector3 = game.players[game.my].position
	var band: int = B.level(focus) if focus.x< -13.36 else 2
	if focus.y<2.63 and focus.y> -1.91 and focus.x< -13.36: band = 0
	model.visibility(editor.floor_k if editor.open else band,editor.open)
	next_step -= dt
	if next_step>0.: return
	next_step = .119
	for p in 2:
		var foot: Vector3 = game.players[p].position
		wading[p] = false
		if foot.x>= -13.38: continue
		for pool in model.pools:
			if absf(foot.x-pool.x)<.95 and absf(foot.z-pool.z)<.95 and foot.y<.13 and foot.y> -1.:
				wading[p] = true
				break
		if foot.y< -4.9 and authority(): rescue(p)

func cards(ui):
	ui.describe("우리 집 서쪽 별채","마당 왼쪽 통로로 이어져요. 2 m씩 칸을 나누고 원하는 층을 직접 걸어 보세요.","목재와 자투리 타일은 재사용해요. 공용 코인은 들지 않아요.")
	if game.job!=game.Job.HOME:
		ui.card("집","우리 집에서 설계하기","마을에서 집으로 돌아오면 별채 문이 열려요.","집에서 열기")
		return
	ui.card("설계","지하부터 2층까지","벽과 계단, 바닥과 수영장, 옥상 테라스를 설계해요.","설계도 열기",editor.begin.bind(game))
	if rows().is_empty():
		ui.card("예시","계단이 두 개인 마당집","지하 서재와 수영장, 옥상 정원이 있는 예시를 놓아요.","첫 집 놓기",example)
	ui.card("취소","방금 한 작업 되돌리기","다른 사람이 수정한 뒤에는 그 내용을 보호해요.","한 단계 전",undo)
	ui.card("현관","둘 중 혼자 갇혔다면","내 캐릭터만 별채 바깥 마당으로 돌아가요.","나가기",outside)

func outside():
	game.life.journal.close()
	game.life.ask("annex/out")

func undo():
	game.life.ask("annex/undo/%d"%rev())

func example():
	game.life.ask("annex/sample/%d"%rev())

func rescue(p: int):
	if game.job!=game.Job.HOME or game.seat[p] or game.players[p].position.x> -13.: return
	game.playtime.finish(game,p)
	game.pulling.fill(false)
	game.impulses[p] = Vector3.ZERO
	game.players[p].position = Vector3(-12.9,.113,3.5+p*1.6)
	game.players[p].velocity = Vector3.ZERO
	game.players[p].collision_layer = 8
	game.players[p].reset_physics_interpolation()

func cue(p: int) -> String:
	if game.job!=game.Job.HOME or game.seat[p]: return ""
	var at: Vector3 = game.players[p].position
	if at.x< -13.7: return B.NAMES[B.level(at)+1]+"  ·  N  별채 설계도"
	return ""

func report(p: int,msg: String):
	if game.solo or p==game.my:
		if editor.open: editor.message(msg)
		else: say(p,msg)
	else: send({"note":msg})

func read(value: Dictionary):
	if value.get("note") is String and value.note.length()<70: report(game.my,value.note)

func record(p: int,data: Array,changed: Array,undoing:=false):
	var new_rev := rev()+1
	var before: Array = rows()
	var doc: Dictionary = game.life.state().duplicate()
	doc.house = {"v":new_rev,"r":data}
	if not B.clean(doc.house) or not game.life.commit(p,doc):
		report(p,"설계도를 저장하지 못했어요.")
		return
	if not undoing:
		var list: Array = history[p]
		list.append([new_rev,before,changed])
		if list.size()>16: list.pop_front()
	for item in changed: observed[B.key(item)] = new_rev
	report(p,"두 사람의 집에 반영했어요.")

func act(p: int,parts: PackedStringArray):
	if game.job!=game.Job.HOME or game.seat[p] or game.home.seated[p]>=0: return
	if parts[0]=="out":
		rescue(p)
		return
	if parts.size()<2 or not parts[1].is_valid_int(): return
	var at := int(parts[1])
	if at<0 or at>rev(): return
	var positions := []
	for q in 2: positions.append(game.players[q].position)
	var previous: Array = rows()
	var result := previous.duplicate()
	match parts[0]:
		"sample":
			if not previous.is_empty() or at!=rev(): return
			var sample := B.starter()
			for a in sample:
				if not B.check(previous,a,false,positions).is_empty():
					report(p,"시공 구역을 비운 뒤 다시 시도하세요.")
					return
			record(p,sample,sample)
		"undo":
			var list: Array = history[p]
			if list.is_empty() or list.back()[0]!=rev() or at!=rev():
				report(p,"되돌릴 수 있는 내 작업이 없어요.")
				return
			var change: Array = list.back()
			for a in change[2]:
				if not B.check([],a,true,positions).is_empty():
					report(p,"이 자리에서 나간 뒤 다시 되돌려 주세요.")
					return
			list.pop_back()
			record(p,change[1],change[2],true)
			if not list.is_empty() and list.back()[0]==change[0]-1: list.back()[0] = rev()
		"put","erase":
			if parts.size()!=8: return
			var r := []
			for k in range(2,8):
				if not parts[k].is_valid_int(): return
				r.append(int(parts[k]))
			var remove: bool = parts[0]=="erase"
			if not B.valid_row(r,remove): return
			var seek := B.key(r)
			var choice := -1
			for j in previous.size():
				var other = previous[j]
				if B.key(other)==seek and r[B.KIND]!=B.DELETE: choice = j
				elif r[B.KIND]==B.DELETE and r.slice(0,3)==other.slice(0,3): choice = j
			if remove:
				if choice<0:
					report(p,"지울 조각의 종류와 방향을 맞춰 주세요.")
					return
				r = previous[choice]
				seek = B.key(r)
			if at<observed.get(seek,0) or (r[B.KIND]==B.DELETE or r[B.KIND]==B.STAIR) and at!=rev():
				report(p,"같은 자리가 바뀌었어요. 다시 골라 주세요.")
				return
			var fault := B.check(previous,r,remove,positions)
			if not fault.is_empty():
				report(p,fault)
				return
			var delta := [r]
			if choice>=0:
				if not remove and previous[choice]==r: return
				delta.append(previous[choice])
				result.remove_at(choice)
			if not remove: result.append(r)
			if result.size()>B.LIMIT:
				report(p,"설계도에 더 들어갈 공간이 없어요.")
				return
			record(p,result,delta)
