extends "res://tests/field_replay.gd"

func goal_pos(j: int) -> Vector3:
	return s.vent_pos(j-s.FIRES) if j>=s.FIRES else s.hotspot(j)

func target(r: Rig,j: int) -> Vector2:
	var v: Vector3 = goal_pos(j)-r.head.global_position
	var x: float = s.flat(v).length()
	var angle := atan2(-v.x,-v.z)-r.rotation.y
	if j>=s.FIRES:
		var err := INF
		var best := 0.0
		for i in 281:
			var pitch := -0.144+0.00376*i
			var t := (x/cos(pitch)-1.411)/r.reach
			var y := 0.514+x*tan(pitch)-4.905*t*t
			if absf(y-v.y)<err:
				err = absf(y-v.y)
				best = pitch
		return Vector2(angle,best)
	var low := -0.617
	var high := 0.581
	for k in 13:
		var h := (high+low)*0.5
		var y: float = r.head.global_position.y+0.514+1.411*sin(h)
		var vy := sin(h)*r.reach
		var t := (vy+sqrt(vy*vy+19.62*y))/9.81
		var ground := cos(h)*(1.411+r.reach*t)
		if ground<x:
			low = h
		else:
			high = h
	return Vector2(angle,(low+high)*0.5)

func near_pair(j: int,twin: bool):
	var ids := [j,j if twin else j+3]
	var goals := [target(s.rigs[0],ids[0]),target(s.rigs[1],ids[1])]
	for n in 267:
		var done := true
		for p in 2:
			var r: Rig = s.rigs[p]
			var goal: Vector2 = goals[p]
			var delta := Vector2(wrapf(goal.x-r.yaw_arm,-PI,PI),goal.y-r.height)
			g.motion[p] = -Vector2(delta.x/1.336,delta.y/0.769).limit_length(DT)/DT
			if delta.length()>0.007:
				done = false
		if done:
			break
		await advance()
	stop(0)
	stop(1)
	for p in 2:
		var pos: Vector3 = s.rigs[p].tool.contact
		if j>=s.FIRES:
			check(s.vent_hit(s.rigs[p])==ids[p],"aim top "+str(ids[p])+" at "+str(goal_pos(ids[p]))+" hit "+str(s.vent_hit(s.rigs[p])))
			continue
		check(s.distance(pos,s.hotspot(ids[p]))<1.17,"stream "+str(ids[p])+" at "+str(pos)+" aiming at "+str(s.hotspot(ids[p])))
	g.acting[0] = true
	if twin and j==6:
		await advance(42)
		check(s.hit_by==[6,-1] and s.spray_time[j]==0,"one jet cannot finish the double ring")
	g.acting[1] = true
	await advance(342 if twin else 318 if j>=s.FIRES else 286 if variant else 234)
	stop(0)
	stop(1)
	await advance(4)
	check(s.spray_time[ids[0]]>=1 and s.spray_time[ids[1]]>=1,"out "+str(ids))

func collect(lot: int):
	var z: float = s.dock(lot)
	for pn in 2:
		action(pn,"strap")
		action(pn,"ride")
	await walk(at(-7.721,z-4.658),at(2.94,z-4.456))
	var cargo: Vector3 = s.crate_spot(lot)
	await walk(cargo+at(-2.077,0),cargo+at(2.077,0))
	action(0,"grab")
	action(1,"grab")
	check(s.hand==[lot,lot],"crew lift "+str(lot))
	await advance(26)
	var end_point: Vector3 = s.safe_at(lot)
	await walk(end_point+at(-1.963,0),end_point+at(1.963,0),0.223)
	await advance(30)
	action(int(creative),"grab")
	check(s.state[lot]==s.FIXED,"store box at "+str(end_point)+" got "+str(s.goods[lot].position))

func run():
	await begin(48)
	for lot in s.LOTS:
		var z: float = s.dock(lot)
		if lot>0:
			await walk(s.park_at(lot-1,0)+at(2.127,1.728),s.park_at(lot-1,1)+at(-2.127,1.728))
			for pn in 2:
				action(pn,"ride")
				await straight(pn,s.rigs[pn],s.park_at(lot,pn),false,0.168)
			action(1,"ride")
			await one(1,s.pump(lot))
			action(1,"grab")
			action(1,"ride")
		else:
			await walk(at(-3.233,z+1.553),s.pump(lot))
			action(1,"grab")
			action(0,"ride")
			action(1,"ride")
		for pn in 2:
			action(pn,"strap")
			action(pn,"punch")
			check(s.rigs[pn].pilot==pn and s.rigs[pn].operating,"pump operator "+str(pn))
			check(s.can_refill(s.rigs[pn]) and s.rigs[pn].sway.x>0.98,"supply")
		for j in 3:
			await near_pair(s.FIRES+lot*7+(2-j if creative else j),false)
		await near_pair(s.FIRES+lot*7+6,true)
		for pn in 2:
			action(pn,"punch")
		for j in 3:
			await near_pair(lot*7+((j+1)%3 if creative else j),false)
		if lot==4:
			save_resume()
		await near_pair(lot*7+6,true)
		await collect(lot)
		print("Cleared ",lot+1," at ",roundi(g.elapsed)," s")
	await end()
