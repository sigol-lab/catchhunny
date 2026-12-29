extends RefCounted
## State messages share the ordered, reliable W stream. Joining always
## starts with the complete book. A later update can reuse unchanged pages
## of that exact book, never of an unrelated save or previous session.
const PAGES := ["house","isle","studio","commons","axles","campers","shops","finds","rescue","trails","routes","diary","works","film","cinema","snacks","barge","rail","carriage","journey","heirloom"]
const PLANS := "studio.plans"
var base := -1
var prior := {}
var repair_at := -10.
var requested_at := -10.

func reset():
	base = -1
	prior.clear()
	repair_at = -10.
	requested_at = -10.

func outgoing(snapshot: Dictionary) -> Dictionary:
	if base<0 or prior.is_empty(): return snapshot
	var ref := []
	var data: Dictionary = snapshot.life.duplicate()
	for key in PAGES:
		if not (data.has(key) and prior.has(key)): continue
		if prior[key]==data[key]:
			data.erase(key)
			ref.append(key)
		elif key=="studio" and prior.studio.plans==data.studio.plans:
			data.studio = data.studio.duplicate()
			data.studio.erase("plans")
			ref.append(PLANS)
	if ref.is_empty(): return snapshot
	var reduced := snapshot.duplicate()
	reduced.life = data
	reduced.keep = ref
	reduced.base = base
	return reduced

func sent(serial: int,doc: Dictionary,delta: Dictionary):
	# Remember immutable values independently from the game's edit buffers.
	# Even a future in-place edit cannot change the previously sent copy.
	base = serial
	var next := {}
	var kept: Array = delta.get("keep",[])
	for key in PAGES:
		if not doc.has(key): continue
		if key in kept:
			next[key] = prior[key]
		elif key=="studio" and PLANS in kept:
			next[key] = delta.life.studio.duplicate(true)
			next[key].plans = prior[key].plans
		else:
			next[key] = doc[key].duplicate(true)
	prior = next

func restore(snapshot: Dictionary,known: Dictionary) -> bool:
	if not snapshot.has("keep"): return not snapshot.has("base")
	if base<0 or snapshot.get("base")!=base or snapshot.get("valley")!=true: return false
	var keep = snapshot.keep
	if not keep is Array or keep.is_empty() or keep.size()>PAGES.size(): return false
	for key in keep:
		if not key is String: return false
		if key==PLANS:
			var studio = snapshot.life.get("studio")
			if not studio is Dictionary or studio.has("plans") or not known.has("studio"): return false
			studio.plans = known.studio.plans
		else:
			if key not in PAGES or not known.has(key) or snapshot.life.has(key): return false
			snapshot.life[key] = known[key]
	return true
