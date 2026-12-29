extends "res://tests/valley_salvage.gd"
## Optional silent gameplay capture with director's cameras. The rehearsal
## and final render use the same physical route and checks as valley_salvage.
## Run at fixed 60 Hz. Every other physics tick becomes a 30 fps image.
const Album = preload("res://village/collection.gd")
const TAKES := [
	["plaza",2,156],["west",1368,1558],["turn",2140,2322],
	["arrive",2858,3064],["loft",3066,3296],["lift",3510,3774],
	["tie",3792,3984],["return",4594,4818],["cargo",4892,5106],
	["rail",6508,6656],["work",6658,6922],["shop",6924,7180],
	["dealer",7182,7360]]
const BASE_PATH := "res://.tests/reel40/"
var full := "--film-frames" in OS.get_cmdline_user_args()
var written := 0
var phase := ""

func start():
	if DisplayServer.get_name()=="headless" or not ("--tour" in OS.get_cmdline_user_args() and "--inspect-art" in OS.get_cmdline_user_args()):
		print("FAIL local rendered tour required")
		quit(1)
		return
	var out := DirAccess.make_dir_recursive_absolute(BASE_PATH)
	if out!=OK:
		quit(1)
		return
	await super.start()

func film(take: String,u: float):
	var c: Vector3 = r.global_position
	var rv: Vector3 = r.global_basis.z
	var side: Vector3 = r.global_basis.x
	var above := Vector3.UP
	var pos := c+above*1.39
	var eye := pos+rv*8.+above*4.6+side*3.6
	var z := u-.5
	var lens := 44.
	match take:
		"plaza":
			pos = Vector3(-6.-5.*u,1.12,6.16)
			eye = pos+Vector3(-5.+z*3.,4.16,10.31)
		"west":
			eye = pos-rv*8.66+side*(5.76-z*3.)+above*(2.18-.83*z)
			lens = 35.
		"turn":
			eye = pos+rv*6.52+above*(4.-z*2.2)-side*5.
		"arrive":
			pos = Vector3(-222.,2.,25.-5.*u)
			eye = pos+Vector3(-6.+u*3.,5.76,17.-4.1*u)
		"loft":
			pos = Vector3(-222.,2.74,19.1)
			eye = pos+Vector3(-.78+.83*u,.43-.37*u,10.61-u)
			lens = 40.
		"lift":
			pos = Vector3(-222.,1.22,18.+maxf(0.,(u-.563)*12.84))
			eye = pos+Vector3(1.38-.87*u,.94,6.67)
			lens = 37.
		"tie":
			pos = Vector3(-223.49,1.48,26.61+3.99*minf(1.,u*1.55))
			eye = pos+Vector3(7.67,3.22+z*.66,-1.54-z*2.31)
		"return":
			pos += rv*.86
			eye = pos+rv*(7.46-1.6*z)+side*4.6+above*2.
			lens = 36.
		"cargo":
			eye = pos-rv*3.98+side*(7.3+z)+above*1.62
			lens = 32.
		"rail":
			pos = Vector3(-83.36,1.66,-25.6-2.4*u)
			eye = pos+Vector3(-5.31+.46*z,1.15,-3.84)
			lens = 38.
		"work":
			pos = Vector3(-84.,1.32,-30.35-minf(1.,1.91*u)*5.048)
			eye = pos+Vector3(-5.5+5.*u,1.53,8.31)
			lens = 43.
		"shop":
			pos = Vector3(-84.,1.21,-37.44)
			eye = pos+Vector3(1.91-3.06*u,1.22,9.45)
			lens = 49.
		"dealer":
			pos = Vector3(-80.91+1.94*u,1.45,-36.87+3.85*u)
			eye = pos+Vector3(-3.,1.17,6.)
			lens = 38.
	g.cam.current = true
	g.cam.fov = lens
	g.cam.global_position = eye
	g.cam.look_at(pos)
	g.cam.reset_physics_interpolation()
	Album.sightline(eye,pos)

func step(a:=Vector2.ZERO,b:=Vector2.ZERO):
	await physics_frame
	clock_ticks += 1
	var was: int = g.my
	g.my = 0
	g.motion[0] = a.limit_length()
	g.motion[1] = b.limit_length()
	g.life.tick(DT)
	g.calendar.run(g,DT)
	g.tick(DT)
	g.shifts.advance(g,DT)
	g.my = was
	g.animate(DT)
	if clock_ticks%2: return
	for row in TAKES:
		if clock_ticks<row[1] or clock_ticks>row[2]: continue
		var u: float = float(clock_ticks-row[1])/(row[2]-row[1])
		if phase!=row[0]:
			phase = row[0]
			print("Reel ",phase," ",clock_ticks," ",written," truck ",r.position)
		film(phase,u)
		if not full and clock_ticks!=row[1] and clock_ticks!=row[2] and clock_ticks%74!=0: return
		g.ui.hide()
		await RenderingServer.frame_post_draw
		var path := BASE_PATH+("%05d.jpg"%written if full else "%s-%04d.jpg"%[phase,clock_ticks])
		var ok := root.get_texture().get_image().save_jpg(path,.962)
		g.ui.show()
		if ok!=OK: check(false,"capture failed")
		written += 1
		break

func to_work(p: int,index: int) -> bool:
	var valid := await super.to_work(p,index)
	print("Reel repair ",index," ",clock_ticks)
	return valid
