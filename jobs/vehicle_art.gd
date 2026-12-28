extends CharacterBody3D
## Local forward is -Z. The seat, forks and tow hook share the wheelbase frame.
const HoistArt = preload("res://jobs/tool_fittings.gd")
enum { MINI, PICKUP, VAN, FORK, DIGGER, CRANE, TOW, CART, TRACTOR, SKATE, TROLLEY, MOWER, BOAT,
	LADDER, SKYLIFT, LOADER, TIPPER, MIXER, FIRE, SWEEPER, ROLLER, DOZER, LOGGER, AUGER, REFUSE }
const NAMES := ["경차","픽업트럭","이삿짐 트럭","지게차","굴삭기","이동식 크레인","견인차","골프 카트","트랙터","전동 킥보드","쇼핑 카트","잔디깎이","보트",
	"사다리차","고소작업차","휠로더","덤프트럭","레미콘","소방 펌프차","노면 청소차","진동 롤러","불도저","집게차","천공기","압축 수거차"]
# width, length, speed, acceleration, steering, seat z, seat floor, cargo count
const DATA := [
	[2.10,3.36,8.8,5.8,0.64,-0.24,0.52,3],
	[2.34,5.18,8.0,5.0,0.43,0.143,1.313,4],
	[2.92,6.55,6.9,3.85,0.32,-2.02,0.98,6],
	[1.94,2.72,4.2,4.1,0.78,0.09,0.73,1],
	[2.68,3.22,2.28,2.7,0.86,-0.06,1.17,0],
	[2.86,4.58,4.5,3.1,0.44,-1.28,1.05,0],
	[2.77,6.4,5.35,3.55,0.34,-2.03,0.86,1],
	[1.94,2.84,5.7,4.4,0.68,0.04,0.48,2],
	[2.52,3.77,4.7,3.4,0.47,0.52,0.88,4],
	[0.68,1.68,9.1,6.0,0.95,0.05,0.24,0],
	[1.12,1.73,5.4,3.5,1.13,0.19,0.42,2],
	[1.62,2.43,4.05,4.8,0.79,0.42,0.56,0],
	[2.51,5.25,6.4,2.7,0.35,0.41,0.54,4],
	[2.76,6.61,6.8,4.1,0.41,-2.08,0.89,0],
	[2.33,3.87,4.3,4,0.61,-1.05,0.67,0],
	[2.67,4.02,5.5,4.1,0.57,0.47,0.84,0],
	[2.92,6.31,6.24,4.21,0.42,-1.93,0.936,4],
	[2.84,6.94,5.79,3.95,0.47,-2.13,0.939,0],
	[2.87,6.37,7.9,5.17,0.49,-1.97,0.917,0],
	[2.34,4.28,5.31,4.52,0.56,-0.946,0.771,0],
	[2.38,3.89,3.98,3.97,0.51,0.644,0.856,0],
	[2.81,4.12,4.62,3.81,0.54,0.35,0.95,0],
	[2.76,5.72,5.91,4.52,0.49,-1.659,0.883,0],
	[2.62,4.98,4.92,3.92,0.44,-1.316,0.889,0],
	[2.83,6.62,6.3,4.48,0.435,-2.083,0.912,0]]
const CREAM := "ffedc2"
const INK := "403740"
const STEEL := "61757d"
const LIGHT := "bddee0"
const GOLD := "ffc258"
const RED := "e95848"
const TONES := ["ed6757","209685","70affa","efad31","f39837","eab12f","347cac","df746f","cf5147","65c9bf","47aa93","77ad48","3199b5",
	"df6552","3bb899","e9ac39","e68041","528fc0","d53e3b","67aa5f","e8b031","ed9d2f","3e977c","8488ca","32a18d"]
var site
var kind := 0
var tone := ""
var spec: Array
var shell := Node3D.new()
var cab_floor: CollisionShape3D
var cab_rest := Transform3D.IDENTITY
var pickup
var fleet_model
var under := Node3D.new()
var glass := []
var controls_cab := preload("res://jobs/cabin.gd").new()
var wheels := []
var lights := []
var steering: Node3D
var tail: Node3D
var head: Node3D
var column: Node3D
var beam: Node3D
var bucket: Node3D
var wire: Node3D
var plate: Node3D
var stands := []
var mode_light: Node3D
var trail: Node3D
var blade: Node3D
var hoist: Node3D
var smoke: Node3D
var blinkers := []

func p(x: float,y: float,z: float) -> Vector3:
	return Vector3(x,y,z)

func piece(root: Node3D,pos: Vector3,sz: Vector3,color: String,r:=0.05) -> MeshInstance3D:
	return site.box(root,pos,sz,color,r)

func dot(root: Node3D,pos: Vector3,sz: Vector3,color: String) -> MeshInstance3D:
	return site.orb(root,pos,sz,color)

func hoop(root: Node3D,pos: Vector3,r: float,w: float,color: String) -> MeshInstance3D:
	var tire := TorusMesh.new()
	tire.ring_segments = 12
	tire.rings = 32
	tire.inner_radius = maxf(0.01,r-w)
	tire.outer_radius = r
	return site.game.piece(root,tire,pos,color)

func rod(root: Node3D,a: Vector3,b: Vector3,tint: String,width:=0.09):
	var part: Node3D = site.cord(root,tint,width)
	site.stretch(part,a,b)
	return part

func wheel(root: Node3D,x: float,z: float,r: float,w: float,steers: bool):
	var spindle: Node3D = site.group(p(x,r,z),root)
	var spin: Node3D = site.group(Vector3.ZERO,spindle)
	var side := signf(x) if x!=0.0 else 1.0
	var core: Node3D = site.post(spin,Vector3.ZERO,r*0.91,w,INK)
	core.rotation.z = PI/2
	for s in [-1,1]:
		hoop(spin,p(w*s*0.29,0,0),r,r*0.64,INK).rotation.z = PI/2
		if x==0.0 or s==side:
			dot(spin,p(s*w*0.505,0,0),p(w*0.3,r*1.15,r*1.15),CREAM)
			dot(spin,p(s*w*0.641,0,0),p(w*0.22,r*0.57,r*0.57),tone)
			for i in 4:
				dot(spin,p(s*w*0.61,sin(i*PI/2)*r*0.4,cos(i*PI/2)*r*0.4),Vector3.ONE*r*0.14,STEEL)
	if r>0.45:
		for i in 14:
			var t := TAU*i/14
			piece(spin,p(0,r*0.97*sin(t),r*0.97*cos(t)),p(w*1.14,0.13,0.076),"514650",0.023).rotation.x = -t
	site.game.batch_props(spin)
	wheels.append([spindle,spin,r,steers])

func pilot_seat(n: Node3D,x: float,z: float,h: float,driver: bool):
	piece(n,p(x,h+0.17,z),p(0.73,0.26,0.66),"9b654c",0.12)
	piece(n,p(x,h+0.48,z+0.35),p(0.75,0.79,0.24),"925840",0.11).rotation.x = 0.13
	piece(n,p(x,h+0.57,z+0.263),p(0.62,0.48,0.14),"cb8658",0.065)
	if driver:
		rod(n,p(x,h+0.27,z-0.57),p(x,h+0.71,z-0.44),INK)
		steering = site.group(p(x,h+0.68,z-0.47),n)
		hoop(steering,Vector3.ZERO,0.247,0.067,INK).rotation.x = -0.52
		piece(steering,Vector3.ZERO,p(0.38,0.051,0.05),STEEL)
		dot(steering,Vector3.ZERO,Vector3.ONE*0.143,CREAM)

func two_seats() -> bool:
	return kind in [MINI,PICKUP,VAN,CRANE,TOW,CART,BOAT] or (kind>=LADDER and kind not in [DOZER,ROLLER,LOADER])

func offset(driver: bool) -> float:
	if not two_seats():
		return -0.5 if kind==DIGGER else 0.0
	return (1 if not driver else -1)*minf(0.54,spec[0]*0.213)

func transparent(panel: MeshInstance3D,alpha: float):
	var mat: StandardMaterial3D = panel.material_override.duplicate()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color.a = alpha
	mat.roughness = 0.24
	panel.material_override = mat
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func cabin(n: Node3D,mid: float,h: float,width: float,depth: float,roof:=true,windows:=true):
	var top := h+1.48
	for s in [-1,1]:
		if roof:
			for t in [-1,1]:
				var pt := p(s*(width*0.5-0.08),h+0.79,mid+t*(depth*0.5-0.075))
				piece(n,pt,p(0.1,1.34,0.12),CREAM,0.043)
		if windows:
			var pivot := controls_cab.door(site.game,n,s,width*1.042,depth-0.052,mid,h,tone)
			var pane := piece(pivot,p(-s*0.09,0.997,depth*0.5-0.026),p(0.045,0.82,depth-0.22),"55a2ae",0.022)
			controls_cab.windows.append(pane)
			transparent(pane,0.22)
			glass.append(pane)
			var wiper = site.group(p(width*s*0.205,h+0.636,mid-depth*0.5+0.03),n)
			controls_cab.wipers.append(wiper)
			piece(wiper,p(-0.143,0.039,0),p(width*0.286,0.044,0.041),INK,0.016).rotation.z = -0.22
			piece(n,p((width/2+0.075)*s,h+0.79,mid-0.53),p(0.21,0.25,0.18),INK)
			piece(n,p((width/2+0.075)*s,h+0.79,mid-0.46),p(0.18,0.21,0.078),LIGHT)
	if roof:
		piece(n,p(0,top,mid),p(width+0.13,0.21,depth+0.19),CREAM,0.103)
	if windows:
		for s in [-1,1]:
			var pane := piece(n,p(0,h+0.997,mid+s*(depth/2-0.07)),p(width-0.21,0.84,0.054),"55a2ae",0.022)
			transparent(pane,0.18)
			glass.append(pane)
	var pair := two_seats()
	pilot_seat(n,offset(true),mid,h,true)
	if pair:
		pilot_seat(n,offset(false),mid,h,false)

func plate_lights(width: float,z: float,y: float):
	for s in [-1,1]:
		var pos := p(width*0.36*s,y,z)
		dot(shell,pos,p(0.37,0.35,0.14),INK)
		lights.append(dot(shell,pos-Vector3.BACK*0.041,p(0.31,0.29,0.19),CREAM))
		blinkers.append(dot(shell,p(width*0.4*s,y,spec[1]/2),p(0.25,0.2,0.14),RED))
	rod(shell,p(-0.21,y,z-0.044),p(0.21,y,z-0.044),INK,0.062)
	piece(shell,p(0,y-0.205,z-0.065),p(0.46,0.14,0.09),GOLD)

func road_body():
	var w: float = spec[0]
	var l: float = spec[1]
	var h: float = spec[6]
	var compact := kind==MINI
	var buggy := kind==CART
	var z: float = spec[5]
	var r := 0.32 if compact or buggy else 0.47
	for s in [-1,1]:
		for d in [-1,1]:
			wheel(under,(w/2-0.11)*s,l*d*0.32,r,0.31 if r<0.4 else 0.41,d==-1)
	piece(shell,p(0,h*0.69,0),p(w,0.38,l),tone,0.15)
	piece(shell,p(0,h*0.57,-l/2),p(w*0.92,0.18,0.22),CREAM,0.089)
	piece(shell,p(0,h*0.87,0),p(w*0.965,0.19,l-0.16),STEEL,0.081)
	piece(shell,p(0,h+0.25,z-0.12),p(w-0.03,0.56,(2.17 if not compact else 2.23) if not buggy else 1.88),tone,0.21)
	piece(shell,p(0,h+0.301,-l/2+0.29),p(w,0.61,0.71),tone,0.24)
	cabin(shell,z,h,w*0.96,1.48 if compact or buggy else 1.94,true,not buggy)
	plate_lights(w,-l/2,h+0.156)
	if kind in [VAN,TOW,CRANE] or kind>=LADDER:
		for k in [-1,1]:
			dot(shell,p(k*0.61,h+1.72,z),p(0.26,0.27,0.26),GOLD)
			piece(shell,p(k*0.61,h+1.596,z),p(0.3,0.081,0.29),INK)
	if kind==CRANE or kind>=LADDER:
		return
	var length := 0.92 if buggy else 1.11 if compact else 3.63 if kind==VAN else 4.06 if kind==TOW else 2.9
	var box_center := l/2-length/2
	plate = site.group(p(0,h,box_center),shell)
	piece(plate,Vector3.ZERO,p(w*0.965,0.162,length),STEEL if kind==TOW else "c58f5d",0.076)
	for j in 7:
		piece(plate,p((j-3)*w*0.126,0.084,0),p(w*0.112,0.03,length-0.04),"a4b4ba" if kind==TOW else "eebc7d",0.013)
	tail = site.group(p(0,0.04,length/2),plate)
	if kind==VAN:
		for side in [-1,1]:
			var wall := piece(plate,p((w/2-0.076)*side,1.35,0),p(0.15,2.72,length),CREAM,0.071)
			transparent(wall,0.64)
			for step in [0.23,0.39,2.41]:
				piece(plate,p(w*0.5*side,step,0),p(0.086,0.105,length),tone)
		var roof := piece(plate,p(0,2.66,0),p(w,0.21,length),CREAM,0.1)
		transparent(roof,0.27)
		piece(plate,p(0,1.35,-length*0.5),p(w,2.72,0.19),tone)
		piece(tail,p(0,0,0.61),p(w*0.98,0.14,1.4),STEEL)
		for x in 10:
			piece(tail,p(w*0.09*(x-4.5),0.075,1.2),p(0.127,0.048,0.17),GOLD,0.01).rotation.y = 0.42
	elif kind==TOW:
		for k in [-1,1]:
			piece(plate,p(k*1.16,0.11,0),p(0.107,0.19,length),RED)
			piece(tail,p(k*0.71,0,0.65),p(0.61,0.13,1.41),STEEL)
		piece(plate,p(0,0.24,-1.79),p(0.96,0.43,0.48),INK)
		bucket = site.group(Vector3.ZERO)
		wire = site.cord(site,INK,0.06)
		dot(bucket,Vector3.ZERO,Vector3.ONE*0.25,GOLD)
	else:
		for k in [-1,1]:
			piece(plate,p((w/2-0.1)*k,0.24,0),p(0.16,0.46,length),tone,0.075)
			piece(plate,p((w/2-0.1)*k,0.485,0),p(0.177,0.08,length),CREAM)
		piece(tail,p(0,0.22,0),p(w-0.12,0.43,0.13),tone)
		piece(tail,p(0,0.39,0.08),p(0.52,0.079,0.05),INK)
		if compact:
			head = site.group(p(0,0.18,-0.21),plate)
			piece(head,p(0,0.27,0),p(w*0.75,0.62,0.22),"a56442",0.096)

func industrial():
	if kind==FORK:
		for s in [-1,1]:
			for z in [-0.88,0.84]:
				wheel(under,s*0.82,z,0.38,0.36,z>0)
		piece(shell,p(0,0.54,0),p(1.84,0.55,2.64),tone,0.19)
		piece(shell,p(0,0.93,0.92),p(1.86,0.81,0.88),tone,0.22)
		cabin(shell,0.08,0.73,1.55,1.38,true,false)
		column = site.group(p(0,0.19,-1.24),shell)
		for side in [-1,1]:
			piece(column,p(side*0.645,1.47,0),p(0.17,3.07,0.21),INK)
			piece(column,p(side*0.437,1.46,-0.1),p(0.12,2.91,0.16),STEEL)
		piece(column,p(0,2.98,0),p(1.46,0.17,0.23),INK)
		plate = site.group(p(0,0,-0.15),column)
		piece(plate,p(0,0.245,0),p(1.56,0.47,0.18),tone)
		for side in [-1,1]:
			piece(plate,p(side*0.44,0.34,-0.11),p(0.18,0.72,0.14),STEEL)
			piece(plate,p(side*0.44,0,-0.79),p(0.18,0.093,1.53),STEEL)
			piece(plate,p(side*0.44,0,-1.51),p(0.187,0.099,0.17),GOLD)
		bucket = site.group(p(0,0.13,-0.77),plate)
		return
	var crane := kind==CRANE
	if crane and not fleet_model:
		road_body()
	if crane:
		for side in [-1,1]:
			for z in [-0.64,1.67]:
				var leg: Node3D = site.group(p(side*1.14,0.57,z),shell)
				stands.append([leg,side])
				piece(leg,p(side*0.39,0,0),p(1.68,0.24,0.29),STEEL)
				for i in 4:
					piece(leg,p(side*(0.38+i*0.19),0,0),p(0.09,0.245,0.293),GOLD)
				site.post(leg,p(side*1.13,-0.22,0),0.132,0.6,INK)
				site.post(leg,p(side*1.13,-0.49,0),0.31,0.15,GOLD)
	else:
		for s in [-1,1]:
			piece(under,p(s*1.0,0.39,0),p(0.65,0.82,3.32),INK,0.324)
			for k in 4:
				site.post(under,p(s*1.324,0.4,(k-1.5)*0.74),0.302,0.072,STEEL).rotation.z = PI/2
				dot(under,p(s*1.36,0.4,(k-1.5)*0.74),Vector3.ONE*0.23,tone)
			for k in 11:
				piece(under,p(s*1.02,0.07,(k-5)*0.27),p(0.645,0.138,0.13),STEEL)
		piece(shell,p(0,0.78,0),p(2.06,0.41,2.75),tone,0.17)
	site.post(shell,p(0,1.05,0.83 if crane else 0),0.93,0.23,INK)
	head = site.group(p(0,1.15,0.83 if crane else 0),shell)
	piece(head,p(0,0.36,0.58),p(2.05,0.75,1.43),tone,0.22)
	for j in 6:
		piece(head,p((j-2.5)*0.255,0.37,1.29),p(0.115,0.32,0.06),INK)
	if crane:
		HoistArt.attach(head,"craneBase")
	else:
		pilot_seat(head,-0.5,-0.08,0.03,true)
		for s in [-1,1]:
			for k in [-1,1]:
				piece(head,p(-0.5+s*0.58,0.68,k*0.69-0.12),p(0.105,1.4,0.105),INK)
		piece(head,p(-0.5,1.46,-0.12),p(1.38,0.23,1.73),CREAM,0.115)
	column = site.group(p(0.0 if crane else 0.54,0.62,-0.15),head)
	piece(column,p(0,0,-1.73),p(0.53,0.61,3.83),tone,0.14)
	piece(column,p(0,0.31,-1.81),p(0.43,0.065,2.6),CREAM)
	for k in [0,-3.42]:
		site.post(column,p(0,0,k),0.25,0.62,STEEL).rotation.z = PI/2
	rod(column,p(0,-0.3,-0.5),p(0,-0.7,-2.7),STEEL,0.14)
	beam = site.group(p(0,0,-3.3),column)
	if crane:
		piece(beam,p(0,0,2.07),p(0.33,0.33,4.38),STEEL)
		piece(beam,p(0,0,-0.12),p(0.46,0.47,0.41),GOLD)
		HoistArt.attach(beam,"sheave")
		hoist = site.group(p(0,0,-0.24),beam)
		wire = site.cord(site,INK,0.065)
		bucket = site.group(Vector3.ZERO)
		if not HoistArt.attach(bucket,"pulley"):
			piece(bucket,p(0,0.18,0),p(0.48,0.49,0.31),GOLD,0.14)
			hoop(bucket,p(0,-0.13,0),0.21,0.104,INK).rotation.x = PI/2
		plate = site.group(p(0,-0.04,0),bucket)
		site.post(plate,p(0,-0.073,0),0.51,0.29,RED)
		site.post(plate,p(0,-0.24,0),0.51,0.108,STEEL)
		HoistArt.attach(plate,"magnetHousing")
	else:
		piece(beam,p(0,0,-1.23),p(0.325,0.45,2.69),tone)
		piece(beam,p(0,0.32,-1.19),p(0.167,0.145,2.1),STEEL)
		bucket = site.group(p(0,0,-2.49),beam)
		piece(bucket,p(0,0.08,0),p(1.11,0.77,0.29),INK,0.13)
		piece(bucket,p(0,-0.26,0.28),p(1.11,0.17,0.85),STEEL)
		for k in range(-2,3):
			piece(bucket,p(k*0.214,-0.26,0.81),p(0.13,0.15,0.31),INK)

func garden_body():
	var big := kind==TRACTOR
	var w: float = spec[0]
	for s in [-1,1]:
		wheel(under,s*(w*0.5-0.16),-1.17 if big else -0.83,0.42 if big else 0.22,0.36 if big else 0.22,true)
		wheel(under,s*(w*0.5-0.16),1.02 if big else 0.69,0.74 if big else 0.39,0.54 if big else 0.31,false)
		piece(shell,p(s*(w*0.5-0.21),1.54 if big else 0.83,0.97 if big else 0.65),p(0.64 if big else 0.42,0.15,1.1),tone,0.073)
	if big:
		piece(under,p(0,0.41,-1.17),p(w*0.84,0.19,0.19),STEEL)
		piece(under,p(0,0.49,-1.17),p(0.63,0.36,0.43),INK)
	piece(shell,p(0,0.66 if big else 0.4,0),p(w*0.65,0.35,spec[1]*0.89),INK)
	piece(shell,p(0,1.07 if big else 0.62,-0.84 if big else -0.48),p(w*0.57,0.91 if big else 0.6,1.72 if big else 0.98),tone,0.201)
	for k in 5:
		piece(shell,p(0,0.99-0.086*k if big else 0.62-0.051*k,-1.7 if big else -0.967),p(0.81 if big else 0.58,0.039,0.04),INK)
	pilot_seat(shell,0,spec[5],spec[6],true)
	plate_lights(w*0.56,-1.7 if big else -0.965,1.24 if big else 0.75)
	if big:
		for side in [-1,1]:
			piece(shell,p(0.73*side,1.64,1.11),p(0.094,1.6,0.11),INK)
		piece(shell,p(0,2.44,0.62),p(1.91,0.187,1.78),CREAM,0.09)
		site.post(shell,p(0.45,1.82,-1.16),0.088,1.24,INK)
		site.post(shell,p(0.45,2.44,-1.16),0.142,0.093,STEEL)
		blade = site.group(p(0,0.46,-2.19),shell)
		piece(blade,Vector3.ZERO,p(3.24,0.92,0.31),GOLD,0.15)
		piece(blade,p(0,-0.37,-0.16),p(3.24,0.14,0.22),INK)
		for i in 10:
			piece(blade,p((i-4.5)*0.312,0.29,-0.14),p(0.143,0.241,0.065),CREAM).rotation.z = 0.49
		trail = site.group(position+Vector3.BACK*3.88)
		rod(trail,p(0,0.5,-2.18),p(0,0.5,-1.12),INK,0.22)
		piece(trail,p(0,0.71,0),p(2.1,0.23,2.36),"c5874e",0.111)
		for k in [-1,1]:
			wheel(trail,k*1.09,0.16,0.43,0.33,false)
			for rise in [0.93,1.2]:
				piece(trail,p(k, rise,0),p(0.11,0.18,2.36),"c5874e")
				piece(trail,p(0,rise,1.13*k),p(2.11,0.18,0.103),"c5874e")
			for j in [-1,1]:
				piece(trail,p(k,1.05,j*1.14),p(0.131,0.63,0.131),CREAM)
	else:
		blade = site.group(p(0,0.21,-0.12),shell)
		piece(blade,Vector3.ZERO,p(2.09,0.239,0.98),GOLD,0.11)
		for side in [-1,1]:
			site.post(blade,p(side*0.81,0,0),0.47,0.28,GOLD)
		bucket = site.group(Vector3.ZERO,blade)
		piece(bucket,p(0,-0.116,0),p(1.56,0.11,0.15),STEEL)
		piece(shell,p(0,0.89,1.14),p(1.18,0.51,0.61),INK,0.19)
		plate = piece(shell,p(0,0.92,1.46),p(0.89,0.193,0.044),"8ddd58")

func light_body():
	if kind==SKATE:
		for d in [-1,1]:
			wheel(under,0,d*0.65,0.23,0.125,d<0)
		piece(shell,p(0,0.225,0.06),p(0.46,0.126,1.31),tone,0.061)
		piece(shell,p(0,0.291,0.06),p(0.323,0.045,1.05),INK,0.019)
		rod(shell,p(0,0.24,-0.66),p(0,1.23,-0.5),STEEL,0.11)
		steering = site.group(p(0,1.27,-0.49),shell)
		piece(steering,Vector3.ZERO,p(0.93,0.105,0.092),tone)
		for s in [-1,1]:
			piece(steering,p(s*0.35,0,0),p(0.25,0.119,0.137),INK)
		lights.append(dot(steering,p(0,0,-0.087),p(0.15,0.15,0.12),CREAM))
		blinkers.append(dot(shell,p(0,0.37,0.79),p(0.18,0.13,0.13),RED))
		return
	for s in [-1,1]:
		for t in [-1,1]:
			wheel(under,s*0.439,t*0.677,0.163,0.113,t<0)
			rod(shell,p(s*0.48,0.22,t*0.677),p(s*0.48,0.48,t*0.677),INK,0.073)
	piece(shell,p(0,0.43,0),p(1.091,0.116,1.71),tone)
	for k in range(4):
		for s in [-1,1]:
			piece(shell,p(s*0.527,0.53+k*0.179,0),p(0.043,0.045,1.58),STEEL)
			piece(shell,p(0,0.53+k*0.179,s*0.79),p(1.102,0.049,0.052),STEEL)
			piece(shell,p((k-1.5)*0.303,0.762,0.79*s),p(0.031,0.62,0.042),LIGHT)
	for s in [-1,1]:
		for k in 7:
			piece(shell,p(s*0.527,0.768,(k-3)*0.235),p(0.031,0.63,0.042),STEEL)
		rod(shell,p(s*0.501,0.34,0.65),p(s*0.501,1.27,0.953),tone,0.087)
	piece(shell,p(0,1.27,0.97),p(1.26,0.126,0.138),RED)
	site.game.batch_props(shell)

func skiff():
	# Broad stern and a tapering, high bow.
	for k in 11:
		var w := 2.43-1.97*pow(maxf(0.0,(k-5)*0.2),1.7)
		var z := (5-k)*0.46
		var h := maxf(0,k-7)*0.044
		piece(shell,p(0,0.2+h,z),p(w,0.54,0.69),tone,0.219)
		piece(shell,p(0,0.498+h,z),p(w*0.94,0.119,0.46),"dea165")
		for s in [-1,1]:
			piece(shell,p(w*s*0.455,0.67+h,z),p(0.159,0.46,0.49),CREAM)
			piece(shell,p(w*s*0.455,0.91+h,z),p(0.182,0.1,0.48),RED)
	for s in [-1,1]:
		for z in [-1.32,0.28,1.52]:
			dot(shell,p(1.236*s,0.54,z),p(0.36,0.77,0.39),CREAM)
			rod(shell,p(1.203*s,0.83,z),p(1.045*s,0.99,z),INK,0.055)
	cabin(shell,0.41,0.54,1.96,1.43,false,false)
	piece(shell,p(0,0.75,2.42),p(0.71,0.86,0.59),INK,0.17)
	hoop(shell,p(0,1.23,2.36),0.473,0.15,RED).rotation.x = PI/2
	site.game.batch_props(shell)
	lights.append(dot(shell,p(0,1.19,-2.28),Vector3.ONE*0.25,CREAM))

func sync_roof():
	if not cab_floor: return
	var desired := shell.transform*cab_rest
	if not cab_floor.transform.is_equal_approx(desired): cab_floor.transform = desired

func build(where,model: int,origin: Vector3,yaw: float):
	site = where
	kind = model
	tone = TONES[kind]
	spec = DATA[kind]
	transform = Transform3D(Basis(Vector3.UP,yaw),origin)
	motion_mode = MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 1|2|preload("res://village/road_body.gd").SOFT
	add_child(under)
	add_child(shell)
	var high := 0.77 if kind in [SKATE,MOWER,TROLLEY] else .74 if kind in [TIPPER,SKYLIFT] else 1.44
	if kind==PICKUP:
		pickup = preload("res://jobs/pickup.gd").new()
		if not pickup.build(self):
			pickup = null
	if not pickup:
		site.game.solid(self,p(0,0.22+high*0.5,0),p(spec[0]-0.04,high,spec[1]-0.04))
	if kind!=PICKUP:
		fleet_model = preload("res://jobs/fleet_model.gd").new()
		if not fleet_model.build(self):
			fleet_model = null
	if fleet_model:
		# The shared road cab in build_fleet.seats extends above the chassis.
		# Cover just the cab so a boom can still pass above an empty bed.
		if kind in [MINI,VAN,TOW,CART,LADDER,SKYLIFT,TIPPER,MIXER,FIRE,REFUSE]:
			var top: float = spec[6]+1.63
			var depth := 1.515 if kind in [MINI,CART] else 1.785
			cab_floor = site.game.solid(self,p(0,(top+high+.22)*.5,spec[5]),p(spec[0]*.973,top-high-.22,depth))
		if kind==CRANE:
			industrial()
	else:
		match kind:
			FORK,DIGGER,CRANE:
				industrial()
			TRACTOR,MOWER:
				garden_body()
			SKATE,TROLLEY:
				light_body()
			BOAT:
				skiff()
			SKYLIFT,LOADER,ROLLER,DOZER:
				pass
			_:
				if not pickup:
					road_body()
	if cab_floor: cab_rest = cab_floor.transform
	mode_light = site.group(p(0,2.21 if kind==SKATE else 2.94,0),shell)
	if kind in [FORK,DIGGER,CRANE,TOW,TRACTOR] or kind>=LADDER:
		dot(mode_light,p(0,-0.21,0),p(0.22,0.147,0.22),GOLD)
