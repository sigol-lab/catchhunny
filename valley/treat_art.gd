extends RefCounted
const Shape = preload("res://valley/shape.gd")
const PLATE := Vector3(.03,.636,.01)
const HUE := ["df7143","588977"]

static func cart(g,n: Node3D,k: int):
	var red: String = HUE[k]
	var box = g.box(n,Vector3(0,-.04,0),Vector3(1.71,.767,1.048),red,.119)
	Shape.surface(g,box,red,.14)
	for end in [-1.,1.]:
		var details = g.group(n)
		details.rotation.y = PI if end<0 else .0
		for i in 5:
			g.box(details,Vector3(-.521+.26*i,-.061,.532),Vector3(.152,.349,.021),"f4ce88",.013)
		g.box(details,Vector3(0,-.054,.548),Vector3(1.38,.269,.032),"fff0c6",.048)
		for i in 3:
			var coin := Vector3(.169*(i-1),-.054,.581)
			g.cylinder(details,coin,.083,.03,["cb7038","9db752","efb456"][i]).rotation.x = PI*.5
		for x in [-1.,1.]:
			var at := Vector3(x*.611,-.391,.469)
			g.cylinder(details,at,.165,.148,"393b3c").rotation.x = PI*.5
			g.cylinder(details,at+Vector3.BACK*.076,.084,.042,"f4cd85").rotation.x = PI*.5
			g.cylinder(details,at+Vector3.BACK*.107,.043,.018,"b3a390").rotation.x = PI*.5
	g.box(n,Vector3(0,.379,0),Vector3(1.773,.1,1.122),"e5b880",.055)
	for x in [-1.,1.]:
		for j in 3:
			var a := Vector3(.648*x,.509,.275*(j-1))
			g.cylinder(n,a,.105,.153,"ece5d3")
			g.cylinder(n,a+Vector3.UP*.08,.104,.028,["8fb437","ec9852","ac5253"][j])
	var pan = g.group(n,Vector3(0,.465,0))
	pan.name = "Hotplate"
	g.box(pan,Vector3.ZERO,Vector3(1.07,.116,.83),"3a4244",.043)
	for side in [-1.,1.]:
		g.box(pan,Vector3(0,.031,.421*side),Vector3(.973,.118,.03),"555952",.013)
	var lip = g.group(n,Vector3(-.23,.979,.02))
	lip.name = "Pour"
	g.cylinder(lip,Vector3(0,.145,0),.118,.364,"ead194")
	g.cylinder(lip,Vector3(0,.34,0),.084,.138,"935133")
	var water = g.cylinder(n,Vector3(0,.948,.034),.019,.338,"f3bc55")
	water.name = "Stream"
	var press = g.group(n,Vector3(.03,1.006,0))
	press.name = "Press"
	g.box(press,Vector3.ZERO,Vector3(.62,.097,.54),red,.042)
	g.box(press,Vector3(0,.087,0),Vector3(.3,.074,.126),"414341",.023)
	for part in [lip,press,water]: part.hide()
	var banner = g.group(n)
	banner.name = "Awning"
	for x in [-1.,1.]: g.cylinder(banner,Vector3(.819*x,1.34,-.451),.045,2.08,"596459")
	for j in 9:
		var v := Vector3((j-4)*.229,2.344,-.105)
		var stripe: String = red if j%2==0 else "ffebbc"
		g.box(banner,v,Vector3(.228,.093,1.482),stripe,.034).rotation.x = .101
		g.box(banner,v+Vector3(0,-.155,.692),Vector3(.229,.207,.112),stripe,.048)
		g.cylinder(banner,v+Vector3(0,-.224,.692),.112,.108,stripe).rotation.x = PI*.5
	banner.hide()

static func food(g,n: Node3D,k: int,done: int):
	match k:
		0:
			g.cylinder(n,Vector3.ZERO,.247,.095,"d49542")
			g.cylinder(n,Vector3.UP*.043,.211,.013,"e8b558" if not done else "ad5425")
			for i in 11:
				var a := i*1.905
				var t := Vector3(.139*cos(a),.052,.151*sin(a))
				g.cylinder(n,t,.019,.012,"ae5a24")
			g.cylinder(n,Vector3.DOWN*.049,.189,.009,"a75127")
		1:
			g.cylinder(n,Vector3.DOWN*.137,.118,.065,"ffe2ab")
			g.cylinder(n,Vector3.UP*.137,.133,.041,"ffe6ae")
			var juice = g.cylinder(n,Vector3(0,-.08,0),.112,.236,"e87d44")
			juice.name = "Juice"
			for j in 4:
				var piece = g.box(n,Vector3(sin(j*2.)*.077,.102,cos(j*2.)*.067),Vector3.ONE*.077,"bde2dd",.02)
				piece.rotation.y = j*.84
			g.cylinder(n,Vector3(.041,.19,.035),.017,.231,"b85141").rotation.z = -.186
			g.cylinder(n,Vector3(-.097,.147,.049),.079,.023,"89af46").rotation.x = PI*.5
		2:
			for j in 5:
				var layer = g.box(n,Vector3(0,(j-2)*.044,0),Vector3(.445,.062,.347),["c48236","8fb044","d95734","fbc645","efb36b"][j],.032)
				layer.rotation.y = sin(j*21.)*.101
	if done:
		g.box(n,Vector3(0,-.072 if k!=1 else -.179,0),Vector3(.548,.04,.482),"f9e8c6",.016)
		for s in [-1.,1.]:
			g.box(n,Vector3(.261*s,-.048 if k!=1 else -.15,0),Vector3(.041,.103,.482),"ad7038",.018)
