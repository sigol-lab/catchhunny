extends SubViewport
## A fitting room has its own World3D and no collisions. Pose the same skeleton
## as in town without moving a player, a work grip, a tool, or the main camera.
const Outfit = preload("res://home/outfit.gd")
const FRONT := -.245
const BACK := PI+.31
var pivot := Node3D.new()
var lens := Camera3D.new()
var mannequin := {}
var clock := 0.
var person := -1
var walking := false
var yaw := FRONT
var focus := 1.
var zoom := 1.
var view_zoom := 1.
var view_mid := 1.
var tracking := false

func light(color: String,energy: float,angle: Vector3,shadow:=false):
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(color)
	sun.light_energy = energy
	sun.rotation_degrees = angle
	sun.shadow_enabled = shadow
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 8.
	sun.shadow_bias = .039
	sun.shadow_normal_bias = .87
	sun.shadow_blur = 2.
	sun.shadow_opacity = .45
	add_child(sun)

func setup(edge:=608):
	size = Vector2i(edge,edge)
	world_3d = World3D.new()
	transparent_bg = true
	msaa_3d = Viewport.MSAA_4X
	gui_disable_input = true
	physics_object_picking = false
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(pivot)
	pivot.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(lens)
	lens.current = true
	lens.near = .05
	lens.far = 12.
	lens.environment = Environment.new()
	lens.environment.background_mode = Environment.BG_COLOR
	lens.environment.background_color = Color(0,0,0,0)
	lens.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	lens.environment.ambient_light_color = Color("f7f8ff")
	lens.environment.ambient_light_energy = .447
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	light("fff1de",.41,Vector3(-43.,-33.,0.),true)
	light("cfebff",.13,Vector3(-13.,62.,0.))
	light("fff1ce",.475,Vector3(-29.,137.,0.))

func use_doll(g,p: int):
	if p!=person:
		if not mannequin.is_empty():
			mannequin.root.free()
		mannequin = g.doll(pivot,p)
		person = p
	clock = 0.
	tracking = false
	walking = false
	yaw = FRONT
	pivot.rotation.y = yaw
	zoom = 1.
	view_zoom = 1.
	focus = 1.
	view_mid = 1.
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	pose(0.)

func shut():
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	tracking = false

func look_at_part(part: int):
	yaw = BACK if part==Outfit.BAG else FRONT
	focus = [0.77,.302,1.553,1.24,.671,1.][part]
	tracking = false

func rotate_view(dx: float):
	yaw += dx
	pivot.rotation.y = yaw

func change_zoom(factor: float):
	zoom = clampf(zoom*factor,1.,2.5)

func frame(target: Vector3,span: float,elevation:=.122):
	lens.size = span
	lens.position = target+Vector3(0,5.*sin(elevation),5.*cos(elevation))
	lens.look_at(target)

func pose(dt: float):
	if person<0: return
	clock += dt
	var mix := 1.-exp(-dt*16.)
	pivot.rotation.y = lerp_angle(pivot.rotation.y,yaw,mix)
	view_mid = lerpf(view_mid,lerpf(1.,focus,minf(1.,(zoom-1.)*1.6)),mix)
	view_zoom = lerpf(view_zoom,zoom,mix)
	frame(Vector3.UP*view_mid,2.34/view_zoom)
	var d := mannequin
	var rig = d.rig
	if rig.finish.dress: rig.finish.apply(d)
	var bob := .011*sin(2.85*clock)
	var phase := clock*7.4
	var stride := sin(phase) if walking else 0.
	var lift := absf(stride)*.043
	var sway := .078*stride+.026*sin(1.83*clock)
	d.root.position.y = lift
	d.head.position = Vector3(0,1.23+bob,0)
	d.head.rotation = Vector3(-.048,-sway*.73,.025*cos(2.1*clock))
	var bent := Basis(Vector3.UP,sway)
	for j in 4:
		rig.write(j,Transform3D(bent,Vector3.UP*([.407,.525,.646,.79][j]+bob*.24)))
	rig.write(4,Transform3D(bent,Vector3.UP*.93))
	rig.write(5,d.head.transform)
	var blink := smoothstep(.09,0.,absf(fmod(clock,4.47)-3.67))
	for k in 2:
		var s := 2*k-1
		var base := 6+11*k
		d.eyes[k].scale.y = .113-.092*blink
		d.ears[k].rotation.z = -s*(.14+.047*sin(phase*.5))
		rig.write(base+10,d.head.transform*d.ears[k].transform)
		var pos := bent*Vector3(.393*s,.793+bob,0)
		rig.write(base,Transform3D(bent,pos*.58))
		rig.write(base+1,Transform3D(bent,pos))
		var palm := Vector3(.506*s,.416+bob+.04*absf(stride),.095-.257*s*stride)
		rig.limb(base+2,pos,palm,Vector3(s*.36,-.12,-1),.22)
		rig.write(base+5,Transform3D(Basis.IDENTITY,palm))
		var boot: Node3D = d.boots[k]
		boot.position = Vector3(s*.213,.17-lift+.142*maxf(0.,s*cos(phase) if walking else 0.),.035+.23*s*stride)
		boot.rotation = Vector3(-.22*s*stride,.131*s,0)
		rig.limb(base+6,Vector3(.167*s,.427,0),boot.position,Vector3(s*.18,0.,1.),.174,boot.basis)
		rig.write(base+9,boot.transform.translated_local(Vector3(0,-.105,.094)))
