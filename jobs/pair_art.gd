extends RefCounted
## Lazily create the handful of objects needed by the pose currently on screen.
const P = preload("res://jobs/playful.gd")
const A = P.Act
const MODES := [A.FEED,A.SNOW,A.PRESENT,A.STYLE,A.SECRET,A.BLANKET,A.TOAST]
var shapes := {}
var shown := 0

func build(g,root: Node3D,kind: int) -> Node3D:
	var n: Node3D = g.group(root)
	match kind:
		A.FEED:
			g.cylinder(n,Vector3(0,0,.117),.021,.34,"937455").rotation.x = PI*.5
			for k in 3:
				g.ball(n,Vector3(0,0,.123*k+.107),Vector3.ONE*.14,["f28a88","f7e8dc","a6bf74"][k])
		A.SNOW:
			g.ball(n,Vector3.ZERO,Vector3.ONE*.304,"f5ffff")
			for k in 7:
				g.ball(n,Vector3(.111*sin(k*1.31),.108*cos(k*.793),.092*sin(k*3.75)),Vector3.ONE*.094,"effaff")
		A.PRESENT:
			g.box(n,Vector3.ZERO,Vector3(.446,.417,.407),"61a1ae",.055)
			g.box(n,Vector3(0,.166,0),Vector3(.478,.097,.446),"8cc3cb")
			for w in [Vector3(.081,.45,.46),Vector3(.49,.441,.072)]: g.box(n,Vector3.ZERO,w,"ffc56a")
			for side in [-1,1]: g.ball(n,Vector3(side*.083,.251,0),Vector3(.218,.093,.116),"ed8762").rotation.z = side*.416
		A.STYLE:
			g.box(n,Vector3.ZERO,Vector3(.224,.081,.051),"ec906b")
			for k in 6: g.box(n,Vector3((k-2.5)*.034,-.063,0),Vector3(.019,.1,.026),"eac174")
		A.SECRET:
			g.cylinder(n,Vector3.DOWN*.108,.107,.467,"d9b278")
			for i in 9:
				var q := Vector3(.18*sin(i*2.42),.091+.06*i*.484,.18*cos(i*2.42))
				var col: String = ["e55772","f6bbc8","fff1b7"][i%3]
				g.ball(n,q,Vector3(.218,.234,.202),col)
				g.ball(n,q+Vector3.UP*.11,Vector3(.096,.074,.095),"edb24c")
			g.cylinder(n,Vector3.DOWN*.121,.124,.053,"db7386")
		A.BLANKET:
			g.box(n,Vector3(0,.49,.431),Vector3(1.868,.689,.179),"94caca",.085)
			g.box(n,Vector3(0,.232,.676),Vector3(1.887,.325,.563),"98c6d1",.136)
			for k in range(-4,5):
				g.box(n,Vector3(.201*k,.472,.528),Vector3(.081,.657,.024),"629ab1",.009)
			for k in 4: g.box(n,Vector3(0,.197+.18*k,.546),Vector3(1.862,.044,.021),"fef0d0")
		A.TOAST:
			g.cylinder(n,Vector3.ZERO,.126,.326,"df8456")
			g.cylinder(n,Vector3.UP*.169,.133,.034,"fff0dd")
			g.cylinder(n,Vector3.UP*.19,.104,.011,"673e31")
			g.ball(n,Vector3(.121,0,0),Vector3(.113,.157,.061),"fff0dd")
	g.batch_props(n)
	shapes[kind] = n
	return n

func update(g,root: Node3D,p: int,kind: int,phase: float,alpha: float,bones: Array):
	var lead: bool = g.playtime.first[p]
	var target := kind if kind in MODES and alpha>.04 and (lead or kind==A.TOAST) else 0
	if shown!=target:
		if shown and is_instance_valid(shapes.get(shown)): shapes[shown].hide()
		shown = target
	if shown==0: return
	var n: Node3D = shapes.get(target) if shapes.has(target) else build(g,root,target)
	n.show()
	n.scale = Vector3.ONE*maxf(.03,alpha)
	var hand: Vector3 = bones[21].origin
	var partner: Node3D = g.players[1-p]
	var both := root.to_local(partner.global_position.lerp(g.players[p].global_position,.5))
	match target:
		A.FEED:
			n.position = hand
			n.rotation.x = -.24
		A.STYLE: n.position = hand+Vector3.UP*.11
		A.PRESENT:
			n.position = both+Vector3(0,.879,lerpf(-.229,.229,smoothstep(.32,.66,phase)))
			n.rotation.y = .154*sin(phase*TAU)
		A.SECRET:
			n.position = Vector3(-.54,.686,-.279).lerp(both+Vector3.UP*.958,smoothstep(.22,.432,phase))
			n.rotation.z = sin(phase*TAU)*.174
		A.TOAST: n.position = hand+Vector3.UP*.08
		A.BLANKET: n.position = Vector3(both.x,-.049,0)
		A.SNOW:
			var progress := clampf((phase-.064)/.278,0.,1.)
			if progress>=1.:
				n.hide()
				return
			var end := root.to_local(partner.global_position+Vector3.UP)
			if end.length()>6.21 or end.z<.27: end = Vector3(0,.32,6.13)
			n.position = hand.lerp(end,progress)+Vector3.UP*sin(progress*PI)*.59
