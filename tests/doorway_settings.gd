extends "res://tests/road.gd"
## Windowed regression. Change the graphics options twice before a draw,
## walk into the yard, change them again indoors and return as the other
## player. A pending pass may only cache what the renderer actually drew.
const Paint = preload("res://village/paint_start.gd")
var probes := 0

func no_pending_pass() -> bool:
	return not g.cam.has_node("InitialSurfaces") and not g.cam.has_node("StreetSurfaces")

func settle():
	await frames(4)
	check(no_pending_pass(),"temporary views released")
	var key := Vector2i(g.life.preferences.shadow,root.msaa_3d)
	check(Paint.ready_modes.has(key),"prepared "+str(key))
	check(g.day_sun.shadow_enabled==(key.x!=0),"shadow toggle")
	var extended: bool = g.job==g.Job.HOME and key.x==2
	var splits := DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if extended else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	check(g.day_sun.directional_shadow_mode==splits,"shadow range "+str([g.job,key]))
	probes += 1

func start():
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or "--tour" not in args or "--inspect-art" not in args:
		print("FAIL use a graphical window with --tour --inspect-art")
		quit(1)
		return
	await town()
	var opt = g.life.preferences
	var before: Array = opt.values()
	var cash: int = g.book.data.cash
	var count: int = g.book.data.rows.size()
	var house = g.home.standby
	var street = g.street()
	check(opt.storage.is_empty() and is_instance_valid(house),"isolated settings and house")
	if errors:
		quit(1)
		return
	var cached := 0
	for cycle in 2:
		for aa in [0,2,1]:
			for shadows in [2,0,1]:
				opt.apply([1,1,2,aa,0])
				opt.apply([1,1,shadows,aa,0])
				if cycle>0:
					check(no_pending_pass(),"reuse ready mode")
					cached += 1
				await settle()
				g.shifts.agree(g,g.Job.HOME)
				await settle()
				check(g.home.space==house and not g.street() and house.visible and g.visit.resting_town==street,"same rooms")
				switch(1-g.my)
				opt.apply([2,2,(shadows+1)%3,(aa+2)%3,0])
				await settle()
				g.shifts.agree(g,g.Job.VILLAGE)
				await settle()
				check(g.street()==street and not house.visible and not g.life.resting_id,"street restored")
	check(Paint.ready_modes.size()==9 and probes==72 and cached==9,"all modes covered")
	check(g.book.data.cash==cash and count==g.book.data.rows.size(),"unchanged accounts")
	opt.apply(before)
	await frames(3)
	check(no_pending_pass() and opt.values()==before,"restore settings")
	await end("9 shadow and MSAA modes, %d probes, 18 switches, %d cache hits, temporary views released"%[probes,cached])
