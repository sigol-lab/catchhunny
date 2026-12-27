extends Control
## Vector details for the fitting room. The colour swatches and ticks use
## geometry so they also render on PCs without a symbol or emoji font.
enum Kind {MIRROR, CHECK, EMPTY, SWATCH, LEFT, RIGHT}
var kind := Kind.MIRROR
var ink := Color.WHITE
var selected := false
var original := false

func _init():
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func dot(p: Vector2,r: float,c: Color):
	draw_circle(p,r,c,true,-1.,true)

func ellipse(p: Vector2,rx: float,ry: float,c: Color,angle:=0.):
	var curve := PackedVector2Array()
	for i in 64:
		var a := TAU*i/64.
		curve.append(p+Vector2(rx*cos(a),ry*sin(a)).rotated(angle))
	draw_colored_polygon(curve,c)
	if c.a>.9:
		curve.append(curve[0])
		draw_polyline(curve,c,.86,true)

func tick(p: Vector2,c: Color):
	draw_polyline(PackedVector2Array([p+Vector2(-5.,-.5),p+Vector2(-1.5,3.3),p+Vector2(5.,-3.6)]),c,2.45,true)

func gleam(p: Vector2,r: float,c: Color):
	var points := PackedVector2Array()
	for i in 8:
		var t := PI*i/4.
		points.append(p+Vector2(cos(t)*.74,sin(t))*r*(.33 if i%2 else 1.))
	draw_colored_polygon(points,c)

func daisy(p: Vector2,r: float):
	for k in 6:
		dot(p+Vector2.RIGHT.rotated(TAU*k/6.)*r*.642,r*.371,Color("fffbed"))
	dot(p,r*.386,Color("f3b94d"))

func _draw():
	var p := size*.5
	match kind:
		Kind.MIRROR: mirror()
		Kind.CHECK:
			dot(p,10.7,Color("167268"))
			tick(p,Color.WHITE)
		Kind.EMPTY:
			var r := minf(22.,size.x*.27)
			draw_arc(p,r,0,TAU,48,Color("baa995"),3.,true)
			draw_line(p-Vector2(r,-r)*.707,p+Vector2(r,-r)*.707,Color("baa995"),3.,true)
		Kind.SWATCH:
			var radius := size.x*.5
			if selected: dot(p,radius,Color("165e56"))
			dot(p,radius-2.,Color("fffdf3" if selected else "4e42332b"))
			dot(p,radius-3.65,ink)
			var line := Color("29393b") if ink.get_luminance()>.48 else Color.WHITE
			if selected:
				tick(p,line)
			elif original:
				draw_arc(p,5.55,-1.,PI*1.31,22,line,1.75,true)
				draw_polyline(PackedVector2Array([p+Vector2(-6,-6),p+Vector2(-2.4,-4),p+Vector2(-2, -8)]),line,1.75,true)
		Kind.LEFT,Kind.RIGHT:
			var dx := -1. if kind==Kind.LEFT else 1.
			draw_polyline(PackedVector2Array([p+Vector2(-dx*3.5,-8),p+Vector2(dx*4.6,0),p+Vector2(-dx*3.5,8)]),Color("205e54"),3.2,true)

func mirror():
	var w := size.x
	var leaf := Color("579b7a")
	# A cloth-covered oval riser, grounded behind the transparent 3D viewport.
	ellipse(Vector2(w*.5,397),157,23,Color("49696323"))
	ellipse(Vector2(w*.5,390),152,22,Color("cfb38c"))
	ellipse(Vector2(w*.5,385),152,22,Color("fff1d4"))
	ellipse(Vector2(w*.5,382),147,19,Color("fff9e9"))
	for i in 11:
		ellipse(Vector2(w*.5,382),102.-i*5.4,15.-i*.75,Color("50402d08"))
	gleam(Vector2(67,142),14,Color("fffdf2"))
	gleam(Vector2(90,116),8,Color("f5af5c"))
	gleam(Vector2(w-70,282),12,Color("fffdf1"))
	gleam(Vector2(w-93,306),7,Color("60ac91"))
	for a in [Vector2(85,306),Vector2(w-106,107),Vector2(77,298),Vector2(w-94,101)]:
		dot(a,3.,Color("fffdf2"))
	for s in [-1,1]:
		var anchor := Vector2(43 if s<0 else w-45,378)
		for j in 3:
			var angle: float = (.64-.61*j)*s
			var axis := Vector2.UP.rotated(angle)
			var h := 23.+12*j
			draw_line(anchor,anchor+axis*h,leaf,2.7,true)
			ellipse(anchor+axis*h*.7,5.95,h*.38,leaf.lightened(.101*j),angle)
		daisy(anchor+Vector2(0,-44),11.)
		daisy(anchor+Vector2(-19*s,-19),7.)
	# A small illustrated hanger in the heading.
	dot(Vector2(37,36),21,Color("19685e"))
	var c := Color("ffedba")
	draw_arc(Vector2(37,29),3.9,PI,TAU+PI*.5,22,c,2.2,true)
	draw_polyline(PackedVector2Array([Vector2(37,33),Vector2(37,35),Vector2(24,42),Vector2(24,44),Vector2(50,44),Vector2(50,42),Vector2(37,35)]),c,2.2,true)
