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
var memory_only := false
var calendar
var cloud

var from_backup := false
var company := preload("res://village/company.gd").new()

func standings():
	company.update(data.rows)
	return company

func proficiency() -> float:
	return 1.+standings().level*.02

# Godot decodes every JSON number as a float. Normalize validated
# receipts once, so the two local ledgers and later reload agree on types.
static func whole_row(r: Array) -> Array:
	r[1] = int(r[1])
	r[3] = int(r[3])
	r[4] = int(r[4])
	return r

func valid_book(value: Variant) -> bool:
	if not value is Dictionary or not value.has_all(["cash","owned","rows"]):
		return false
	if not value.rows is Array or not value.owned is Array or not value.cash is float or value.cash<0 or not is_finite(value.cash) or value.cash!=int(value.cash):
		return false
	for id in value.owned:
		if not id is float or id<0 or id>=ITEMS.size() or id!=int(id):
			return false
	for row in value.rows:
		if not row is Array or row.size()!=5 or not row[0] is String or not row[2] is String:
			return false
		if not row[1] is float or not row[3] is float or not row[4] is float:
			return false
		if not is_finite(row[1]) or row[1]!=int(row[1]) or not is_finite(row[3]) or row[3]!=int(row[3]) or not is_finite(row[4]) or row[4]!=int(row[4]) or row[4]<0:
			return false
	return true

func restore(value: Variant) -> bool:
	if not valid_book(value):
		return false
	if value.has("life") and not preload("res://village/life.gd").valid(value.life): return false
	if value.has("garage"):
		value.garage = Fleet.clean(value.garage)
		if value.garage.is_empty():
			return false
	if value.get("life",{}).has("trims"):
		var rules = preload("res://village/motor_book.gd")
		if not rules.valid_trim(value.life.trims,value.get("garage",Fleet.INITIAL)[0]): return false
	if value.has("life"): preload("res://village/life.gd").restore_numbers(value.life)
	if value.has("vehicle_colors"):
		if not Fleet.valid_colors(value.vehicle_colors,value.get("garage",Fleet.INITIAL)[0]):
			return false
		for key in value.vehicle_colors:
			value.vehicle_colors[key] = int(value.vehicle_colors[key])
	if value.has("plot"):
		value.plot = Layout.clean(value.plot)
		if value.plot.is_empty():
			return false
	if value.has("village"):
		value.village = Village.clean(value.village)
		if value.village.is_empty():
			return false
	writable = true
	data = value
	data.cash = int(data.cash)
	for receipt in data.rows: whole_row(receipt)
	for i in data.owned.size():
		data.owned[i] = int(data.owned[i])
	return true

# Only offline fixtures use the old file format. A real room never falls back.
func load_book() -> void:
	if memory_only or cloud:
		return
	writable = true
	from_backup = false
	for file in [path,path+".bak"]:
		if not FileAccess.file_exists(file):
			continue
		if not restore(JSON.parse_string(FileAccess.get_file_as_string(file))):
			writable = false
			continue
		from_backup = file!=path
		return

func begin(job: int):
	if cloud and writable and job>=0 and job<PAY.size() and PAY[job]>0:
		cloud.begin(job)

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
	if item<0 and not preload("res://valley/ticket.gd").retire(next,job): return false
	if item >= 0:
		next.owned.append(item)
	elif next.get("shifts") is Dictionary:
		# The reward and removal of the saved job commit in the same transaction.
		next.shifts.erase(str(job))
	if item<0 and next.get("visit") is Dictionary and next.visit.get("job")==job:
		next.erase("visit")
	if item<0 and next.get("side") is Dictionary and next.side.get("visit") is Dictionary and next.side.visit.get("job")==job:
		next.erase("side")
	next.cash += change
	next.rows.push_front([Time.get_datetime_string_from_system(false,true),who,
		(JOBS[job]+(" · 빠른 완료 +%d"%extra if extra else "")) if item < 0 else ITEMS[item],change,next.cash])
	var event := {"kind":"item","id":item,"by":who}
	if item<0:
		event = {"kind":"job","id":job,"by":who,"seconds":maxi(-1,floori(seconds))}
	return save(next,event)

func save(next: Dictionary,event: Dictionary={}) -> bool:
	if not writable:
		return false
	if calendar:
		next[calendar.KEY] = calendar.seconds
	if memory_only:
		data = next
		return true
	if cloud:
		if not cloud.enqueue(next,event):
			return false
		data = next
		return true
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
