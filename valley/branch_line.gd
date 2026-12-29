extends RefCounted
## The survey is deterministic in absolute village coordinates. Distances
## are baked arc lengths, never elapsed frame counts or indices of clients.
const B = preload("res://village/backroads.gd")
const L = preload("res://village/layout.gd")
const C = preload("res://village/catalog.gd")
const CROSS := Vector2(-614,-1003)
const START := Vector3(-734,17.085,-1039)
const LAST := [Vector3(699,.115,-222),Vector3(674,.115,-222),Vector3(651,.115,-224)]
const MID := [-514.,-562.,-595.]
const HEIGHT := 14.4
const SHORT := Vector3(-537,5.46,-952)
const GAUGE := 1.855
const TRACK := 4.3
const PLATFORM := 4.69
const BOARD := .86
const PAD := 16.
const LANES := 4
var id := -1
var curve: Curve3D
var length := .0
var crossing := .0
var limit := .0
var stops := []

func build(i: int):
	id = i
	curve = Curve3D.new()
	curve.bake_interval = 1.6
	var pts := [
		START-Vector3.RIGHT*PAD,START,Vector3(-700,17.085,-1039),
		Vector3(-682,17.66,-1031),Vector3(-670,16.31,-1024),
		Vector3(-658,11.27,-1016),Vector3(-644,5.26,-1007.46),
		Vector3(-633,2.66,-1003.9),Vector3(-623,1.33,-1003),
		Vector3(-614,1.33,-1003),Vector3(-602,1.33,-1003),Vector3(-591,2.14,-1002),
		Vector3(-568,5.43,-993),Vector3(-545,6.15,-976)]
	if id==3:
		pts.append_array([SHORT-Vector3.BACK*14.,SHORT,SHORT+Vector3.BACK*PAD])
	else:
		var z: float = MID[id]
		var end: Vector3 = LAST[id]
		pts.append_array([
			Vector3(-529,8.3,-944),Vector3(-527,12.1,-883),
			Vector3(-573,HEIGHT,-715),Vector3(-551,HEIGHT,z-66.),
			Vector3(-490,HEIGHT,z-8.),Vector3(-371,HEIGHT,z),
			Vector3(-174,HEIGHT+2.8,z-34.),Vector3(41,HEIGHT+1.2,z+8.),
			Vector3(253,HEIGHT+1.9,z-18.),Vector3(422,HEIGHT,z-6.),
			Vector3(526,HEIGHT,z),Vector3(end.x-47,HEIGHT,z+46.),
			Vector3(end.x,HEIGHT,-362),Vector3(end.x,11.35,-310),
			Vector3(end.x,4.45,-274),Vector3(end.x,.336,-243),
			end-Vector3.BACK*15.,end,end+Vector3.BACK*PAD])
	for j in pts.size():
		var a: Vector3 = pts[maxi(0,j-1)]
		var b: Vector3 = pts[j]
		var c: Vector3 = pts[mini(pts.size()-1,j+1)]
		var t: Vector3 = ((b-a).normalized()+(c-b).normalized()).normalized()
		curve.add_point(b,-t*a.distance_to(b)/3.,t*c.distance_to(b)/3.)
	length = curve.get_baked_length()
	crossing = curve.get_closest_offset(Vector3(CROSS.x,1.33,CROSS.y))
	limit = length-PAD
	stops = [frame_at(PAD),frame_at(limit)]

func point_at(m: float) -> Vector3:
	return curve.sample_baked(clampf(m,0.,length),true)

func frame_at(m: float) -> Transform3D:
	var aim := point_at(m+.725)-point_at(m-.725)
	return Transform3D(Basis.looking_at(aim,Vector3.UP,true),point_at(m))

func coach(m: float) -> Transform3D:
	# Keep the long body straight across a change of slope, as if it
	# were suspended by two bogies and not flexed over each spline joint.
	var a := point_at(m-4.34)
	var b := point_at(m+4.34)
	return Transform3D(Basis.looking_at(b-a,Vector3.UP,true),(a+b)*.5+Vector3.UP*BOARD)

func place(i: int,v: Vector3) -> Vector3:
	return stops[i]*v

func conflict(row: Array) -> bool:
	if not row[L.OUT] or C.DATA[row[L.KIND]][C.HEIGHT]<.13: return false
	var pos := L.point(row)
	var half := L.extent(row)
	var left := L.yaw(row)
	for tr in stops:
		var mid: Vector3 = tr*Vector3(-PLATFORM,0,0)
		if L.intersects(pos,half,left,Vector2(mid.x,mid.z),Vector2(4.16,11.4),tr.basis.get_euler().y): return true
	var v := curve.get_closest_point(Vector3(pos.x,HEIGHT,pos.y))
	var d := (Vector2(v.x,v.z)-pos).rotated(left).abs()-half
	return d.max(Vector2.ZERO).length_squared()<TRACK*TRACK

func blocked(rows: Array) -> bool:
	for row in rows:
		if conflict(row): return true
	return false

func survey(rows: Array):
	for j in range(LANES):
		build(j)
		if not blocked(rows): return
	# The common approach is outside the building district. If an old
	# custom save has scenery in it, don't overwrite it or charge the crew.
	id = -1
