extends "res://tests/live_village.gd"
## Match the practice lane. No direct movement, pose or mode edits once
## the host has staged parked vehicles and the two secured boxes.
const Layout = preload("res://net/practice.gd")
const Rig = preload("res://jobs/rig.gd")
const D = preload("res://jobs/chassis.gd")
var inverted := false
var samples := 0
var assist := false
var lifted := false

func _init(by_tool:=false):
	assist = by_tool

func step(g,p: int,dt: float,send: Callable) -> bool:
	age += dt
	g.motion[p] = Vector2.ZERO
	g.sprinting[p] = false
	if phase==16: return age>2.32-1.12*p
	if g.job!=g.Job.TEST_YARD or not g.site or (p and g.target.is_empty()): return false
	var s = g.site
	var car: Rig = s.rigs[Rig.CART]
	var dig: Rig = s.rigs[Rig.DIGGER]
	if age>16.:
		print("FAIL roll ",phase," side ",p," position ",car.position," seats ",g.seat," mode ",car.dynamics.mode," free ",s.tie_down.free_count(car)," boxes ",s.state," boom ",[dig.operating,dig.magnetic])
		g.get_tree().quit(1)
		return false
	if car.dynamics.mode==D.AIR:
		samples += 1
		if inverted: lifted = true
	match phase:
		0:
			if p==0 and not sent and (g.book.memory_only or g.book.path.get_file().begins_with("test_")):
				sent = Layout.roll_lane(g)
			if age>.83 and dig.position.distance_to(Vector3(0,0,3))<.12 and s.tie_down.count(car)==2:
				send.call("ride")
				advance(1)
		1:
			if dig.pilot==0 and car.pilot==1:
				if p==1:
					var action := "dash/%d/%d/1/loosen"%[g.round_id,car.machine_id]
					send.call(action)
					send.call(action)
					advance(4)
				else: advance(2)
		2:
			if s.tie_down.free_count(car)==2:
				send.call("strap")
				send.call("punch")
				advance(3)
		3:
			if not dig.operating or not dig.magnetic: return false
			index += 1
			if index<=33: g.motion[0] = Vector2.RIGHT
			else: advance(4)
		4:
			if car.dynamics.mode==D.OVERTURNED and g.seat==[true,true] and s.state[2]==s.LOOSE and s.state[4]==s.LOOSE:
				inverted = true
				advance(5)
		5:
			if assist and p==0 and age>1.4:
				index = 0
				advance(7)
				return false
			if not assist and p==1 and age>1.4 and not sent:
				send.call("recover")
				sent = true
			if car.dynamics.mode==D.ROAD and car.pilot==1 and car.basis.y.y>.97:
				advance(6)
		7:
			index += 1
			if index<=53: g.motion[0] = Vector2.RIGHT
			if car.dynamics.mode==D.ROAD and car.pilot==1 and car.basis.y.y>.97 and lifted:
				advance(6)
		6:
			if age>.65 and s.goods[2].visible and s.goods[4].visible and s.goods[2].position.y<1. and s.goods[4].position.y<1.:
				if not sent:
					send.call("ride")
					sent = true
				if not g.seat.has(true):
					print("Roll ",p," samples ",samples," cart ",car.position," cargo ",s.goods[2].position," ",s.goods[4].position)
					advance(16)
	return false
