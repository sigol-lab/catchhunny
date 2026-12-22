extends RefCounted

const Layout = preload("res://home/layout.gd")

const ITEMS := ["트럭 살구색 도장", "소파 민트색 커버", "커플 빨간 베레모"]
const COST := [120, 90, 160]
const JOBS := ["빵집 소파 배송","목장 트럭 세차","창고 앞 분리수거","스무 살림 이삿날","마을 세차 대작전","축제 뒤 대청소","우리 집","바닷바람 폐차장","다시 달리는 꼬마차","별빛 여관 리모델링","담쟁이집 이삿날","물레방아 언덕집"]
const PAY := [360,300,320,2100,1950,2000,0,2150,2450,2500,2750,2900]
var path := "user://farm_v1.json"
var data := {"cash":0, "owned":[], "rows":[]}
var writable := true

var from_backup := false

func valid_book(value: Variant) -> bool:
	if not value is Dictionary or not value.has_all(["cash","owned","rows"]):
		return false
	if not value.rows is Array or not value.owned is Array or not value.cash is float or value.cash<0:
		return false
	for id in value.owned:
		if not id is float or id<0 or id>=ITEMS.size() or id!=int(id):
			return false
	for row in value.rows:
		if not row is Array or row.size()!=5 or not row[0] is String or not row[2] is String:
			return false
		if not row[1] is float or not row[3] is float or not row[4] is float:
			return false
	return true

func load_book() -> void:
	writable = true
	from_backup = false
	for file in [path,path+".bak"]:
		if not FileAccess.file_exists(file):
			continue
		var value = JSON.parse_string(FileAccess.get_file_as_string(file))
		if not valid_book(value):
			writable = false
			continue
		if value.has("plot"):
			value.plot = Layout.clean(value.plot)
			if value.plot.is_empty():
				writable = false
				continue
		from_backup = file!=path
		writable = true
		data = value
		data.cash = int(data.cash)
		for i in data.owned.size():
			data.owned[i] = int(data.owned[i])
		return

func record(who: int, item: int, job := 0) -> bool:
	if not writable or item < -1 or item >= ITEMS.size():
		return false
	if job < 0 or job >= JOBS.size() or (item<0 and PAY[job]==0):
		return false
	var change: int = PAY[job] if item == -1 else -COST[item]
	if item >= 0 and (item in data.owned or data.cash + change < 0):
		return false
	var next := data.duplicate(true)
	if item >= 0:
		next.owned.append(item)
	elif next.get("shifts") is Dictionary:
		# The reward and removal of the saved job commit in the same file.
		next.shifts.erase(str(job))
	next.cash += change
	next.rows.push_front([Time.get_datetime_string_from_system(false,true),who,
		JOBS[job] if item < 0 else ITEMS[item],change,next.cash])
	return save(next)

func save(next: Dictionary) -> bool:
	if not writable:
		return false
	var file := FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not file:
		return false
	file.store_string(JSON.stringify(next))
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	if not ok:
		return false
	# Retain the good backup when recovering from a damaged primary.
	var backup := path+".bak" if not from_backup else path+".broken-"+str(Time.get_ticks_usec())
	if FileAccess.file_exists(path) and DirAccess.rename_absolute(path,backup) != OK:
		return false
	if DirAccess.rename_absolute(path+".tmp",path) != OK:
		return false
	from_backup = false
	data = next
	return true
