extends RefCounted
## Add-ons attach to the cab, axle or trailer, never to an absolute world
## point. Each rig owns its springs and accessories. The GLB stays shared.
const Book = preload("res://village/motor_book.gd")
const V = Book.Car
const INK := "37414b"
const OAT := "fff1cf"
const TEAL := "309889"
const GOLD := "e8ae48"
const RED := "d85e4b"
var spec: Array = Book.TRIM
var extras := []
var spots := []
var solids := []
var origin := []
var last_shell := Transform3D.IDENTITY
var economical := 1.
var power := 1.
var top := 1.
var height := .0
var stiffness := 1.
var handling := 1.
var shock := 1.
var guard := 1.
var floor_grip := 1.
var equipment := 0.
var clearance := .0
var lights_on := false
var cached_range := 0.

func clear():
	for n in extras:
		if is_instance_valid(n):
			n.hide()
			n.queue_free()
	for shape in solids:
		if is_instance_valid(shape):
			shape.disabled = true
			shape.queue_free()
	extras.clear()
	solids.clear()
	origin.clear()
	spots.clear()
	lights_on = false

func parent(g,n,at:=Vector3.ZERO) -> Node3D:
	var root: Node3D = g.group(n,at)
	extras.append(root)
	return root

func adjust(r,row: Array):
	if row==spec: return
	clear()
	spec = row.duplicate()
	for k in 11: spec[k] = int(spec[k])
	var g = r.site.game
	var engine: int = spec[4]
	power = [1.,.937,1.206,1.31][engine]
	top = [1.,.97,1.104,.886][engine]
	economical = [1.,.78,1.177,1.073][engine]
	height = [0.,-.086,.134][spec[2]]
	stiffness = [1.,.762,1.317][spec[3]]
	handling = [1.,1.058,.935][spec[2]]
	shock = [1.,1.13,.798][spec[3]]
	guard = [1.,.913,.78][spec[5]]
	floor_grip = [1.,1.159,1.397][spec[9]]
	equipment = [0.,25.,63.][spec[10]]+[0.,8.,18.][spec[6]]+[0.,6.,15.][spec[5]]
	clearance = height
	r.travel_pose.origin = Vector3.INF
	r.idle_pose.origin = Vector3.INF
	r.body_response(0.)
	if spec==Book.TRIM: return
	var w: float = r.spec[0]
	var z: float = r.spec[1]*.5
	var hood: float = r.spec[6]+.389 if r.kind!=V.PICKUP else 1.58
	var roof := cab_top(r,hood)
	var cab: float = -.225 if r.pickup else r.spec[5]
	# Use the actual lower body boundary, including the moulded bumper.
	# The kinematic wheelbase is deliberately shorter than the body.
	var nose := z
	var end := z
	if r.pickup:
		nose = 2.659
		end = 2.632
	elif r.fleet_model and r.kind in Book.ROAD:
		var coach = r.fleet_model.part("coach")
		if coach is MeshInstance3D:
			var extent: AABB = coach.get_aabb()
			nose = maxf(z,-extent.position.z)
			end = maxf(z,extent.end.z)
	var centre := 1.152 if r.pickup else clampf(hood*.594,.527,1.091)
	var root := parent(g,r.shell)
	if spec[0] or spec[1]:
		for wheel in r.wheels: ornament(g,wheel,w)
	if spec[5]:
		var pad := .168 if spec[5]==1 else .286
		var tone := "929c99" if spec[5]==1 else INK
		var y := centre
		g.box(root,Vector3(0,y,-nose),Vector3(w*.866,.25,pad),tone,.073)
		var c: CollisionShape3D = g.solid(r,Vector3(0,y,-nose),Vector3(w*.849,.221,pad*.95))
		solids.append(c)
		for d in [-1.,1.]:
			g.box(root,Vector3(d*w*.247,y+.11,-nose-.096),Vector3(.167,.585,.156),tone,.057)
			if spec[5]==2: g.box(root,Vector3(d*w*.247,y-.037,-nose-.173),Vector3(.169,.079,.042),GOLD)
	if spec[6]:
		var rack := Vector3(0,roof+.086,cab)
		for d in [-1.,1.]:
			g.box(root,rack+Vector3(d*w*.356,.055,0),Vector3(.089,.199,1.368),INK)
		for h in 5: g.box(root,rack+Vector3(0,.012,h*.264-.522),Vector3(w*.78,.085,.094),"536268")
		if spec[6]==2:
			g.box(root,rack+Vector3(0,.274,-.01),Vector3(w*.603,.418,1.222),"bf764f",.144)
			for d in [-1.,1.]: g.box(root,rack+Vector3(d*w*.19,.286,-.01),Vector3(.117,.42,1.237),"77482f",.034)
		if r.cab_floor or r.kind in Book.ROAD:
			var h := .546 if spec[6]==2 else .198
			solids.append(g.solid(r,Vector3(0,roof+h*.5,cab),Vector3(w*.699,h,1.251)))
	if spec[7]:
		var night: bool = spec[7]==2
		for d in [-1.,1.]:
			var at := Vector3(w*d*.283,centre+.236,-nose-.066)
			if night: at = Vector3(w*d*.239,roof+.109,cab-.719)
			g.box(root,at,Vector3(.261,.191,.17),INK,.053)
			var led: Node3D = g.box(root,at+Vector3.FORWARD*.086,Vector3(.209,.144,.059),OAT)
			var beam := SpotLight3D.new()
			root.add_child(beam)
			beam.position = at+Vector3.FORWARD*.271
			beam.rotation.x = -.249 if night else -.088
			beam.spot_range = 18. if night else 13.
			beam.spot_angle = 30. if night else 51.
			beam.light_color = Color("fff6dc" if night else "ffcf73")
			beam.light_energy = 2.
			beam.hide()
			spots.append([beam,led])
	if spec[8]:
		for d in [-1.,1.]:
			var x: float = w*.5*d
			var stripe: Node3D
			var doors: Array = r.controls_cab.doors
			if doors.size()==2 and r.kind in Book.ROAD:
				var door = doors[0 if d<0 else 1]
				var sign0 := signf(door.position.x)
				var depth := 1.243 if r.pickup else 1.502
				stripe = parent(g,door,Vector3(.138*sign0,.391,depth*.49))
				d = sign0
			elif r.kind==V.DIGGER and r.head:
				stripe = parent(g,r.head,Vector3(d*1.163,.396,.719))
			elif r.kind==V.SKATE:
				stripe = g.group(root,Vector3(d*.179,.274,.066))
				stripe.scale = Vector3.ONE*.38
			else:
				stripe = g.group(root,Vector3(x,hood*.743,cab+.21))
			stripe.rotation.y = d*PI*.5
			match int(spec[8]):
				1:
					for sign0 in [-1.,1.]: g.box(stripe,Vector3(0,sign0*.084,0),Vector3(.966,.081,.032),OAT)
				2:
					for j in 3:
						g.box(stripe,Vector3((j-1)*.176,0,.013),Vector3(.135,.448,.034),OAT if j!=1 else GOLD).rotation.z = -.49
				3:
					for j in 6:
						var angle := TAU*j/6.
						g.ball(stripe,Vector3(.177*cos(angle),.177*sin(angle),0),Vector3(.188,.188,.057),OAT,12)
					g.ball(stripe,Vector3.ZERO,Vector3(.257,.257,.083),GOLD,12)
	if spec[9] and (r.kind!=V.TRACTOR or r.trail):
		var bed = root if r.kind not in [V.TRACTOR,V.TIPPER] else parent(g,r.trail if r.kind==V.TRACTOR else r.plate if r.plate else r.shell)
		var tone := "aa7454" if spec[9]==1 else "455967"
		var train: bool = r.kind==V.TRACTOR
		var lift: bool = r.kind==V.TIPPER and r.plate!=null
		var mid := Vector3(0,1.32,0) if train else Vector3(0,1.542,-1.808) if lift else Vector3(0,2.117,1.544) if r.pickup else Vector3(0,3.723,1.46)
		var len0 := 1.62 if r.pickup else 2.41 if train else 3.58
		var x0: float = 1.023 if r.pickup else 1.048 if train else 1.391
		for d in [-1.,1.]:
			for sign0 in [-1.,1.]:
				g.box(bed,mid+Vector3(d*x0,.138,sign0*len0*.39),Vector3(.079,.396,.089),tone)
			g.box(bed,mid+Vector3(d*x0,.25,0),Vector3(.099,.143,len0),tone)
			if r.pickup or r.kind==V.VAN:
				solids.append(g.solid(r,mid+Vector3(d*x0,.161,0),Vector3(.091,.333,len0)))
	if spec[10] and r.kind==V.TRACTOR and r.trail:
		var t := parent(g,r.trail)
		for sign0 in [-1.,1.]:
			var col := TEAL if spec[10]==1 else "ad8243"
			g.box(t,Vector3(.977*sign0,1.488,0.),Vector3(.139,.511,2.752),col)
			for k in 5: g.box(t,Vector3(1.052*sign0,1.488,k*.51-1.02),Vector3(.066,.57,.082),OAT)
		if spec[10]==1: g.box(t,Vector3(0,1.796,-1.26),Vector3(1.906,.312,.419),"eb904e",.128)
	if spec[11]!="":
		for d in [-1.,1.]:
			var offset: float = (nose+([.03,.092,.155][int(spec[5])])) if d<0 else end+.03
			var tag: Node3D = g.group(root,Vector3(0,centre,d*offset))
			if r.kind==V.SKATE:
				tag.position = Vector3(0,.342,-.554 if d<0 else .828)
				tag.scale = Vector3.ONE*.51
			tag.rotation.y = PI if d<0 else 0.
			g.box(tag,Vector3.ZERO,Vector3(.751,.242,.04),OAT,.018)
			var label: Label3D = r.site.sign_at(tag,Vector3.BACK*.032,spec[11],INK,.00325)
			label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
			label.modulate = Color(INK)
			label.outline_size = 0
			label.no_depth_test = false
			label.visibility_range_end = 26.
	g.batch_props(root)
	for shape in solids: origin.append(shape.transform)
	last_shell.origin = Vector3.INF
	sync(r.shell.transform)

func sync(body: Transform3D):
	if solids.is_empty() or body.is_equal_approx(last_shell): return
	last_shell = body
	for i in solids.size(): solids[i].transform = body*origin[i]

static func cab_top(r,h: float) -> float:
	if r.pickup: return 2.945
	if r.cab_floor: return r.cab_rest.origin.y+r.cab_floor.shape.size.y*.5
	match r.kind:
		V.TRACTOR: return 2.43
		V.SWEEPER: return 2.64
	return h+1.14

func ornament(g,wheel:Array,width:float):
	var radius := float(wheel[2])
	var centre: Vector3 = wheel[0].position
	var side := signf(centre.x)
	if not side or radius<.106: return
	var base := parent(g,wheel[1])
	var rim := mini(3,int(spec[0]))
	var tint: String = [INK,OAT,"343a42",GOLD][rim]
	var extension := clampf(width*.51-absf(centre.x),.061,.297)
	if wheel[1] is MeshInstance3D:
		var rubber: AABB = wheel[1].get_aabb()
		extension = clampf(maxf(-rubber.position.x,rubber.end.x),.057,.409)
	var edge := Vector3.RIGHT*side*extension
	if rim:
		g.cylinder(base,edge,radius*.573,.061,tint).rotation.z = .5*PI
		for i in 5+rim:
			var spin := float(i)*PI/(5+rim)
			g.box(base,edge+Vector3.RIGHT*side*.042,Vector3(.059,.068,.91*radius),INK if rim==1 else OAT,.014).rotation.x = spin
		g.cylinder(base,edge+Vector3.RIGHT*side*.071,radius*.159,.051,tint).rotation.z = .5*PI
	if spec[1]:
		var count := 13 if spec[1]==1 else 23
		var dye := "202530" if spec[1]==1 else "40444d"
		for k in count:
			var t := k*TAU/count
			var at := Vector3(0,cos(t),sin(t))*radius*.985
			g.box(base,at,Vector3(extension*1.843,.026 if spec[1]==2 else .068,.955*radius*PI/count),dye,.014).rotation.x = t
	g.batch_props(base)

func grip(paved: bool,wet: bool) -> float:
	match int(spec[1]):
		1: return .958 if paved else 1.247
		2: return .843 if not paved else .963 if wet else 1.131
		3: return 1.172 if wet else 1.021
	return 1.

func illuminate(r,dt: float):
	if spots.is_empty(): return
	cached_range -= dt
	var on: bool = r.pilot>=0 and r.light and r.controls_cab.lights
	if on==lights_on and (not on or cached_range>0.): return
	cached_range = .16
	var person = r.site.game.players[r.site.game.my]
	on = on and r.global_position.distance_squared_to(person.global_position)<76.*76. and r.is_visible_in_tree()
	if on==lights_on: return
	lights_on = on
	for pair in spots:
		pair[0].visible = on
		pair[1].material_override = r.site.game.lens("fff5c8",1.67) if on else r.site.game.paint("c6d7d5")
