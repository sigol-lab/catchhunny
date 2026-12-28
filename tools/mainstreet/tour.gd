extends "res://tools/mainstreet/survey.gd"
## Capture real 3D frames in a temporary practice town. Each output frame
## advances two live physics ticks at 60 Hz. Encode the JPEG sequence at 30.
## Use --boards to inspect three camera positions before rendering a reel.
const CUTS := {
	# season or weather, frame count, eye and target at each end, vertical FOV
	"plaza":["summer",126,Vector3(.46,7.873,11.24),Vector3(-7.13,2.33,-3.21),
		Vector3(-4.447,3.886,4.89),Vector3(-10.04,2.32,-4.129),47.],
	"roses":["summer",84,Vector3(-9.028,2.106,-.25),Vector3(-8.47,1.86,-3.14),
		Vector3(-6.99,1.882,-.348),Vector3(-8.074,1.7,-3.114),44.],
	"orchard":["summer",112,Vector3(26.711,2.413,-49.732),Vector3(29.422,2.254,-57.581),
		Vector3(33.326,1.729,-50.583),Vector3(35.163,1.993,-56.333),50.],
	"garden":["spring",106,Vector3(-4.996,3.697,-82.993),Vector3(3.21,2.394,-90.024),
		Vector3(1.419,2.707,-80.23),Vector3(5.452,2.123,-90.144),52.],
	"harvest":["autumn",93,Vector3(23.45,3.326,-45.628),Vector3(26.811,2.311,-57.41),
		Vector3(15.376,3.968,-46.673),Vector3(21.842,2.645,-58.113),49.],
	"pines":["snow",88,Vector3(-82.546,3.297,-121.634),Vector3(-77.162,2.951,-128.254),
		Vector3(-78.52,2.464,-120.04),Vector3(-76.142,2.697,-128.317),46.],
	"lanes":["rain",109,Vector3(-4.933,2.033,-10.333),Vector3(-27.016,1.104,-12.493),
		Vector3(-15.937,1.568,-10.616),Vector3(-37.472,1.236,-16.936),54.],
	"island":["summer",95,Vector3(-23.38,4.237,-26.716),Vector3(-36.336,2.318,-37.68),
		Vector3(-23.67,2.411,-32.487),Vector3(-36.018,2.803,-37.81),54.],
	"porches":["summer",87,Vector3(307.846,5.14,426.889),Vector3(295.914,3.371,407.554),
		Vector3(301.323,4.011,429.747),Vector3(294.346,3.053,405.776),46.],
	"bridge":["dusk",112,Vector3(45.26,3.873,-8.468),Vector3(62.776,1.298,-12.142),
		Vector3(57.277,1.841,-9.723),Vector3(72.332,1.057,-12.317),53.],
	"mill":["dusk",113,Vector3(-100.324,5.982,-69.914),Vector3(-106.416,4.504,-85.21),
		Vector3(-94.797,3.889,-72.685),Vector3(-105.345,4.486,-85.669),46.],
	"evening":["night",135,Vector3(-5.34,3.755,5.374),Vector3(-10.,2.271,-4.113),
		Vector3(-10.111,2.342,4.169),Vector3(-10.145,2.155,-4.478),51.]
}

func shots() -> Array:
	return CUTS.keys()

func shot(view: String):
	if not CUTS.has(view):
		printerr("Unknown cut ",view)
		good = false
		return
	var spec: Array = CUTS[view]
	var frames: int = spec[1]
	seconds = time_for(g.calendar,spec[0])
	var first: Vector3 = spec[2]
	var last: Vector3 = spec[4]
	var target: Vector3 = spec[3]
	if view in ["lanes","bridge"]:
		stage(first+Vector3(4.17 if view=="lanes" else -4.17,0.,.36),0.)
	else:
		stage(first.lerp(last,.5))
	for i in range(-9,frames):
		var progress := clampf(float(i)/(frames-1),0.,1.)
		var t := lerpf(progress,smoothstep(0.,1.,progress),.53)
		for tick_no in 2:
			await tick()
			pose(first.lerp(last,t),target.lerp(spec[5],t),spec[6])
			await RenderingServer.frame_post_draw
		if i<0 or ("--boards" in args and i not in [0,frames/2,frames-1]): continue
		var pic := root.get_texture().get_image()
		var file := "%05d.jpg"%count
		if Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)<10000 or pic.get_size()!=root.size or pic.save_jpg(folder.path_join(file),.98)!=OK:
			printerr("Cannot record ",view," at ",i)
			good = false
			return
		count += 1
	print("CUT ",view," ",count," frames at ",root.size)
