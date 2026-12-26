extends "res://tests/click.gd"
## Fixed cameras for reproducible checks of the actual world and rendering.
const Layout = preload("res://net/practice.gd")
const SHOTS = {
	"snow":[Vector3(-20.87,4.41,3.25),Vector3(-7.66,2.02,-4.73),47.,510.],
	"rain":[Vector3(-1.57,1.53,-13.71),Vector3(-24.,1.56,-12.03),48.,-1.],
	"dusk":[Vector3(-23.,4.419,-16.64),Vector3(-5.62,1.45,-5.66),48.,1771.],
	"evening":[Vector3(6.18,3.541,12.4),Vector3(-4.57,1.74,-1.9),54.,1880.],
	"lamps":[Vector3(129.72,5.11,-43.71),Vector3(127.14,6.63,-65.19),42.,1855.],
	"ferris":[Vector3(133.21,4.63,-45.72),Vector3(127.14,6.63,-65.19),43.],
	"ponies":[Vector3(120.2,2.36,-57.26),Vector3(122.26,2.14,-65.35),41.],
	"gondolas":[Vector3(137.86,8.61,-60.97),Vector3(133.36,9.11,-65.99),49.],
	"depot_top":[Vector3(35.32,12.11,-17.891),Vector3(34.,0.,.22),52.],
	"dealer":[Vector3(-107.13,1.795,109.37),Vector3(-108.78,1.46,103.98),44.],
	"treetops":[Vector3(-24.65,3.6,-.86),Vector3(-15.1,3.5,-4.84),42.],
	"mill":[Vector3(-99.,3.86,-74.41),Vector3(-105.356,3.42,-86.24),51.],
	"camp":[Vector3(32.,2.19,-111.53),Vector3(34.,1.57,-121.3),41.],
	"river":[Vector3(55,2.31,-3.8),Vector3(57.,.746,5.38),50.],
	"fuel":[Vector3(-29.3,2.43,-26.61),Vector3(-35.63,2.89,-38.21),49.],
	"pump":[Vector3(-32.5,1.41,-35.42),Vector3(-36,1.273,-36.974),45.],
	"zebra":[Vector3(91.53,2.83,-7.56),Vector3(100.25,.51,-13.45),48.],
	"shelf":[Vector3(34,1.51,2.5),Vector3(34,1.55,8.3),53.],
	"warehouse":[Vector3(29,3,-6.3),Vector3(34,1.89,7.3),47.],
	"pier":[Vector3(55,2.3,1.23),Vector3(65,.83,-9.65),49.],
	"market":[Vector3(-52.4,2.017,63.557),Vector3(-50.13,1.37,55.66),46.],
	"cafe":[Vector3(-56.38,1.972,59.724),Vector3(-54.8,1.636,56.476),45.],
	"house_row":[Vector3(-21,4.82,1.26),Vector3(-6.83,2.,-4.66),46.],
	"arcade":[Vector3(-11.7,1.86,14.373),Vector3(-8.,1.467,19.3),44.],
	"plaza":[Vector3(6.5,4.45,13.6),Vector3(-4.57,1.74,-1.9),54.],
	"home":[Vector3(-6.34,2.36,4.94),Vector3(-10.27,2.13,-4.43),48.],
	"post":[Vector3(5.82,4.85,3.47),Vector3(10.43,2.12,-3.33),48.],
	"wash":[Vector3(-47,3.44,9.32),Vector3(-54.14,2.,.33),50.],
	"road":[Vector3(-2.2,1.9,-11.73),Vector3(-27,1.86,-12.87),53.],
	"bridge":[Vector3(45,3.59,-8.47),Vector3(63,1.4,-12.45),50.],
	"trees":[Vector3(20,3.18,12.8),Vector3(13,2.7,3.6),49.],
	"truck":[Vector3(-15,2,10.4),Vector3(-11,1.24,6.3),44.],
	"inn":[Vector3(14.1,3.26,-47.3),Vector3(20.61,2.24,-56.84),47.],
	"square":[Vector3(20,12.6,22.3),Vector3(-1.42,.8,-2.53),50.],
}
var lens := Camera3D.new()
var folder: String
func start():
	if DisplayServer.get_name()=="headless":
		print("FAIL window needed")
		quit(1)
		return
	var args := OS.get_cmdline_user_args()
	folder = "res://.tests/"+args[1].get_file()+"/"
	DirAccess.make_dir_recursive_absolute(folder)
	set_meta("practice_job",41)
	set_meta("practice_layout",Layout.FREE)
	root.add_child(g)
	for i in 55: await physics_frame
	check(g.solo and g.book.memory_only and not g.link.active and not g.cloud,"isolated")
	g.ui.visible = false
	g.add_child(lens)
	lens.current = true
	lens.far = g.cam.far
	lens.near = .1
	lens.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for key in SHOTS:
		if args.size()>2 and not key in args: continue
		var data: Array = SHOTS[key]
		var time: float = data[3] if data.size()>3 else 30.
		if time<0.:
			for slot in range(310,371):
				time = 480.*slot+52.
				if fmod(time,2400.)>1630.: continue
				g.calendar.restore(time)
				if g.calendar.weather()==g.calendar.RAIN: break
		g.calendar.restore(time)
		g.calendar.light(g)
		if key=="rain": check(g.calendar.weather()==g.calendar.RAIN and preload("res://village/collection.gd").wet>.93,"road rain")
		if key=="snow": check(g.calendar.weather()==g.calendar.SNOW and preload("res://village/collection.gd").snow>.93,"winter cover")
		lens.fov = data[2]
		lens.look_at_from_position(data[0],data[1])
		for i in 9: await RenderingServer.frame_post_draw
		var buf := root.get_texture().get_image()
		check(buf.save_png(folder+key+".png")==OK,key)
		print("shot ",key," ",buf.get_size()," draws ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," tris ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	if not errors: print("PASS village views")
	g.close_game()
