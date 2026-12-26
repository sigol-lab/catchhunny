extends "res://tests/solo_bed.gd"
## Reproduce different gaps between Q and G and different key release
## times. The preset only parks the machines. No direct gear commands.
func rescue(pause: int,first: int,angle: int,tied: bool):
	await launch(Layout.ROLL)
	var s = g.site
	var cart = s.rigs[V.CART]
	var dig = s.rigs[V.DIGGER]
	await second(false)
	if not tied: await buckle("풀기","rescuer-menu")
	await press(KEY_F2)
	await press(KEY_Q,pause)
	await press(KEY_G)
	await hold(KEY_D,first)
	await frames(96)
	check(cart.dynamics.mode==D.OVERTURNED and cart.pinned and cart.pilot==1,"inverted with driver")
	check(absf(dig.height-2.03)<.001,"Q to G gap")
	var gauge: Dictionary = g.road_hud.gauge
	check(gauge.get("title","").begins_with("버킷 축") and ("차축" in gauge.get("line","") or "바퀴" in gauge.get("line","")),"height readout "+str(gauge))
	if angle==0: await show_frame("rescue")
	if angle<0: await hold(KEY_S,-angle)
	if angle>0: await hold(KEY_W,angle)
	var at: Vector3 = cart.position
	await hold(KEY_D,53)
	var rocked: bool = cart.dynamics.mode==D.AIR
	await frames(140)
	print("assist ",[pause,first,angle,tied]," mode ",cart.dynamics.mode," travelled ",at.distance_to(cart.position))
	await press(KEY_F2)
	if angle==0:
		check(cart.dynamics.mode==D.ROAD and not cart.pinned and rocked,"physically upright")
		check(cart.basis.y.y>.98 and cart.pilot==1 and at.distance_to(cart.position)>1.2,"roll past edge, no R")
	else:
		check(cart.dynamics.mode==D.OVERTURNED and cart.pinned,"low strike or missed roof")
		if angle<0: check(rocked and at.distance_to(cart.position)>.1,"rocks and settles")
		else: check(not rocked and at.distance_to(cart.position)<.01,"miss remains still")
		await press(KEY_R,16)
		check(cart.dynamics.mode==D.ROAD and cart.pilot==1,"fallback")
	for j in [2,4]:
		check(s.state[j]==(s.CARGO if tied else s.LOOSE) and s.goods[j].visible,"one instance and tie status")
	await press(KEY_F)
	check(not g.seat[1] and cart.pilot==-1,"right and leave")
	intact()

func start():
	await stage(41)
	await rescue(1,23,0,false)
	await rescue(4,33,0,true)
	await rescue(28,37,0,false)
	await rescue(18,32,-16,false)
	await rescue(30,34,29,false)
	if not errors:
		print("PASS quick and slow tool changes, recovery by bucket, low and high misses, tie-down and R")
		g.close_game()
		return
	quit(int(errors>0))
