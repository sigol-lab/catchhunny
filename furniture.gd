extends RefCounted

# Name, mass, collision envelope, finish. Local origin is the centre of the envelope.
const DATA := [
	["소파",42,Vector3(2.39,1.06,1.12),"e16a4c"],
	["TV 장식장",37,Vector3(2.14,0.77,0.85),"985d3d"],
	["안락의자",16,Vector3(1.07,1.14,0.99),"e5a549"],
	["장스탠드",7,Vector3(0.67,1.82,0.67),"e17253"],
	["원형 테이블",18,Vector3(1.06,0.72,1.06),"a86b42"],
	["책상",41,Vector3(2.23,1.03,0.98),"aa724e"],
	["책장",52,Vector3(1.82,1.96,0.79),"89563d"],
	["바퀴 서랍",23,Vector3(0.86,0.96,0.83),"558d85"],
	["스피커",14,Vector3(0.59,1.16,0.57),"5f4436"],
	["타자기",8,Vector3(0.77,0.46,0.67),"72ada6"],
	["식탁",46,Vector3(2.22,1.01,1.19),"ae7540"],
	["냉장고",54,Vector3(1.16,2.07,1.07),"92c2b1"],
	["가스레인지",24,Vector3(0.97,1.05,0.84),"d1e0d9"],
	["세탁기",49,Vector3(1.11,1.13,1.05),"b5cbd1"],
	["스툴",8,Vector3(0.70,0.82,0.70),"f2aa37"],
	["옷장",55,Vector3(1.91,2.09,0.92),"9e6855"],
	["침대",50,Vector3(2.34,0.92,1.17),"c57975"],
	["협탁",17,Vector3(0.95,0.82,0.72),"b77953"],
	["화분",9,Vector3(0.71,1.28,0.71),"cc644a"],
	["여행 가방",15,Vector3(0.89,1.10,0.56),"cf7a61"]
]
const ROOMS := ["거실","서재","주방","침실"]
const COLORS := ["cf583c","177a73","a26b14","865398"]
const LIGHTS := ["ffd2ae","a8e0c9","ffe3a2","e2bcea"]

static func long_load(i: int) -> bool:
	return DATA[i][2].x > 1.25

static func heavy(i: int) -> bool:
	return DATA[i][1]>30

static func legs(g,n,size: Vector3,h: float,color: String) -> void:
	for x in [-1,1]:
		for z in [-1,1]:
			g.box(n,Vector3(x*(size.x/2-0.135),h/2,z*(size.z/2-0.13)),Vector3(0.136,h,0.136),color)

# Indices are network and save identifiers. All mesh origins coincide
# with the centres of their collision boxes, including the loose sofa.
const SHAPES := [
	"sofa","console","chair","lamp","tea","desk","books","rollers","monitor","type",
	"dining","fridge","stove","washer","stool","closet","bed","nightstand","pot","case"
]
const PARCELS := ["carry_post","carry_glass","carry_chest"]

static func model(g,parent: Node3D,i: int,custom:="") -> MeshInstance3D:
	var key: String = "carry_"+SHAPES[i]
	var tint := "" if custom.is_empty() else "#"+custom
	if g.field_art.stamp(parent,"moving",key,Transform3D.IDENTITY,95.,true,false,tint):
		return parent.get_child(-1)
	return null
