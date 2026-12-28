extends RefCounted
## Average the last packet period by duration, not render frame count.
## No extrapolation through walls when the connection stalls.
# Both hands and the carried model should catch up at one pace.
const TEAM_PACE := 6.6
# A long draw stall isn't a request to teleport. Give both hands and a
# continuous shared load the same at-most-40 ms presentation step. The
# cutoff, reach bound and authority still win for a large displacement.
const TEAM_FRAME := .04
var samples := []
var span := 0.0
var last := Transform3D.IDENTITY
var mode := false

func clear():
	samples.clear()
	span = 0.0

func advance(body: Node3D, goal: Transform3D, dt: float, predicted:=false,walk_limit:=0.,continued_walk:=false,reach:=INF):
	var current := body.transform
	var next := sample(current,goal,dt,predicted)
	if walk_limit>0. and dt>0. and dt<.2 and (continued_walk or current.origin.distance_squared_to(goal.origin)<=16.):
		next.origin = current.origin.move_toward(next.origin,dt*walk_limit)
		if is_finite(reach): next.origin = goal.origin.move_toward(next.origin,reach)
	if next!=current: body.transform = next

func sample(current: Transform3D,goal: Transform3D,dt: float,predicted:=false) -> Transform3D:
	if dt<=0.: return current
	if mode!=predicted:
		clear()
		mode = predicted
	var period := 1.0/60.0 if predicted else 1.0/30.0
	if current.origin.distance_squared_to(goal.origin)>16.0 or dt>=0.2:
		clear()
		return goal
	if samples.is_empty():
		samples.append([current,period])
		span = period
		last = current
	if goal == last:
		if current == goal and samples.size()==1:
			samples[0][1] = period
			span = period
			return current
		samples.back()[1] += dt
	else:
		samples.append([goal,dt])
		last = goal
	span += dt
	while samples.size()>1 and span-samples[0][1]>=period-0.0000001:
		span -= samples.pop_front()[1]
	if span>period:
		samples[0][1] -= span-period
		span = period
	var mean: Transform3D = samples[0][0]
	var duration: float = samples[0][1]
	for i in range(1,samples.size()):
		duration += samples[i][1]
		mean = mean.interpolate_with(samples[i][0],samples[i][1]/duration)
	# Absorb small corrections while keeping the local controls responsive.
	var next := current.interpolate_with(mean,1.0-exp(-(48.0 if predicted else 38.0)*dt))
	if samples.size()==1 and next.origin.distance_squared_to(goal.origin)<0.00000001 and next.basis.is_equal_approx(goal.basis):
		next = goal
	return next
