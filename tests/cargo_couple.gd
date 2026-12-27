extends "res://tests/contract_play.gd"

func start():
	await town()
	var opts := OS.get_cmdline_user_args()
	if not "--piano" in opts and await arrive(50,1):
		await aquarium()
		if errors: return await end("aquarium")
		await leave_site()
	if not "--fish" in opts and await arrive(51,0):
		await piano()
		if not errors: await leave_site()
	await end("NPC to payout on both new lots, no issued kit, slosh, wrong deck, lift clearance, alternate landings")

func path_fish(j: int) -> bool:
	if not await stage_hand(j): return false
	var a: Vector2 = s.flat(s.source(j))
	var b: Vector2 = s.flat(s.destination(j))
	if j==2:
		await picture("carry14",s.goods[2].position,s.goods[2].position+Vector3(2.,1.86,5.9))
	var route := [Vector2(a.x,19.51),Vector2(0.,19.51),Vector2(0.,-18.6),Vector2(b.x,-18.6),b]
	for pos in route:
		if not await walk_leg(j,pos): return false
	await lay_down()
	print("Carried ",j," water ",s.amount[j]," pos ",s.goods[j].position," state ",s.state[j])
	check(s.state[j]==s.FIXED,"accepted walking delivery "+str(j))
	return s.state[j]==s.FIXED

func aquarium():
	await picture("fish14",s.source(2)+Vector3.UP*.7,s.source(2)+Vector3(2.4,2.02,4.3))
	if full_walk:
		for j in [2,0,1,3,4,7,5,6,8,9]:
			if not await path_fish(j): return
	else:
		# A spill at the wrong stand and a second delivery with too little
		# water must not pay, even when the tank comes to rest perfectly.
		drop_near(6,s.center(0),Vector3.ZERO,Basis(Vector3(0,0,1),1.58))
		await run_for(147)
		check(s.amount[6]<.55 and s.state[6]==s.LOOSE,"spilled water "+str(s.amount[6]))
		drop_near(6,s.center(6))
		await run_for(71)
		check(s.state[6]==s.LOOSE and not g.finished,"dry cannot settle")
		drop_near(s.COUNT,s.center(6)+Vector3(1.156,.09,.17))
		await run_for(147)
		check(s.amount[6]>.55 and s.state[6]==s.FIXED,"portable can restores water "+str(s.amount[6]))
		drop_near(5,s.center(9))
		await run_for(61)
		check(s.state[5]==s.LOOSE,"wrong stand")
		for j in s.COUNT:
			if j!=6: drop_near(j,s.center(j)+Vector3(-.77,.233,.18),Vector3(1.8,-.1,.13))
		await run_for(135)
		for j in s.COUNT:
			if s.state[j]!=s.FIXED: print("Tank ",j," missed ",s.goods[j].position," vol ",s.amount[j]," up ",s.goods[j].basis.y)
	await verify_reward()

func path_piano(j: int) -> bool:
	if not await stage_hand(j): return false
	var a: Vector2 = s.flat(s.bottom(j))
	var b: Vector2 = s.flat(s.top(j))
	# The chassis fits at x=0, but the left and right workers have to switch lanes in the dogleg.
	var route := [Vector2(a.x,15.67),Vector2(2.8,15.67),Vector2(2.8,9.23),Vector2(-2.81,9.23),Vector2(-2.81,2.),Vector2(-11.5,2.),Vector2(-11.5,-17.99)]
	if j in [3,4,5]:
		var spare := a.x+(-4.31 if a.x>=0. else 4.31)
		route.push_front(Vector2(spare,15.67))
		route.push_front(Vector2(spare,a.y))
	if j%3==1: route.append_array([Vector2(1.2,-17.99),Vector2(1.2,-43.)])
	else: route.append(Vector2(b.x,-17.99))
	route.append(b)
	for point in route:
		if not await walk_leg(j,point): return false
	await lay_down()
	print("Carried ",j," position ",s.goods[j].position," state ",s.state[j])
	check(s.state[j]==s.FIXED,"accept piano delivery "+str(j))
	return s.state[j]==s.FIXED

func piano():
	await picture("piano14",s.bottom(1)+Vector3.UP*.84,s.bottom(1)+Vector3(3.4,2.67,5.4))
	await picture("stage14",Vector3(0,2.,-24),Vector3(10.,15.,-3.5))
	if full_walk:
		for j in [7,10,1,4,6,9,8,11,2,0,3,5]:
			if not await path_piano(j): return
	else:
		here(0,s.LIFT+Vector3(0,0,2.39))
		here(1,s.LIFT+Vector3(-.81,0,4.42))
		drop_near(1,s.LIFT+Vector3.UP*.94)
		await run_for(20)
		key(KEY_Q)
		await run_for(241)
		check(s.lift_y>=s.HEIGHT-.05 and s.goods[1].position.y>s.HEIGHT+.5,"freight up "+str([s.lift_y,s.goods[1].position]))
		here(1,s.LIFT)
		key(KEY_Q)
		await run_for(42)
		check(s.lift_y>s.HEIGHT-.02,"blocked under platform")
		here(1,s.LIFT+Vector3(0,0,5.2))
		drop_near(1,s.center(1)-Vector3.UP*s.HEIGHT)
		await run_for(72)
		check(s.state[1]==s.LOOSE and s.completed==0,"wrong storey")
		for i in s.COUNT:
			drop_near(i,s.center(i)+Vector3(.64,.182,.02),Vector3(-1.42,-.05,0.))
		await run_for(144)
		for j in s.COUNT:
			if s.state[j]!=s.FIXED: print("Piano ",j," missed ",s.goods[j].position," vs ",s.center(j))
	await verify_reward()
