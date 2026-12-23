extends RefCounted

const Fleet = preload("res://village/fleet.gd")
const Village = preload("res://village/layout.gd")
const Layout = preload("res://home/layout.gd")

const Atlas = preload("res://jobs/manifest.gd")
const ITEMS := ["트럭 살구색 도장", "소파 민트색 커버", "커플 빨간 베레모"]
const COST := [120, 90, 160]
const JOBS := Atlas.TITLE
const PAY := Atlas.REWARD
var path := "user://farm_v1.json"
var data := {"cash":0, "owned":[], "rows":[]}
var writable := true
var calendar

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
		if value.has("garage"):
			value.garage = Fleet.clean(value.garage)
			if value.garage.is_empty():
				writable = false
				continue
		if value.has("plot"):
			value.plot = Layout.clean(value.plot)
			if value.plot.is_empty():
				writable = false
				continue
		if value.has("village"):
			value.village = Village.clean(value.village)
			if value.village.is_empty():
				writable = false
				continue
		from_backup = file!=path
		writable = true
		data = value
		data.cash = int(data.cash)
		for i in data.owned.size():
			data.owned[i] = int(data.owned[i])
		return

func record(who: int, item: int, job := 0, seconds := -1.0) -> bool:
	if not writable or item < -1 or item >= ITEMS.size():
		return false
	if job < 0 or job >= JOBS.size() or (item<0 and PAY[job]==0):
		return false
	var extra: int = Atlas.bonus(job,seconds) if item<0 else 0
	var change: int = PAY[job]+extra if item == -1 else -COST[item]
	if item >= 0 and (item in data.owned or data.cash + change < 0):
		return false
	var next := data.duplicate(true)
	if item >= 0:
		next.owned.append(item)
	elif next.get("shifts") is Dictionary:
		# The reward and removal of the saved job commit in the same file.
		next.shifts.erase(str(job))
	if item<0 and next.get("visit") is Dictionary and next.visit.get("job")==job:
		next.erase("visit")
	if item<0 and next.get("side") is Dictionary and next.side.get("visit") is Dictionary and next.side.visit.get("job")==job:
		next.erase("side")
	next.cash += change
	next.rows.push_front([Time.get_datetime_string_from_system(false,true),who,
		(JOBS[job]+(" · 빠른 완료 +%d"%extra if extra else "")) if item < 0 else ITEMS[item],change,next.cash])
	return save(next)

func save(next: Dictionary) -> bool:
	if not writable:
		return false
	if calendar:
		next[calendar.KEY] = calendar.seconds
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
