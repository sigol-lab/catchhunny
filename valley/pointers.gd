extends RefCounted
## Per-button press history for the world view. Keep clicking on furniture
## and holding a water jet immediate. A camera drag must never pick up a box.
var state := [{},{}]
var count := 0

func project(g,at: Vector2) -> int:
	var p: int = g.my
	var u = g.current(p)
	if u!=g.current(1-p) or u.seat[1-p] or u.seat[p] or u.with_pet(p) or u.playtime.kind[p]: return -1
	# A second player can be directly behind the sofa carrier in the
	# camera. Preserve both pickup and release for the tutorial handles.
	if u.job==u.Job.MOVE and not u.on_road(p) and (u.carried[p]!=0 or u.free_sofa_handle(p)!=0): return -1
	if u.moving_job() and not u.on_road(p) and (u.grabbing[p]>=0 or u.nearest(p,1.6)>=0): return -1
	if u.players[p].position.distance_squared_to(u.players[1-p].position)>8.67: return -1
	var other: Node3D = u.players[1-p]
	var c: Camera3D = g.cam
	if c.is_position_behind(other.global_position): return -1
	var floor0 := c.unproject_position(other.global_position)
	var top := c.unproject_position(other.global_position+Vector3.UP*1.62)
	var gap := maxf(24.,floor0.distance_to(top))
	var best := clampf(gap*.323,21.,75.)
	var selected := -1
	for k in 4:
		var shoulder := Vector3((k%2*2-1)*(.439 if k<2 else .197),.924 if k<2 else .224,.027)
		var pt := c.unproject_position(other.to_global(shoulder))
		var distance := pt.distance_to(at)
		if distance<best:
			best = distance
			selected = k
	return selected

func press(g,at: Vector2,index: int) -> bool:
	if not g.life.extended or not g.online or not state[index].is_empty(): return false
	var p: int = g.my
	if g.current(p).seat[p] or g.life.outings.active(p) or g.life.rigging.armed(p): return false
	var limb := -1
	if not g.life.haul.busy(p): limb = project(g,at)
	if index==1 and limb<0: return false
	count += 1
	state[index] = {"p":p,"epoch":count,"age":.0,"drift":.0,"started":false,"limb":limb,"code":g.current(p).job,"round":g.current(p).round_id}
	return true

func drag(event: InputEventMouseMotion):
	if not state[0].is_empty() and not state[0].started: state[0].drift += event.relative.length()

func cancel(g):
	for k in 2:
		if not state[k].is_empty(): release(g,k,false)

func release(g,k: int,click: bool):
	var d: Dictionary = state[k]
	if d.is_empty(): return
	state[k] = {}
	var p: int = d.p
	var u = g.current(p)
	if not g.online or not g.life.extended: return
	var ctrl = g.life.team
	if d.started:
		if p==g.my: ctrl.request(ctrl.token(p,"open",k,d.epoch))
		elif g.solo: ctrl.relax(p,k,d.epoch)
		return
	if not click or p!=g.my or u.job!=d.code or u.round_id!=d.round or k==0 and d.drift>=8.: return
	if k==0:
		if g.life.intercept("offhand"): return
		if u.moving_job() and not u.on_road(p) and (u.grabbing[p]>=0 or u.nearest(p,1.71,true)>=0):
			g.request("offhand")
			return
		if not g.life.haul.busy(p): ctrl.request(ctrl.token(p,"ready",k,d.epoch))
	elif d.limb>=0:
		# Tapping a partner offers a hand. Long holds select a limb instead.
		if u.playtime.kind[p]==u.playtime.Act.LINK: g.request("pose/0")
		elif u.playtime.free_hands(u,p): g.request("pose/17")
		else: g.request("grab")

func advance(g,dt: float):
	for k in 2:
		var d: Dictionary = state[k]
		if d.is_empty(): continue
		var p: int = d.p
		var u = g.current(p)
		if not g.hand_available() or p!=g.my or d.code!=u.job or d.round!=u.round_id or u.seat[p]:
			release(g,k,false)
			continue
		d.age += dt
		if d.started or d.age<.284 or k==0 and d.drift>=8.: continue
		var ctrl = g.life.team
		if d.limb<0 and (g.life.haul.busy(p) or u.moving_job() and not u.on_road(p) and u.grabbing[p]>=0): continue
		d.started = true
		ctrl.request(ctrl.token(p,"lift" if d.limb>=0 else "guard",k,d.epoch,d.limb))
