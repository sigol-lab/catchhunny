extends SceneTree
## Offline only. Rebuild after changing the two outlines, roads or peaks.
## Both PCs use the same terrain bytes. There is no noise generation, image
## import, mesh baking or road-distance search in the driving loop.
const Roam = preload("res://valley/range_map.gd")
const B = preload("res://village/backroads.gd")
const Coast = preload("res://village/coast.gd")
const WIDTH = B.NX
const DEPTH = B.NZ
const COUNT := WIDTH*DEPTH
const PEAKS := [
	[-1490,-605,82,197],[-1932,-530,97,165],[-1105,-1063,126,202],[-976,-1212,71,201],
	[-715,-1252,133,170],[-337,-1110,89,154],[-32,-1045,142,207],
	[386,-1204,114,152],[937,-1100,99,214],[1415,-838,123,181],
	[1870,-536,79,176],[1936,-75,69,223],[1598,315,64,164],
	[1179,1136,44,206],[445,1176,82,176],[-377,956,60,163],
	[-1328,1072,64,227],[-1641,433,84,217],[-1988,13,88,160]]
var levels := PackedFloat32Array()
var shore := PackedFloat32Array()
var grades := PackedFloat32Array()
var road_gap := PackedFloat32Array()
var field := PackedByteArray()
var map := PackedByteArray()
var noise := FastNoiseLite.new()

func _initialize():
	B.prepare()
	Coast.prepare()
	B.join_coast(Coast.shore)
	levels.resize(COUNT)
	levels.fill(B.WATER)
	shore.resize(COUNT)
	grades.resize(COUNT)
	field.resize(B.PIXELS*B.ROWS)
	map.resize(COUNT*4)
	noise.frequency = .00488
	noise.seed = 35074
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_octaves = 4
	paint_roads()
	banks()
	relief()
	for k in 6:
		limit_slope()
		forecourts()
	sculpt()
	for i in COUNT:
		if levels[i]>.02: levels[i] = Roam.bake(pos(i),levels[i],road_gap[i])
	shaded_map()
	if "--check" in OS.get_cmdline_user_args():
		B.read_data()
		if not (levels==B.heights and field==B.distance_field and map==B.relief):
			printerr("Terrain does not match village/backroads.gd")
			quit(1)
			return
	else:
		var out := FileAccess.open_compressed(B.DATA,FileAccess.WRITE,FileAccess.COMPRESSION_ZSTD)
		out.store_32(B.VERSION)
		out.store_buffer(levels.to_byte_array())
		out.store_buffer(field)
		out.store_buffer(map)
		out.close()
	B.read_data()
	var metres := 0.0
	for d in B.lengths:
		metres += d
	print("PASS %.0f m loop, %.0f m total, %d links, %d service stations"%[B.lengths[0],metres,B.crossed.size(),B.STATIONS.size()])
	quit()

func paint_roads():
	for r in B.roads.size():
		var road: PackedVector2Array = B.roads[r]
		var shoulder := 12.4 if r<=B.SPOKES.size() else 7.72
		for j in range(1,road.size()):
			var a := road[j-1]+B.EXTENT
			var b := road[j]+B.EXTENT
			var first := Vector2i((a.min(b)-Vector2.ONE*shoulder).floor())
			var last := Vector2i((a.max(b)+Vector2.ONE*shoulder).ceil())
			for y in range(first.y,last.y+1):
				for x in range(first.x,last.x+1):
					var p := Vector2(x,y)
					var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))
					if d<shoulder:
						var idx := x+B.PIXELS*y
						field[idx] = maxi(field[idx],roundi((1.-d/shoulder)*255.0))

func pos(n: int) -> Vector2:
	return Vector2(n%WIDTH,n/WIDTH)*B.STEP-B.EXTENT

func banks():
	for i in COUNT:
		var p := pos(i)
		if B.land(p):
			shore[i] = 9999.
	for side: int in [1,-1]:
		for k in range(WIDTH+1,COUNT-WIDTH-1):
			var i := k if side==1 else COUNT-1-k
			if shore[i]>0.:
				var a := i-side
				var b := i-side*WIDTH
				shore[i] = minf(shore[i],minf(shore[a],shore[b])+B.STEP)
				shore[i] = minf(shore[i],minf(shore[b+1],shore[b-1])+B.STEP*1.4142)

func relief():
	var nearest := PackedFloat32Array()
	nearest.resize(COUNT)
	for j in COUNT:
		var strength := field[(j%WIDTH+j/WIDTH*B.PIXELS)*B.STEP]
		nearest[j] = (1.-strength/255.0)*12.4 if strength else 9999.
	for side: int in [1,-1]:
		for k in range(WIDTH+1,COUNT-WIDTH-1):
			var n := k if side==1 else COUNT-1-k
			var b := n-side*WIDTH
			nearest[n] = minf(nearest[n],minf(nearest[n-side],nearest[b])+B.STEP)
			nearest[n] = minf(nearest[n],minf(nearest[b+1],nearest[b-1])+B.STEP*1.4142)
	road_gap = nearest
	for i in COUNT:
		if shore[i]<=0:
			continue
		var p := pos(i)
		var y := 13.+noise.get_noise_2dv(p)*23.0
		var far := 0.0
		for peak in PEAKS:
			var r: float = p.distance_squared_to(Vector2(peak[0],peak[1]))/(peak[3]*peak[3])
			if r<1.0:
				far = maxf(far,peak[2]*(1.-r)*(1.-r))
		var distance_road := nearest[i]
		y += far*(.86+.24*noise.get_noise_2dv(p*.78))
		y += 5.4*sin(p.x*.0151+p.y*.0121)
		y *= .81+.23*smoothstep(25.,102.,distance_road)
		levels[i] = maxf(1.92,y)*smoothstep(39.,158.,shore[i])
		# A promontory with a level lighthouse terrace. The grade pass
		# still bounds the approaches and blends the edge into the beach.
		var cape := p.distance_to(B.STOPS[4][1])
		if cape<178.:
			var crown := (1.-smoothstep(45.,178.,cape))*smoothstep(1.,35.,shore[i])
			levels[i] = lerpf(levels[i],18.5,crown)
		grades[i] = lerpf(.175,.83,smoothstep(17.,139.,distance_road))

func limit_slope():
	for side: int in [1,-1]:
		for k in range(WIDTH+1,COUNT-WIDTH-1):
			var i := k if side==1 else COUNT-1-k
			if levels[i]<=0:
				continue
			var a := i-side
			var b := i-side*WIDTH
			var cap := grades[i]*B.STEP
			levels[i] = minf(levels[i],minf(levels[a],levels[b])+cap)
			levels[i] = minf(levels[i],minf(levels[b-1],levels[b+1])+cap*1.4142)

func forecourts():
	for station in B.STATIONS+B.STOPS:
		var centre: Vector2 = station[0]-Vector2(8,0) if station[0] is Vector2 else station[1]
		var p := Vector2i(((centre+B.EXTENT)/B.STEP).round())
		var level := INF
		for y in range(p.y-3,p.y+4):
			for x in range(p.x-3,p.x+4):
				level = minf(level,levels[x+y*WIDTH])
		assert(level>=0)
		for y in range(p.y-3,p.y+4):
			for x in range(p.x-3,p.x+4):
				levels[x+y*WIDTH] = level

# Refine the land between the roads offline. A broad, warped fold follows
# the grain of the valley. The gentler lowlands have a shorter roll and the
# high cuts have broken crests, without adding vertices or runtime noise.
# Do this after grading to keep the actual road mesh, shore and level pads
# unchanged. The cartographic shading is then made from the final heights.
func sculpt():
	var raw := levels.duplicate()
	var pads := PackedVector2Array()
	for station in B.STATIONS+B.STOPS:
		pads.append(station[0]-Vector2(8,0) if station[0] is Vector2 else station[1])
	var count := 0
	var delta := 0.
	for i in range(WIDTH*2+2,COUNT-WIDTH*2-2):
		var h := raw[i]
		if h<1.9 or road_gap[i]<=36. or shore[i]<76.: continue
		var p := pos(i)
		var fade := smoothstep(36.,108.,road_gap[i])*smoothstep(76.,187.,shore[i])
		for pad in pads:
			var dd := pad.distance_squared_to(p)
			if dd<120.*120.: fade *= smoothstep(65.,120.,sqrt(dd))
		if fade<=.001: continue
		var wind := noise.get_noise_2dv(p*.51)
		var rolling := sin(p.dot(Vector2(.022,.015))+wind*3.8)
		var grain := noise.get_noise_2dv(p*1.6+Vector2(82.,394.))
		var fold := 1.-absf(sin(p.dot(Vector2(-.016,.027))+wind*5.7+grain*.61))
		var ridge := 4.24*fold*fold+1.31*grain-.75
		var shoulder := (raw[i-1]+raw[i+1]+raw[i-WIDTH]+raw[i+WIDTH])*.25
		var mountain := smoothstep(12.,51.,h+wind*5.)
		var roll := rolling*.77+grain*1.42
		var natural := lerpf(roll,ridge+.57*roll,mountain)+clampf((shoulder-h)*.22,-.57,.57)
		var change := natural*fade*smoothstep(1.9,6.,h)
		# Respect the same slope envelope as the main pass. A downhill
		# neighbour may be unrefined or already final, never clip the rim.
		var low := -3.
		var high := 4.
		for offset in [-1,1,-WIDTH,WIDTH,-WIDTH-1,-WIDTH+1,WIDTH-1,WIDTH+1]:
			var j: int = i+offset
			var grade := minf(grades[i],grades[j])
			var bound := B.STEP*grade*(1. if absi(offset) in [1,WIDTH] else 1.4142)
			bound = maxf(bound,absf(raw[i]-raw[j]))
			low = maxf(low,levels[j]-bound-h)
			high = minf(high,levels[j]+bound-h)
		levels[i] = h+clampf(change,low,high)
		if absf(levels[i]-h)>.003:
			count += 1
			delta = maxf(delta,absf(levels[i]-h))
	assert(count>3000 and delta>.9)
	print("Rural relief ",count," samples, largest change %.3f m"%delta)

func shaded_map():
	for i in COUNT:
		var h := levels[i]
		if h<0:
			continue
		var p := pos(i)
		var shade := 1.+(levels[i+WIDTH]+levels[i+1]-levels[i-WIDTH]-levels[i-1])*.0166
		var tint := Color("88b878").lerp(Color("537f65"),smoothstep(8.,38.,h))
		# Echo the driving shader's gradual transitions, including the
		# broken tree line where the valley meets the southern pasture.
		var valley := noise.get_noise_2dv(p*.8)*.69
		var pasture := smoothstep(598.,1013.,p.y+valley*212.)
		var copper := smoothstep(1150.,1660.,-p.x+valley*126.)*smoothstep(75.,503.,-p.y+valley*152.)
		tint = tint.lerp(Color("d4c577"),.54*pasture)
		tint = tint.lerp(Color("d59269"),.72*copper)
		tint = tint.lerp(Color("b6d979"),.124*smoothstep(-.29,.32,valley))
		tint = tint.lerp(Color("a59986"),smoothstep(38.,68.,h))
		tint = tint.lerp(Color("fffbeb"),smoothstep(59.,84.,h))
		tint = Color("f5d793").lerp(tint,smoothstep(10.,28.,shore[i]))*clampf(shade,.62,1.29)
		tint = Roam.pigment(p,h,tint)
		map[i*4] = tint.r8
		map[i*4+1] = tint.g8
		map[i*4+2] = tint.b8
		map[i*4+3] = 255
