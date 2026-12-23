extends SceneTree
class Pilot:
	extends "res://tests/live_split.gd"
	func click(game,_where:=Vector2.ZERO):
		game.decide(game.my,"grab")

const Game = preload("res://yard.gd")
const Drive = preload("res://tests/drive_steps.gd")
const DT := 1.0/60.0
var g := Game.new()
var crew := [Pilot.new(),Pilot.new()]
var frame := 0

func _initialize():
	call_deferred("start")

func start():
	root.add_child(g)
	g.book.path = "res://.tests/drive_back_%s.json"%Time.get_ticks_usec()
	g.album.folder = "res://.tests/album"
	g.album.enabled = false
	g.online = true
	g.started = true
	g.enter()
	g.set_process(false)
	g.set_physics_process(false)
	g.configure_work(41,false)
	Drive.ask(g,0)
	for p in crew:
		p.advance(4)
	physics_frame.connect(step)

func step():
	if frame>15600:
		print("FAIL long run")
		quit(1)
		return
	for i in 2:
		g.my = i
		var send := func(key): g.decide(i,key)
		if crew[i].step(g,i,DT,send):
			if not g.finished and g.job==41 and g.site.ticket<0 and g.book.data.cash==crew[0].earnings and crew[0].earnings>360 and g.book.data.rows.size()==1 and crew[1].went_back:
				print("PASS first visit, return to depot in a cart, extra vehicle and single sofa payment in %.1fs"%(frame*DT))
				quit()
			else:
				print("FAIL delivery or extra run lost")
				quit(1)
			return
	g.my = 0
	g.tick(DT)
	if g.street_plot and g.sofa.linear_velocity.length()>16:
		print("FAIL equipment deployment affected the sofa ",g.sofa.linear_velocity)
		quit(1)
		return
	g.shifts.advance(g,DT)
	render_step()
	frame += 1

func render_step():
	if frame%6==0:
		g.animate(DT*6)
