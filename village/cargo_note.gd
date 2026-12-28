extends RefCounted
## Read-only projection of the authoritative ratchet/slot state. No extra poll
## or packet for the passenger. A tilt alone must not report a dropped item.
const Bed = preload("res://jobs/bed_freight.gd")
const Space = preload("res://jobs/space.gd")
var key := 0
var total := 0
var loose := 0
var danger := 0.
var shift := Vector2.ZERO
var worst := Vector2.ZERO
var lost := 0.
var memo := {}

func sample(u,body,dt: float):
	var id: int = body.get_instance_id() if is_instance_valid(body) else 0
	var before := total if id!=0 and id==key else 0
	if key!=id: lost = 0.
	key = id
	loose = 0
	total = 0
	danger = 0.
	shift = Vector2.ZERO
	worst = Vector2.ZERO
	lost = maxf(0.,lost-dt)
	if not id: return
	var now := {}
	if body==u.truck and u.moving_job():
		for j in u.loads.size():
			if u.bay[j]<0: continue
			now[j] = true
			count_shift(u.slot_at(j,u.bay[j]),u.wobble[j],not u.straps_on,u.truck_risk)
	elif body!=u.truck and Bed.carrier(body):
		var s = body.site
		var ties = s.tie_down
		if s.state.has(s.CARGO):
			for j in s.goods.size():
				if s.owner_id[j]!=body.machine_id or not Bed.ordinary(s,j): continue
				now[j] = true
				total += 1
				if not ties.motion.has(j) or ties.securing.has(j): continue
				total -= 1
				var a: Vector4 = ties.motion[j]
				var at := Space.local(s,body.plate,s.goods[j].position)
				var drift := Vector2(a.x,a.y)
				var edge: bool = at.z+s.dims[j].z*.5>Bed.bed_size(body).y-.12 and Bed.gate_open(body)
				count_shift(at,drift,true,1. if edge else 0.)
	if total<before and absf(body.speed if body!=u.truck else u.speed)>.8:
		for j in memo:
			if not now.has(j):
				lost = 2.8
				break
	memo = now

func count_shift(at: Vector3,slide: Vector2,free: bool,hazard: float):
	total += 1
	if not free: return
	loose += 1
	var risk := maxf(hazard,slide.length()*3.)
	if loose==1 or danger<risk:
		shift = slide
		worst = Vector2(at.x,at.z)
		danger = risk

func line() -> String:
	if lost>0.: return "짐이 빠졌어요   ·   "+str(total)+"개 남음"
	if not loose: return ""
	if danger<.35: return "고정 "+str(total-loose)+" / "+str(total)
	var side := "오른쪽" if shift.x>.055 else "왼쪽" if shift.x<-.055 else ""
	var end := "뒤" if shift.y>.065 else ("앞" if shift.y<-.065 else "")
	var dir := (side+" "+end).strip_edges()
	if dir=="": dir = "뒤판" if worst.y>0. else "앞쪽"
	return dir+" 쏠림   ·   "+str(loose)+"개"
