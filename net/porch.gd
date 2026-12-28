extends RefCounted
## Reliable dialogue and transient movement use different channels. A guest can
## reach a resident on screen slightly before the host sees the last steps.
## Hold only the original request, never a second player's answer or cancellation.
var key := ""
var remaining := 0.
var scene := 0
var resident := -1
var stamp := 0
var ticket := -1

func clear():
	key = ""
	remaining = .0

func wait(g,p: int,action: String) -> bool:
	if not key.is_empty():
		if p==1 and action==key: return true
		if p==1 or action=="decline" or action.begins_with("vote") or action.begins_with("take/"): clear()
	if p!=1 or not g.online or g.my or g.hub or g.solo or g.legacy_test or g.input_delay<=.02: return false
	if not action.begins_with("vote") and not action.begins_with("take/"): return false
	if g.votes!=[-1,-1] or not g.in_village(1): return false
	var code := action.trim_prefix("vote").trim_prefix("take/")
	if code.length()>3 or not code.is_valid_int(): return false
	var id := int(code)
	if id<0 or id>=g.Shifts.RESUME+g.Wallet.JOBS.size(): return false
	var base: int = id%g.Shifts.RESUME
	if base==g.Job.VILLAGE or base>=g.Wallet.JOBS.size(): return false
	var j: int = g.Residents.resident(base)
	var town = g.street()
	if j<0 or not town or j>=town.residents.size() or town.nearby_resident(1)>=0: return false
	var person := town.residents[j] as Node3D
	var at: Vector3 = town.here(1)
	if at.distance_to(person.global_position)>g.Residents.TALK+1.35 or not town.clear_path(at,person.global_position): return false
	key = action
	remaining = clampf(g.input_delay*.78,.077,.52)
	resident = j
	scene = town.get_instance_id()
	ticket = town.ticket
	stamp = g.round_id
	return true

func advance(g,dt: float):
	var town = g.street()
	if not g.online or not town or g.my or g.hub or g.solo or g.round_id!=stamp or town.get_instance_id()!=scene or town.ticket!=ticket or g.votes!=[-1,-1] or not g.in_village(1) or g.life.outings.active(1):
		clear()
		return
	remaining -= dt
	if remaining<0.:
		clear()
		g.village.offer(1,"주민에게 가까이 가서 다시 말을 걸어 주세요")
		return
	if town.nearby_resident(1)!=resident: return
	var proceed := key
	clear()
	# Re-enter the original host checks including distance, sightline,
	# current contract limit, edition, and validity of a requested resume.
	g.apply_action(1,proceed)
