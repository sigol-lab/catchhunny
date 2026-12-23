extends Node3D

var species: int
var body: Node3D
var head: Node3D
var tail: Node3D
var feet := []
var eyes := []
var ears := []
var phase := 0.0
var rest := 0.0
var gaze := 0.0
var maker
var natural := 1.0
var held := false
var heart: Node3D

func love(time: float):
	heart.visible = time>0
	if time>0:
		heart.position.y = 1.18+(1.32-time)*0.3
		heart.scale = Vector3.ONE*minf(1,time*5)
		head.rotation.x = -0.28
		for eye in eyes:
			eye.scale.y = 0.14
		tail.rotation.y *= 1.52

const MILK := "fff3d8"
const INK := "362534"

func oval(parent,x,y,z,w,h,d,color) -> Node3D:
	return maker.ball(parent,Vector3(x,y,z),Vector3(w,h,d),color,16)

func build(g,k: int):
	maker = g
	species = k
	var coat: String = ["efab51","fff0d4","ae7856"][k]
	var patch: String = ["ad572e","eb8847","583838"][k]
	body = g.group(self,Vector3.UP*0.364)
	oval(body,0,0,0,0.53,0.5,0.809,coat)
	oval(body,0,-0.026,0.241,0.482,0.46,0.42,MILK)
	head = g.group(body,Vector3(0,0.278,0.382))
	oval(head,0,0,0,0.686,0.625,0.59,coat)
	if k==0:
		oval(body,0,0.082,0.315,0.514,0.158,0.431,"36aaa0")
		oval(body,0,0.04,0.533,0.098,0.105,0.034,"ffce42")
		oval(head,0,-0.184,0.281,0.099,0.144,0.061,"fd8290")
	if k==1:
		oval(head,-0.137,0.143,0.12,0.36,0.312,0.272,patch)
		oval(body,0,0.087,-0.15,0.544,0.37,0.431,patch)
	for s in [-1,1]:
		var ear : Node3D = g.group(head,Vector3(0.237*s,0.186,0))
		ears.append(ear)
		if k==0:
			oval(ear,s*0.083,-0.121,0,0.197,0.414,0.245,patch)
		elif k==1:
			var tip := CylinderMesh.new()
			tip.radial_segments = 16
			tip.height = 0.285
			tip.bottom_radius = 0.149
			tip.top_radius = 0.026
			g.piece(ear,tip,Vector3.UP*0.106,patch).scale.z = 0.75
			oval(ear,0,0.249,0,0.052,0.052,0.04,patch)
			oval(ear,0,0.081,0.077,0.102,0.162,0.049,"ffaf96")
			for h in [-1,1]:
				oval(head,s*0.276,-0.085+0.034*h,0.228,0.217,0.013,0.014,"91674d").rotation.z = s*h*0.138
		else:
			oval(ear,0,0.068,0,0.225,0.236,0.159,patch)
			oval(ear,0,0.068,0.053,0.133,0.14,0.077,"ebac8b")
			oval(head,0.153*s,-0.027,0.211,0.312,0.205,0.152,patch).rotation.z = -s*0.33
			oval(head,s*0.19,-0.146,0.096,0.305,0.192,0.245,MILK)
		var eye : Node3D = g.group(head,Vector3(s*0.135,0.012,0.277))
		eyes.append(eye)
		oval(eye,0,0,0,0.079,0.101,0.051,INK)
		oval(eye,-0.011,0.019,0.023,0.024,0.026,0.012,"ffffff")
		oval(head,0.058*s,-0.095,0.269,0.184,0.149,0.133,MILK)
		oval(head,s*0.217,-0.072,0.232,0.082,0.042,0.031,"fc9d86")
		for z in [-1,1]:
			var foot : Node3D = g.group(body,Vector3(0.145*s,-0.065,0.212*z))
			feet.append(foot)
			oval(foot,0,-0.108,0,0.174,0.276,0.18,patch if k==2 else coat)
			oval(foot,0,-0.21,0.031,0.184,0.182,0.219,MILK if k!=2 else INK)
	oval(head,0,-0.057,0.341,0.091,0.064,0.051,"eb8076" if k==1 else INK)
	tail = g.group(body,Vector3(0,0.062,-0.31))
	for j in 7:
		var w := 0.127 if k==1 else (0.19 if k==0 else 0.274)
		var y := j*0.107 if k==1 else j*0.044
		var z := -sin(j*0.49)*0.155 if k==1 else -j*0.079
		oval(tail,0,y,z,w,w*1.21,w,patch if k==1 or (k==2 and j>=4) else (MILK if j>4 else coat))
	scale *= [1.0,0.83,0.94][k]
	natural = scale.x
	heart = g.group(self)
	for signum in [-1,1]:
		oval(heart,signum*0.046,0,0,0.14,0.238,0.094,"ff5577").rotation.z = -signum*0.66
	heart.hide()
	maker = null

func pose(dt: float,t: float,pace: float,look: float):
	var run := minf(1.0,pace)
	phase += dt*pace*8.3
	rest = lerpf(rest,1.0-run,1-exp(-4*dt))
	gaze = lerpf(gaze,look,1-exp(-6*dt))
	body.position.y = 0.364+absf(sin(phase))*0.052*run-0.086*rest
	body.rotation.x = -rest*0.223
	body.rotation.z = 0.
	head.rotation = Vector3(0.082*sin(t*3)+rest*(0.18+0.39*maxf(0,sin(t*2))),gaze,0.084*cos(2*t))
	tail.rotation.y = sin(t*(8 if species==0 else 4))*0.72
	tail.rotation.z = sin(t*3)*0.41
	for i in 4:
		var swing := sin(phase)*(1 if i in [0,3] else -1)*run
		feet[i].rotation.x = swing*0.696+rest*(1.12 if i%2==0 else 0.202)
		feet[i].position.y = -0.065+maxf(0,cos(phase)*(1 if i in [0,3] else -1))*run*0.058
	for i in 2:
		eyes[i].scale.y = 0.093 if fposmod(t,3.73)<0.113 else 1.0
		ears[i].rotation.z = (1-2*i)*(0.24+0.12*sin(phase*2)*run+0.06*sin(t*5))
