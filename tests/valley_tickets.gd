extends SceneTree
const T = preload("res://valley/ticket.gd")
var errors := 0

func check(v: bool,msg: String):
	if not v:
		errors += 1
		if errors<9: print("FAIL ",msg)

func _initialize():
	var before := Time.get_ticks_usec()
	var count := 0
	var eligible := 0
	var models := {}
	var seen := {}
	var poses := {}
	var jobs := 0
	for id in T.A.TITLE.size():
		check(T.paid(id)==(T.A.REWARD[id]>0),"job "+str(id))
		if not T.paid(id): continue
		jobs += 1
		var possible := {}
		for src in T.START.size():
			for dst in T.END.size():
				var n := id*99+src*9+dst+1
				var a := T.variation(id,n,782,src,dst)
				var valid := T.feasible(a)
				count += 1
				if not valid: continue
				eligible += 1
				var shape := [T.START[src][0],T.END[dst][0]]
				possible[shape] = true
				poses[[src,dst]] = true
				seen[[a[T.SKY],a[T.WALL],a[T.EVENT]]] = true
				for obj in a[T.PACK]: models[obj[0]] = true
				check(a==T.variation(id,n,782,src,dst),"seed")
				check(T.valid({"v":1,"n":n,"runs":[a,[]],"wins":0}),"valid")
				check(not T.feasible(a,a),"occupied by other route")
				var bad := a.duplicate(true)
				bad[T.DONE] = T.quota(a)+1
				check(not T.check(bad),"invalid bits")
				bad[T.DONE] = 0
				bad[T.PACK][0][0] = 245
				check(not T.check(bad),"bad type")
		if possible.size()<12: check(false,"missing origin/dest for "+str([id,possible.keys()]))
	check(jobs==61 and poses.size()==99,"job roads "+str([jobs,poses.size()]))
	check(models.size()==24 and seen.size()==60,"models and constraints "+str([models.keys(),seen.size()]))
	print("CHECK ",count," generated, ",eligible," physically filtered in, ",poses.size()," paths, ",models.size()," loads, ",seen.size()," modifiers, ",(Time.get_ticks_usec()-before)*.001," ms")
	if not errors: print("PASS all 61 payment IDs x 99 variations, 4 departure and 3 arrival styles for every job, all 24 models and 60 combinations")
	quit(int(errors>0))
