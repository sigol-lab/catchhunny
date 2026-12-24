extends "res://village/painter.gd"
## Street furniture and plant shapes. Front is positive Z.
func span_posts(k: int,t: String):
	for row in C.feet(k):
		var pos: Vector2 = row[0]
		var w: Vector2 = row[1]
		var h: float = row[2]
		b(Vector3(pos.x,h*0.5,pos.y),w.x,h,w.y,t)
		b(Vector3(pos.x,0.15,pos.y),w.x+0.12,0.34,w.y+0.12,IRON)

func light(k: int,t: String):
	if k==5:
		span_posts(k,WOOD)
		for i in 12:
			var xa := (i-6)*0.46
			var xb := xa+0.46
			var a := Vector3(xa,3.02+0.071*xa*xa,0)
			var end := Vector3(xb,3.02+0.071*xb*xb,0)
			bar(a,end,0.038,INK)
			bar(a,a-Y*0.14,0.05,INK)
			dot(a-Y*0.2,0.185,[GLOW,t,"8adbc7","ffc095"][i%4],true)
		return
	if k==6:
		b(Y*0.21,2.26,0.43,0.54,t)
		for i in 48:
			var a := i*TAU/48
			dot(Vector3(pow(sin(a),3)*1.09,1.59+0.067*(13*cos(a)-5*cos(2*a)-2*cos(3*a)-cos(4*a)),0),0.212,t,true)
		return
	if k==7:
		for i in 4:
			var w := 2.65-i*0.27
			c(Y*(0.61+i*1.18),w,1.19,CREAM if i%2 else t,Vector3.ZERO,WEDGE)
			c(Y*(1.18+i*1.18),w*0.86,0.125,t)
		c(Y*4.78,2.5,0.22,IRON)
		c(Y*5.31,1.6,0.96,GLOW,Vector3.ZERO,DRUM,true)
		for i in 8:
			b(Vector3(0.79,5.36,0).rotated(Y,i*PI/4),0.083,0.98,0.083,t)
		c(Y*5.83,2.12,0.85,t,Vector3.ZERO,CONE)
		dot(Y*6.28,0.19,HONEY)
		return
	var h: float = [2.83,3.14,2.6,0.58,1.03][k]
	c(Y*0.1,0.51,0.22,IRON)
	c(Y*(0.12+h*0.5),0.17 if k<3 else 0.28,h,t)
	c(Y*(h-0.25),0.312,0.12,HONEY)
	if k==2:
		for j in 16:
			var a := j*0.25-0.26
			dot(Vector3(-cos(a)*0.51,3.04+sin(a)*0.51,0),0.19+0.14*sin(PI*j/16),GLOW,true)
		dot(Vector3(0.21,3,0),0.38,HONEY,true)
		return
	for i in [-1,1] if k==1 else [0]:
		var p: Vector3 = Y*h+X*i*0.74
		if k==1:
			bar(Y*(h-0.34),p,0.12,t)
		c(p,0.47,0.13,t)
		if k==4 or k==3:
			c(p+Y*0.29,0.395,0.53 if k==4 else 0.38,GLOW,Vector3.ZERO,DRUM,true)
			c(p+Y*(0.57 if k==4 else 0.47),0.53,0.15,t)
		else:
			o(p+Y*0.39,0.62,0.79,0.62,GLOW,Vector3.ZERO,true)
			c(p+Y*0.73,0.84,0.33,t,Vector3.ZERO,CONE)
			dot(p+Y*0.94,0.16,HONEY)

func bud(p: Vector3,t: String,s:=1.0):
	var h := s*0.4
	c(p+Y*h*0.47,s*0.055,h,LEAF)
	for side in [-1,1]:
		o(p+Vector3(0.079*side,0.14,0)*s,0.15*s,0.28*s,0.12*s,LEAF,Z*(-side*0.67))
		o(p+Vector3(0.047*side,0.41,0)*s,0.18*s,0.24*s,0.2*s,t,Z*(-side*0.45))

func tree(k: int,t: String):
	var h := 2.6 if k==13 else 3.3
	c(Y*h*0.45,0.49,h*0.93,WOOD,Vector3.ZERO,WEDGE)
	for i in 5:
		var root := X.rotated(Y,i*2.4)
		bar(Y*.57,Y*.053+root*.43,.125,DARK)
		part(Foliage.GRASS,root*.48,Vector3.ONE*.91,"aecf61",Y*i)
	if k==14:
		for i in 3:
			part(Foliage.NEEDLES,Y*(1.96+i*1.1),Vector3(3.56-.69*i,2.5,3.56-.69*i),"93c278",Y*i)
			c(Y*(1.96+i*1.1),3.56-0.69*i,2.5,t if i!=2 else "7fb36d",Vector3.ZERO,CONE)
		return
	for side in [-1,1]:
		bar(Y*h*0.45,Y*h*0.81+X*side,0.227,WOOD)
		o(Y*h*0.91+X*side*0.94,2.16,2.23,2.5,t)
		part(Foliage.CROWN,Y*h*.91+X*side*.94,Vector3(2.16,2.23,2.5),"ffd9d8" if k==12 else "9fda6d",Y*side)
	part(Foliage.CROWN,Y*(h+.53),Vector3(2.79,2.71,2.61),"ffdedc" if k==12 else "aada72")
	o(Y*(h+0.53),2.79,2.71,2.61,t)
	if k==12:
		o(Vector3(-0.38,4.24,0.12),2.57,2.11,2.22,"ffcfca")
		for i in 6:
			o(Vector3(1.6*cos(i),0.036,sin(i)*1.86),0.31,0.043,0.19,t)
	else:
		for i in 10:
			dot(Vector3(1.71*cos(i*0.627),2.75+0.32*sin(i*5),1.21*sin(i*0.627)),0.32,"fda13d")

func plant(k: int,t: String):
	if k in [12,13,14]:
		tree(k,t)
		return
	if k==15:
		span_posts(k,WOOD)
		b(Y*2.87,3.78,0.29,0.54,WOOD)
		for j in 11:
			var p: Vector3 = Vector3((j-5)*0.32,3.04+0.19*cos((j-5)*0.44),0)
			dot(p,0.59,LEAF)
			dot(p+Z*0.26,0.21,CREAM if j%3 else t)
		for side in [-1,1]:
			for i in 6:
				var p: Vector3 = X*side*1.65+Y*(0.5+i*0.41)
				dot(p,0.54,LEAF)
				dot(p+Z*0.215,0.27,t if i%2 else HONEY)
		return
	if k==11:
		c(Y*0.54,0.075,1.06,LEAF)
		for i in 9:
			var a := TAU*i/9
			o(Vector3(0.197*sin(a),1.14+0.197*cos(a),0),0.18,0.29,0.18,t,-Z*a)
		dot(Y*1.15+Z*0.07,0.32,DARK)
		for side in [-1,1]:
			o(Vector3(0.14*side,0.59,0),0.21,0.48,0.24,LEAF,-Z*side*0.73)
		return
	if k==9:
		c(Y*0.176,2,0.34,CREAM)
		c(Y*0.33,1.78,0.14,DARK)
		for i in 9:
			bud(Y*0.36+Vector3(0.69,0,0).rotated(Y,i*TAU/9),t if i%3 else RED,1+(i%3)*0.08)
		bud(Y*0.4,CREAM,1.2)
		return
	b(Y*0.185,2,0.37,1 if k==8 else 0.72,WOOD)
	b(Y*0.33,1.85,0.12,0.85 if k==8 else 0.58,DARK)
	for j in 5:
		var p: Vector3 = Vector3((j-2)*0.36,0.36,0)
		if k==8:
			for side in [-1,1]:
				bud(p+Z*side*0.193,t if (j+side)%3 else CREAM,0.8+0.12*(j%3))
		else:
			o(p+Y*0.37,0.69,0.93,0.79,LEAF)
			dot(p+Z*0.312+Y*(0.35+0.26*sin(j*1.79)),0.26,t)
			dot(p+Y*0.8,0.28,CREAM if j%2 else t)

func parking(k: int,t: String):
	if k<=18:
		var w := C.size(k).x
		var d := C.size(k).y
		var n := 3 if k==17 else 1
		b(Y*0.066,w,0.036,d,t,Vector3.ZERO,CUBE)
		for j in n+1:
			var x := ((w-0.2)*j/n)-w*0.5+0.1
			b(Vector3(x,0.09,0),0.103,0.014,d-0.24,CREAM,Vector3.ZERO,CUBE)
		b(Vector3(0,0.091,-d/2+0.15),w-0.17,0.016,0.107,CREAM)
		for j in n:
			var p: Vector3 = X*((j+0.5)*w/n-w/2)+Y*0.094+Z*(d*0.29)
			b(p,0.112,0.018,0.96,CREAM)
			for side in [-1,1]:
				b(p+Z*(-0.26)+X*side*0.185,0.113,0.018,0.61,CREAM,Y*side*0.759)
	elif k==19:
		span_posts(k,IRON)
		b(Y*4.136,8.15,0.29,7.03,t)
		for j in 16:
			b(Vector3((j-7.5)*0.49,4.313,0),0.081,0.139,7,t)
		for side in [-1,1]:
			part(ROUND,Vector3(side*1.81,3.96,0),Vector3(0.22,0.186,4.12),GLOW,Vector3.ZERO,true)
	elif k==20:
		c(Y*0.84,0.138,1.73,IRON)
		b(Y*1.93,1.03,1.13,0.19,CREAM)
		b(Y*1.93,0.93,1.035,0.22,t)
		for side in [-1,1]:
			var p: Vector3 = Vector3(-0.16,1.93,side*0.126)
			b(p,0.097,0.73,0.055,CREAM)
			for h in [0,0.327]:
				b(p+Vector3(0.181,h,0),0.44,0.08,0.055,CREAM)
			b(p+Vector3(0.366,0.16,0),0.086,0.39,0.055,CREAM)
	elif k<=22:
		b(Y*0.83,0.77,1.64,0.68,t)
		b(Y*1.19+Z*0.35,0.61,0.54,0.08,INK)
		b(Y*1.24+Z*0.397,0.45,0.21,0.04,"7fd6ba")
		if k==21:
			for i in 11:
				var a := 0.6-i*0.4
				dot(Vector3(0.5+0.17*sin(a),0.833+0.51*cos(a),0.21),0.092,INK)
			b(Vector3(0.416,1.28,0.22),0.12,0.295,0.136,HONEY)
		else:
			b(Y*0.63+Z*0.34,0.465,0.11,0.071,IRON)
			for i in 3:
				dot(Vector3((i-1)*0.159,0.992,0.41),0.083,CREAM)
	else:
		b(Y*0.12,1.85,0.24,0.27,INK)
		for i in 4:
			b(Vector3((i-1.5)*0.44,0.13,0),0.23,0.25,0.276,t)

func tiles(k: int,t: String):
	var w := C.size(k).x
	if k!=30:
		b(Y*0.027,w,0.021,w,t,Vector3.ZERO,CUBE)
	match k:
		25:
			for i in 3:
				o(Vector3(0.17*(1-i%2*2),0.047,(i-1)*0.59),1.14,0.023,0.51,CREAM)
		26:
			for i in 8:
				b(X*((i-3.5)*0.375)+Y*0.04,0.028,0.009,2.98,DARK,Vector3.ZERO,CUBE)
		27:
			for side in [-1,1]:
				b(Vector3(side*0.5,0.041,side*0.5),1,0.008,1,CREAM,Vector3.ZERO,CUBE)
		28,29:
			for side in [-1,1]:
				b(Vector3(side*2.78,0.04,0),0.094,0.009,6,CREAM,Vector3.ZERO,CUBE)
				if k==29:
					b(Vector3(0,0.04,side*1.5),0.13,0.009,1.89,HONEY)
		30:
			for i in 9:
				b(Vector3((i-4)*0.66,0.067,0),0.43,0.025,1.93,t)
		31:
			for i in 9:
				o(Vector3(1.57*sin(i*1.9),0.047,1.53*cos(i*4.82)),0.32,0.016,0.14,LEAF)
