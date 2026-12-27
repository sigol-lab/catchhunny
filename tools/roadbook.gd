extends SceneTree
## Generate the offline field guide from the same data as the game.
const D = preload("res://village/directory.gd")
const R = D.Roads
const FILE := "res://ROADBOOK.md"
const DISTRICTS := ["북쪽 목장과 부두","동서 공방과 시장","남쪽 옛 마을","남쪽 해안 순환로","달조개섬"]

func _initialize():
	var guide := PackedStringArray([
		"# 꿀바람 마을 출동 수첩",
		"",
		"지도에서 **M → 도심 · 의뢰**를 열면 각 현장에 번지가 표시된다. 본섬의 네 도로와 달조개섬에서 유료 의뢰 61개와 무료 시승장 두 곳을 찾을 수 있다. 각 길에서는 서쪽부터 동쪽 순서다. 주민은 **광장 확대** 지도에서 찾을 수 있다.",
		"",
		"주민에게 좌클릭하고 **바로 맡기**로 의뢰를 받는다. 두 건까지 맡고 T로 내 길 안내를 바꾼다. 먼저 도착한 사람은 입구 발판을 밟거나 차량으로 진입해 작업을 시작한다. 다른 사람은 창고에서 장비를 챙겨 나중에 와도 된다. 둘 다 언제든 다시 마을에 다녀올 수 있다.",
		"",
		"차량과 장비는 선택 사항이다. 빈 작업차는 운전해서 현장 안으로 진입하면 되고, 장비를 실어 왔다면 주차 후 입구 발판에 인계한다. 빈손일 때는 가까이서 Shift와 좌클릭을 함께 눌러 손작업을 시도할 수 있다. 목표를 달성하면 즉시 한 번 정산한다. [조작 안내](PLAY.md#각자-출발하고-오가기)",
		"",
		"목표 시간까지 25%, 목표의 1.5배까지 15%, 2배까지 5%를 더 받는다. 이후에는 기본 보수 전액을 받는다. 첫 사람이 현장에 들어가면 보너스 시계가 움직인다. 둘 다 현장을 비운 동안에는 시계가 멈춘다. 최대 금액은 기본 보수를 포함한다.",
		"",
		"## 주유하러 갈 때",
		"",
		"지도에서 가까운 주유소를 누르거나 차 옆에서 **F를 길게** 눌러 길을 찾는다. 주유기 옆에 정차하고 둘 다 내린 뒤 **F를 길게 → 주유**를 선택한다. 기본 주유소는 광장, 강동, 서쪽 고개, 시장, 노을길, 솔숲, 강둑, 목장, 파도길, 해안, 동쪽 항구, 풍차길에 있다. 외곽의 붉은바위, 솔개재, 별숲, 새벽능선, 유리바다, 물안개, 풀꽃, 목장길까지 합하면 20곳이다. 마을에 설치한 셀프 주유소도 쓸 수 있다. [주유비와 비상 주유](PLAY.md#주유소에서-기름-넣기)",
	])
	var sections := R.ROWS.duplicate(true)
	sections[0].erase(64)
	sections.append([64])
	var listed := {}
	for row in sections.size():
		guide.append_array(["","## "+DISTRICTS[row],"","|주소|일감|주민|차량|장비|기본|목표|최대|","|---|---|---|---|---|---:|---:|---:|"])
		var ids: Array = sections[row]
		ids.sort_custom(func(a,b):return R.road(a).x<R.road(b).x)
		for id in ids:
			if listed.has(id):
				print("FAIL duplicate location ",id)
				quit(1)
				return
			listed[id] = true
			var who := D.resident(id)
			var fleet := PackedStringArray()
			for index in R.vehicles(id):
				fleet.append(R.V.NAMES[index])
			var vehicle := " + ".join(fleet) if fleet.size() else "자유"
			var kits := " · ".join(R.kits(id)) if R.kits(id) else "없음"
			var reward := "%d코인"%R.M.REWARD[id] if R.M.REWARD[id] else "무료 시승"
			var target := R.M.time_text(R.M.target_seconds(id)) if R.M.REWARD[id] else "—"
			var total := "%d코인"%R.M.payment(id,0) if R.M.REWARD[id] else "—"
			guide.append("|%s|%s|%02d %s|%s|%s|%s|%s|%s|"%[R.address(id),R.M.TITLE[id],who+1,D.FOLK[who][0],vehicle,kits,reward,target,total])
	if listed.size()!=R.LOTS.size() or listed.size()!=63:
		print("FAIL missing or unexpected addresses ",listed.size())
		quit(1)
		return
	guide.append_array(["","파도에게서 첫 입주 의뢰를 받는다. 달조개대교를 건너거나 N → 달조개섬에서 본섬 나루로 길을 찾는다. 배가 반대편에 있으면 부두 끝에서 좌클릭해 불러온다. 차와 짐이 모두 배 안에 들어가고 정차한 뒤 좌클릭하면 출항한다."])
	var doc := "\n".join(guide)+"\n"
	if "--check" in OS.get_cmdline_user_args():
		if not FileAccess.file_exists(FILE) or FileAccess.get_file_as_string(FILE).replace("\r","")!=doc:
			print("FAIL rebuild guide with tools/roadbook.gd")
			quit(1)
			return
	else:
		var out := FileAccess.open(FILE,FileAccess.WRITE)
		if not out:
			quit(1)
			return
		out.store_string(doc)
		out.close()
	print("PASS %d street numbers, residents, suggested vehicles, cargo and payments"%R.LOTS.size())
	quit()
