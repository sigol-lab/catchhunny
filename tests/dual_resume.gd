extends "res://tests/shifts.gd"

func start():
	root.add_child(g)
	g.create_game(true)
	g.setup_work()
	g.started = true
	g.book.path = path
	var runs := 0
	for id in [3,10,11]:
		for p in 2:
			for reverse in [false,true]:
				choose(id)
				await physics_frame
				var origin := Vector3(0,0,-18)
				g.players[p].position = origin
				g.players[1-p].position = origin+Vector3.RIGHT*4
				var pair := [9,14] if g.move_required(9) and g.move_required(14) else [3,8]
				g.loads[pair[0]].position = origin+Vector3(.6,.6,.7)
				g.loads[pair[1]].position = origin+Vector3(-.65,.6,.9)
				await physics_frame
				var first := "offhand" if reverse else "grab"
				var second := "grab" if reverse else "offhand"
				g.decide(p,first)
				g.decide(p,second)
				var a: int = g.grabbing[p]
				var b: int = g.spare_grip[p]
				check(a in pair and b in pair and a!=b,"two items "+str([id,p,reverse,a,b]))
				if a<0 or b<0:
					choose(6)
					continue
				g.elapsed = 87.
				choose(6)
				reload_save()
				choose(100+id)
				check(g.grabbing[p]==a and g.spare_grip[p]==b,"both after reload")
				for j in [a,b]:
					check(g.players[p].get_collision_exceptions().has(g.loads[j]),"restored exclusions")
				g.decide(p,first)
				var kept := a if reverse else b
				check(g.grabbing[p]==kept and g.spare_grip[p]==-1,"independent release")
				choose(6)
				reload_save()
				choose(100+id)
				check(g.grabbing[p]==kept and g.left_only[p]==(not reverse),"single hand restored")
				g.stumble(p)
				for j in [a,b]:
					check(not g.players[p].get_collision_exceptions().has(g.loads[j]),"stumble resets collision")
				check(g.book.data.rows.is_empty() and g.book.data.cash==0,"no early reward")
				choose(6)
				runs += 1
	g.free()
	await process_frame
	if not errors and runs==12: print("PASS 12 grip orders and roles, 24 shift reloads, 12 falls, no payouts")
	quit(int(errors>0 or runs!=12))
