extends "res://tests/road.gd"
## Compare complete, unoccupied town offers with the original first legal
## bid using the same seeds. These are route estimates, never play times.
const T = preload("res://valley/ticket.gd")

func start():
	await town()
	var routes = g.life.routes
	var grades := {}
	var sources := {}
	var targets := {}
	var matched := 0
	var opening := 0
	var total := 0
	var far := 0
	var avoided := 0
	var timings := PackedInt64Array()
	for id in T.A.TITLE.size():
		if not T.paid(id): continue
		for j in 14:
			var n := id*14+j+1
			var seed0 := n*123547+2385
			var start_at := Time.get_ticks_usec()
			var a: Array = routes.propose(id,n,seed0,[])
			timings.append(Time.get_ticks_usec()-start_at)
			if a.is_empty():
				check(false,"no reachable lot "+str(id))
				return await end("")
			var length := T.travel_metres(a)
			check(is_finite(length) and length>=T.point(a).distance_to(T.point(a,true))-.05,"continuous road")
			check(T.feasible(a) and T.valid({"v":1,"runs":[a,[]],"wins":0,"n":n}),"valid trimmed trip")
			if length>1550. or T.A.target_seconds(id)>=660 and length>610.:
				far += 1
				check(a[T.PACK].size()==1,"no added long shuttle")
			var visited := {}
			for attempt in 60:
				var first := T.variation(id,n,seed0+attempt*877)
				var key: int = first[T.SOURCE]*T.END.size()+first[T.TARGET]
				if visited.has(key): continue
				visited[key] = true
				if not T.feasible(first) or not routes.vacant_lot(first): continue
				if T.pace_penalty(first)<=0.: opening += 1
				if T.travel_metres(first)>870. and first[T.PACK].size()>a[T.PACK].size(): avoided += 1
				break
			if T.pace_penalty(a)<=0.: matched += 1
			grades[a[T.PACK].size()] = true
			sources[a[T.SOURCE]] = true
			targets[a[T.TARGET]] = true
			total += 1
		await process_frame
	timings.sort()
	print("CHECK pace estimates ",matched," of ",total," first in range ",opening," away ",far," fewer long trips ",avoided," sizes ",grades.keys()," coverage ",sources.size()," ",targets.size()," proposal p50/p95/peak us ",[timings[total/2],timings[total*95/100],timings[-1]])
	check(far>60 and avoided>0 and matched>opening and matched>total*.76,"preferred light loads over long routes")
	check(total==854 and sources.size()==11 and targets.size()==9 and grades.size()==2 and grades.has(1) and grades.has(2),"keep long, short and creative offers")
	check(not routes.rev() and g.street().ticket<0,"no booking or penalty for planning")
	await end("3.9 travel estimates for 61 jobs, 14 seeds each, valid payload and original area coverage")
