extends "res://village/chapter.gd"
const I = preload("res://village/islet.gd")
const P = preload("res://home/beach_plan.gd")
var house := preload("res://home/beach_house.gd").new()
var editor := preload("res://home/beach_editor.gd").new()
var prior := [[],[]]
var history_size := -1
var settled := false
var coast_origin := Vector3.INF
var day := preload("res://village/island_day.gd").new()
var ferry := preload("res://village/ferry.gd").new()

func begin():
	prior = [[],[]]
	day.setup(game,code,title)
	day.reset()
	history_size = -1
	settled = false
	ferry.reset(game)

func mount(s):
	day.stop()
	day.keep = 0.
	super.mount(s)
	ferry.mount(s,area)
	house.mount(game,s,area)
	coast_origin = game.road_origin()

func resume():
	day.keep = 0.
	ferry.resume()
	coast_origin = game.road_origin()

func stop():
	editor.close()
	day.stop()
	house.clear()
	ferry.reset(game)
	super.stop()

func advance(dt: float):
	if not is_instance_valid(area) or not game.street():
		if editor.open: editor.close()
		return
	if history_size!=game.book.data.rows.size():
		history_size = game.book.data.rows.size()
		settled = game.book.standings().history.has(64)
	var focus := here(game.my)
	if house.rev!=revision():
		house.sync(game.street(),info())
		if editor.open: editor.refresh()
	if editor.open and coast_origin!=game.road_origin():
		coast_origin = game.road_origin()
		editor.camera()
	editor.update(dt)
	if editor.open and editor.floor_menu==2: house.cutaway(I.COTTAGE+Vector2.DOWN*28.,false)
	else: house.cutaway(focus,editor.open)
	day.advance(dt)
	var event := ferry.tick(dt,authority())
	if event>0: send()
	if event==2 and ferry.riders: mark(ferry.called_by,P.BOAT,"바닷길 여행")

func cue(p: int) -> String:
	if not is_instance_valid(area) or not game.street(): return ""
	if can_build(p): return "{수첩}   달조개섬  ·  별장 설계" if built() else "{수첩}   달조개섬  ·  별장 짓기" if settled else "첫 입주를 도우면 별장을 지을 수 있어요."
	var hint := ferry.cue(p)
	return day.cue(p) if hint.is_empty() else hint

func local_action(p: int,key: String) -> String:
	if key!="grab" or not is_instance_valid(area): return ""
	var request := ferry.token(p)
	return day.token(p) if request.is_empty() else request

func act(p: int,a: PackedStringArray):
	if not is_instance_valid(area) or a.is_empty(): return
	if a[0]=="shore":
		if game.life.edition>=20: day.act(p,a)
		return
	if a[0] in ["build","paint","put","erase","undo","sample"]:
		edit(p,a)
		return
	if a[0] in ["sail","call"]:
		if ferry.request(p,a): send()
		return

func pack() -> Dictionary:
	return {"ship":ferry.pack(),"day":day.pack()}

func read(a: Dictionary):
	if a.get("report") is String and a.report.length()<=86 and game.my==1: report(1,a.report)
	if a.get("day") is Dictionary: day.read(a.day)
	if ints(a.get("ship"),5,0,9999999) or ints(a.get("ship"),7,0,9999999): ferry.read(to_ints(a.ship))

func cards(ui):
	ui.describe("달조개섬","마을 동쪽의 작은 섬이에요. 달조개대교와 뱃길이 모두 열려 있어요.","파도에게 첫 입주 의뢰를 받고, 부두에서 차에 탄 채 좌클릭으로 출항할 수 있어요.")
	for row in [["항구","본섬 나루",I.WEST,"차와 짐을 함께 실어요. 배가 건너편에 있으면 불러요."],["항구","섬 나루",I.EAST,"다리로 돌아올 때는 북쪽으로 달려요."],["정착","첫 입주 현장",I.WAY,"파란 집과 빵집, 등대에 새 식구가 들어와요."],["전망","등댓불 언덕",I.LIGHT,"나선형 경사로 끝에서 섬을 내려다봐요."]]:
		ui.card(row[0],row[1],row[3],"길 찾기",ui.route.bind(row[2],row[1]))
	var title := "별장 설계" if built() else "별장 짓기"
	var nearby := can_build(game.my)
	var ready := built() or settled
	var action: Callable = ui.route.bind(I.COTTAGE+Vector2.DOWN*11.,"달조개 별장")
	if nearby and ready: action = change_house
	ui.card("집","조개 지붕 별장","실내와 마당에 36종을 놓고 외관 다섯 곳을 칠할 수 있어요." if ready else "파도의 첫 입주 의뢰를 마치면 이곳이 열려요.",title if nearby and ready else "별장 가기",action)
	var sample: bool = built() and nearby and info().r.is_empty()
	ui.card("예시","한여름의 휴일","비어 있는 별장에 열두 가지 살림을 한 번에 배치해요.","배치하기" if sample else "빈 별장에서",game.life.ask.bind("isle/sample/"+str(revision())) if sample else Callable())

	for item in [[P.BELL,"달조개 종각","처마에 달린 등불과 같은 순서로 세 손잡이를 눌러요.",I.SIGNAL],[P.MARKET,"노을 장터","세 가판대를 오가며 오늘의 장바구니 무게를 맞춰요.",I.MARKET],[P.WISH,"소원 해변","여섯 조개를 모으면 두 사람의 소원등을 띄울 수 있어요.",I.COVE],[P.VIEW,"등댓불 언덕","전망대 렌즈를 켜면 해변의 조개가 빛나요.",I.LIGHT]]:
		ui.card("✓" if flags()&(1<<item[0]) else "섬",item[1],item[2],"길 찾기",ui.route.bind(item[3],item[1]))
	for i in 6:
		var taken := bool(flags()&(1<<(P.FIRST+i)))
		ui.card("✓" if taken else "조개",day.LOOK[i],"우리 소원등에 걸었어요." if taken else "모래 위에 반짝이는 조개를 찾아요.","길 찾기",ui.route.bind(I.SHELLS[i],day.LOOK[i]))

func change_house():
	if built():
		editor.begin(game)
	else:
		game.life.ask("isle/build/0")

func info() -> Dictionary:
	return game.life.state().get("isle",P.empty())

func revision() -> int:
	return int(game.life.state().get("isle",{}).get("v",0))

func flags() -> int:
	return int(game.life.state().get("isle",{}).get("flags",0))

func built() -> bool:
	return bool(flags()&(1<<P.HOUSE))

func mark(p: int,k: int,note: String):
	if k<0 or k>=12 or flags()&(1<<k) or game.life.edition<20: return
	var next := info().duplicate()
	next.flags |= 1<<k
	var doc: Dictionary = game.life.state().duplicate()
	doc.isle = next
	if P.valid(next) and game.life.commit(p,doc):
		game.life.broadcast("달조개섬   ·   "+note)

func can_build(p: int) -> bool:
	return can_walk(p) and near(p,I.COTTAGE,17.6) and game.life.edition>=20

func report(p: int,text: String):
	if not game.solo and p!=game.my:
		send({"report":text})
	elif editor.open: editor.message(text)
	else: say(p,text)

func edit(p: int,a: PackedStringArray):
	if not can_build(p) or a.size()<2: return
	for n in range(1,a.size()):
		if a[n].length()>8 or not a[n].is_valid_int() or int(a[n])<0: return
	if int(a[1])!=revision():
		report(p,"다른 수정이 먼저 적용됐어요. 바뀐 모습을 확인해 주세요.")
		return
	var previous := info()
	var next := previous.duplicate(true)
	var spot := -1
	if a[0]=="build":
		if a.size()!=2 or built() or not game.book.standings().history.has(64): return
		for j in P.LIMIT:
			if P.occupied(game,j):
				report(p,"별장 터에 사람이나 차, 짐이 있어요. 빈터에서 다시 시도해 주세요.")
				return
		next.flags |= 1<<P.HOUSE
	elif not built(): return
	match a[0]:
		"sample":
			if not next.r.is_empty() or a.size()!=2: return
			for r in P.SAMPLE:
				if P.occupied(game,r[0]):
					report(p,"사람이나 차가 있어요. 살림을 놓을 자리를 비워 주세요.")
					return
			next.r = P.SAMPLE.duplicate(true)
		"paint":
			if a.size()!=4 or int(a[2])>=5 or int(a[3])>=7 or next.skin[int(a[2])]==int(a[3]): return
			next.skin[int(a[2])] = int(a[3])
		"undo":
			if a.size()!=2 or prior[p].is_empty() or prior[p].back()[0]!=previous.v:
				report(p,"다른 사람의 변경은 되돌릴 수 없어요.")
				return
			var back: Array = prior[p].back()
			spot = back[3]
			if spot>=0 and P.occupied(game,spot):
				report(p,"수정한 칸을 비우고 다시 눌러 주세요.")
				return
			next.skin = back[1]
			next.r = back[2]
		"put","erase":
			if a.size()!=(6 if a[0]=="put" else 3): return
			spot = int(a[2])
			if spot>=P.LIMIT: return
			var at := P.index_of(next.r,spot)
			if a[0]=="erase":
				if at<0: return
				next.r.remove_at(at)
			else:
				if at>=0:
					report(p,"가구가 있는 칸이에요. 우클릭으로 지울 수 있어요.")
					return
				if P.occupied(game,spot):
					report(p,"이 칸에 사람이나 짐이 있어요.")
					return
				next.r.append([spot,int(a[3]),int(a[4]),int(a[5])])
	next.v += 1
	var doc: Dictionary = game.life.state().duplicate()
	doc.isle = next
	if not P.valid(next) or not game.life.commit(p,doc): return
	if a[0]=="build":
		game.life.broadcast("우리 별장이 생겼어요!   ·   {수첩}   달조개섬에서 꾸밀 수 있어요.")
		return
	if a[0]=="undo":
		prior[p].pop_back()
		if not prior[p].is_empty() and prior[p].back()[0]==previous.v-1: prior[p].back()[0] = next.v
	else:
		prior[p].append([next.v,previous.skin,previous.r,spot])
		if prior[p].size()>16: prior[p].pop_front()
	report(p,"두 사람의 별장에 반영했어요.")
