extends RefCounted
## Linkages use actual hardpoints on the chassis and moving tool. A hydraulic
## cylinder consists of a fixed-length barrel and a separate sliding piston.
const Fittings = preload("res://jobs/tool_fittings.gd")
const V = preload("res://jobs/vehicle_art.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const INK := V.INK
const STEEL := V.STEEL
const CREAM := V.CREAM
const GOLD := V.GOLD
const RED := V.RED
const SILVER := "c8d5d3"
var r
var site
var color := ""
var body: Node3D
var arms := []
var rods := []
var drums := []
var props := []
var particles := []
var flashing := []
var clearances := []
var shaft: Node3D
var cap: Node3D
var load_skin: Node3D
var spray: Node3D
var pad: Node3D
var spin := 0.0
var platform: Node3D

func v(x: float,y: float,z: float) -> Vector3:
	return Vector3(x,y,z)

func node(n: Node3D,p:=Vector3.ZERO) -> Node3D:
	return site.group(p,n)

func b(n: Node3D,p: Vector3,w: float,h: float,d: float,t: String,radius:=0.06) -> MeshInstance3D:
	return site.box(n,p,Vector3(w,h,d),t,radius)

func c(n: Node3D,p: Vector3,rad: float,h: float,t: String,rot:=Vector3.ZERO) -> Node3D:
	var stem: Node3D = site.post(n,p,rad,h,t)
	stem.rotation = rot
	return stem

func o(n: Node3D,p: Vector3,w: float,h: float,d: float,t: String) -> Node3D:
	return site.orb(n,p,v(w,h,d),t)

func hinge(a: Node3D,pa: Vector3,bp: Node3D,pb: Vector3,barrel: float,width:=0.147):
	# Scale the complete gland and barrel together. The inner rod follows
	# the second pin. Existing beam and contact calculations are unchanged.
	var tube := Fittings.attach(r,"cylinder")
	var piston := Fittings.attach(r,"rod")
	var tube_scale := width
	var rod_scale := width*.653
	if not tube:
		tube = site.post(r,Vector3.ZERO,width,1,STEEL)
		tube_scale = 1.
	if not piston:
		piston = site.post(r,Vector3.ZERO,width*.653,1,SILVER)
		rod_scale = 1.
	rods.append([tube,piston,a,pa,bp,pb,barrel,tube_scale,rod_scale])
	for pos in [[a,pa],[bp,pb]]:
		c(pos[0],pos[1],width*1.27,width*2.53,INK,Z*PI/2)

func beam(n: Node3D,a: Vector3,end: Vector3,radius:=1.):
	var d := end-a
	n.position = (a+end)*0.5
	n.visible = d.length()>0.001
	if n.visible:
		n.basis = Basis(Quaternion(Y,d.normalized())).scaled_local(v(radius,d.length(),radius))

func hydraulics():
	for data in rods:
		var a: Vector3 = r.to_local(data[2].to_global(data[3]))
		var end: Vector3 = r.to_local(data[4].to_global(data[5]))
		beam(data[0],a,a+(end-a).limit_length(data[6]),data[7])
		beam(data[1],a,end,data[8])

func init(rig):
	r = rig
	site = r.site
	color = r.tone
	body = r.shell
	match r.kind:
		V.FORK:
			hinge(r.column,Y*0.023,r.plate,Z*0.08+Y*0.36,0.41,0.103)
		V.DIGGER:
			hinge(r.head,v(0.537,0.39,-0.974),r.column,v(0,-0.26,-2.467),1.39,0.136)
			hinge(r.column,v(0,0.381,-0.677),r.beam,v(0,0.311,-0.653),1.94,0.137)
			hinge(r.beam,v(0,-0.245,-0.522),r.bucket,v(0,0.396,-0.291),1.218,0.094)
			if not r.fleet_model:
				for s in [-1,1]:
					b(r.bucket,Vector3(s*0.539,-0.068,0.273),0.086,0.516,0.696,STEEL).rotation.x = -0.27
		V.LADDER:
			ladder()
		V.SKYLIFT:
			short_base()
			scissor()
		V.LOADER:
			short_base()
			loader()
		V.TIPPER:
			tipper()
		V.MIXER:
			mixer()
		V.FIRE:
			fire()
		V.SWEEPER:
			sweeper()
		V.ROLLER:
			short_base()
			roller()
		V.DOZER:
			short_base()
			dozer()
		V.LOGGER:
			logger()
		V.AUGER:
			auger()
		V.REFUSE:
			refuse()
	if r.kind>=V.LADDER:
		for side in [-1,1]:
			var p := v(side*0.63,r.spec[6]+1.724,r.spec[5])
			if r.kind in [V.SKYLIFT,V.LOADER,V.ROLLER,V.DOZER]:
				p.x *= 0.74
			p.y += .026
			var lens := Fittings.attach(body,"beaconLens",p)
			if lens:
				Fittings.attach(body,"beaconBase",p)
				flashing.append(lens)
			else:
				flashing.append(o(body,p,.316,.291,.315,GOLD))
				c(body,p-Y*.123,.176,.12,STEEL)

func short_base():
	if r.fleet_model:
		return
	var w: float = r.spec[0]
	var h: float = r.spec[6]
	var l: float = r.spec[1]
	var z: float = r.spec[5]
	for s in [-1,1]:
		if r.kind==V.DOZER:
			b(r.under,v(s*1.044,0.486,0.035),0.662,0.924,l-0.25,INK,0.34)
			for j in 5:
				c(r.under,v(s*1.392,0.462,0.782*(j-2)),0.365,0.086,color,Z*PI/2)
			for j in 13:
				b(r.under,v(s*1.044,0.075,0.267*(j-6)),0.761,0.13,0.11,STEEL)
		else:
			var rad := 0.544 if r.kind==V.LOADER else 0.398
			r.wheel(r.under,s*(w*0.5-0.165),l*0.298,rad,0.453,true)
			if r.kind!=V.ROLLER:
				r.wheel(r.under,s*(w*0.5-0.165),-l*0.298,rad,0.453,false)
	b(body,v(0,h*0.723,0.398 if r.kind==V.ROLLER else 0),w*0.795,0.479,l*0.692 if r.kind==V.ROLLER else l*0.908,color,0.155)
	if r.kind!=V.SKYLIFT:
		b(body,v(0,h+0.234,1.278),w*0.744,0.742,1.213,color,0.173)
		for i in 6:
			b(body,v((i-2.5)*0.221,h+0.288,1.88),0.104,0.364,0.074,INK)
		c(body,v(-0.744,h+0.818,1.66),0.085,1.519,STEEL)
	elif r.kind==V.SKYLIFT:
		b(body,v(0,0.832,-1.369),2,0.44,1.176,color)
	r.cabin(body,z,h,1.94 if r.kind==V.SKYLIFT else 1.556,1.564,true,false)
	r.plate_lights(w,-1.19 if r.kind!=V.SKYLIFT else -1.92,h)

func legs(z: float):
	for side in [-1,1]:
		for offset in [-0.306,z]:
			var foot := node(body,v(side*1.345,0.785,offset))
			r.stands.append([foot,side])
			Fittings.attach(foot,"jack",v(side*.941,0,0))
			b(foot,v(side*0.142,0,0),1.983,0.261,0.349,STEEL)
			c(foot,v(side*0.941,-0.23,0),0.131,0.593,SILVER)
			c(foot,v(side*0.941,-0.501,0),0.331,0.156,INK)
			for j in 5:
				b(foot,v(side*(0.11+0.201*j),0,0),0.084,0.271,0.377,GOLD).rotation.z = -0.38

func cage(n: Node3D,w: float,length: float):
	b(n,Vector3.ZERO,w,0.176,length,CREAM)
	for s in [-1,1]:
		for end in [-1,1]:
			b(n,v(s*(w*0.5-0.086),0.562,end*(length*0.5-0.077)),0.109,1.106,0.103,color)
		for h in [0.398,1.046]:
			b(n,v(s*(w*0.5-0.081),h,0),0.115,0.123,length,color)
			b(n,v(0,h,s*(length*0.5-0.073)),w,0.106,0.108,color)
	for i in 6:
		b(n,v((i-2.5)*w*0.151,0.099,0),w*0.078,0.036,length*0.924,STEEL)

func ladder():
	legs(2.338)
	for side in [-1,1]:
		for j in 3:
			b(body,v(side*1.138,1.294,j*1.172-0.169),0.56,0.722,1.149,CREAM)
			b(body,v(side*1.426,1.251,j*1.172-0.169),0.051,0.078,0.399,STEEL)
	c(body,v(0,1.513,-0.373),0.874,0.831,STEEL)
	r.head = node(body,v(0,1.893,-0.39))
	r.column = node(r.head)
	r.beam = node(r.column)
	shaft = node(r.beam)
	for j in 3:
		var section: Node3D = [r.column,r.beam,shaft][j]
		var w := 1.05-j*0.167
		for s in [-1,1]:
			b(section,v(w*0.5*s,0,1.921),0.122,0.169,4.039,CREAM if j%2==0 else SILVER)
			b(section,v(w*0.5*s,0.373,1.921),0.083,0.086,4.039,color)
			for k in 7:
				b(section,v(w*0.5*s,0.193,0.619*k),0.064,0.447,0.087,STEEL).rotation.x = 0.576
		for k in 10:
			b(section,v(0,0,0.4*k+0.19),w,0.081,0.091,SILVER)
	r.bucket = node(shaft,Z*4.159)
	platform = r.bucket
	cage(platform,1.831,1.396)
	hinge(r.head,v(0,-0.528,0.518),r.column,v(0,-0.151,2.914),1.659)

func scissor():
	legs(1.485)
	r.head = node(body,v(0,0.761,0.86))
	for j in 3:
		for side in [-1,1]:
			for end in [-1,1]:
				var bar := b(r.head,Vector3.ZERO,0.119,1,0.149,STEEL if end==1 else color)
				arms.append([bar,j,side,end])
	r.plate = node(r.head)
	b(r.plate,Vector3.ZERO,2.097,0.143,1.876,STEEL)
	r.bucket = node(r.plate,Y*0.117)
	cage(r.bucket,1.995,1.774)
	platform = r.bucket

func loader():
	r.head = node(body,v(0,0.903,0.056))
	r.column = node(r.head)
	for s in [-1,1]:
		b(r.column,v(s*0.861,0,-1.923),0.209,0.329,4.078,color)
		c(r.head,v(s*0.925,0,0),0.283,0.267,STEEL,Z*PI/2)
		hinge(body,v(s*0.903,0.497,-0.637),r.column,v(s*0.903,-0.132,-3.226),1.385,0.117)
	Fittings.attach(r.column,"loaderLinks")
	r.bucket = node(r.column,v(0,0,-3.858))
	hinge(r.column,v(0,0.31,-0.661),r.bucket,v(0,0.676,-0.103),2.023,0.093)
	b(r.bucket,Y*0.251,2.617,0.916,0.258,color)
	b(r.bucket,v(0,-0.171,-0.416),2.677,0.147,1.177,STEEL)
	for s in [-1,1]:
		b(r.bucket,v(s*1.27,0.128,-0.49),0.159,0.668,1.066,color).rotation.x = -0.201
	for j in 9:
		b(r.bucket,v((j-4)*0.287,-0.173,-1.091),0.135,0.156,0.335,INK)

func tipper():
	r.plate = node(body,v(0,1.045,2.927))
	b(r.plate,v(0,0,-1.799),2.824,0.269,3.835,STEEL)
	for s in [-1,1]:
		b(r.plate,v(s*1.289,0.721,-1.798),0.188,1.451,3.715,color)
		for j in 5:
			b(r.plate,v(s*1.39,0.73,-3.22+j*0.712),0.156,1.444,0.141,GOLD)
	b(r.plate,v(0,0.776,-3.619),2.691,1.557,0.19,color)
	r.tail = node(r.plate,v(0,1.341,0.01))
	Fittings.attach(r.tail,"tailboard")
	b(r.tail,-Y*0.619,2.628,1.247,0.192,color)
	for j in 4:
		b(r.tail,v(0,-0.186-j*0.287,0.116),2.407,0.07,0.092,CREAM)
	hinge(body,v(0,0.816,1.991),r.plate,v(0,-0.113,-3.328),2.115,0.197)

func stream(tint: String):
	spray = node(site)
	for j in 28:
		var bit := o(spray,Vector3.ZERO,0.207,0.186,0.213,tint if j%3 else CREAM)
		particles.append(bit)
	spray.hide()

func mixer():
	r.head = node(body,v(0,2.228,1.043))
	r.head.rotation.x = -0.243
	r.beam = node(r.head)
	for j in 13:
		var z := (j-6)*0.279
		var radius := 0.612+0.647*pow(sin((j+0.25)*PI/12.5),0.71)
		c(r.beam,Z*z,radius,0.298,CREAM if j%3 else color,X*PI/2)
	for j in 21:
		var z := (j-10)*0.157
		var a := j*0.33
		var rad := 0.714+0.561*sin(j*PI/20)
		o(r.beam,v(sin(a)*rad,cos(a)*rad,z),0.166,0.166,0.358,GOLD)
	c(r.head,Z*1.961,0.766,0.281,INK,X*PI/2)
	r.tail = node(body,v(0,2.38,3.134))
	Fittings.attach(r.tail,"chute")
	for s in [-1,1]:
		b(r.tail,v(s*0.349,0.133,1.093),0.109,0.242,2.277,SILVER)
		b(body,v(1.097*s,1.133,1),0.197,0.411,3.791,STEEL)
	b(r.tail,Z*1.083,0.791,0.118,2.228,STEEL)
	r.bucket = node(r.tail,Z*2.22)
	stream("a59e8e")

func fire():
	b(body,v(0,1.659,1.037),2.747,1.597,3.897,color,0.176)
	for s in [-1,1]:
		for j in 2:
			b(body,v(s*1.346,1.639,0.177+j*1.738),0.122,1.226,1.597,SILVER)
			for k in 6:
				b(body,v(s*1.411,1.193+k*0.17,0.177+j*1.738),0.058,0.052,1.511,STEEL)
		b(body,v(s*1.303,2.334,1.069),0.238,0.227,3.811,CREAM)
		for j in 7:
			c(body,v(s*0.689,1.664,3.01),0.516-j*0.056,0.038+j*0.024,INK if j%2==0 else RED,X*PI/2)
	r.head = node(body,v(0,2.532,0.661))
	c(r.head,Y*0.222,0.448,0.471,STEEL)
	r.column = node(r.head,Y*0.514)
	c(r.column,-Z*0.466,0.179,1.551,color,X*PI/2)
	c(r.column,-Z*1.239,0.231,0.358,INK,X*PI/2)
	r.bucket = node(r.column,-Z*1.411)
	spray = preload("res://jobs/water_jet.gd").new()
	site.add_child(spray)

func sweeper():
	b(body,v(0,1.544,1.063),2.167,1.492,1.853,color,0.161)
	for s in [-1,1]:
		c(body,v(s*0.678,1.625,1.941),0.274,0.248,STEEL,X*PI/2)
		for j in 4:
			b(body,v(s*1.09,1.429+j*0.176,1.082),0.113,0.061,1.27,CREAM)
	r.plate = node(body,v(0,0.529,-1.782))
	for s in [-1,1]:
		r.rod(r.plate,v(s*0.699,0.024,0),v(s*1.427,-0.118,-0.563),STEEL,0.141)
		var brush := node(r.plate,v(s*1.375,-0.173,-0.634))
		drums.append(brush)
		c(brush,Vector3.ZERO,0.626,0.215,CREAM)
		for j in 14:
			var a := j*TAU/14
			b(brush,v(cos(a)*0.517,-0.168,sin(a)*0.517),0.421,0.225,0.144,INK,0.029).rotation.y = -a+0.391
	r.bucket = node(r.plate,-Z*0.511)
	b(r.bucket,Vector3.ZERO,1.88,0.199,0.38,STEEL)
	r.tail = node(body,v(0,2.212,2.037))
	b(r.tail,-Y*0.583,1.644,1.185,0.114,CREAM)
	for j in 5:
		b(r.tail,v(0,-0.22-0.212*j,0.093),1.455,0.067,0.113,STEEL)

func roller():
	r.plate = node(body,v(0,0.706,-1.219))
	r.bucket = node(r.plate)
	c(r.bucket,Vector3.ZERO,0.713,2.115,STEEL,Z*PI/2)
	for s in [-1,1]:
		c(r.bucket,X*s*1.077,0.589,0.105,color,Z*PI/2)
		c(r.bucket,X*s*1.136,0.239,0.083,INK,Z*PI/2)
		b(r.plate,v(s*1.166,0.053,0.485),0.127,0.286,1.314,color)
		for j in 6:
			var p := v(s*1.133,0.393*cos(j*PI/3),0.393*sin(j*PI/3))
			o(r.bucket,p,0.109,0.138,0.138,SILVER)
	b(body,v(0,0.894,-0.254),2.166,0.154,0.378,INK)

func dozer():
	r.plate = node(body,v(0,0.703,-2.429))
	r.bucket = node(r.plate)
	for j in 5:
		var a := (j-2)*0.224
		b(r.bucket,v(0,1.259*sin(a),1.251*(cos(a)-1)),3.472,0.348,0.219,color).rotation.x = -a
	b(r.bucket,v(0,-0.67,-0.19),3.53,0.173,0.263,STEEL)
	for s in [-1,1]:
		b(r.bucket,v(s*1.682,0,-0.175),0.149,1.438,0.624,color)
		hinge(body,v(s*0.846,1.436,-0.377),r.bucket,v(s*1.21,0.326,0.031),1.172,0.113)
		hinge(body,v(s*1.021,0.563,-0.613),r.bucket,v(s*1.181,-0.423,0.078),1.101,0.141)

func logger():
	legs(2.33)
	c(body,v(0,1.326,0.827),0.687,0.916,STEEL)
	r.head = node(body,v(0,1.731,0.827))
	r.column = node(r.head,Y*0.197)
	b(r.column,v(0,0,1.563),0.463,0.541,3.4,color)
	r.beam = node(r.column,Z*3.15)
	Fittings.attach(r.column,"loggerBase")
	Fittings.attach(r.beam,"loggerTip")
	b(r.beam,v(0,0,1.374),0.411,0.426,3.156,GOLD)
	hinge(r.head,v(0,-0.433,0.558),r.column,v(0,-0.173,2.409),1.173)
	hinge(r.column,v(0,0.391,0.734),r.beam,v(0,0.265,0.642),1.595)
	r.bucket = node(r.beam,Z*2.899)
	c(r.bucket,-Y*0.123,0.367,0.365,STEEL)
	for s in [-1,1]:
		var jaw := node(r.bucket,v(s*0.138,-0.243,0))
		arms.append([jaw,s])
		b(jaw,v(s*0.349,-0.187,0),0.923,0.222,0.372,color).rotation.z = -s*0.414
		for j in [-1,1]:
			b(jaw,v(s*0.672,-0.69,0.246*j),0.157,0.778,0.179,STEEL)
			b(jaw,v(s*0.492,-1.032,0.246*j),0.54,0.162,0.179,INK).rotation.z = s*0.239

func auger():
	legs(1.361)
	r.head = node(body,v(0,1.133,0.973))
	b(r.head,v(0,0.749,0.482),1.461,1.466,1.429,color,.169)
	Fittings.attach(r.head,"powerpack")
	r.column = node(r.head)
	for side in [-1,1]:
		b(r.column,v(side*0.415,0.481,1.331),0.21,0.318,3.284,STEEL)
	r.beam = node(r.column,Z*2.816)
	Fittings.attach(r.beam,"borerGuide")
	for s in [-1,1]:
		b(r.beam,v(s*0.43,1.576,-0.334),0.172,4.625,0.273,color)
	b(r.beam,v(0,3.945,-0.326),1.071,0.205,0.341,color)
	r.plate = node(r.beam)
	b(r.plate,Y*2.365,1.12,0.666,1.026,color)
	Fittings.attach(r.plate,"borerHead")
	r.bucket = node(r.plate)
	c(r.bucket,Y*1.194,0.145,2.388,INK)
	for i in 30:
		var a := i*0.546
		b(r.bucket,v(0.217*cos(a),0.089+i*0.068,0.217*sin(a)),0.526,0.086,0.279,STEEL).rotation = v(-0.274,-a,0.0)
	hinge(r.beam,v(0,3.939,0),r.plate,Y*2.66,0.628,0.119)

func refuse():
	b(body,v(0,1.902,0.931),2.79,2.048,3.762,color,0.253)
	for s in [-1,1]:
		for j in 3:
			b(body,v(s*1.392,1.761,0.091+j*0.61),0.058,1.143,0.197,CREAM).rotation.x = 0.41
		b(body,v(s*1.18,1.903,2.882),0.454,1.974,0.912,color)
	b(body,v(0,1.814,2.776),2.009,1.49,0.313,INK)
	r.plate = node(body,v(0,1.571,3.053))
	r.bucket = node(r.plate,v(0,-1.056,0.743))
	b(r.bucket,-Y*0.11,1.834,0.211,1.563,STEEL)
	Fittings.attach(r.bucket,"hopper")
	for s in [-1,1]:
		b(r.bucket,X*s*0.834+Y*0.288,0.148,0.656,1.557,GOLD)
		hinge(body,v(s*1.078,1.915,2.725),r.bucket,X*s*0.863,0.615,0.127)
	r.tail = node(body,v(0,2.592,3.029))
	b(r.tail,Vector3.ZERO,1.82,0.348,0.542,STEEL)
	for j in 9:
		b(r.tail,v((j-4)*0.172,0,0.271),0.061,0.294,0.089,GOLD).rotation.z = -0.257
