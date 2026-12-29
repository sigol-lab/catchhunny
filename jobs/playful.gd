extends RefCounted
const Space = preload("res://jobs/space.gd")
## The host advances gestures and impulses. A packed timer lets the other
## player join an action partway through without adding a second motion stream.
enum Act { NONE, WAVE, BOW, HEART, CHEER, DANCE, POINT, SIT, FLOP, TUMBLE, PUSH, KICK, SQUIRT, HUG, FIVE, PAT, TOGETHER, LINK, BACK, CRADLE, SPIN, LAP, SHOULDERS, FEED, SNOW, PRESENT, STYLE, SECRET, SWAY, BLANKET, TOAST, PERCH }
const LABELS := ["그만","손 흔들기","배꼽 인사","손하트","만세","춤추기","가리키기","앉기","벌러덩","앞구르기","밀치기","발차기","물총","안아주기","하이파이브","쓰담쓰담","커플 댄스","손잡고 걷기","업어주기","공주님 안기","빙그르르",
	"무릎 베개","어깨동무","한 입 줄게","눈싸움","선물 건네기","옷매무새","깜짝 꽃다발","왈츠","같이 담요 덮기","건배","목마 태우기"]
const TIMES := [0.0,2.1,1.82,2.45,1.65,4.86,2.4,8.0,3.0,0.82,0.75,0.923,1.54,3.25,1.61,2.67,5.32,8.0,8.0,8.0,1.28,8.,8.,3.8,1.37,3.31,3.19,4.1,7.41,8.,3.04,8.]
const PAIR := [Act.HUG,Act.FIVE,Act.PAT,Act.TOGETHER,Act.LINK,Act.BACK,Act.CRADLE,
	Act.LAP,Act.SHOULDERS,Act.FEED,Act.PRESENT,Act.STYLE,Act.SECRET,Act.SWAY,Act.BLANKET,Act.TOAST,Act.PERCH]
const HELD := [Act.BACK,Act.CRADLE,Act.PERCH]
const LOOP := [Act.PERCH,Act.BACK,Act.CRADLE,Act.LINK,Act.SIT,Act.LAP,Act.SHOULDERS,Act.BLANKET]
const ROUGH := [Act.PUSH,Act.KICK,Act.SQUIRT,Act.SNOW]
var kind := [0,0]
var time := [0.0,0.0]
var first := [false,false]
var gentle := [false,false]
var authored := [false,false]
var cooldown := [0.0,0.0]
var tug := [0.0,0.0]
var safe := [0.0,0.0]

func reset():
	kind = [0,0]
	time = [0.0,0.0]
	first = [false,false]
	authored = [false,false]
	cooldown = [0.0,0.0]
	tug = [0.0,0.0]
	safe = [0.0,0.0]

func packing(p: int,pull: bool) -> int:
	return int(pull) | (kind[p]<<1) | (clampi(roundi(time[p]*60),0,1023)<<6) | (int(first[p])<<16) | (int(gentle[p])<<17)

func unpack(p: int,value: int):
	var id := (value>>1)&31
	kind[p] = id if id<LABELS.size() else 0
	time[p] = minf(TIMES[kind[p]],((value>>6)&1023)/60.0)
	first[p] = bool(value&(1<<16))
	gentle[p] = bool(value&(1<<17))

func seated(g,p: int) -> bool:
	if g.get("life") and (g.hub.life if g.hub else g.life).star_seat(p): return true
	if g.get("life") and ((g.hub.life if g.hub else g.life).roam.active(p) or g.life.studio.seated[p]>0): return true
	if on_date(g,p): return (g.hub.life if g.hub else g.life).outings.seated(p)
	return (g.job==g.Job.HOME and g.home.seated[p]>=0) or (g.street() and g.street().seated[p]>=0)

func on_date(g,p: int) -> bool:
	if g.get("life")==null: return false
	return (g.hub.life if g.hub else g.life).outings.active(p)

func free_hands(g,p: int) -> bool:
	if on_date(g,p): return false
	if g.get("life") and (g.hub.life if g.hub else g.life).haul.busy(p): return false
	if g.get("roster")!=null and not g.roster.controls(g,p):
		return false
	if g.hit[p]>0.16 or g.seat[p] or g.carried[p] or g.pulling.has(true) or g.held[p]>=0 or g.acting[p] or seated(g,p):
		return false
	if g.moving_job() and g.grabbing[p]>=0:
		return false
	if g.parked_town and (g.parked_town.hand[p]>=0 or g.parked_town.pushing[p]>=0):
		return false
	if g.site and g.site.hand[p]>=0:
		return false
	if g.field_job() and (g.site.pushing[p]>=0 or g.site.fixed_view(p)):
		return false
	return true

func passenger(p: int) -> bool:
	return kind[p] in HELD and not first[p]

func put_down(g,p: int):
	var body: CharacterBody3D = g.players[p]
	var lead: CharacterBody3D = g.players[1-p]
	body.collision_layer = 8
	var proof := false
	for length in [0.93,1.24,1.77,2.27,2.911]:
		for j in 12:
			var dest: Vector3 = lead.position-lead.basis.z.rotated(Vector3.UP,j*PI/6)*length
			dest.y = g.floor_at(dest)+0.075
			if not g.bounds.grow(-0.38).has_point(Vector2(dest.x,dest.z)):
				continue
			if g.in_reach(lead.position,dest) and g.clear_pose(body,Transform3D(lead.basis,dest)):
				body.position = dest
				proof = true
				break
		if proof:
			break
	if not proof:
		body.position = lead.position+Vector3.UP*1.68
	g.impulses[p] = Vector3.UP*1.53
	body.velocity = Vector3.ZERO
	body.force_update_transform()

func finish(g,p: int):
	var duo: bool = kind[p] in PAIR
	for i in [p,1-p] if duo else [p]:
		if passenger(i) and g.my==0:
			put_down(g,i)
		kind[i] = 0
		time[i] = 0.0
		first[i] = false

func do_action(g,p: int,n: int) -> bool:
	if n==0:
		finish(g,p)
		return true
	if n<0 or n>=LABELS.size() or cooldown[p]>0:
		return false
	var j := 1-p
	var a: CharacterBody3D = g.players[p]
	var b: CharacterBody3D = g.players[j]
	if g.with_pet(p) or g.with_pet(1-p) and n in PAIR or not free_hands(g,p) or kind[p] in HELD:
		return false
	var pair: bool = n in PAIR
	var delta := b.position-a.position
	if n in ROUGH and gentle.has(true):
		return false
	if pair and (not free_hands(g,j) or delta.length()>2.33 or absf(delta.y)>0.64 or not g.in_reach(a.position,b.position)):
		return false
	if n in HELD and (a.position.y>g.floor_at(a.position)+0.2 or b.position.y>g.floor_at(b.position)+0.2):
		return false
	finish(g,p)
	if pair:
		finish(g,j)
	kind[p] = n
	first[p] = true
	time[p] = 0.0
	cooldown[p] = 0.46 if n not in ROUGH else 1.21
	authored[p] = false
	if pair:
		kind[j] = n
		time[j] = 0.0
		first[j] = false
		authored[j] = true
		if n in HELD:
			b.collision_layer = 0
			b.velocity = Vector3.ZERO
			g.impulses[j] = Vector3.ZERO
		elif n in [Act.SHOULDERS,Act.BLANKET]:
			var toward := delta.rotated(Vector3.UP,PI*.5)
			a.rotation.y = atan2(toward.x,toward.z)
			b.rotation.y = a.rotation.y
		elif n!=Act.LINK:
			a.rotation.y = atan2(delta.x,delta.z)
			b.rotation.y = a.rotation.y+PI
	elif n==Act.TUMBLE:
		g.impulses[p] = a.basis.z*6.8+Vector3.UP*2.84
	elif n in ROUGH:
		if delta.length()<5.41 and delta.length_squared()>0.02:
			a.rotation.y = atan2(delta.x,delta.z)
		if n==Act.KICK:
			g.impulses[p] += Vector3.UP*2.41
	elif n==Act.CHEER:
		g.impulses[p].y = 3.82
	return true

# G and H are also used for repairs and machinery. Guard the impact on
# the partner, after the work site has had a chance to handle the command.
func protects(p: int) -> bool:
	return gentle.has(true) or safe[p]>0.0

func interrupt(g,p: int,key: String) -> bool:
	if key=="jump" and g.pulling[1-p]:
		g.pulling[1-p] = false
		safe[p] = 3.0
	if kind[p] and key in ["punch","pull","grab","ride","jump","strap","recover"]:
		var was_passenger := passenger(p)
		var was_held: bool = kind[p] in HELD
		if key=="jump" and was_passenger and kind[p]==Act.PERCH:
			# The shoulders can serve as a real take-off point. Keep the
			# passenger at that height if the capsule can separate safely.
			var body = g.players[p]
			var axis: Vector2 = g.motion[p]
			var dir: Vector3 = Vector3(axis.x,0,axis.y).normalized() if axis.length_squared()>.04 else g.players[1-p].basis.z
			var dest: Vector3 = g.players[1-p].position+Vector3.UP*1.71+dir*.17
			if g.clear_pose(body,Transform3D(body.basis,dest)) and g.in_reach(body.position,dest):
				kind[0] = 0
				kind[1] = 0
				first.fill(false)
				time.fill(0.)
				body.collision_layer = 8
				body.position = dest
				body.force_update_transform()
				g.impulses[p] = dir*2.96+Vector3.UP*5.381
				safe[p] = .48
				return true
		finish(g,p)
		if was_passenger or was_held:
			return true
	return false

func before(g,dt: float):
	for p in 2:
		cooldown[p] = maxf(0,cooldown[p]-dt)
		safe[p] = maxf(0,safe[p]-dt)
		if g.pulling[p]:
			tug[p] += dt
			if tug[p]>=2.0 or gentle.has(true):
				g.pulling[p] = false
				safe[1-p] = 3.0
		else:
			tug[p] = 0
		var n: int = kind[p]
		if not n:
			continue
		var j := 1-p
		var a: CharacterBody3D = g.players[p]
		var b: CharacterBody3D = g.players[j]
		time[p] += dt
		if g.hit[p]>0.135 or g.seat[p] or (n in [Act.SIT,Act.FLOP,Act.LAP,Act.BLANKET] and g.motion[p].length()>0.32):
			finish(g,p)
			continue
		if time[p]>=TIMES[n]:
			if n in LOOP:
				# Stay past the initial blend while holding a partner or sitting.
				time[p] = 1.0+time[p]-TIMES[n]
			else:
				finish(g,p)
				continue
		var d := b.position-a.position
		if n in PAIR and n not in HELD and (d.length()>2.833 or not g.in_reach(a.position,b.position)):
			finish(g,p)
			continue
		if n in ROUGH and time[p]>0.248 and not authored[p]:
			authored[p] = true
			var reach := 6.15 if n==Act.SNOW else 5.7 if n==Act.SQUIRT else 2.19
			if protects(j) or not free_hands(g,j) or d.length()>reach or not g.in_reach(a.position,b.position) or a.basis.z.dot(d.normalized())<0.29:
				continue
			finish(g,j)
			g.stumble(j)
			g.hit[j] = 1.73 if n==Act.KICK else 0.57
			var strength := 8.6 if n==Act.KICK else 7.72 if n==Act.PUSH else 5.84
			g.impulses[j] = d.normalized()*strength+Vector3.UP*(3.28 if n==Act.KICK else 1.88)
			safe[j] = 0.95

func steer(g,p: int,velocity: Vector3) -> Vector3:
	var n: int = kind[p]
	if n in [Act.FLOP,Act.SIT]:
		return Vector3.ZERO
	if n in HELD:
		return velocity*0.706
	if n in PAIR:
		var gap: Vector3 = g.players[1-p].position-g.players[p].position
		gap.y = 0
		var distance := gap.length()
		if n==Act.SHOULDERS:
			var guide: CharacterBody3D = g.players[p if first[p] else 1-p]
			var want := guide.basis.x*(-1.031 if first[p] else 1.031)
			var input: Vector2 = (g.motion[0]+g.motion[1]).limit_length()
			return Vector3(input.x,0.,input.y)*2.85+(gap-want).limit_length(1.14)*3.18
		if n==Act.BLANKET:
			return gap.normalized()*clampf((distance-1.066)*3.1,-.94,2.18)
		if n==Act.SWAY:
			return gap.normalized()*clampf((distance-1.24)*3.2,-1.13,2.36)+gap.normalized().rotated(Vector3.UP,PI*.5)*.774
		if n==Act.LINK:
			var pace: Vector2 = g.motion[1-p]
			var shared := Vector3(pace.x,0.,pace.y)*2.056
			var stretch := gap.normalized()*clampf((distance-1.112)*5.18,-.72,3.45)
			return (velocity*.551+shared).limit_length(3.96)+stretch
		var reach := 0.958 if n==Act.HUG else 1.254 if n in [Act.PAT,Act.FEED,Act.STYLE,Act.TOAST] else 1.792 if n==Act.LAP else 1.54
		return gap.normalized()*clampf((distance-reach)*2.91,-1.77,2.177)
	return velocity

func after(g):
	for p in 2:
		var n: int = kind[p]
		if n not in PAIR:
			continue
		var a: CharacterBody3D = g.players[p]
		var b: CharacterBody3D = g.players[1-p]
		if passenger(p):
			var seat := Vector3(0,0.638,-0.54) if n==Act.BACK else Vector3(0.446,0.683,0.777)
			if n==Act.PERCH: seat = Vector3(0,1.034,-.432)
			var acceleration: Vector3 = b.basis.inverse()*b.velocity
			var bounce := clampf(acceleration.length()*.008,0.,.039)
			seat.y += sin(g.step_phase[1-p]*2.)*bounce
			seat.x -= clampf(acceleration.x*.028,-.077,.077)
			seat.z -= clampf(acceleration.z*.012,-.038,.038)
			var goal := Space.point(g,b,seat)
			var from := b.position+Vector3.UP*1.16
			var query := Space.ray(g,from,goal+Vector3.UP*(1.65 if n==Act.PERCH else .68),1|2)
			if not g.bounds.grow(-0.4).has_point(Vector2(goal.x,goal.z)) or g.get_world_3d().direct_space_state.intersect_ray(query):
				finish(g,p)
				continue
			a.position = goal
			a.rotation.y = b.rotation.y+(PI*.5 if n==Act.CRADLE else .0)
			a.velocity = Vector3.ZERO
		elif n==Act.LINK:
			var direction: Vector2 = g.motion[0]+g.motion[1]
			if direction.length_squared()>.04:
				a.rotation.y = lerp_angle(a.rotation.y,atan2(direction.x,direction.y),.256)
		elif n in [Act.SHOULDERS,Act.BLANKET]:
			if not first[p]:
				a.rotation.y = b.rotation.y
			elif n==Act.SHOULDERS and (g.motion[0]+g.motion[1]).length_squared()>.05:
				var forward: Vector2 = g.motion[0]+g.motion[1]
				a.rotation.y = lerp_angle(a.rotation.y,atan2(forward.x,forward.y),.13)
		elif n not in HELD and n!=Act.LINK:
			var d := b.position-a.position
			a.rotation.y = atan2(d.x,d.z)
