extends RefCounted

const ITEMS := ["트럭 살구색 도장", "소파 민트색 커버", "커플 빨간 베레모"]
const COST := [120, 90, 160]
const JOBS := ["빵집 소파 배송","목장 트럭 세차","창고 앞 분리수거"]
const PAY := [360,300,320]
var path := "user://farm_v1.json"
var data := {"cash":0, "owned":[], "rows":[]}
var writable := true

func load_book() -> void:
	for file in [path, path+".bak"]:
		if not FileAccess.file_exists(file):
			continue
		var book = JSON.parse_string(FileAccess.get_file_as_string(file))
		if book is Dictionary and book.has_all(["cash","owned","rows"]) and book.rows is Array and book.owned is Array:
			data = book
			data.cash = int(data.cash)
			for i in data.owned.size():
				data.owned[i] = int(data.owned[i])
			return
		writable = false

func record(who: int, item: int, job := 0) -> bool:
	if not writable or item < -1 or item >= ITEMS.size():
		return false
	if job < 0 or job >= JOBS.size():
		return false
	var change: int = PAY[job] if item == -1 else -COST[item]
	if item >= 0 and (item in data.owned or data.cash + change < 0):
		return false
	var next := data.duplicate(true)
	if item >= 0:
		next.owned.append(item)
	next.cash += change
	next.rows.push_front([Time.get_datetime_string_from_system(false,true),who,
		JOBS[job] if item < 0 else ITEMS[item],change,next.cash])
	var file := FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not file:
		return false
	file.store_string(JSON.stringify(next))
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	if not ok:
		return false
	if FileAccess.file_exists(path) and DirAccess.rename_absolute(path,path+".bak") != OK:
		return false
	if DirAccess.rename_absolute(path+".tmp",path) != OK:
		return false
	data = next
	return true
