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
var spikes := []
var hearts := []
var drops := []
var watergun: Node3D
var callsign := ""
var coat := ""
var trim := ""
var motion := [Vector3.ZERO,Vector3.ZERO]
var weight := 0.0
var notify := 0
var last_kind := 0
var sway := Vector3.ZERO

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

func link(g,n: int,width: float,tint: String):
	var joint := anchor(n)
	g.ball(joint,Vector3.ZERO,Vector3.ONE*width,tint)
	var body: Node3D = g.group(joint)
	var strip := CylinderMesh.new()
	strip.top_radius = width*0.5
	strip.bottom_radius = width*0.46
	strip.height = 1.0
	strip.radial_segments = 20
	strip.rings = 1
	g.piece(body,strip,Vector3.DOWN*0.502,tint)
	lengths[n] = body

func bind(g,d: Dictionary,i: int):
	index = i
	root = d.root
	callsign = "Bear" if i==0 else "Hare"
	coat = "ffad26" if i==0 else "4395da"
	trim = "c66a22" if i==0 else "255586"
	skeleton.name = callsign+"Rig"
	root.add_child(skeleton)
	bone("Hips",-1,Y*0.407)
	bone("Spine",0,Y*0.646)
	bone("Neck",1,Y*0.929)
	bone("Head",2,Y*1.231)
	torso = anchor(1)
	# The outside of the jacket, satchel and buttons follow the spine.
	for thing in root.get_children():
		if thing is MeshInstance3D and thing not in d.boots:
			thing.reparent(torso,false)
			thing.position.y -= 0.646
	for k in 2:
		var s := k*2-1
		var mark := ".L" if k==0 else ".R"
		var clavicle := bone("Clavicle"+mark,1,Vector3(0.202*s,0.791,0))
		var upper := bone("UpperArm"+mark,clavicle,Vector3(0.39*s,0.786,0))
		var lower := bone("Forearm"+mark,upper,Vector3(0.46*s,0.568,0.029))
		var wrist := bone("Wrist"+mark,lower,Vector3(0.472*s,0.412,0.12))
		var thigh := bone("Thigh"+mark,0,Vector3(0.168*s,0.426,0))
		var shin := bone("Shin"+mark,thigh,Vector3(0.177*s,0.289,0.087))
		bone("Ankle"+mark,shin,Vector3(0.201*s,0.172,0.036))
		bone("Ear"+mark,3,Vector3(0.321*s,1.554,0))
		link(g,upper,0.239,coat)
		link(g,lower,0.231,coat)
		link(g,thigh,0.259,coat)
		link(g,shin,0.238,trim)
		var mitten := anchor(wrist)
		g.ball(mitten,Vector3.ZERO,Vector3(0.268,0.281,0.27),GLOVE)
		g.ball(mitten,Vector3(-s*0.091,0.022,0.078),Vector3(0.12,0.131,0.117),GLOVE)
		g.ball(mitten,Vector3(0,0.088,-0.012),Vector3(0.283,0.096,0.262),trim)
		# The two original shoulder handles are retained as seat and tool targets.
		for part in d.hands[k].get_children():
			part.hide()
		d.boots[k].rotation = Vector3.ZERO
		g.ball(d.boots[k],Vector3(0,-0.105,0.011),Vector3(0.327,0.138,0.458),"994e2c" if i==0 else "24406b")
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
	for j in 16:
		var dot: Node3D = g.ball(root,Vector3.ZERO,Vector3(0.079,0.079,0.155),"73d9e9")
		drops.append(dot)
		dot.hide()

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
	write(n+2,Transform3D(axis(target-pivot) if n in [5,13] else tilt,target))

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
			shift.y = 0.359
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
			lean.z = -0.116
			shift.y = 0.102*pulse
		A.PAT:
			lean.x = 0.11
			if not primary:
				shift.y = -0.14+0.035*sin(freq*4)
				glance.z = -0.123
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
	var mid := (player.position+other.position)*0.5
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
			return root.to_local(other.to_global(Vector3(-s*0.359,0.817+s*0.124,-0.044)))
		A.FIVE:
			if k==1:
				var point := mid+Y*(1.382+0.191*sin(phase*PI))
				return root.to_local(point.lerp(player.position+Y*0.584,0.078+0.576*absf(cos(PI*phase))))
		A.PAT:
			if k and primary:
				return root.to_local(other.position+Y*(1.591+0.058*cos(t*5))+X*0.094*sin(t*3))
		A.LINK:
			var l := player.to_local(other.position)
			if signf(l.x)==s or (absf(l.x)<0.008 and s==(1 if primary else -1)):
				return root.to_local(mid+Y*(0.615+0.046*sin(t*8)))
		A.BACK:
			if primary:
				return Vector3(s*0.429,0.519,-0.51)
			return root.to_local(other.to_global(Vector3(s*0.327,0.952,0.347)))
		A.CRADLE:
			if primary:
				return Vector3(s*0.486,0.829,0.939)
			return root.to_local(other.to_global(Vector3(s*0.293,0.925,0.339)))
		A.SPIN:
			return Vector3(s*0.928,0.743,0.039)
	return idle

func feet(g,d: Dictionary,k: int,phase: float,n: int,a: float,primary: bool,sitting: bool):
	var side := k*2-1
	var boot: Node3D = d.boots[k]
	var hip := Vector3(side*0.161,0.457,0)
	var target := boot.position
	target.x = 0.2*side
	var t := phase*TAU
	var turn := 0.0
	var p := index
	if sitting or n==A.SIT or (n in Play.HELD and not primary):
		target = Vector3(side*0.236,0.399,0.434)
		if n==A.BACK:
			target = Vector3(side*0.469,0.201,0.768)
		if n==A.CRADLE:
			target = Vector3(side*0.198,0.178,0.281)
		turn = -0.566
	elif n==A.KICK and k==1:
		var kick := smoothstep(0,0.411,phase)*(1-smoothstep(0.551,1,phase))
		target += Vector3(0.042,0.826,0.92)*kick
		turn = -0.935*kick
	elif n in [A.DANCE,A.TOGETHER]:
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
		elif n not in [A.FLOP,A.SPIN]:
			# Counter-rotate the planted toe through a lean or landing.
			var local_height: float = (root.to_global(target)-g.players[p].position).y
			target.y += clampf(0.169-local_height,-0.12,0.32)*(1.0-maxf(0,sin(cycle)*side)*stride)
	boot.position = target
	boot.rotation = Vector3(turn,side*0.087,0.0)
	limb(8+k*8,hip,target,Vector3(side*0.18,0.02,1),0.174,boot.basis)

func effects(g,n: int,t: float,a: float):
	var p := index
	for j in 5:
		var star: Node3D = spikes[j]
		star.visible = g.hit[p]>0.15 or (n==A.FIVE and absf(t-0.5)<0.124)
		if star.visible:
			var center := Y*1.92
			if n==A.FIVE:
				center = root.to_local((g.players[0].position+g.players[1].position)*0.5+Y*1.546)
			star.position = center+Vector3(0.566,0.086*sin(j+g.clock_time*5),0).rotated(Y,j*TAU/5+g.clock_time*6)
			star.rotation = Vector3(0,g.clock_time*1.4,g.clock_time*3.472)
	for j in 3:
		var heart: Node3D = hearts[j]
		heart.visible = n in [A.HEART,A.HUG,A.PAT,A.CRADLE] and a>0.1
		if heart.visible:
			var h := fposmod(t*1.137+j*0.334,1)
			heart.position = Vector3((j-1)*0.389+0.083*sin(t*13),1.893+h*0.791,0.111)
			var camera := root.get_viewport().get_camera_3d()
			if camera:
				heart.global_basis = camera.global_basis.orthonormalized()
			else:
				heart.rotation.y = 0.312*sin(t*17)
			heart.scale = Vector3.ONE*maxf(0.013,sin(h*PI)*1.33*a)
	watergun.visible = n==A.SQUIRT
	watergun.position = Vector3(0.222,0.918,0.794)
	for j in drops.size():
		var spray: Node3D = drops[j]
		var h := fposmod(t*2.89+j/16.0,1)
		spray.visible = n==A.SQUIRT and h<t*2.98 and t<0.85+h*0.147
		if spray.visible:
			spray.position = watergun.position+Vector3(0.13*sin(j*2.51)*h,h*1.091-h*h*1.36+0.124*cos(j*3.4)*h,h*4.777+0.312)

func animate(g,d: Dictionary,dt: float):
	var p := index
	var social = g.playtime
	var n: int = social.kind[p]
	var t: float = social.time[p]
	var primary: bool = social.first[p]
	var u := clampf(t/maxf(0.011,Play.TIMES[n]),0,1)
	var a := smoothstep(0,0.198,t)
	if n not in Play.LOOP:
		a *= 1.0-smoothstep(Play.TIMES[n]-0.243,Play.TIMES[n],t)
	var seated: bool = social.seated(g,p)
	if n:
		pose_body(g,d,n,u,a,primary)
	if seated:
		root.rotation.x = -0.114
	var breathe: float = 0.013*sin(2.913*g.clock_time+0.761*p)
	var leg: float = g.step_phase[p]
	var stride: float = g.stride_gain[p]
	var twist := sin(leg)*stride*0.151
	var pelvis := Transform3D(Basis(Y,-twist*0.56),Y*0.407)
	var chest := Transform3D(Basis.from_euler(Vector3(breathe*1.2,twist,0.28*breathe)),Y*(0.646+breathe))
	write(0,pelvis)
	write(1,chest)
	write(2,Transform3D(chest.basis,Y*(0.93+breathe)))
	write(3,Transform3D(d.head.basis.orthonormalized(),d.head.position))
	for k in 2:
		var base := 4+k*8
		var s := k*2-1
		feet(g,d,k,u,n,a,primary,seated)
		write(base+7,local[3]*d.ears[k].transform)
		var handle: Node3D = d.hands[k]
		var rig: Node3D = d.sleeves[k]
		var curved := rig.visible
		var wrist: Vector3 = rig.get_child(8).position if curved else root.to_local(handle.get_child(1).global_position)
		var shoulder := chest*Vector3(0.39*s,0.14,0)
		var pole := Vector3(s*0.84,-0.693,-0.361)
		if not curved and not g.seat[p] and g.hand_task(p,k)==Vector3.INF and g.punch[p]<0.31:
			wrist = shoulder+Vector3(0.069*s,-0.381,0.061+0.236*stride*sin(leg)*s)
			if g.air[p]:
				wrist += Vector3(s*0.203,0.116,-0.165)
			if seated:
				wrist = Vector3(0.316*s,0.57,0.387)
			if n:
				wrist = wrist.lerp(pose_hand(g,p,k,n,u,primary,wrist),a)
			if motion[k]!=Vector3.ZERO and last_kind==n:
				wrist = motion[k].lerp(wrist,1-exp(-maxf(dt,0.003)*27.3))
			motion[k] = wrist
		else:
			motion[k] = Vector3.ZERO
		if not g.seat[p]:
			shoulder += (wrist-shoulder).limit_length(1.06)*0.085
		write(base,Transform3D(chest.basis,shoulder-X*s*0.191))
		limb(base+1,shoulder,wrist,pole,0.221)
		for num in range(base+1,base+4):
			attachments[num].visible = not curved
	last_kind = n
	effects(g,n,u,a)
