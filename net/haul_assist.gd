extends RefCounted
## F4 uses the same two physical grips as two players. Keep this state out
## of the online save. The helper does not own a copy of the load or its pose.
var paired := -1
var separation := Vector2.ZERO
var seeking := -1
var check_delay := 0
var lateral := 1.

func release(h,p: int):
	if paired>=0 and h.grip[p]==paired and h.busy(p): h.release_slot(p,paired)
	paired = -1
	seeking = -1

func reset():
	paired = -1
	seeking = -1

func update(s,g,u,l: int,p: int,a: Vector3,b: Vector3) -> bool:
	var h = g.life.haul
	if paired>=0 and (h.grip[l]!=paired or h.grip[p]!=paired): release(h,p)
	var k: int = h.grip[l]
	if k<0 or not h.busy(l) or (h.grip[p]>=0 and h.grip[p]!=k) or h.spare[l]>=0: return false
	var body: RigidBody3D = h.body(k)
	if body.mass<=h.SMALL or not h.can_walk(p) or not h.can_walk(l) or g.life.rigging.armed(p): return false
	if h.grip[p]==k:
		if paired!=k:
			paired = k
			separation = s.flat(b-a)*(1. if l==0 else -1.)
			s.detour.clear()
			seeking = -1
		s.trail.clear()
		s.state = "함께 운반"
		# Only follow a height change. A second Q near a truck could
		# otherwise fasten the load that the player just lifted off it.
		if h.high[p]!=h.high[l]:
			h.act(p,PackedStringArray(["lift",str(k),str(h.ages[p]),str(int(h.high[l]))]))
		var shift: Vector2 = separation*(1. if l==0 else -1.)-s.flat(b-a)
		g.sprinting[p] = g.sprinting[l]
		g.motion[l] = g.motion[l].limit_length(.87)
		g.motion[p] = (g.motion[l]+(shift*2.75).limit_length(.85)).limit_length()
		return true
	if not h.vacant(p) or b.distance_squared_to(a)>144.: return false
	var core: Vector3 = u.to_local(body.global_position)
	var away: Vector2 = s.flat(core-a)
	if away.length_squared()<.04: away = s.flat(body.global_basis.x)
	away = away.normalized()
	var side := away.orthogonal()
	var offset: Vector2 = s.flat(b-core)
	var rail: bool = h.lift_floor[l]>0.
	if seeking!=k:
		s.detour.clear()
		s.trail.clear()
		seeking = k
		check_delay = 0
		lateral = 1. if side.dot(offset)>=0. else -1.
	s.state = "짐을 잡으러 가는 중"
	var gap: float = s.flat(b-a).length()
	check_delay -= 1
	if check_delay<=0 and gap>1.06 and (rail or away.dot(offset)>.21):
		check_delay = 4
		if h.locate(p,1.96)==k:
			var action: String = h.local_action(p,"grab")
			if action.begins_with("up/"):
				h.act(p,action.split("/"))
				if h.grip[p]==k: return true
	var size: Vector3 = h.units[k].size
	var clearance := maxf(size.x,size.z)*.5+.64
	var target := away*clearance
	if rail:
		# Stay on the accessible side of a bed rather than aiming at
		# the opposite side through the cab.
		target = side*lateral*1.52-away*maxf(1.6,minf(1.94,s.flat(core-a).length()))
	var wish := target
	if not rail and away.dot(offset)<clearance-.31:
		wish += side*lateral*clearance
		if absf(side.dot(offset))<clearance-.29:
			wish -= away*away.dot(wish-offset)
	var goal := core+Vector3(target.x,0,target.y)
	var step := core+Vector3(wish.x,0,wish.y)
	goal.y = b.y
	step.y = b.y
	var next: Vector3 = s.detour.next(u,p,b,step,goal)
	if s.detour.unreachable:
		s.state = "짐까지 길이 막혔어요"
	else:
		s.walk_to(g,p,next,.036 if s.detour.active() else .1)
	return true
