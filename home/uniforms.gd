extends RefCounted
## A completed trade adds a ready-made pattern to the book. The pin follows
## that pattern (including dyes) across seats, old towns and both mannequins.
## No career information or extra fields are needed by the peer.
const NAMES := ["물방울 사육사","한밤의 조율사","들꽃 예식장","필름 감독","산딸기 제과사","연둣빛 구조반","주황 구명복","금빛 악대","바위산 정비반","솔잎 제재소","파도 물놀이장","구름 비행사","강철 다리팀","서풍 기술자","달조개 항해사"]
const SETS := [
	[4,3,10,2,6,8,11,1,7,9],
	[6,6,2,1,5,12,11,12,11,5],
	[8,4,8,3,4,1,5,5,2,1],
	[7,1,3,7,3,12,4,12,2,3],
	[5,7,7,2,7,5,11,1,11,5],
	[9,2,6,2,3,10,11,11,9,2],
	[3,3,5,4,0,3,12,3,1,7],
	[6,5,10,1,5,4,1,4,2,6],
	[10,2,9,4,3,7,11,2,12,3],
	[2,2,4,0,3,9,11,11,0,9],
	[3,4,5,3,7,8,1,2,1,10],
	[4,6,6,4,5,1,11,8,11,7],
	[10,5,9,7,6,2,12,1,12,11],
	[11,5,3,2,2,9,3,9,1,1],
	[6,3,7,2,6,1,8,9,8,4],
]
const COUPLES := ["딸기와 우유","해 질 무렵의 항해","공원 야구단","봄날의 들꽃"]
const PAIRS := [
	[[1,5,8,2,4,5,1,5,11,1],[1,5,8,2,4,1,5,1,11,5]],
	[[4,6,10,4,6,7,11,1,2,8],[4,6,10,4,6,3,11,12,2,5]],
	[[7,1,3,2,1,8,1,7,7,0],[7,1,3,2,1,2,1,4,4,0]],
	[[8,4,8,3,4,6,1,6,11,5],[8,4,8,3,4,10,1,10,11,2]]
]

static func pattern(look: Array) -> int:
	if look.size()!=11: return -1
	var base := look.slice(0,10)
	for j in SETS.size():
		if base==SETS[j]: return j
	return -1

static func pin(g,d: Dictionary,look: Array):
	var i := pattern(look)
	if d.get("badge_id",-1)==i: return
	if is_instance_valid(d.get("badge")):
		d.badge.hide()
		d.badge.queue_free()
		d.erase("badge")
	d.badge_id = i
	if i<0: return
	var root: Node3D = g.group(d.rig.torso,Vector3(-.184,.061,.341))
	d.badge = root
	root.name = "TradePin"
	root.rotation.y = -.36
	var tint: String = ["3fa6ad","486389","cd6756","e4982e","607755"][i%5]
	var edge: String = "ffdb80"
	for side in [-1.,1.]:
		g.box(root,Vector3(.021*side,-.057,.013),Vector3(.044,.084,.016),tint,.008).rotation.z = side*.32
	g.ball(root,Vector3(0,0,.02),Vector3(.14,.14,.049),edge)
	g.ball(root,Vector3(0,0,.039),Vector3(.113,.113,.026),tint)
	var at := Vector3(0,0,.054)
	match i/5:
		0:
			for side in [-1,1]:
				g.ball(root,at+Vector3(side*.01,0,0),Vector3(.035,.062,.012),"fff9dd").rotation.z = -side*.66
		1:
			for p in 4:
				var angle := PI*p*.25
				g.box(root,at,Vector3(.012,.076,.011),"fff9dd",.003).rotation.z = angle
		_:
			for j in 3:
				var r := TAU*j/3.
				g.ball(root,at+Vector3(-sin(r)*.021,cos(r)*.021,0),Vector3(.021,.049,.013),"fff9dd").rotation.z = r
	g.batch_props(root)
