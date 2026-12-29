extends RefCounted
## Runtime skeleton for the rounded mascots. Work anchors remain authoritative.
## A two-link solution folds the elbow or knee before a sleeve starts stretching.
const Play = preload("res://jobs/playful.gd")
const A = Play.Act
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const GLOVE := "fff1d0"
var skeleton := Skeleton3D.new()
var local := []
var parents := []
var attachments := {}
var lengths := {}
var root: Node3D
var index := 0
var torso: BoneAttachment3D
var ankles := []
var sleeves := []
var cuffs := []
var thighs := []
var shins := []
var toe_caps := []
var heels := []
var spikes := []
var hearts := []
var squirt := preload("res://jobs/water_jet.gd").new()
var watergun: Node3D
var mementos := preload("res://jobs/pair_art.gd").new()
var callsign := ""
var coat := ""
var trim := ""
var motion := [Vector3.ZERO,Vector3.ZERO]
var joyful := 0.0
var ear_lag := [Vector2.ZERO,Vector2.ZERO]
var ear_rate := [Vector2.ZERO,Vector2.ZERO]
var lids := []
var open_mouth: Node3D
var tongue: Node3D
var sweat: Node3D
var heart_sign: Node3D
var physics := preload("res://jobs/active_body.gd").new()
var last_kind := 0
var finish := preload("res://jobs/crew_finish.gd").new()

func bone(label: String,parent: int,p: Vector3) -> int:
	var n := skeleton.add_bone(label)
	var pose := Transform3D(Basis.IDENTITY,p)
	local.append(pose)
	parents.append(parent)
	if parent>=0:
		skeleton.set_bone_parent(n,parent)
		pose = local[parent].affine_inverse()*pose
	skeleton.set_bone_rest(n,pose)
	skeleton.set_bone_pose(n,pose)
	return n

func write(n: int,pose: Transform3D):
	local[n] = pose
	var parent: int = parents[n]
	var relative: Transform3D = local[parent].affine_inverse()*pose if parent>=0 else pose
	skeleton.set_bone_pose(n,relative)

func anchor(n: int) -> BoneAttachment3D:
	var joint := BoneAttachment3D.new()
	skeleton.add_child(joint)
	joint.bone_idx = n
	attachments[n] = joint
	return joint

func link(g,n: int,width: float,tint: String,parts: Array):
	var joint := anchor(n)
	parts.append(g.ball(joint,Vector3.ZERO,Vector3.ONE*width,tint))
	var body: Node3D = g.group(joint)
	var strip := CylinderMesh.new()
	strip.top_radius = width*0.5
	strip.bottom_radius = width*0.46
	strip.height = 1.0
	strip.radial_segments = 20
	strip.rings = 1
	parts.append(g.piece(body,strip,Vector3.DOWN*0.502,tint))
	lengths[n] = body

func bind(g,d: Dictionary,i: int):
	index = i
	root = d.root
	callsign = "Bear" if i==0 else "Hare"
	coat = g.COATS[i]
	trim = g.TRIMS[i]
	skeleton.name = callsign+"Rig"
	root.add_child(skeleton)
	bone("Hips",-1,Y*0.407)
	bone("Lumbar",0,Y*0.525)
	bone("Spine",1,Y*0.646)
	bone("Chest",2,Y*0.79)
	bone("Neck",3,Y*0.929)
	bone("Head",4,Y*1.231)
	torso = anchor(2)
	var upper_coat := anchor(3)
	# The outside of the jacket, satchel and buttons follow the spine.
	for thing in root.get_children():
		if thing is MeshInstance3D and thing not in d.boots:
			var high: bool = thing.position.y>0.74
			thing.reparent(upper_coat if high else torso,false)
			thing.position.y -= 0.79 if high else 0.646
	for k in 2:
		var s := k*2-1
		var mark := ".L" if k==0 else ".R"
		var blade := bone("Scapula"+mark,3,Vector3(s*0.12,0.76,-0.083))
		var clavicle := bone("Clavicle"+mark,blade,Vector3(0.202*s,0.791,0))
		var upper := bone("UpperArm"+mark,clavicle,Vector3(0.39*s,0.786,0))
		var lower := bone("Forearm"+mark,upper,Vector3(0.46*s,0.568,0.029))
		var wrist := bone("Wrist"+mark,lower,Vector3(0.472*s,0.412,0.12))
		var palm := bone("Palm"+mark,wrist,Vector3(0.472*s,0.39,0.12))
		var thigh := bone("Thigh"+mark,0,Vector3(0.168*s,0.426,0))
		var shin := bone("Shin"+mark,thigh,Vector3(0.177*s,0.289,0.087))
		var ankle := bone("Ankle"+mark,shin,Vector3(0.201*s,0.172,0.036))
		var toe := bone("Toe"+mark,ankle,Vector3(0.201*s,0.067,0.16))
		bone("Ear"+mark,5,Vector3(0.321*s,1.554,0))
		# The last node of a stretching arm is the mitten.
		sleeves.append_array(d.sleeves[k].get_children().slice(0,-1))
		link(g,upper,0.239,coat,sleeves)
		link(g,lower,0.231,coat,sleeves)
		link(g,thigh,0.259,coat,thighs)
		link(g,shin,0.238,trim,shins)
		var mitten := anchor(palm)
		g.ball(mitten,Vector3.ZERO,Vector3(0.268,0.281,0.27),GLOVE)
		g.ball(mitten,Vector3(-s*0.091,0.022,0.078),Vector3(0.12,0.131,0.117),GLOVE)
		cuffs.append(g.ball(anchor(wrist),Vector3(0,0.088,-0.012),Vector3(0.283,0.096,0.262),trim))
		# The two original shoulder handles are retained as seat and tool targets.
		for part in d.hands[k].get_children():
			part.hide()
		ankles.append(anchor(ankle))
		d.boots[k].rotation = Vector3.ZERO
		var rubber := String(g.SOLES[i])
		toe_caps.append(g.ball(anchor(toe),Z*0.05,Vector3(0.306,0.132,0.235),rubber))
		heels.append(g.ball(d.boots[k],Vector3(0,-0.105,-0.042),Vector3(0.327,0.138,0.35),String(g.SOLES[i])))
	details(g,d)
	finish.bind(g,d)
	for n in 5:
		var star: Node3D = g.group(root)
		spikes.append(star)
		for j in 3:
			g.box(star,Vector3.ZERO,Vector3(0.081,0.213,0.074),"ffcd39",0.034).rotation.z = j*PI/3
		star.hide()
	for n in 3:
		var heart: Node3D = g.group(root)
		hearts.append(heart)
		for s in [-1,1]:
			g.ball(heart,Vector3(s*0.062,0,0),Vector3(0.184,0.298,0.143),"ed6480").rotation.z = -s*0.617
		heart.hide()
	watergun = g.group(root)
	g.box(watergun,Vector3.ZERO,Vector3(0.21,0.23,0.553),"ff9054",0.077)
	g.ball(watergun,Vector3(0,0.123,-0.139),Vector3(0.225,0.24,0.315),"4ac5ce")
	g.box(watergun,Vector3(0,0,0.286),Vector3(0.138,0.139,0.184),GLOVE)
	watergun.hide()
	root.add_child(squirt)

func details(g,d: Dictionary):
	for side in [-1,1]:
		var eyelid = g.group(d.head)
		lids.append(eyelid)
		for k in [-1,0,1]:
			var x: float = side*0.17+k*0.032
			var y := 0.032-0.017*absf(k)
			var z := 0.213+0.325*sqrt(1.0-pow(x/0.455,2)-pow((y+0.06)/0.375,2))
			var line = g.ball(eyelid,Vector3(x,y,z),Vector3(0.057 if k else 0.045,0.023,0.024),g.DARK)
			line.rotation = Vector3(0,side*0.25,-0.62*k)
		eyelid.hide()
	open_mouth = g.ball(d.head,Vector3(0,-0.139,0.534),Vector3(0.126,0.101,0.037),"713848")
	tongue = g.ball(d.head,Vector3(0,-0.162,0.55),Vector3(0.076,0.039,0.014),"ff8a83")
	sweat = g.group(d.head)
	g.ball(sweat,Vector3.ZERO,Vector3(0.083,0.114,0.077),"61c3da")
	g.ball(sweat,Vector3(0.015,0.016,0.034),Vector3(0.021,0.037,0.018),"fefdf1")
	heart_sign = g.group(root,Vector3(0,1.174,0.875))
	for s in [-1,1]:
		g.ball(heart_sign,Vector3(s*0.067,0,0),Vector3(0.204,0.307,0.144),"eb4567").rotation.z = -s*0.681
	g.ball(heart_sign,Vector3(0.112,0.063,0.062),Vector3(0.04,0.066,0.028),"ffb7ad").rotation.z = -0.53
	for part in [open_mouth,tongue,sweat,heart_sign]:
		part.hide()

func expression(g,d: Dictionary,n: int,u: float,a: float,dt: float):
	var p := index
	var lifted: bool = not g.seat[p] and (g.carrying_heavy(p) or g.pulling[p])
	var startled: bool = g.hit[p]>0.135 or g.pulling[1-p]
	var happy := n in [A.HEART,A.WAVE,A.HUG,A.CHEER,A.DANCE,A.FIVE,A.PAT,A.BACK,A.CRADLE,A.TOGETHER,A.SPIN,A.SHOULDERS,A.FEED,A.PRESENT,A.STYLE,A.SECRET,A.SWAY,A.TOAST]
	joyful = lerpf(joyful,a if happy else 0.0,1.0-exp(-dt*14.0))
	var blink := (joyful>0.56 and n in [A.HEART,A.HUG,A.CHEER,A.PAT,A.CRADLE,A.FIVE,A.FEED,A.SECRET,A.PRESENT]) or (a>.72 and n in [A.LAP,A.BLANKET])
	var laugh := joyful>0.48 and n not in [A.HUG,A.PAT,A.CRADLE]
	var dt_spring := minf(0.033,dt)
	for k in 2:
		var side := 2*k-1
		d.eyes[k].visible = not blink
		lids[k].visible = blink
		d.smile[k].visible = not (startled or laugh or lifted)
		d.smile[k].scale.x = 0.07+0.033*joyful
		d.smile[k].position.x = side*(0.025+0.014*joyful)
		d.cheeks[k].scale = Vector3(0.134,0.068,0.046)*(1.0+0.24*joyful)
		var ear: Node3D = d.ears[k]
		var target := Vector2(ear.rotation.x,ear.rotation.z)
		if lifted:
			target.x -= 0.326
		if n in [A.DANCE,A.TOGETHER,A.SPIN,A.CHEER]:
			target.y += a*0.36*cos(u*TAU*6+k*0.53)
		ear_rate[k] += ((target-ear_lag[k])*(217.0 if p==0 else 147.0)-ear_rate[k]*13.81)*dt_spring
		ear_lag[k] += ear_rate[k]*dt_spring
		ear.rotation = Vector3(ear_lag[k].x,0.0,ear_lag[k].y)
	finish.face(g,d,p,joyful,startled)
	open_mouth.visible = startled or laugh or lifted
	open_mouth.scale = Vector3(0.073,0.077,0.035) if startled else Vector3(0.079,0.051+0.012*finish.tremor,0.033) if lifted else Vector3(0.148,0.088+0.014*sin(g.clock_time*11.4),0.038)
	tongue.visible = laugh and not (lifted or startled)
	sweat.visible = lifted
	if lifted:
		var cycle := fposmod(float(g.clock_time)*0.78,1.0)
		sweat.position = Vector3(0.426+cycle*0.032,0.197-cycle*0.228,0.33)
		sweat.scale = Vector3.ONE*maxf(0.013,sin(PI*cycle))
	heart_sign.visible = n==A.HEART and a>0.38
	if heart_sign.visible:
		heart_sign.scale = Vector3.ONE*maxf(0.01,a*(1.13+0.16*cos(u*TAU*4)))
		heart_sign.position.y = 1.17+0.048*cos(u*TAU*2)

func axis(toward: Vector3) -> Basis:
	if toward.length_squared()<0.0000003:
		return Basis.IDENTITY
	return Basis(Quaternion(Vector3.DOWN,toward.normalized()))

func span(n: int,a: Vector3,b: Vector3):
	write(n,Transform3D(axis(b-a),a))
	lengths[n].scale.y = maxf(0.001,a.distance_to(b))

func limb(n: int,source: Vector3,target: Vector3,pole: Vector3,length: float,tilt:=Basis.IDENTITY):
	var line := target-source
	var aim := line.normalized() if line.length_squared()>0.00001 else Vector3.DOWN
	var out := pole-aim*pole.dot(aim)
	if out.length_squared()<0.00001:
		out = Y.cross(aim) if absf(aim.y)<0.94 else X
	var h2 := length*length-line.length_squared()*0.25
	var extra := sqrt(maxf(0.0001,h2))+0.053*smoothstep(2*length,1.1,line.length())
	var pivot := (source+target)*0.5+out.normalized()*extra
	span(n,source,pivot)
	span(n+1,pivot,target)
	write(n+2,Transform3D(axis(target-pivot) if n in [8,19] else tilt,target))

func pose_body(g,d: Dictionary,n: int,t: float,a: float,primary: bool):
	var freq := t*TAU
	var pulse := sin(t*PI)
	var glance := Vector3.ZERO
	var lean := Vector3.ZERO
	var shift := Vector3.ZERO
	match n:
		A.WAVE:
			lean.z = 0.135+0.06*cos(t*10)
			glance.z = -0.18
		A.BOW:
			lean.x = 0.858*pulse
			glance.x = 0.369*pulse
			shift.z = -0.212*pulse
			shift.y = -0.078
		A.HEART:
			glance.z = -0.197
			shift.y = 0.057*sin(freq*3)
		A.CHEER:
			lean.x = -0.167
		A.DANCE,A.TOGETHER:
			lean.z = sin(freq*6)*0.29
			lean.y = 0.372*cos(freq*6)
			glance.z = -lean.z*1.23
			shift.y = 0.112*absf(sin(freq*6))
			shift.x = -0.088*sin(freq*6)
		A.POINT:
			lean.y = -0.33
			glance.y = 0.23
		A.SIT:
			shift.y = -0.238
			lean.x = -0.169
		A.FLOP:
			lean.x = -1.461
			shift.y = 0.29
			glance.z = 0.216
		A.TUMBLE:
			root.rotation.x = wrapf(root.rotation.x+freq,-PI,PI)
			root.position += (Y-root.basis.y)*0.787
			glance.x = 0.533
		A.PUSH:
			lean.x = 0.25
		A.KICK:
			lean.x = -0.43
			lean.z = -0.226
		A.SQUIRT:
			lean.y = -0.21
			glance.y = 0.185
		A.HUG:
			lean.x = 0.089
			shift.x = 0.164
			glance.z = -0.289
		A.FIVE:
			lean.z = -0.116 if primary else 0.116
			shift.y = 0.102*pulse
		A.PAT:
			lean.x = 0.11
			if not primary:
				shift.y = -0.14+0.035*sin(freq*4)
				glance.z = -0.123
		A.PERCH:
			lean.x = .168 if primary else .076
			shift.y = -.044 if primary else -.033
			shift.z = .11 if primary else -.126
			glance.y = .12 if primary else .32*sin(freq)
			glance.x = -.148 if primary else .184
		A.BACK:
			lean.x = 0.24 if primary else 0.162
			shift.z = 0.13 if primary else -0.19
			glance.z = -0.104 if primary else 0.33
		A.CRADLE:
			if primary:
				lean.x = -0.173
				glance.x = 0.18
			else:
				lean.x = -1.18
				glance.x = 0.419
				glance.y = -0.83
		A.LAP:
			if primary:
				shift.y = -.233
				lean.x = .188
				glance.x = .31
			else:
				# Lie back with the head toward the seated partner.
				root.rotation.y += PI*a
				lean.x = -1.482
				shift.y = .384
				shift.z = -.047
				glance.z = .195
		A.SHOULDERS,A.BLANKET:
			var side := 1. if primary else -1.
			if n==A.BLANKET: shift.y = -.218
			lean.z = side*.109+.041*sin(freq*6.)
			glance.z = side*.195-.03*cos(freq*5.)
			glance.y = -side*.17
		A.FEED,A.PRESENT,A.STYLE,A.TOAST:
			lean.x = .099*sin(t*PI) if primary else .047
			glance.x = -.15 if n in [A.FEED,A.TOAST] and pulse>.68 else .196
			glance.z = .079*sin(freq*3.) if primary else -.168*sin(freq*1.4)
		A.SECRET:
			lean.x = -.126 if primary else -.223*pulse
			glance.y = .17 if primary else -.1
			shift.y = maxf(0.,sin((t-.294)*PI*4.))*pulse*.156 if not primary else 0.
		A.SWAY:
			lean.z = .188*sin(freq*4.)
			lean.x = -.08
			glance.y = .218
			shift.y = .061*absf(cos(freq*5.))
		A.SNOW:
			lean.y = -.52*cos(t*PI*2.2)
			glance.y = -lean.y*.53
			lean.x = .21*sin(t*PI*2.7)
		A.SPIN:
			root.rotation.y += freq*2
			lean.x = 0.111
	root.position += shift*a
	root.rotation += lean*a
	d.head.rotation += glance*a
	if n in [A.HEART,A.HUG,A.PAT,A.FLOP,A.CRADLE] and a>0.65:
		for eye in d.eyes:
			eye.scale.y = 0.023
	if n==A.HUG:
		d.head.rotation.y += 0.42*a
	elif n in [A.PUSH,A.FIVE,A.TOGETHER]:
		d.head.rotation.y *= 0.551
	if g.hit[index]>0.089 and n==0:
		var spin: float = maxf(0,0.72-g.hit[index])
		root.rotation.z += 0.345*sin(spin*13.2)

func pose_hand(g,p: int,k: int,n: int,phase: float,primary: bool,idle: Vector3) -> Vector3:
	var s := k*2-1
	var t := phase*TAU
	var other: Node3D = g.players[1-p]
	var player: Node3D = g.players[p]
	var mid := (player.global_position+other.global_position)*0.5
	match n:
		A.WAVE:
			if k: return Vector3(0.712+0.211*cos(t*4),1.54+0.12*sin(t*4),0.268)
		A.BOW:
			return Vector3(0.136*s,0.531,0.466)
		A.HEART:
			return Vector3(0.127*s,1.031+0.048*cos(t*2),0.791)
		A.CHEER:
			return Vector3(0.767*s,1.651+0.073*sin(t*3),0.193)
		A.DANCE,A.TOGETHER:
			return Vector3((0.736+0.131*cos(t*8))*s,1.009+0.53*sin(t*6)*s,0.396+0.25*cos(t*6))
		A.POINT:
			if k==1: return Vector3(0.421,0.997,0.971)
			return Vector3(-0.524,0.461,0.144)
		A.SIT:
			return Vector3(0.39*s,0.49,0.672)
		A.FLOP:
			return Vector3(0.871*s,0.68,0.051)
		A.TUMBLE:
			return Vector3(0.392*s,0.84,0.459)
		A.PUSH:
			return Vector3(0.349*s,0.845,0.48+0.591*maxf(0,sin(phase*PI*1.491)))
		A.KICK:
			return Vector3(0.652*s,0.592,-0.352*s)
		A.SQUIRT:
			return Vector3(0.218 if k else 0.057,0.803,0.576 if k else 0.826)
		A.HUG:
			return root.to_local(other.to_global(Vector3(-s*0.401,0.754+s*0.135,-0.194)))
		A.FIVE:
			if k==(1 if primary else 0):
				# Opposite hands meet beside the cheeks at the same world point.
				var outward := player.basis.x*s
				var point := mid+outward*0.507+Y*(1.174+0.302*sin(phase*PI))
				var stretch := 0.3+0.7*smoothstep(0.07,0.405,phase)*(1.0-smoothstep(0.59,0.973,phase))
				var rest := player.global_position+outward*0.638+Y*0.786
				return root.to_local(rest.lerp(point-player.basis.z*0.111,stretch))
		A.PAT:
			if k and primary:
				return root.to_local(other.global_position+Y*(1.591+0.058*cos(t*5))+X*0.094*sin(t*3))
		A.LINK:
			var l := player.to_local(other.global_position)
			if signf(l.x)==s or (absf(l.x)<0.008 and s==(1 if primary else -1)):
				return root.to_local(mid+Y*(0.615+0.046*sin(t*8)))
		A.PERCH:
			if primary: return Vector3(s*.527,1.032,.183)
			return root.to_local(other.to_global(Vector3(s*.319,1.44,.142)))
		A.BACK:
			if primary:
				return Vector3(s*0.429,0.519,-0.51)
			return root.to_local(other.to_global(Vector3(s*0.327,0.952,0.347)))
		A.CRADLE:
			if primary:
				return Vector3(s*0.486,0.829,0.939)
			return root.to_local(other.to_global(Vector3(s*0.293,0.925,0.339)))
		A.LAP:
			if primary: return Vector3(.211*s,.483+.052*sin(5*t),.695)
			return Vector3(.264*s,.622,.189)
		A.SHOULDERS:
			if k==(0 if primary else 1):
				return root.to_local(other.to_global(Vector3(s*.041,.897,.098)))
			return Vector3(.578*s,.462,.218)
		A.FEED:
			if primary and k: return Vector3(.158,1.04+.113*sin(phase*PI),.66+.225*sin(phase*PI))
			return Vector3(.27*s,.72,.32)
		A.PRESENT,A.SECRET:
			var reach := smoothstep(.16,.45,phase) if n==A.SECRET else sin(phase*PI)
			return Vector3(.211*s,.669+.251*reach,.41+.311*reach)
		A.TOAST:
			return Vector3(s*.17,.84+.127*cos(t*2.),.41+.226*sin(phase*PI))
		A.SNOW:
			if k: return Vector3(.36,1.36-.694*phase,.69*sin(t*1.75))
			return Vector3(-.46,.672,.241)
		A.SWAY:
			return root.to_local(mid+player.basis.x*(.468*s)+Y*(1.+.132*sin(t*4.)*s))
		A.BLANKET:
			return Vector3(.323*s,.879,.369)
		A.STYLE:
			if primary: return root.to_local(other.to_global(Vector3(.264*s,1.211+.356*sin(t*2.),.374)))
			return Vector3(.518*s,.569,.224)
		A.SPIN:
			return Vector3(s*0.928,0.743,0.039)
	return idle

func feet(g,d: Dictionary,k: int,phase: float,n: int,a: float,primary: bool,sitting: bool):
	var side := k*2-1
	var boot: Node3D = d.boots[k]
	var hip: Vector3 = local[0]*Vector3(side*0.161,0.05,0)
	var target := boot.position
	target.x = (0.2+finish.pull*.038)*side
	var t := phase*TAU
	var turn := 0.0
	var p := index
	if sitting or n in [A.SIT,A.BLANKET] or (n==A.LAP and primary) or (n in Play.HELD and not primary):
		target = Vector3(side*0.236,0.399,0.434)
		if n==A.BACK:
			target = Vector3(side*0.469,0.201,0.768)
		if n==A.PERCH:
			target = Vector3(side*.538,-.044,.585)
		if n==A.CRADLE:
			target = Vector3(side*0.224,-0.12,0.272)
		turn = -0.566
	elif n==A.KICK and k==1:
		var kick := smoothstep(0,0.411,phase)*(1-smoothstep(0.551,1,phase))
		target += Vector3(0.042,0.826,0.92)*kick
		turn = -0.935*kick
	elif n in [A.DANCE,A.TOGETHER,A.SWAY]:
		target.x = side*0.31
		target.y += maxf(0,cos(t*6)*side)*0.218
		target.z = 0.238*side*cos(t*6)
	elif n==A.TUMBLE:
		target.y += a*0.132
		target.z += a*0.223
	elif not g.seat[p]:
		var cycle: float = g.step_phase[p]
		var stride: float = g.stride_gain[p]
		turn = clampf(-stride*0.513*cos(cycle)*side,-0.6,0.52)
		if g.air[p]:
			target.y += 0.111+side*0.037
			target.z += side*0.182
		elif n not in [A.FLOP,A.SPIN,A.LAP]:
			# Counter-rotate the planted toe through a lean or landing.
			var local_height: float = (root.to_global(target)-g.players[p].position).y
			target.y += clampf(0.169-local_height,-0.12,0.32)*(1.0-maxf(0,sin(cycle)*side)*stride)
	var plant: bool = not n and not sitting and not g.seat[p] and not g.air[p] and g.stride_gain[p]>0.2 and sin(g.step_phase[p])*side<0
	var world := root.to_global(target)
	if plant and sole[k]!=Vector3.INF and world.distance_to(sole[k])<0.51:
		target = root.to_local(world.lerp(sole[k],0.89))
		turn *= 0.19
	else:
		sole[k] = world if plant else Vector3.INF
	if g.get("life"):
		var team = (g.hub.life if g.hub else g.life).team
		if team.enabled: target = team.limb(g,p,k,target)
	boot.position = target
	boot.rotation = Vector3(turn,side*0.087,0.0)
	limb(12+k*11,hip,target,Vector3(side*0.18,0.02,1),0.174,boot.basis)
	var curl := -turn*0.74 if not n and not sitting else 0.0
	write(15+k*11,boot.transform*Transform3D(Basis(X,curl),Vector3(0,-0.105,0.094)))

func effects(g,n: int,t: float,a: float):
	var p := index
	for j in 5:
		var star: Node3D = spikes[j]
		star.visible = g.hit[p]>0.15 or (n==A.FIVE and absf(t-0.5)<0.124)
		if star.visible:
			var center := Y*1.92
			if n==A.FIVE:
				star.visible = g.playtime.first[index]
				center = local[21].origin+Z*0.111
				var angle := (j-2.0)*0.61
				star.position = center+Vector3(sin(angle),cos(angle),0)*0.464
			else:
				star.position = center+Vector3(0.566,0.086*sin(j+g.clock_time*5),0).rotated(Y,j*TAU/5+g.clock_time*6)
			star.rotation = Vector3(0,g.clock_time*1.4,g.clock_time*3.472)
	for j in 3:
		var heart: Node3D = hearts[j]
		heart.visible = n in [A.HEART,A.HUG,A.PAT,A.CRADLE,A.FEED,A.PRESENT,A.SECRET,A.SHOULDERS] and a>0.1
		if heart.visible:
			var h := fposmod(t*1.137+j*0.334,1)
			heart.position = Vector3((j-1)*0.389+0.083*sin(t*13),1.893+h*0.791,0.111)
			var camera := root.get_viewport().get_camera_3d()
			if camera:
				heart.global_basis = camera.global_basis.orthonormalized()
			else:
				heart.rotation.y = 0.312*sin(t*17)
			heart.scale = Vector3.ONE*maxf(0.013,sin(h*PI)*1.33*a)
	mementos.update(g,root,index,n,t,a,local)
	watergun.visible = n==A.SQUIRT
	watergun.position = Vector3(0.222,0.918,0.794)
	if watergun.visible:
		var tip := watergun.position+Z*0.38
		var tail := clampf((t-0.85)/0.147,0,1)
		var head := clampf(t*2.98,0,1)
		squirt.direct(tip,tip+Z*4.71-Y*0.269,Vector3.ZERO,0.34,g.clock_time,false,0.61,tail,head)
	else:
		squirt.hide()

var sole := [Vector3.INF,Vector3.INF]
var previous := Vector3.INF
var previous_yaw := 0.0
var speed := Vector3.ZERO
var flex := Vector3.ZERO
var rate := Vector3.ZERO
var falling := false

# Spring axes are forward bend, compression, and sideways bend.
func react(g,dt: float,free: bool):
	var actor: Node3D = g.players[index]
	var now := actor.position
	var h := clampf(dt,0.001,0.08)
	if not free or previous==Vector3.INF or previous.distance_to(now)>1.0:
		flex = Vector3.ZERO
		rate = Vector3.ZERO
		speed = Vector3.ZERO
		sole.fill(Vector3.INF)
	else:
		var v := (now-previous)/h
		var change := actor.basis.inverse()*(v-speed)
		var yaw := angle_difference(previous_yaw,actor.rotation.y)
		var force := Vector3(-change.z,0,change.x).limit_length(5)*0.46
		force.z += clampf(yaw,-0.22,0.22)*2.4
		if falling and not g.air[index]:
			force.y += clampf(-speed.y*0.55,0.6,2.6)
		rate += force
		speed = v
		var goal := Vector3(0.13,0.073,0) if g.carrying_heavy(index) else Vector3.ZERO
		if g.air[index]:
			goal += Vector3(-0.08,0.032,0)
		var steps := ceili(h*120)
		for j in steps:
			rate += ((goal-flex)*184.0-rate*17.0)*(h/steps)
			flex += rate*(h/steps)
		flex = flex.clamp(Vector3(-0.24,-0.048,-0.23),Vector3(0.3,0.135,0.23))
	previous = now
	previous_yaw = actor.rotation.y
	falling = g.air[index] and free

func animate(g,d: Dictionary,dt: float):
	var p := index
	var social = g.playtime
	var n: int = social.kind[p]
	var day = (g.hub.life if g.hub else g.life).outings if social.on_date(g,p) else null
	var t: float = social.time[p]
	if g.my==1 and g.online and n and g.last_frame>0:
		t += clampf((Time.get_ticks_msec()-g.last_frame)*0.001,0.0,0.073)
	var primary: bool = social.first[p]
	var u := clampf(t/maxf(0.011,Play.TIMES[n]),0,1)
	var a := smoothstep(0,0.198,t)
	if n not in Play.LOOP:
		a *= 1.0-smoothstep(Play.TIMES[n]-0.243,Play.TIMES[n],t)
	var town = g.pet_town()
	var held_pet: bool = g.with_pet(p) and not g.seat[p]
	var pat: float = town.pets.affection[p] if town and not g.seat[p] else 0.0
	if pat>0:
		root.rotation.x += 0.18*sin(PI*pat/1.32)
	var seated: bool = social.seated(g,p)
	if n:
		pose_body(g,d,n,u,a,primary)
	if seated:
		root.rotation.x = -0.114
	var breathe: float = 0.013*sin(2.913*g.clock_time+0.761*p)
	var leg: float = g.step_phase[p]
	var stride: float = g.stride_gain[p]
	react(g,dt,not seated and not g.seat[p] and n not in Play.HELD)
	finish.body(g,d,p,dt,not seated and not g.seat[p] and not n)
	var stance := Vector3.ZERO
	if g.get("life") and not seated and not g.seat[p]:
		stance = (g.hub.life if g.hub else g.life).team.posture(g,p)
	var swing := cos(leg)*stride
	var shift := sin(leg)*stride
	var hips := Vector3(-0.043*shift,0.407-flex.y,-0.31*flex.y)
	hips += Vector3(.005*finish.tremor,-.076*finish.pull+.005*finish.tremor,-.052*finish.pull)
	var pelvis := Basis.from_euler(Vector3(-flex.x*0.36-finish.pull*.13,swing*0.155,shift*0.103))
	var bend := Vector3(breathe+flex.x,-0.173*swing,flex.z-0.09*shift)
	bend += Vector3(finish.pull*.23+.011*finish.tremor,0,.013*finish.tremor)
	hips.y -= stance.y
	bend += Vector3(stance.x,.0,stance.z)
	var spine := Basis.from_euler(bend*0.63)
	var chest := Transform3D(Basis.from_euler(bend),hips+spine*Y*(0.383+breathe))
	write(0,Transform3D(pelvis,hips))
	write(1,Transform3D(pelvis.slerp(spine,0.55),hips+Y*0.118))
	write(2,Transform3D(spine,hips+spine*Y*(0.239+breathe)))
	write(3,chest)
	var neck := chest*Vector3(0,0.14,0)
	write(4,Transform3D(chest.basis.slerp(d.head.basis.orthonormalized(),0.48),neck))
	d.head.position = neck+Y*(d.head.position.y-0.93)
	d.head.rotation += Vector3(flex.x*0.33-rate.x*0.026,-swing*0.046,flex.z*0.32-rate.z*0.021)
	write(5,Transform3D(d.head.basis.orthonormalized(),d.head.position))
	for k in 2:
		var base := 6+k*11
		var s := k*2-1
		feet(g,d,k,u,n,a,primary,seated)
		write(base+10,local[5]*d.ears[k].transform)
		var handle: Node3D = d.hands[k]
		var rig: Node3D = d.sleeves[k]
		var curved := rig.visible
		var wrist: Vector3 = rig.get_child(8).position if curved else root.to_local(handle.get_child(1).global_position)
		var shoulder := chest*Vector3(0.39*s,0,0)
		var pole := Vector3(s*0.84,-0.693,-0.361)
		if not curved and not g.seat[p] and g.hand_task(p,k)==Vector3.INF and g.punch[p]<0.31:
			wrist = shoulder+Vector3(0.069*s,-0.381,0.061+0.212*swing*s)
			if g.air[p]:
				wrist += Vector3(s*0.203,0.116,-0.165)
			if seated:
				wrist = Vector3(0.316*s,0.57,0.387)
			if n:
				wrist = wrist.lerp(pose_hand(g,p,k,n,u,primary,wrist),a)
			if day: wrist = day.arm(p,s,wrist)
			if motion[k]!=Vector3.ZERO and last_kind==n:
				wrist = motion[k].lerp(wrist,1-exp(-maxf(dt,0.003)*27.3))
			motion[k] = wrist
		else:
			motion[k] = Vector3.ZERO
		if g.seat[p]:
			var vehicle = g.mounted_body(p) if g.mounted_body(p)!=g.truck else null
			if g.mounted_driver(p):
				var rim: Node3D = vehicle.steering if vehicle else g.helm
				if rim and (vehicle or not g.wave_out(p)):
					wrist = root.to_local(rim.to_global(Vector3(-s*0.223,0.018,0)))
			elif vehicle and vehicle.tool and vehicle.tool.platform and (vehicle.operating or vehicle.tool.raised()):
				wrist = Vector3(s*0.373,0.948,0.588)
				if g.acting[p]:
					wrist += Vector3(s*0.107,0.412,0.218)
		if held_pet:
			wrist = Vector3(s*0.284,0.563,0.624)
		elif pat>0 and k==0 and town.pets.stroking[p]>=0:
			var animal: Node3D = town.pets.animals[town.pets.stroking[p]].node
			var touch := root.to_local(animal.head.to_global(Vector3(0,0.286,sin(pat*15)*0.136)))
			wrist = wrist.lerp(touch,smoothstep(0,0.22,minf(pat,1.32-pat)))
		if not g.seat[p]:
			shoulder += (wrist-shoulder).limit_length(1.06)*0.085
		var reach := (wrist-shoulder).limit_length(0.55)
		var blade := chest.basis*Basis(X,reach.y*0.31)
		write(base,Transform3D(blade,chest*Vector3(s*0.12,-0.03,-0.083)+reach*0.066))
		write(base+1,Transform3D(blade*Basis(Y,-s*reach.z*0.39),shoulder-X*s*0.191))
		if curved:
			g.curve_sleeve(rig,rig.to_local(root.to_global(shoulder)),wrist,s,shift)
		if n==A.HUG:
			pole = Vector3(s,0,-0.12)
		limb(base+2,shoulder,wrist,pole,lerpf(0.221,0.672,a) if n==A.HUG else 0.221)
		var palm: Transform3D = local[base+4]
		palm.basis *= Basis(X,0.15+0.27*s*swing-flex.x)
		write(base+5,palm)
		for num in range(base+2,base+6):
			attachments[num].visible = not curved
	physics.solve(g,d,self,dt)
	finish.satchel(g,d,p,dt,flex)
	finish.weather(g,d,p,dt)
	last_kind = n
	expression(g,d,n,u,a,dt)
	effects(g,n,u,a)
