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
const WHITE := "fff4db"
const IRON := "363446"

static func long_load(i: int) -> bool:
	return DATA[i][2].x > 1.25

static func heavy(i: int) -> bool:
	return DATA[i][1]>30

static func legs(g,n,size: Vector3,h: float,color: String) -> void:
	for x in [-1,1]:
		for z in [-1,1]:
			g.box(n,Vector3(x*(size.x/2-0.135),h/2,z*(size.z/2-0.13)),Vector3(0.136,h,0.136),color)

static func model(g, parent: Node3D, i: int) -> Node3D:
	if i==0:
		g.couch_model(parent)
		return parent
	var size: Vector3 = DATA[i][2]
	var color: String = DATA[i][3]
	var n: Node3D = g.group(parent,Vector3.DOWN*size.y*0.5)
	var h := size.y
	var w := size.x
	var d := size.z
	match i:
		1,7,17:
			g.box(n,Vector3(0,h/2+0.06,0),Vector3(w,h-0.12,d),color,0.07)
			legs(g,n,size,0.18,IRON)
			var count := 3 if i==1 else 1
			for j in count:
				var x := (j-(count-1)*0.5)*w/count
				for k in 2:
					var y := 0.15+(k+0.5)*(h-0.18)/2
					g.box(n,Vector3(x,y,d*0.5),Vector3(w/count-0.09,(h-0.25)*0.5,0.06),"cf9468" if i!=7 else "8dcac1")
					g.box(n,Vector3(x,y,d*0.5+0.05),Vector3(0.20,0.052,0.05),WHITE)
		2:
			legs(g,n,size,0.33,IRON)
			g.box(n,Vector3(0,0.44,0),Vector3(w,0.45,d),color,0.2)
			g.box(n,Vector3(0,0.81,-0.29),Vector3(w,0.68,0.38),color,0.18)
			g.box(n,Vector3(0,0.64,0.10),Vector3(0.81,0.16,0.74),"ffcb71",0.08)
			for s in [-1,1]:
				g.box(n,Vector3(0.45*s,0.64,0),Vector3(0.21,0.38,0.93),color,0.1)
		3:
			g.cylinder(n,Vector3(0,0.07,0),0.31,0.14,"886442")
			g.cylinder(n,Vector3(0,0.79,0),0.041,1.46,"98663c")
			var shade: MeshInstance3D = g.cylinder(n,Vector3(0,1.60,0),0.35,0.44,color)
			shade.mesh.top_radius = 0.20
			g.cylinder(n,Vector3(0,1.39,0),0.356,0.058,WHITE)
			g.ball(n,Vector3(0,1.36,0),Vector3.ONE*0.21,"ffd889")
		4,5,10,14:
			legs(g,n,size,h-0.07,"775139")
			if i in [4,14]:
				g.cylinder(n,Vector3(0,h-0.08,0),w*0.5,0.16,color)
				g.cylinder(n,Vector3(0,h-0.05,0),w*0.51,0.028,WHITE)
			else:
				g.box(n,Vector3(0,h-0.08,0),Vector3(w,0.16,d),color,0.07)
				if i==5:
					g.box(n,Vector3(0.55,h-0.28,0),Vector3(0.76,0.32,d-0.08),"804a32")
					g.box(n,Vector3(0.55,h-0.28,d/2),Vector3(0.23,0.08,0.12),WHITE)
				else:
					g.box(n,Vector3(0,h+0.01,0),Vector3(0.45,0.034,d+0.02),"e38960")
		6:
			g.box(n,Vector3(0,h/2,-0.34),Vector3(w,h,0.11),"604331")
			for s in [-1,1]:
				g.box(n,Vector3(s*(w/2-0.06),h/2,0),Vector3(0.12,h,d),color)
			for k in 4:
				g.box(n,Vector3(0,0.062+k*0.61,0),Vector3(w,0.118,d),color)
			for j in 7:
				var level := j%3
				g.box(n,Vector3(-0.62+0.19*j,0.33+level*0.61,0),Vector3(0.16,0.42,0.43),LIGHTS[j%4])
		8:
			g.box(n,Vector3(0,h/2,0),size,color,0.07)
			g.box(n,Vector3(0,h/2,0.276),Vector3(0.52,h-0.12,0.04),IRON)
			for j in 2:
				var r := 0.213 if j==0 else 0.13
				g.cylinder(n,Vector3(0,0.382+j*0.48,0.31),r,0.055,"77788b").rotation.x=PI/2
				g.ball(n,Vector3(0,0.382+j*0.48,0.35),Vector3(r,r,0.09),IRON)
		9:
			g.box(n,Vector3(0,0.115,0),Vector3(w,0.23,d),color,0.08)
			g.box(n,Vector3(0,0.25,-0.172),Vector3(w,0.35,0.34),color,0.11)
			g.cylinder(n,Vector3(0,0.38,-0.19),0.072,0.85,IRON).rotation.z=PI/2
			for j in 7:
				g.cylinder(n,Vector3((j-3)*0.086,0.25,0.19),0.036,0.065,WHITE)
		11,15:
			g.box(n,Vector3(0,h/2,-0.035),Vector3(w,h,d-0.06),color,0.12)
			for s in [-1,1]:
				if i==11:
					g.box(n,Vector3(0,h/2+s*h*0.238,d/2-0.042),Vector3(w-0.075,h/2-0.065,0.15),"b1dbc7",0.066)
					g.box(n,Vector3(-w*0.34,h/2+s*0.3,d/2+0.067),Vector3(0.075,0.32,0.126),WHITE)
				else:
					g.box(n,Vector3(s*w/4,h/2,d/2-0.03),Vector3(w/2-0.067,h-0.16,0.116),"be8264")
					g.ball(n,Vector3(s*0.12,h*0.48,d/2+0.053),Vector3.ONE*0.12,"ffc74a")
		12,13:
			g.box(n,Vector3(0,h/2,0),size,color,0.075)
			for s in [-1,1]:
				g.cylinder(n,Vector3(s*0.28,h-0.13,d/2),0.072,0.095,IRON).rotation.x=PI/2
			if i==12:
				g.box(n,Vector3(0,0.45,d/2),Vector3(0.79,0.54,0.05),IRON)
				for s in [-1,1]:
					g.cylinder(n,Vector3(s*0.225,h,0),0.18,0.036,IRON)
			else:
				g.cylinder(n,Vector3(0,0.5,d/2),0.41,0.09,WHITE).rotation.x=PI/2
				g.ball(n,Vector3(0,0.5,d/2+0.06),Vector3(0.68,0.68,0.15),"3c7081")
		16:
			legs(g,n,size,0.3,WOOD_COLOR)
			g.box(n,Vector3(0,0.32,0),Vector3(w,0.32,d),color,0.13)
			g.box(n,Vector3(0,0.54,0),Vector3(w,0.27,d),WHITE,0.11)
			g.box(n,Vector3(-0.38,0.69,0),Vector3(1.48,0.15,d+0.08),"eb9d8a",0.074)
			g.box(n,Vector3(0.76,0.76,0),Vector3(0.54,0.29,0.94),"ffe6a9",0.14)
		18:
			g.cylinder(n,Vector3(0,0.245,0),0.31,0.49,color).mesh.bottom_radius=0.21
			g.cylinder(n,Vector3(0,0.474,0),0.34,0.108,WHITE)
			for j in 5:
				var stem: Node3D = g.group(n,Vector3(0,0.47,0))
				stem.rotation.y = j*TAU/5.0
				g.ball(stem,Vector3(0.116,0.32,0),Vector3(0.30,0.85,0.23),"5b9e62" if j%2 else "89bb65").rotation.z=-0.48
		19:
			g.box(n,Vector3(0,0.51,0),Vector3(w,0.86,d),color,0.14)
			g.box(n,Vector3(0,0.98,0),Vector3(0.36,0.15,0.11),IRON)
			for s in [-1,1]:
				g.box(n,Vector3(s*0.225,0.51,0),Vector3(0.083,0.873,d+0.02),WHITE)
				g.ball(n,Vector3(s*0.30,0.10,0),Vector3.ONE*0.185,IRON)
	return n

const WOOD_COLOR := "ab6749"
