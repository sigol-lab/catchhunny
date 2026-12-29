extends "res://tests/valley_trails.gd"

var steps_taken := 0
var jumped := 0

func move(target: Vector2,dist:=.51) -> bool:
	var prev := Vector2.INF
	var wait := 0
	for j in 1610:
		var who: Vector2 = trail.here(0)
		if who.distance_to(target)<dist: return true
		if prev.distance_to(who)<.045:
			wait += 1
			if wait%19==11:
				key(KEY_SPACE)
				jumped += 1
			if wait>95: break
		else:
			wait = 0
			prev = who
		steps_taken += 1
		await step(who.direction_to(target))
	print("CHECK hike stopped ",[trail.where(0),target,g.hit,g.impulses,trail.book()])
	return false

func hike(k: int,route: Array):
	ground(0,M.way(k))
	await run_for(31)
	for v in route:
		if not await move(M.SPOTS[k]+v):
			check(false,"unreachable from entrance %s %s"%[k,v])
			return
	await run_for(25)

func start():
	await setup()
	await hike(M.MINE,[Vector2(0.,-15.964),Vector2(-.148,-27.63),M.offset(M.GROTTO)])
	check(trail.book().visits&1028==1028,"ore stamps")
	check(await move(M.SPOTS[M.MINE]+Vector2(.15,-27.743)),"return round skip")
	check(await move(M.way(M.MINE)),"return from main gallery")
	await scene(M.MINE,Vector3(2.,2.42,-29.286),Vector3(6.273,1.04,-27.11))
	await hike(M.CAPE,[Vector2(-6.,3.984),Vector2(11.,-2.49),Vector2(18.169,-5.136),M.offset(M.NEST)])
	check(trail.book().visits&2304==2304,"coast stamps")
	await scene(M.CAPE,Vector3(29.,-1.86,4.9),Vector3(25.9,-3.37,5.16))
	if trail.near(0,M.visit(M.NEST),1.6):
		check(await move(M.SPOTS[M.CAPE]+Vector2(18.4,-5.12)),"return from cliff")
	await end("3.7 foot route to both secrets and return ascent in %d ticks %d jump taps"%[steps_taken,jumped])
