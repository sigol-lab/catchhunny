extends "res://village/gardens.gd"

func decor(k: int,tint: String):
	match k/8:
		0: light(k,tint)
		1: plant(k,tint)
		2: parking(k,tint)
		3: tiles(k,tint)
		4: cafe(k,tint)
		5: playground(k,tint)
		6: fence(k,tint)
		7: town(k,tint)
		8: workshop(k,tint)
		9: beach(k,tint)
		10: farm(k,tint)
		11: festival(k,tint)

func workshop(k: int,t: String):
	match k:
		64:
			b(Y*0.66,1.428,1.104,0.723,t)
			for j in 4:
				b(Vector3(0,0.325+j*0.227,0.353),1.187,0.176,0.055,DARK)
				b(Vector3(0,0.368+j*0.227,0.392),1.132,0.086,0.051,CREAM)
			for side in [-1,1]:
				dot(Vector3(side*0.572,0.125,0.22),0.214,INK)
		65:
			b(Y*0.086,0.52,0.17,0.52,INK)
			c(Y*0.453,0.423,0.829,t,Vector3.ZERO,CONE)
			c(Y*0.459,0.261,0.15,CREAM,Vector3.ZERO,WEDGE)
		66:
			for s in [-1,1]:
				b(X*s*0.811+Y*0.52,0.125,1.065,0.181,IRON)
				b(X*s*0.811+Y*0.069,0.283,0.137,0.603,INK)
			b(Y*0.846,2,0.442,0.197,t)
			for j in 6:
				b(X*(j-2.5)*0.32+Y*0.846,0.139,0.444,0.216,INK,Z*0.395)
		67:
			c(Y*0.592,0.756,1.159,t)
			for h in [0.065,0.337,0.828,1.145]:
				c(Y*h,0.793,0.063,CREAM)
			c(Y*1.173+X*0.176,0.146,0.067,INK)
		68:
			b(Y*0.09,2.646,0.185,0.855,t)
			for i in 5:
				part(RING,X*((i-2)*0.585)+Y*0.585,Vector3(1.048,0.635,1.048),t,Z*PI/2)
		69:
			for j in 4:
				part(RING,Y*(0.229+j*0.303),Vector3(1.236,1.879,1.236),t)
		70:
			span_posts(k,CREAM)
			b(Y*4.24,8.3,0.82,5.42,t)
			b(Y*4.168,8.35,0.217,5.48,CREAM)
			for side in [-1,1]:
				var p: Vector3 = Z*side*0.586
				b(p+Y,0.771,2.054,0.813,t)
				for end in [-1,1]:
					b(p+X*end*0.38+Y*1.517,0.05,0.366,0.498,INK)
					dot(p+X*end*0.415+Y*1.532,0.171,CREAM)
					bar(p+Vector3(0.357*end,1.371,0),p+Vector3(0.537*end,0.621,0),0.077,INK)
		71:
			cottage(6.45,5.1,3.18,CREAM,t,"garage")

func hearth(parent: Node3D,pose: Transform3D,kind: int):
	if kind not in [73,74]:
		return
	var flame := preload("res://jobs/firelight.gd").new()
	var phase := pose.origin.x*.313+pose.origin.z*.673
	if kind==73:
		flame.ignite(parent,pose*(Vector3.UP*.289),1.024,1.043,phase)
	else:
		flame.ignite(parent,pose*(Vector3.UP*1.063),.914,.243,phase,true)
	flame.basis = pose.basis

func beach(k: int,t: String):
	match k:
		72:
			for side in [-1,1]:
				b(X*side*0.826+Y*1.16,2.921,0.157,3.35,t,Z*(-side*0.961))
				bar(Vector3(0,2.32,1.591),Vector3(1.599*side,0.01,1.591),0.112,CREAM)
				b(X*side*0.59+Z*1.417+Y*0.748,1.648,0.126,0.13,INK,Z*(-side*0.96))
			b(Y*0.063,3.229,0.119,3.1,WOOD)
			dot(Vector3(0,1.539,1.559),0.254,GLOW,true)
		73:
			for i in 9:
				dot(Vector3(0.591,0.165,0).rotated(Y,i*TAU/9),0.456,IRON)
			for i in 4:
				var yaw := Y*(i*PI/4)
				c(Y*(.172+i*.046),.196,1.075,DARK,Vector3(PI/2,yaw.y,0))
				for side in [-1.,1.]:
					var at: Vector3 = (Z*side*.548).rotated(Y,yaw.y)+Y*(.172+i*.046)
					c(at,.13,.029,t,Vector3(PI/2,yaw.y,0))
		74:
			for side in [-1,1]:
				b(X*side*0.535+Y*0.561,0.156,1.13,0.613,IRON,Z*side*0.27)
			b(Y*0.91,1.49,0.35,0.774,t)
			for i in 9:
				b(X*(i-4)*0.149+Y*1.119,0.056,0.056,0.716,INK)
			for i in 3:
				o(Vector3((i-1)*0.345,1.171,0),0.149,0.113,0.481,RED)
		75:
			for side in [-1,1]:
				b(X*side*1.78+Y*0.83,0.178,1.821,0.177,WOOD,Z*(-side*0.141))
			for i in 15:
				var x := (i-7)*0.239
				b(Vector3(x,0.61+0.278*x*x,0),0.304,0.115,1.076,t if i%3 else CREAM,Z*(x*0.41))
		76:
			for j in 5:
				var x := (j-2)*0.195
				b(Vector3(x,0.48,0.37),0.19,0.097,1.274,t if j%2 else CREAM)
				b(Vector3(x,0.835,-0.575),0.19,0.093,1.012,t if j%2 else CREAM,X*0.871)
			for side in [-1,1]:
				b(Vector3(0,0.219,0.487*side),0.805,0.445,0.123,WOOD)
		77:
			umbrella(2.494,t)
		78:
			for j in 9:
				c(Vector3(j*j*0.007,0.238+j*0.444,0),0.58-j*0.023,0.527,WOOD,Z*(-0.032*j),WEDGE)
			for j in 8:
				var a := j*PI/4
				o(Vector3(0.49+cos(a)*1.11,4.006,sin(a)*1.11),2.976,0.424,0.884,t,Vector3(0,-a,0.47*cos(j*4)))
			for j in 4:
				dot(Vector3(0.407+0.39*sin(PI*j/2),3.559,0.366*cos(PI*j/2)),0.424,DARK)
		79:
			b(Y*0.864,0.129,1.733,0.134,WOOD)
			part(RING,Y*1.336+Z*0.166,Vector3(0.962,1.522,0.962),t,X*PI/2)
			for s in [-1,1]:
				b(Vector3(0.424*s,1.336,0.173),0.18,0.178,0.263,CREAM)
				b(Vector3(0,1.336+0.424*s,0.173),0.18,0.178,0.263,CREAM)

func farm(k: int,t: String):
	match k:
		80:
			for i in 3:
				b(Vector3((i%2-0.5)*1.024 if i<2 else 0.0,0.37+0.748*(i/2),0),0.989,0.756,1.307,t,Vector3.ZERO,SOFT)
			for side in [-1,1]:
				b(Vector3(0,1.13,0.344*side),1.012,0.813,0.074,DARK)
		81:
			b(Y*0.637,2.174,0.158,1.16,WOOD)
			for s in [-1,1]:
				c(Vector3(0,0.518,0.659*s),1,0.16,INK,X*PI/2)
				c(Vector3(0,0.518,0.779*s),0.667,0.14,t,X*PI/2)
				for i in 3:
					b(Vector3(0,0.821+0.21*i,0.54*s),2.238,0.185,0.121,t)
				b(Vector3(1.045*s,1.07,0),0.094,0.883,1.14,WOOD)
		82:
			c(Y*0.33,0.56,0.666,t)
			c(Y*0.713,0.571,0.235,t,Vector3.ZERO,WEDGE)
			c(Y*0.871,0.486,0.119,CREAM)
		83:
			for i in 4:
				b(Y*(0.197+i*0.254),1,0.246,0.955,t if i%2 else HONEY)
			b(Y*1.107,1.196,0.149,1.068,WOOD)
			dot(Vector3(0,0.557,0.431),0.196,INK)
		84:
			c(Y*2.837,4.513,5.658,CREAM,Vector3.ZERO,WEDGE)
			c(Y*6.458,4.595,2.938,t,Vector3.ZERO,CONE)
			b(Y*1.123+Z*2.051,1.433,2.233,0.315,WOOD)
			for side in [-1,1]:
				b(Vector3(side*1.259,3.296,1.328),0.746,1.086,0.439,SKY,Y*(side*0.73))
			c(Vector3(0,5.49,1.992),0.426,1.18,WOOD,X*PI/2)
		85:
			c(Y*2.57,3.408,5.231,t)
			for i in 5:
				c(Y*(0.22+i*1.196),3.507,0.103,CREAM)
			c(Y*5.671,3.794,1.552,IRON,Vector3.ZERO,CONE)
			for j in 10:
				b(Vector3(0,0.422+j*0.45,1.809),0.694,0.173,0.241,IRON)
		86,87:
			cottage(5.5,4.5,3.1,t if k==86 else "94d5ca",CREAM if k==86 else t,"shed" if k==86 else "glass")

func fan(t: String,big: bool):
	for j in 4:
		var a := j*PI/2
		if big:
			b((X*1.883).rotated(Z,a),3.671,0.141,0.149,WOOD,Z*a)
			b((X*2.329+Y*0.356).rotated(Z,a),2.727,0.534,0.093,CREAM,Z*a)
			for i in 5:
				b((X*(1.115+i*0.614)+Y*0.33+Z*0.056).rotated(Z,a),0.071,0.638,0.061,t,Z*a)
		else:
			b((X*0.257).rotated(Z,a),0.482,0.262,0.071,t if j%2 else HONEY,Vector3(0.368,0,a))
	dot(Vector3.ZERO,0.561 if big else 0.184,t)

func festival(k: int,t: String):
	match k:
		88:
			c(Y*0.87,0.117,1.735,WOOD)
		89:
			c(Y*1.612,0.138,3.224,IRON)
			for j in 6:
				b(Vector3(0.14+0.229*j,2.556-0.163*sin(j*0.864),0.09*sin(j*1.242)),0.245,0.685-0.034*j,0.073,t)
			dot(Y*3.206,0.192,HONEY)
		90:
			c(Y*0.132,0.483,0.261,WOOD)
			for s in [-1,1]:
				var p := Vector3(0.32*s,2.289+0.31*s,0)
				bar(Y*0.217,p,0.029,CREAM)
				for x in [-1,1]:
					o(p+X*x*0.162,0.417,0.733,0.493,t if s==1 else RED,-Z*x*0.627)
		91:
			c(Y*0.28,1.572,0.563,CREAM)
			o(Y*1.237,1.091,1.46,1.091,t)
			o(Y*1.963,1.418,1.196,1.302,t)
			o(Y*1.84+Z*0.509,0.65,0.491,0.424,CREAM)
			dot(Y*1.91+Z*0.701,0.179,INK)
			for s in [-1,1]:
				dot(Vector3(0.502*s,2.36,0),0.421,t)
				dot(Vector3(0.276*s,2.039,0.606),0.081,INK)
				o(Vector3(0.573*s,1.231,0),0.461,0.893,0.463,t,Z*0.376*s)
		92:
			span_posts(k,CREAM)
			for j in 5:
				b(Y*(4.078+j*0.172),6.041,0.17,0.58,[MINT,SKY,HONEY,RED,t][j])
			for s in [-1,1]:
				dot(Vector3(2.713*s,3.995,0),0.911,CREAM)
				dot(Vector3(2.211*s,4.154,0),0.654,CREAM)
		93:
			b(Y*0.416,6,0.802,4,WOOD)
			b(Y*2.26-Z*1.77,5.792,3.327,0.32,t)
			for s in [-1,1]:
				b(X*2.755*s+Y*2.1,0.466,3.76,3.712,t)
				for i in 3:
					dot(Vector3(s*(i+0.5)*0.861,3.159,-1.522),0.34,HONEY,true)
			b(Y*3.87,6.07,0.21,4.031,IRON)
			bar(Y*0.74,Y*1.973,0.076,INK)
			dot(Y*2,0.207,IRON)
		94:
			kiosk(k,t)
		95:
			b(Y*2.657,3.934,5.367,3.918,CREAM)
			for i in 4:
				b(Vector3(1.666,6.183,1.666).rotated(Y,i*PI/2),0.318,2.113,0.316,WOOD)
				b(Vector3(0,2.339,1.969).rotated(Y,i*PI/2),1.191,2.228,0.238,t,Y*i*PI/2)
			c(Y*6.114,1.623,1.462,HONEY,Vector3.ZERO,WEDGE)
			dot(Y*5.382,0.442,DARK)
			b(Y*5.213,4.328,0.31,4.25,WOOD)
			c(Y*7.94,5.822,2.241,t,Vector3.ZERO,CONE)

func cottage(w: float,d: float,h: float,t: String,roof: String,style: String):
	var glass := style=="glass"
	var garage := style in ["garage","wash"]
	var front := d*0.5
	b(Y*h*0.5,w,h,d,t)
	b(Y*0.235,w+0.08,0.451,d+0.088,WOOD)
	for s in [-1,1]:
		for end in [-1,1]:
			b(Vector3((w*0.5-0.071)*s,h*0.5,(front-0.058)*end),0.276,h,0.271,CREAM)
		b(Vector3((w*0.25+0.036)*s,h+w*0.094,0),w*0.625,0.316,d+0.904,roof,Z*(-0.415*s))
		for i in 12:
			b(Vector3((w*0.25+0.036)*s,h+w*0.094+0.151,(i-5.5)*(d+0.726)/12),w*0.622,0.127,0.123,roof,Z*(-0.415*s))
		if not garage:
			var p := Vector3(w*0.309*s,h*0.554,front)
			b(p,w*0.244,h*0.461,0.229,CREAM)
			for i in 4:
				b(p+Vector3((i%2-0.5)*w*0.104,(i/2-0.5)*h*0.185,0.126),w*0.094,h*0.164,0.094,"79afb3")
			b(p-Y*h*0.26+Z*0.18,w*0.264,0.25,0.45,WOOD)
			for j in 5:
				var v := p+Vector3((j-2)*w*0.044,-h*0.182,0.231)
				dot(v,0.345,LEAF)
				dot(v+Y*0.173+Z*0.048,0.177,RED if j%2 else HONEY)
		else:
			b(Vector3(w*0.412*s,h*0.441,front),0.216,h*0.864,0.42,HONEY)
		for j in 3 if glass else 2:
			var p := Vector3(w*0.5*s,h*0.529,(j-(1 if glass else 0.5))*d*0.339)
			b(p,0.23,h*(0.854 if glass else 0.483),d*0.273,CREAM)
			b(p+X*s*0.085,0.126,h*(0.796 if glass else 0.429),d*0.227,"7db7b5")
	b(Y*(h+w*0.21),0.379,0.456,d+1.05,roof)
	for i in 5:
		b(Y*(h+i*0.045*w),w*(1.002-i*0.201),w*0.076,d,t)
	if garage:
		b(Y*h*0.42+Z*front,w*0.726,h*0.855,0.198,IRON)
		for i in 9:
			b(Y*h*(0.061+i*0.092)+Z*(front+0.112),w*0.674,h*0.078,0.193,roof)
	else:
		b(Y*1.205+Z*front,1.63,2.411,0.321,CREAM)
		b(Y*1.13+Z*(front+0.172),1.329,2.237,0.181,roof)
		b(Y*1.628+Z*(front+0.269),1.034,0.764,0.064,"527c8e")
		dot(Vector3(0.446,0.954,front+0.328),0.187,HONEY)
		for i in 7:
			b(Vector3((i-3)*0.335,2.643,front+0.366),0.337,0.173,0.927,roof if i%2 else CREAM,X*0.237)
	if style in ["inn","home","post","snow","spa"]:
		b(Vector3(0.273*w,h+0.813,-0.146*d),0.756,2.286,0.778,WOOD)
		b(Vector3(0.273*w,h+1.956,-0.146*d),0.968,0.223,0.946,CREAM)
