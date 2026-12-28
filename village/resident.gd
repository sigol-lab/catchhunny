extends Node3D
## Hand-built villagers, all with a different outfit, silhouette and keepsake.
const Directory = preload("res://village/directory.gd")
const CREAM := "fff1cf"
const INK := "422e39"
const HONEY := "ffb640"
const ROSE := "f48579"
var field
var num := 0
var origin := Vector3.ZERO
var body: Node3D
var face: Node3D
var eyes := []
var feet := []
var hands := []
var ears := []
var skins := preload("res://village/joint_skins.gd").new()
var walk := 0.0
var tilted := false
var last_lid := -1.
var heading := 0.0
var species := ""
var friend_name := ""
var outfit := ""
var quest: Label3D
var parasol: MeshInstance3D
var carry_bag: MeshInstance3D
var bag_id := -1

func setup_quest():
	for id in Directory.FOLK[num][5]:
		if not Directory.Roads.LOTS.has(id):
			continue
		quest = Label3D.new()
		preload("res://village/viewfinder.gd").guide(quest)
		add_child(quest)
		quest.text = "!"
		quest.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		quest.font_size = 108
		quest.outline_size = 18
		quest.modulate = Color("ffdc58")
		quest.outline_modulate = Color("693413")
		quest.shaded = false
		quest.hide()
		break

func show_quest(free: bool,active: Array,eye: Vector3,time: float):
	if not quest: return
	if not free or not visible:
		if quest.visible: quest.hide()
		return
	var distance2 := global_position.distance_squared_to(eye)
	var offered := false
	if distance2<46.*46.:
		for id in Directory.FOLK[num][5]:
			if Directory.Roads.LOTS.has(id) and id not in active:
				offered = true
				break
	if quest.visible!=offered: quest.visible = offered
	if offered:
		var distance := sqrt(distance2)
		quest.pixel_size = clampf(distance*.00048,.008,.018)
		quest.position.y = (.62 if parasol and parasol.visible else .0)+(2.65 if species=="bunny" else 2.38)+quest.pixel_size*56.+sin(time*3.+num)*.063


func ball(n: Node3D,v: Vector3,d: Vector3,c: String) -> MeshInstance3D:
	return field.orb(n,v,d,c)

func create(site,i: int,profile:=[]):
	field = site
	num = i
	var person: Array = profile if profile else Directory.FOLK[i]
	friend_name = person[0]+" · "+person[1]
	origin = Directory.point(person[2])
	position = origin
	species = person[4]
	outfit = Directory.HUES[person[3]]
	var fur: String = {"bear":"b7794c","fox":"e68a4a","bunny":"fff0d6","cat":"c29c82","hound":"ffce89","duck":"ffe179","otter":"a0775a"}[species]
	if num==13:
		fur = "eee2d3"
	elif num==8:
		fur = "fff1ca"
	elif num==3:
		fur = "b4b5cd"
	elif num==17:
		fur = "996552"
	body = field.group(Vector3(0,0.71,0),self)
	face = field.group(Vector3(0,0.66,0),body)
	ball(body,Vector3.ZERO,Vector3(0.995,1.016,0.874),outfit)
	ball(body,Vector3(0,0.275,0),Vector3(0.989,0.248,0.932),CREAM)
	ball(body,Vector3(0,-0.088,-0.438),Vector3(0.348,0.362,0.419),fur)
	ball(face,Vector3.ZERO,Vector3(1.283,1.132,1.096),fur)
	var cheeks := "ffe3c4"
	if species!="duck":
		ball(face,Vector3(0,-0.135,0.399),Vector3(0.739,0.441,0.377),cheeks)
		ball(face,Vector3(0,-0.076,0.564),Vector3(0.163,0.114,0.101),INK)
		for s in [-1,1]:
			ball(face,Vector3(0.055*s,-0.177,0.576),Vector3(0.134,0.029,0.035),INK).rotation.z = s*0.27
	else:
		ball(face,Vector3(0,-0.093,0.541),Vector3(0.435,0.171,0.312),"ff9848")
		ball(face,Vector3(0,-0.131,0.546),Vector3(0.35,0.083,0.316),"dc743b")
	for s in [-1,1]:
		var ear: Node3D = field.group(Vector3(s*0.367,0.341,0),face)
		ears.append(ear)
		match species:
			"bunny":
				ball(ear,Vector3.UP*0.289,Vector3(0.318,0.837,0.319),fur)
				ball(ear,Vector3(0,0.309,0.066),Vector3(0.231,0.661,0.246),"f8aea1")
			"cat","fox":
				for j in 2:
					var c := CylinderMesh.new()
					c.radial_segments = 18
					c.bottom_radius = 0.226 if j==0 else 0.146
					c.top_radius = 0.034
					c.height = 0.449 if j==0 else 0.263
					field.game.piece(ear,c,Vector3(0,0.099,j*0.088),fur if j==0 else "f5a390")
				ball(ear,Vector3.UP*0.322,Vector3.ONE*0.084,fur)
			"hound":
				ball(ear,Vector3(0.206*s,-0.301,0),Vector3(0.427,0.699,0.422),"9d624a")
			"duck":
				ball(ear,Vector3(-s*0.33,0.215,-0.176),Vector3(0.257,0.381,0.217),fur)
			_:
				ball(ear,Vector3(0.097*s,0.021,0),Vector3.ONE*0.397,fur)
				ball(ear,Vector3(0.091*s,0.041,0.095),Vector3.ONE*0.267,"df957b")
		var eye: Node3D = field.group(Vector3(0.23*s,0.023,0.502),face)
		eyes.append(eye)
		ball(eye,Vector3.ZERO,Vector3(0.112,0.161,0.089),INK)
		ball(eye,Vector3(0.018,0.039,0.041),Vector3.ONE*0.038,"ffffff")
		ball(face,Vector3(0.388*s,-0.093,0.424),Vector3(0.173,0.087,0.064),ROSE).rotation.y = s*0.58
		var arm: Node3D = field.group(Vector3(0.403*s,0.182,0),body)
		hands.append(arm)
		ball(arm,Vector3(0,-0.143,0),Vector3(0.345,0.445,0.342),outfit)
		ball(arm,Vector3(0,-0.319,0.049),Vector3(0.31,0.313,0.331),fur)
		var foot := ball(self,Vector3(0.192*s,0.192,0.068),Vector3(0.382,0.389,0.519),"b77b4f" if species!="duck" else "fc8a3d")
		feet.append(foot)
	# Hats, apron pockets and messenger bags help pick a friend out at a distance.
	if i in [-1,2,4,6,7,9,12,17,20]:
		ball(face,Vector3(0,0.462,-0.012),Vector3(1.001,0.47,0.934),outfit)
		ball(face,Vector3(0,0.409,0.321),Vector3(1.063,0.081,0.719),outfit)
		ball(face,Vector3(0,0.528,0.439),Vector3.ONE*0.149,HONEY)
	elif i in [0,3,5,10,15,18]:
		for j in 5:
			ball(face,Vector3(0.365+0.14*cos(j*1.257),0.383+0.144*sin(j*1.257),0.324),Vector3.ONE*0.159,outfit)
		ball(face,Vector3(0.366,0.381,0.38),Vector3.ONE*0.175,HONEY)
	elif i!=1:
		ball(face,Vector3(0,0.466,0),Vector3(0.913,0.356,0.915),outfit)
		ball(face,Vector3(0,0.643,0),Vector3.ONE*0.185,CREAM)
	if i in [0,8,12,16,17,18]:
		field.box(body,Vector3(0,0.01,0.418),Vector3(0.095,0.816,0.069),"84513e").rotation.z = -0.754
		field.box(body,Vector3(-0.296,-0.168,0.363),Vector3(0.38,0.297,0.202),"ae603a",0.073)
		ball(body,Vector3(-0.296,-0.111,0.478),Vector3.ONE*0.075,HONEY)
	else:
		for j in 3:
			ball(body,Vector3(0,0.124-j*0.166,0.435-j*0.009),Vector3.ONE*0.081,HONEY)

	if site.art.collection.enabled: skins.fit(self)

func setup_dealer(site,profile: Array):
	create(site,-1,profile)
	origin.z -= .21
	position = origin
	var key: Node3D = field.group(Vector3(0.02,-0.32,0.211),hands[1])
	var rim := TorusMesh.new()
	rim.inner_radius = 0.078
	rim.outer_radius = 0.132
	field.game.piece(key,rim,Vector3.ZERO,HONEY).rotation.x = PI/2
	field.box(key,Vector3(0,-0.193,0),Vector3(0.061,0.237,0.056),HONEY)
	field.box(key,Vector3(0.055,-0.286,0),Vector3(0.144,0.071,0.058),HONEY)
	field.box(body,Vector3(0.202,0.066,0.404),Vector3(0.199,0.124,0.031),CREAM,0.011)
	for j in 2:
		var lens := TorusMesh.new()
		lens.inner_radius = 0.128
		lens.outer_radius = 0.152
		field.game.piece(face,lens,Vector3(0.228*(2*j-1),0.027,0.557),INK).rotation.x = PI/2
	field.box(face,Vector3(0,0.033,0.575),Vector3(0.17,0.026,0.028),INK)

static func excursion(clock: float,index: int) -> float:
	# Ease into breaks without snapping contact bodies or leaving dialogue range.
	var phase := fposmod(clock+index*29.,240.)
	var rest := smoothstep(175.,198.,phase)*(1.-smoothstep(220.,239.,phase))
	var evening := smoothstep(1740.,1800.,clock)*(1.-smoothstep(2340.,2400.,clock))
	return 1.-maxf(rest,evening)

func stroll(t: float) -> Vector3:
	if num<0:
		return origin
	var root = field.game.hub if field.game.hub else field.game
	var cal = root.calendar
	if cal.weather() in [cal.RAIN,cal.SNOW] and num%3==1:
		var h: float = cal.intensity()
		if h>.05: return origin+Vector3(.28*sin(t*.217+num),0.,-.81)*h
	return origin+excursion(cal.offset(),num)*Vector3(1.36*sin(t*0.422+num*1.233),0,0.554*sin(t*0.844+num*2.466))

func live(t: float,dt: float):
	var dest := stroll(t)
	var here := global_position
	var closest: Vector3 = field.actor(0).position
	var other: Vector3 = field.actor(1).position
	var gap := here.distance_squared_to(closest)
	var second := here.distance_squared_to(other)
	if second<gap:
		closest = other
		gap = second
	if gap>=66.*66.:
		if visible: hide()
		if position!=dest: position = dest
		return
	if not visible: show()
	var dist := sqrt(gap)
	var before := position
	var time := t*2.51+num*1.882
	if dist>4.2 and field.game.my==0:
		position = position.move_toward(dest,dt*0.894)
	var shift := position-before
	walk = lerpf(walk,clampf(shift.length()/maxf(dt,0.002)*1.59,0,1),minf(dt*7,1))
	var turn := (closest-global_position) if dist<7.0 else shift
	if turn.length_squared()>0.0000002:
		heading = lerp_angle(heading,atan2(turn.x,turn.z),minf(1,dt*5))
	rotation.y = clampf(heading,-0.7,0.7) if num<0 else heading
	pose(time,dist)
	field.neighbourhood.hands(self,t,dist,false)

# Through pedestrians follow the road, but share the residents' gait, blinking
# and greeting. They never enter the quest-giver or dialogue arrays.
func stroll_by(t: float,dt: float,speed: float,dist: float,metres: float):
	walk = lerpf(walk,clampf(speed/.97,0,1),minf(dt*9.,1.))
	pose(t*2.51+num*1.882,dist,metres*5.09+num)
	field.neighbourhood.hands(self,t,dist,true)

func sway(force: Vector2):
	# Pose already writes the face, roll and hands. When the last impulse
	# settles only the pitch needs to be released, exactly once.
	if force.length_squared()<.00000001:
		if tilted: body.rotation.x = 0.
		tilted = false
		return
	tilted = true
	var local := force.rotated(rotation.y)
	body.rotation.x = local.y*.39
	body.rotation.z -= local.x*.39
	face.rotation.x -= local.y*.19
	for i in 2:
		hands[i].rotation.z += (2*i-1)*local.length()*.93

func pose(time: float,dist: float,step: float=-1.):
	skins.range_for(dist,feet)
	var phase := time*2.981 if step<0 else step
	var jaunty := sin(phase)
	body.position.y = 0.698+0.026*sin(time)+0.07*walk*absf(jaunty)
	body.rotation.z = 0.021*sin(time*0.821)+jaunty*0.063*walk
	face.rotation = Vector3(.035*sin(time*.653),face.rotation.y,.049*cos(time*.597)+.06*float(dist<4))
	var lid := .093 if fposmod(time,8.96)<.302 else 1.
	if lid!=last_lid:
		last_lid = lid
		for eye in eyes: eye.scale.y = lid
	var lift := walk*cos(phase)
	var swing := walk*jaunty
	for i in 2:
		var s := i*2-1
		var wave := 0.0 if i==0 or dist>5.55 else smoothstep(0.29,0.61,sin(time*0.671))
		ears[i].rotation.z = -s*(0.24+0.123*sin(time*(1.32+0.31*i)))
		var shoe: Node3D = feet[i]
		var hand: Node3D = hands[i]
		shoe.position = Vector3(shoe.position.x,.199+maxf(0,s*lift)*.131,.064+swing*s*.197)
		hand.rotation = Vector3(-.219+swing*s*.547,hand.rotation.y,s*(.303+.073*sin(time)+wave*(1.83+.331*cos(time*5.11))))
