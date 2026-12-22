extends "res://village/streets.gd"

func bench(p: Vector3,t: String,back:=true):
	for side in [-1,1]:
		b(p+Vector3(side*0.91,0.235,0),0.152,0.47,0.668,IRON)
		if back:
			b(p+Vector3(side*0.91,0.726,-0.343),0.123,0.74,0.12,IRON)
	for j in 4:
		b(p+Vector3(0,0.511,(j-1.5)*0.201),2.37,0.118,0.169,t)
	if back:
		for j in 2:
			b(p+Vector3(0,0.802+0.207*j,-0.264),2.37,0.168,0.099,t)

func umbrella(h: float,t: String):
	c(Y*h*0.5,0.105,h,CREAM)
	c(Y*0.096,0.612,0.19,IRON)
	c(Y*(h-0.13),2.81,0.98,t,Vector3.ZERO,CONE)
	c(Y*(h-0.54),2.8,0.127,CREAM)
	for i in 10:
		var p := Vector3(1.17,h-0.56,0).rotated(Y,i*PI*0.2)
		o(p,0.816,0.33,0.816,t if i%2 else CREAM)
	dot(Y*(h+0.36),0.16,HONEY)

func kiosk(k: int,t: String):
	var w := C.size(k).x
	var d := C.size(k).y
	var h := 2.13 if k!=38 else 2.78
	b(Y*0.535,w-0.16,0.937,d-0.38,t)
	b(Y*1.02,w,0.14,d-0.17,WOOD)
	for side in [-1,1]:
		b(Vector3((w*0.5-0.33)*side,h*0.5,0),0.13,h,0.13,DARK)
		if k==37:
			c(Vector3(side*(w*0.5-0.44),0.43,d*0.5),0.78,0.16,IRON,X*PI/2)
			c(Vector3(side*(w*0.5-0.44),0.43,d*0.5+0.09),0.32,0.06,CREAM,X*PI/2)
	for i in 9:
		var x := (i-4)*w/9
		var shade := t if i%2 else CREAM
		b(Vector3(x,h+0.255,0),w*0.114,0.173,d,shade,X*0.16)
		o(Vector3(x,h+0.13-d*0.08,d*0.49),w*0.115,0.326,0.19,shade)
	for i in 4:
		var p := Vector3((i-1.5)*(w-0.87)*0.197,1.1,0.31)
		if k==37:
			c(p+Y*0.13,0.313,0.26,CREAM)
			bud(p+Y*0.24,t if i%2 else HONEY)
		elif k==36:
			o(p+Y*0.078,0.39,0.168,0.34,HONEY)
			o(p+Y*0.158,0.41,0.079,0.373,LEAF)
			o(p+Y*0.256,0.37,0.181,0.335,HONEY)
		else:
			c(p+Y*0.154,0.227,0.31,CREAM)
			c(p+Y*0.304,0.186,0.04,DARK)
	if k==38:
		b(Vector3(0,1.71,-d*0.41),w-0.16,3.31,0.29,WOOD)
		b(Vector3(0,1.935,-d*0.36),2.6,1.43,0.18,"365a54")
		for i in 5:
			b(Vector3(-0.18,2.36-i*0.2,-d*0.33),1.51+0.266*sin(i*3.9),0.05,0.156,CREAM)
	elif k==94:
		c(Y*2.73,0.67,0.94,HONEY,X*PI,WEDGE)
		dot(Y*3.234,0.784,t)
		dot(Y*3.591,0.168,RED)

func cafe(k: int,t: String):
	match k:
		32:
			bench(Vector3.ZERO,t)
		33:
			c(Y*0.29,0.292,0.58,DARK)
			c(Y*0.09,0.68,0.14,WOOD)
			o(Y*0.599,0.8,0.23,0.8,t)
		34:
			for side in [-1,1]:
				bench(Vector3(0,0,0.831*side),t,false)
				b(Vector3(0.949*side,0.44,0),0.187,0.92,0.67,DARK)
			for j in 5:
				b(Vector3(0,0.978,(j-2)*0.216),2.591,0.14,0.195,t)
		35:
			umbrella(2.81,t)
			c(Y*0.94,1.56,0.134,CREAM)
			for side in [-1,1]:
				c(Vector3(1.083*side,0.227,0),0.362,0.46,WOOD)
				c(Vector3(1.083*side,0.5,0),0.583,0.15,t)
		36,37,38:
			kiosk(k,t)
		39:
			span_posts(k,WOOD)
			for side in [-1,1]:
				b(Vector3(1.15*side,3.168,0),2.661,0.26,4.85,t,Z*(-0.387*side))
			b(Y*3.68,0.412,0.32,4.941,DARK)
			dot(Y*2.851,0.56,GLOW,true)

func fountain(t: String):
	for i in 3:
		var h := 0.316+i*1.027
		var w := 3.97-i*1.34
		c(Y*h,w,0.482-0.112*i,CREAM)
		c(Y*(h+0.208-i*0.055),w-0.28,0.124,t)
		c(Y*(h+0.52),0.558-0.133*i,0.98,CREAM)
		for j in 8:
			var p := Vector3(0.5*w,h-0.511,0).rotated(Y,TAU*j/8)
			if i:
				o(p,0.128,1.066,0.128,t)
	dot(Y*3.243,0.59,HONEY)

func playground(k: int,t: String):
	match k:
		40:
			fountain(t)
		41:
			o(Y*0.16,5,0.334,3,t)
			for i in 21:
				var a := TAU*i/21
				o(Vector3(2.28*sin(a),0.189,1.33*cos(a)),0.68,0.41+sin(a*5)*0.12,0.626,"aba897" if i%2 else "919a8a")
			for j in 5:
				var p := Vector3(1.184*sin(j*2.28),0.307,0.646*cos(j*2.31))
				o(p,0.718,0.082,0.55,"75a955")
				if j%2:
					o(p+Y*0.091,0.37,0.23,0.36,"f29fb2")
		42:
			c(Y*0.47,1.807,0.94,"aba897")
			c(Y*0.958,1.452,0.051,SKY)
			for side in [-1,1]:
				b(Vector3(0.823*side,1.19,0),0.171,2.33,0.161,WOOD)
				b(Vector3(0.497*side,2.416,0),1.315,0.159,1.57,t,Z*(-0.48*side))
			b(Y*1.712,1.78,0.093,0.104,DARK)
			c(Y*1.327,0.436,0.41,t)
			bar(Y*1.71,Y*1.48,0.062,INK)
		43:
			for side in [-1,1]:
				var top := Vector3(1.681*side,2.796,0)
				for end in [-1,1]:
					bar(top,Vector3(1.714*side,0.08,1.08*end),0.194,t)
			b(Y*2.813,3.78,0.25,0.22,WOOD)
		44:
			b(Vector3(0,1.169,0.203),1.298,0.129,3.83,t,X*0.55)
			for side in [-1,1]:
				b(Vector3(0.674*side,1.276,0.203),0.125,0.363,3.829,CREAM,X*0.55)
				b(Vector3(0.573*side,1.12,-1.768),0.13,2.25,0.14,t)
			for i in 7:
				b(Vector3(0,0.251+i*0.293,-1.758),1.292,0.093,0.166,IRON)
		45:
			b(Y*0.35,0.341,0.73,0.68,IRON)
			b(Y*0.781,4,0.16,0.586,t)
			for side in [-1,1]:
				b(Vector3(1.262*side,1.052,0),0.091,0.48,0.091,WOOD)
				b(Vector3(1.262*side,1.283,0),0.116,0.132,0.537,RED)
		46:
			b(Y*0.141,3.6,0.302,3,WOOD)
			b(Y*0.299,3.36,0.065,2.78,t)
			for side in [-1,1]:
				c(Vector3(side*0.58,0.519,0),0.488,0.381,t,Vector3.ZERO,WEDGE)
			b(Y*0.44,1.127,0.209,0.312,t)
		47:
			c(Y*0.218,5.32,0.383,WOOD)
			c(Y*1.95,0.89,3.17,t)
			c(Y*3.713,5.681,1.588,t,Vector3.ZERO,CONE)
			c(Y*3.096,5.476,0.279,CREAM)
			dot(Y*4.46,0.44,HONEY)

func cabriolet(t: String):
	for i in 6:
		var p := Vector3(1.835,1.754,0).rotated(Y,TAU*i/6)
		c(p,0.075,2.88,HONEY)
		o(p-Y*0.53,1.02,0.69,1.24,t if i%2 else CREAM)
		dot(p+Z*0.439-Y*0.162,0.714,CREAM if i%2 else t)
		for s in [-1,1]:
			o(p+Vector3(0.206*s,0.139,0.365),0.217,0.477,0.218,CREAM)
			dot(p+Vector3(0.158*s,-0.149,0.741),0.064,INK)

func swings():
	for side in [-1,1]:
		b(Vector3(0.686*side,-2.16,0),1.113,0.121,0.496,WOOD)
		for end in [-1,1]:
			bar(X*(0.686*side+0.493*end),Vector3(0.686*side+0.493*end,-2.18,0),0.043,INK)

func fence(k: int,t: String):
	if k>=54:
		span_posts(k,WOOD)
		var w := C.size(k).x
		var h := float(C.DATA[k][C.HEIGHT])-0.39
		b(Y*h,w,0.474,0.58,t)
		b(Y*(h+0.22),w+0.36,0.119,0.726,DARK)
		for j in 5:
			dot(Vector3((j-2)*w*0.128,h,0.317),0.128,CREAM)
	elif k==50:
		for j in 3:
			for i in 3:
				b(Vector3((i-1)*0.659,0.16+j*0.282,0),0.645,0.287,0.413,t if (j+i)%3 else "adaea2")
	elif k==51 or k==52:
		var h := 1.84 if k==52 else 0.9
		b(Y*0.5*h,2,h,0.789,t,Vector3.ZERO,SOFT)
		for j in 5:
			dot(Vector3((j-2)*0.355,h*0.873,0),0.53,t)
	else:
		for s in [-1,1]:
			b(Vector3(0.901*s,0.563,0),0.178,1.132,0.19,t)
		if k==53:
			for i in 8:
				var x := (i-4)*0.226
				bar(Vector3(x,0.651+0.4*x*x,0),Vector3(x+0.226,0.651+0.4*pow(x+0.226,2),0),0.07,CREAM)
		else:
			for h in [0.352,0.835]:
				b(Y*h,1.92,0.151,0.128,t)
			if k==49:
				for i in 5:
					b(Vector3((i-2)*0.342,0.595,0.084),0.191,1.137,0.116,t)
					c(Vector3((i-2)*0.342,1.215,0.084),0.227,0.184,t,Vector3.ZERO,CONE)

func town(k: int,t: String):
	match k:
		56:
			b(Y*0.536,0.192,1.078,0.197,WOOD)
			b(Y*1.22,0.726,0.57,0.82,t,Vector3.ZERO,SOFT)
			b(Vector3(0,1.266,0.401),0.43,0.087,0.087,INK)
			b(Vector3(0.41,1.382,0),0.066,0.546,0.064,CREAM)
			b(Vector3(0.417,1.641,-0.07),0.091,0.166,0.23,RED)
		57:
			c(Y*1.514,0.236,3.029,t)
			c(Y*2.995,1.24,0.275,t,X*PI/2)
			c(Y*2.995,1.07,0.311,CREAM,X*PI/2)
			for s in [-1,1]:
				for i in 12:
					dot(Vector3(0.454*sin(i*PI/6),2.995+0.454*cos(i*PI/6),s*0.164),0.062,INK)
				var now := Time.get_time_dict_from_system()
				for a in [float(now.minute)/60.0,(now.hour+now.minute/60.0)/12.0]:
					var p := Vector3(0,2.995,0.19*s)
					bar(p,p+Vector3(0.38*sin(TAU*a)*s,0.38*cos(TAU*a),0),0.049,INK)
		58:
			c(Y*1.14,0.167,2.24,DARK)
			for side in [-1,1]:
				var p := Vector3(side*0.285,1.676+0.234*side,0)
				b(p,1.292,0.349,0.195,t)
				for j in [-1,1]:
					b(p+Vector3(side*0.517,j*0.079,0),0.32,0.16,0.224,CREAM,-Z*side*j*0.689)
		59:
			c(Y*0.5,0.184,1,WOOD)
			b(Y*1.328,1.287,0.918,0.731,t)
			b(Y*1.328+Z*0.357,1.092,0.69,0.065,INK)
			for j in 7:
				b(Vector3((j-3)*0.135,1.237,0.396),0.119,0.4+0.09*cos(j*4),0.083,[RED,CREAM,SKY,HONEY][j%4])
			b(Y*1.842,1.47,0.154,0.966,WOOD)
		60:
			for i in 3:
				var p := Vector3((i-1)*0.864,0.625,0)
				b(p,0.81,1.205,0.828,[t,IRON,SKY][i])
				b(p+Y*0.534,0.853,0.18,0.87,INK)
				b(p+Z*0.406+Y*0.228,0.571,0.157,0.08,INK)
				dot(p+Z*0.42-Y*0.146,0.215,CREAM)
		61:
			b(Y*1.072,1.545,2.147,0.856,t)
			b(Vector3(0,1.417,0.426),1.337,1.174,0.064,CREAM)
			for i in 12:
				c(Vector3((i%4-1.5)*0.296,1.793-0.369*(i/4),0.493),0.138,0.239,[RED,SKY,MINT,HONEY][i%4])
			b(Vector3(0,0.315,0.447),0.933,0.309,0.068,INK)
		62:
			bench(Z*0.127,WOOD)
			for side in [-1,1]:
				b(Vector3(1.99*side,1.29,-0.405),0.128,2.59,0.145,t)
			b(Vector3(0,1.45,-0.814),4.048,1.764,0.173,"83c4c0")
			b(Y*2.655,4.297,0.225,1.904,t)
			b(Vector3(-1.28,1.722,-0.685),0.837,1.03,0.139,CREAM)
			for i in 4:
				b(Vector3(-1.28,2.056-i*0.182,-0.58),0.681,0.066,0.054,t)
		63:
			b(Y*1.238,1.896,2.475,1.747,t)
			b(Y*1.183+Z*0.883,1.48,1.932,0.081,INK)
			c(Vector3(0,1.535,0.921),0.682,0.14,IRON,X*PI/2)
			c(Vector3(0,1.535,1.011),0.456,0.12,SKY,X*PI/2)
			for j in 5:
				dot(Vector3((j-2)*0.316,2.296,0.877),0.134,GLOW,true)
