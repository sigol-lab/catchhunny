extends SceneTree
## Generate the offline field guide from the same data as the game.
const D = preload("res://village/directory.gd")
const R = D.Roads
const FILE := "res://ROADBOOK.md"
const DISTRICTS := ["북쪽 목장과 부두","동서 공방과 시장","남쪽 옛 마을","남쪽 해안 순환로"]

func _initialize():
	var guide := PackedStringArray([
		"# 꿀바람 마을 출동 수첩",
		"",
		"지도에서 **N → 마을 전체**를 열면 각 현장에 번지가 표시된다. 아래 목록은 북쪽 도로부터 남쪽 도로까지, 각 길에서는 서쪽부터 동쪽 순서다. 주민은 **광장 확대** 지도에서 찾을 수 있다.",
		"",
		"**준비 순서**　주민에게 좌클릭 → 둘이 수락 → 출동 창고에서 무료 대여 또는 같은 종류의 보유차 준비 → 장비 상자를 한 개씩 차량에 고정 → 운전 → 현장 주차 → 입구 발판에 장비 인계 → 둘이 모이기",
		"",
		"차가 두 대면 표에 적힌 순서대로 상자를 한 대에 하나씩 싣는다. 같은 차종이 두 번 적혀 있으면 각각 한 대씩 필요하다. 시승장 두 곳은 원하는 방법으로 찾아가 입구에서 합류한다. [조작 안내](PLAY.md#산책과-의뢰)",
	])
	for row in R.ROWS.size():
		guide.append_array(["","## "+DISTRICTS[row],"","|주소|일감|주민|차량|장비|보수|","|---|---|---|---|---|---:|"])
		for id in R.ROWS[row]:
			var who := D.resident(id)
			var fleet := PackedStringArray()
			for index in R.vehicles(id):
				fleet.append(R.V.NAMES[index])
			var vehicle := " + ".join(fleet) if fleet.size() else "자유"
			var kits := " · ".join(R.kits(id)) if R.kits(id) else "없음"
			var reward := "%d코인"%R.M.REWARD[id] if R.M.REWARD[id] else "무료 시승"
			guide.append("|%s|%s|%02d %s|%s|%s|%s|"%[R.address(id),R.M.TITLE[id],who+1,D.FOLK[who][0],vehicle,kits,reward])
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
	print("PASS %d street numbers, residents, required vehicles, cargo and payments"%R.LOTS.size())
	quit()
