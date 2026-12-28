extends RefCounted
## Local art follows the shared date, weather and authoritative street poses.
## Generate no network entities for clothes, shop fittings, flocks or lamps.
const Art = preload("res://village/collection.gd")
const Motes = preload("res://village/motes.gd")
const T = preload("res://village/directory.gd")
const SKY = preload("res://village/flocks.gd")
const FLUES := {1:.466,4:.298,5:.465,8:.46,9:.39,13:.552,19:.385}
const HI := [135.,245.,295.,335.]
const LO := [1980.,1730.,1860.,2205.]
var houses := []
var eaves := PackedVector4Array()

var labels := []
var window_band := {}
var intensity := [1.,1.,1.,1.]
var parts := []
var laundry := []
var shelf := []
var market := []
var smoke := Motes.new()
var roof := SKY.new()
var tick := 0.
var loaded := false
var active_smoke := 0
var dry := false
var holiday := false

# Trims and washing lines project beyond the solid shop walls. Smoothly
# clear the fascia as the lens approaches it, even on a grazing orbit.
func close_eave(eye: Vector3) -> float:
	if eye.y>6.1 or eaves.is_empty(): return 0.
	var padding := 1.95
	for lot in eaves:
		var dx := absf(eye.x-lot.x)-lot.z
		if dx>=padding: continue
		var dz := absf(eye.z-lot.y)-lot.w
		padding = minf(padding,maxf(dx,dz))
		if padding<.84: break
	return (1.-smoothstep(.84,1.95,padding))*(1.-smoothstep(4.19,6.1,eye.y))

static func model(parent: Node3D,key: String,at: Vector3,end:=50.) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = key
	node.mesh = Art.shape("neighbours",key)
	parent.add_child(node)
	node.position = at
	node.visibility_range_end = end
	node.visibility_range_end_margin = 1.6
	return node

static func band(k: int) -> int:
	if k in [1,13]: return 0
	if k in [5,19]: return 3
	return 1 if k in [2,4,6,7,8] else 2

static func lamp(hour: float,k: int) -> float:
	return smoothstep(HI[k]-28.,HI[k],hour)*(1.-smoothstep(LO[k],LO[k]+21.,hour))

func house(s,index: int,pose: Transform3D,dims: Vector2):
	var q := pose.origin
	var n := band(index)
	var store: MeshInstance3D = s.land.get_child(-1)
	store.material_override = Art.front(n)
	for i in [-1.,1.]:
		window_band[Vector3(q.x+i*dims.x*.262,0,q.z+dims.y*.5)] = n
	var chimney := Vector3.INF
	if index in FLUES:
		var h := (4.16 if index==5 else 3.37)+.027+dims.x*.5*tan(FLUES[index])
		h += (.999 if index in [1,5] else .653)+.13
		chimney = q+Vector3(dims.x*(-.208 if index==1 else .234),h,-dims.y*.23)
	houses.append([index,q,dims,chimney,n])
	eaves.append(Vector4(q.x,q.z,dims.x*.5,dims.y*.5))

func build(s):
	loaded = true
	var place: Node3D = s.scenery
	for row in houses:
		var num: int = row[0]
		var q: Vector3 = row[1]
		var size: Vector2 = row[2]
		var front := q+Vector3.BACK*(size.y*.5)
		var side := 1. if num%2 else -1.
		var peg := front+Vector3(side*(size.x*.5-.383),2.785,.547)
		if num in [2,4,6,9,12,17,19,20]:
			var signboard := model(place,"porch_bracket",peg,35.)
			var sign := Label3D.new()
			signboard.add_child(sign)
			sign.position = Vector3(0,-.371,.13)
			sign.pixel_size = .00245
			sign.font_size = 60
			sign.double_sided = false
			sign.outline_size = 1
			if s.game.get("font"): sign.font = s.game.font
			sign.modulate = Color("ffe589")
			sign.visibility_range_end = 21.
			labels.append([sign,row[4]])
		if num in [1,5,8,13]:
			var ring := model(place,"ribbon_wreath",front+Vector3(0,2.061,.52),37.)
			parts.append(ring)
		if num in [1,3,5,12,13,19]:
			# Side wall washing lines face away from the doorway.
			var root := Node3D.new()
			place.add_child(root)
			root.position = q+Vector3((size.x*.5+.62)*side,2.245,0)
			root.rotation.y = PI*.5*side
			for k in [-1,1]:
				var strut: Node3D = s.box(root,Vector3(k*1.66,0,-.36),Vector3(.073,.067,.857),"644438",.013)
				strut.visibility_range_end = 38.
			var rope: Node3D = s.box(root,Vector3.ZERO,Vector3(3.37,.024,.027),"8c7150",.008)
			rope.visibility_range_end = 38.
			for k in 4:
				var cloth := model(root,"yard_linen_"+str((k+num)%3),Vector3((k-1.5)*.773,0,.0),37.)
				laundry.append(cloth)
	for side in [-1.,1.]:
		shelf.append(model(place,"stone_perch",Vector3(side*11.,1.293,8.658),55.))
	# The lanterns share geometry, material, distance and calendar rules.
	# Local coordinates keep the batch centre near the visible string.
	var lamps := MultiMeshInstance3D.new()
	lamps.name = "MarketLights"
	lamps.multimesh = MultiMesh.new()
	lamps.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	lamps.multimesh.mesh = Art.shape("neighbours","paper_lantern")
	lamps.multimesh.instance_count = 11
	lamps.position = Vector3(0,3.895,-6.472)
	lamps.visibility_range_end = 68.
	lamps.visibility_range_end_margin = 1.6
	lamps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 11:
		var x := (k-5)*.93
		lamps.multimesh.set_instance_transform(k,Transform3D(Basis.IDENTITY,Vector3(x,x*x*.031,0)))
	place.add_child(lamps)
	market.append(lamps)
	roof.build(place)

func update(s,dt: float):
	if not s.art.collection.enabled or not s.scenery.is_inside_tree(): return
	if not loaded: build(s)
	var cal = s.game.calendar
	var eye: Vector2 = s.pets.point(s,s.game.my)
	var prefs = s.pets.settings
	var quality: int = prefs.effects() if prefs else 1
	roof.advance(eye,cal,quality,dt)
	tick -= dt
	if tick>0.: return
	tick = [.42,.217,.137][quality]
	var hour: float = cal.offset()
	var day := floori(cal.seconds/cal.PERIOD)%365
	var wet: bool = cal.weather() in [cal.RAIN,cal.SNOW] and cal.intensity()>.061
	dry = not wet and hour>288. and hour<1640. and cal.weather()!=cal.WIND
	holiday = day>=344 or day<5
	for item in laundry: item.visible = dry
	for item in parts: item.visible = holiday
	for item in market:
		item.visible = holiday or hour>1500. or day%7 in [5,6]
	var warmth := 1.-smoothstep(140.,390.,hour)+smoothstep(1530.,1800.,hour)
	active_smoke = 0
	for i in 4:
		var flow := lamp(hour,i)
		intensity[i] = .22+.78*flow
		Art.front(i).set_shader_parameter("shop_power",intensity[i])
	for item in labels:
		var on: bool = intensity[item[1]]>.5
		var label: Label3D = item[0]
		var message := "영업 중" if on else "시간 외 접수"
		if label.text!=message:
			label.text = message
			label.modulate = Color("fff19f") if on else Color("a9d3e8")
	for row in houses:
		var point: Vector3 = row[3]
		if not point.is_finite() or eye.distance_squared_to(Vector2(point.x,point.z))>[1170.,4460.,10000.][quality]: continue
		var heat := maxf(.85 if cal.season()==0 else .0,warmth)
		if row[0]==19: heat = 1.
		if heat<.1: continue
		active_smoke += 1
		var breeze := 1.3 if cal.weather()==cal.WIND else .4
		smoke.emit(s.scenery,"Chimney%d"%row[0],s.scenery.to_global(point),Color(.8,.818,.824,.288*heat),12+quality*7,3.74,Vector2(1.68,1.85),Vector3(.15,.014,.09),Vector3(.2,1.,.03),Vector3(breeze,.121,-.133))
	smoke.finish()

static func parcel(time: float,num: int) -> int:
	if time>180. and time<420.: return 0
	if time>683. and time<963.: return 2
	if time>1300. and time<1710.: return 1
	return 1 if num%4==0 and time<1810. else -1

func hands(actor,t: float,dist: float,street_walker: bool):
	if not actor.field.art.collection.enabled or not actor.visible: return
	if dist>39.:
		if is_instance_valid(actor.parasol): actor.parasol.hide()
		if is_instance_valid(actor.carry_bag): actor.carry_bag.hide()
		return
	var cal = actor.field.game.calendar
	var rain: bool = cal.weather() in [cal.RAIN,cal.SNOW] and cal.intensity()>.1
	var which := parcel(cal.offset(),actor.num) if street_walker else -1
	if rain:
		if not is_instance_valid(actor.parasol):
			actor.parasol = model(actor.body,"rain_parasol_"+str(posmod(actor.num,3)),Vector3(-.581,.032,.274),43.)
			if actor.species=="bunny":
				actor.parasol.scale.y = 1.18
		actor.parasol.visible = true
		actor.parasol.rotation.z = .024*sin(t*.83)
		actor.hands[0].rotation = Vector3(-.865,0.,-.52)
	elif is_instance_valid(actor.parasol):
		actor.parasol.hide()
	if which>=0:
		if not is_instance_valid(actor.carry_bag):
			actor.carry_bag = model(actor.hands[1],"day_bag_"+str(which),Vector3(.025,-.326,.018),39.)
		if actor.bag_id!=which:
			actor.carry_bag.mesh = Art.shape("neighbours","day_bag_"+str(which))
			actor.bag_id = which
		actor.carry_bag.show()
		actor.hands[1].rotation = Vector3(.21*sin(t*5.+actor.num),0.,.577)
		actor.carry_bag.rotation = Vector3(-.121*sin(t*5.+actor.num-.52),0.,-.578)
	elif is_instance_valid(actor.carry_bag):
		actor.carry_bag.hide()
