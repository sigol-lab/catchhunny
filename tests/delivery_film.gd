extends "res://tests/road_return.gd"
## Continuous trip. Only adjust the camera orbit, zoom and UI. Both players
## use the same travel, grip, driving and return inputs as the regression test.
var tail := -1
var last := ""
var orbit := 0.0

func start():
	super.start()
	title.hide()
	g.cam.start_view()
	g.book.calendar = g.calendar
	g.panel_hold = 2.0

func complete():
	tail = 0

func step():
	if tail<0:
		super.step()
		return
	g.motion = [Vector2.ZERO,Vector2.ZERO]
	g.tick(DELTA)
	if tail==42:
		g.toggle_book()
	if tail==229:
		g.toggle_book()
	present_trip()
	total += 1
	tail += 1
	if tail>=293:
		g.sound.stop_all()
		if g.book.data.rows.size()!=1 or g.ledger.visible:
			fail("receipt")
			return
		print("PASS film ended at tick ",total," cash ",g.book.data.cash)
		quit()

func present_trip():
	var status := "end" if tail>=0 else "work "+str(drivers[0].phase) if arrival else "street "+str(crew[0].phase)
	if status!=last:
		print("Shot ",total," ",status)
		last = status
	var pitch := 0.34
	var zoom := 6.7
	if not arrival:
		if total>=390 and total<960:
			orbit = -1.31
			pitch = 0.46
		elif total>=960 and total<1387:
			orbit = -0.97
			zoom = 8.55
			pitch = 0.61
		else:
			orbit = 0.0
			zoom = 7.2
			if total>2880:
				pitch = 0.67
	else:
		var n: int = drivers[0].phase
		if tail>=0:
			orbit = 2.49
		elif n in [23,28,29,25,30,31,32,33]:
			orbit = -0.436
			zoom = 8.32
			pitch = 0.516
		elif n==41:
			orbit = -1.88
			zoom = 7.91
			pitch = 0.52
		else:
			orbit = -0.659
			zoom = 8.21
			pitch = 0.48
	g.cam.pitch = lerpf(g.cam.pitch,pitch,0.064)
	g.cam.distance = lerpf(g.cam.distance,zoom,0.07)
	g.cam.yaw = lerp_angle(g.cam.yaw,orbit,0.052)
	g.calendar.run(g,DELTA)
	g._process(DELTA)
