extends "res://village/models.gd"
## Fixed scenery surrounds a gate at the same position in driving and work
## simulation. Only the fenced interior changes with the current contract.
const D = preload("res://village/directory.gd")
const R = D.Roads
const L = preload("res://village/layout.gd")
var field
var art
var fronts := {}
var posts := {}
var closures := {}
var active := -1
var last_lot: Node3D
var depot := Node3D.new()
var awning := Node3D.new()
var shelves := Node3D.new()
var labels := []
var reserve_row := []
var depot_at := R.OFFICE

func build(site,source):
	field = site
	art = source
	init(field.game)
	for row in R.ROWS.size():
		for id in R.ROWS[row]:
			facade(id,R.PALETTE[row])
			front(id,R.PALETTE[row])
	borders()
	orchards()
	compile(field.land,true,null,78.0)
	supply_yard()
	choose_depot()
	art = null

func add_leaf(p: Vector3,h: float,leaf: String):
	b(p+Y*h*0.22,h*0.113,h*0.48,h*0.107,WOOD)
	o(p+Y*h*0.61,h*0.672,h*0.727,h*0.702,leaf)
	o(p+Y*h*0.834+X*h*0.074,h*0.493,h*0.491,h*0.484,leaf)

func facade(id: int,tint: String):
	var zone := R.plot(id)
	var size := zone.size
	var pos := D.point(R.gate(id))
	var entry: Node3D = field.group(pos,field.land)
	fronts[id] = entry
	var footprint: CollisionShape3D = field.game.solid(field.ground,D.point(zone.get_center())+Y*1.855,Vector3(size.x,3.9,size.y))
	closures[id] = footprint
	var index = field.game.village.index
	index.reserve(zone.get_center(),size+Vector2.ONE*1.72,"주민의 의뢰 현장이에요")
	index.reserve(R.gate(id)+Vector2(0,10.5),Vector2(30,22),"의뢰 차량 진입로예요")
	var reserve := pieces
	pieces = []
	var dock := id in [20,24,25,34,35,48]
	var snow := id in [26,27]
	var grove := id in [22,23,28,29,30,31,49]
	var plant := id in [4,7,8,12,13,14,15,40,42,43,44,46,47]
	var terrain := "75bec4" if dock else "daeaf4" if snow else "9fca72" if grove else "caab86" if plant else "ddbd86"
	b(-Z*size.y*0.5-Y*0.071,size.x,0.142,size.y,terrain,Vector3.ZERO,CUBE)
	if dock:
		b(-Z*size.y*0.5+Y*0.021,8.217,0.044,size.y,"ce976d")
		for i in int(size.y/5):
			o(Vector3((5.74+absf(sin(i))*3.437)*(1 if i%2 else -1),0.047,-i*4.813-0.114),3.132,0.035,0.542,"d1f0de")
	for s in [-1,1]:
		for j in 2:
			var h := 0.494+j*0.574
			b(Vector3(s*size.x*0.5,h,-size.y*0.5),0.187,0.224,size.y,WOOD if j==0 else CREAM)
			b(Vector3(0,h,-size.y*(1 if s<0 else 0)),size.x,0.184,0.21,CREAM)
		for k in ceili(size.y/5):
			b(Vector3(s*size.x*0.5,0.66,-k*5),0.247,1.334,0.247,WOOD)
		for k in ceili(size.x/4):
			b(Vector3(-size.x*0.5+k*4,0.656,-size.y*(1 if s<0 else 0)),0.28,1.324,0.29,WOOD)
		for j in clampi(int(size.y*0.146),4,18):
			var p := Vector3((size.x*0.5-2.67)*s,0,-4.46-j*6.12)
			if dock:
				o(p,3.761,1.855,3.293,"84979a")
			else:
				var h := 3.75+absf(sin(j+id))*2
				add_leaf(p,h,"729e8e" if snow else "63976a" if j%2 else "62995a")
				if snow:
					o(p+Y*h*0.95,2.63,1.424,2.751,"f9ffff")
	if id in [32,33]:
		add(model(47,6),shift(-5,0,-8))
		for j in 8:
			var a := TAU*j/8
			var p := Vector3(6+7*cos(a),9+7*sin(a),-19)
			bar(p,Vector3(6,9,-19),0.26,HONEY)
			b(p-Y*0.355,2.415,1.435,1.837,D.HUES[j%7])
			b(p+Y*1.062,2.567,0.342,2.07,D.HUES[j%7])
			bar(Vector3(6,9,-19),Vector3(6+3.431*cos(a),0,-19+2.415*sin(a)),0.3,MINT)
		part(RING,Vector3(6,9,-19),Vector3(14,2,14),RED,X*PI*0.5)
	elif id in [20,24,25,34,35,48]:
		add(model(7),shift(0,0,-21))
		for j in 4:
			b(Vector3(0,0.147,-14-j*22),size.x*0.97,0.334,3.538,WOOD)
	elif grove:
		for j in 3:
			add(model(72 if id in [22,23,49] else 84 if id in [28,29] else 13,j+1),shift(-9+j*9,0,-13-5*(j%2),0.356*j))
	else:
		var floors := 2 if id in [9,19,21,36,37,38,39] else 1
		for i in 2 if size.x>=31 else 1:
			base = shift(0 if size.x<31 else (-1 if i==0 else 1)*8,0,-13-i*8)
			cottage(9.61,8,3.877*floors,"fde0ae" if i%2 else "ffcc8c",tint if i==0 else RED,"garage" if plant else "inn" if floors>1 else "home")
		base = Transform3D.IDENTITY
		if plant:
			add(model(68),shift(-3,0,-6))
	compile(entry)
	for part_node in entry.get_children():
		part_node.visibility_range_end = 179
		part_node.visibility_range_end_margin = 17
	pieces = reserve

func front(id: int,tint: String):
	var pos := D.point(R.gate(id))
	# Parking and the loading bench do not disappear when the barrier opens.
	b(pos+Z*10-Y*0.03,27.6,0.074,21.67,"d6b585",Vector3.ZERO,CUBE)
	b(pos+Z*19-Y*0.042,22.241,0.088,8.23,"b4a68d",Vector3.ZERO,CUBE)
	for s in [-1,1]:
		var p: Vector3 = pos+X*s*4.621+Z*R.BAY
		b(p+Y*0.011,6.327,0.045,12.231,"768989",Vector3.ZERO,CUBE)
		for z in [-1,1]:
			b(p+Y*0.036+X*z*3.054,0.124,0.021,12.242,CREAM)
			b(p+Y*0.036-Z*5.881,6.249,0.022,0.133,CREAM)
			b(p+Y*0.041+X*z*0.453+Z*3.733,0.247,0.025,1.563,HONEY,Y*(-z*0.721))
		var pillar: Vector3 = pos+X*10.071*s
		b(pillar+Y*1.944,0.458,3.93,0.478,tint)
		b(pillar+Y*3.979,0.727,0.15,0.713,CREAM)
		dot(pillar+Y*4.413,0.637,GLOW,true)
		field.game.solid(field.ground,pillar+Y*1.918,Vector3(0.52,3.856,0.52))
		art.lights.append(pillar+Y*4.531)
		for j in 4:
			var bush: Vector3 = pos+X*s*12.534+Z*(1.652+j*4.653)
			o(bush+Y*0.25,3.142,1.186,3.445,LEAF)
			o(bush+Y*0.795+X*0.475,1.352,0.53,1.218,HONEY if j%2 else RED)
		# The inset bands mark how far the two work lanes extend. Keep
		# the entrance and turning apron clear, even for trailer hitches.
		for i in 6:
			b(pillar+Z*(1.924+i*3.071)+Y*0.029,0.158,0.02,1.884,CREAM,Vector3.ZERO,CUBE)
		for j in 3:
			b(pos+Z*18.955+X*(s*(4.617+j*0.801))+Y*0.022,0.416,0.021,0.81,CREAM,Y*0.284,CUBE)
		var stick: Vector3 = pos+X*10.784*s+Z*18.332
		c(stick+Y*1.068,0.211,2.155,WOOD)
		b(stick+Y*2.178,3.536,1.061,0.197,tint)
		b(stick+Y*2.761,3.691,0.188,0.418,CREAM)
		field.game.solid(field.ground,stick+Y*1.121,Vector3(0.253,2.26,0.255))
		var t: Label3D = field.sign_at(field.land,stick+Vector3(0,2.205,0.131),R.address(id) if s<0 else R.M.TITLE[id],tint,0.0072)
		t.visibility_range_end = 42
		t.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		t.double_sided = false
	b(pos+Z*3.204+Y*0.016,3.098,0.058,3.842,tint)
	for s in [-1,1]:
		b(pos+Z*3.204+X*s*1.441+Y*0.045,0.115,0.024,3.612,CREAM)
	var marker: Label3D = field.sign_at(field.land,pos+Y*5.461,R.M.TITLE[id],tint,0.0093)
	marker.visibility_range_end = 53
	posts[id] = marker

func borders():
	for s in [-1,1]:
		for i in 145:
			var p := Vector3(s*(683+4*cos(i)),0,-459+i*6.332)
			add_leaf(p,4.317+3.77*absf(sin(i)),LEAF if i%3 else "568f70")
	for i in 220:
		var x := -674+i*6.151
		if absf(x-62)>10:
			add_leaf(Vector3(x,0,-463+cos(i)*3),7.43+1.79*sin(i*4.779),"488765")
			if i%5==0:
				add(model(78),shift(x,0,459+4*cos(i)))

func orchard_clear(p: Vector2) -> bool:
	if p.abs().x<194 and p.abs().y<184:
		return false
	if absf(p.x-62)<12 or absf(p.x)>=660:
		return false
	for x in R.MERIDIANS:
		if absf(p.x-x)<11:
			return false
	for z in R.STREETS:
		if absf(p.y-z)<12:
			return false
	for obstacle in field.game.village.index.fixed:
		var gap: Vector2 = (p-obstacle[0]).abs()-obstacle[1]
		if gap.x<6 and gap.y<6:
			return false
	return true

func orchards():
	var rng := RandomNumberGenerator.new()
	rng.seed = 28253
	for i in 1150:
		var p := Vector2(rng.randf_range(-658,659),rng.randf_range(-431,426))
		if not orchard_clear(p) or R.ANNEX.distance_to(p)<22:
			continue
		var pos := D.point(p)
		var cold := p.x< -196 and p.y< -185
		var coral := p.x>230 and p.y>0
		var tone: String = ["669b5e","50946f","85b05f","93b866","709d71"][i%5]
		if cold:
			tone = "86b8ae"
		if i%11==0 and not cold:
			add(model(84 if i%22 else 87),shift(pos.x,0,pos.z))
			art.block(p,Vector2(3.48,3.42),4.34,"농가가 있어요")
		else:
			var h := rng.randf_range(3.48,7.689)
			add_leaf(pos,h,"efaba3" if coral and i%3 else tone)
			art.block(p,Vector2(0.55,0.55),h*0.534,"나무가 있어요")
			if cold:
				o(pos+Y*h*0.874,h*0.501,1.691,h*0.494,"e2f1ea")
		o(pos-Y*0.097,8.61,0.281,8.312,"bddeca" if cold else "83b966")
		for j in 4:
			var shrub := pos+Vector3(cos(i+j*3.452),0.265,sin(i+j*3.452))*Vector3(2.437,1,3.212)
			o(shrub,1.133,0.852,1.233,tone)
			dot(shrub+Y*0.417,0.239,CREAM if j%2 else HONEY)
	for lane in R.STREETS:
		for i in 43:
			var x := -650+i*30.826
			if absf(x-62)<12 or R.intersection(roundi(x),lane) or (absf(x)<192 and absf(lane)<166):
				continue
			var p := Vector3(x,0,lane+7.261)
			add(model(1 if i%3 else 4),Transform3D(Basis.IDENTITY,p))
			art.lights.append(p+Y*3.116)
			art.block(Vector2(p.x,p.z),Vector2(0.47,0.47),3.55,"가로등이 있어요")

func supply_yard():
	field.add_child(depot)
	b(-Y*0.011,22.72,0.063,18.72,"eac287",Vector3.ZERO,CUBE)
	for s in [-1,1]:
		var p := Vector3(s*4.891,0.017,-1.607)
		b(p,6.5,0.064,12.684,"798886",Vector3.ZERO,CUBE)
		for k in [-1,1]:
			b(p+Y*0.044+X*3.107*k,0.137,0.022,12.324,CREAM)
			b(p+Y*0.044+Z*6.123*k,6.312,0.022,0.128,CREAM)
			b(p+Y*0.044+X*k*0.574-Z*4.029,0.277,0.022,1.762,HONEY,Y*(-k*0.857))
		for j in 3:
			var tire := Vector3(s*(9.442+0.068*sin(j*4)),0.144+0.263*j,5.631)
			c(tire,0.984,0.17,INK)
			c(tire+Y*0.082,0.956,0.638,"403b48",Vector3.ZERO,RING)
			c(tire-Y*0.082,0.956,0.638,"403b48",Vector3.ZERO,RING)
			if j==2:
				c(tire+Y*0.094,0.611,0.052,IRON)
				c(tire+Y*0.125,0.263,0.111,CREAM)
		add(model(1),shift(s*9.498,0,-6.235))
	b(Vector3(0,0.023,5.941),11.982,0.039,4.363,MINT)
	for j in 3:
		for k in [-1,1]:
			b(Vector3(k*(1.412+j*1.286),0.056,4.582),0.617,0.033,0.296,CREAM)
	compile(depot)
	depot.add_child(awning)
	depot.add_child(shelves)
	var body := StaticBody3D.new()
	depot.add_child(body)
	var counter := Vector3(0,0,7.626)
	for s in [-1,1]:
		c(counter+Vector3(s*5.2,2.244,-0.468),0.237,4.5,DARK)
		field.game.solid(body,counter+Vector3(s*5.2,2.244,-0.468),Vector3(0.245,4.56,0.245))
		b(counter+X*3.174*s+Y*1.164,3.448,2.324,0.423,WOOD)
		for j in 4:
			b(counter+X*3.174*s+Y*(0.134+j*0.724)-Z*0.346,3.461,0.127,0.844,CREAM)
		for j in 9:
			b(counter+Vector3(s*(2.05+1.125*(j%3)),0.467+0.724*(j/3),-0.292),0.926,0.561,0.573,D.HUES[(j+(1 if s>0 else 3))%7])
	compile(shelves)
	b(counter+Y*0.625,3.263,1.25,1.396,"27776f")
	b(counter+Y*1.302,3.511,0.149,1.562,CREAM)
	b(counter+Y*1.572,0.764,0.407,0.464,INK)
	field.game.solid(body,counter+Y*0.612,Vector3(10.16,1.224,1.32))
	compile(depot)
	for j in 19:
		var p := Vector3(0.633*(j-9),4.158,6.725)
		b(p,0.647,0.274,4.770,CREAM if j%2 else RED,X*0.146)
		b(p-Z*2.279-Y*0.557,0.646,0.522,0.169,CREAM if j%2 else RED)
	b(Vector3(0,3.726,4.22),5.675,1.231,0.237,MINT)
	var board: Label3D = field.sign_at(awning,Vector3(0,3.721,4.065),"출동 창고",INK,0.0114)
	board.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	board.double_sided = false
	board.rotation.y = PI
	var desk = field.sign_at(depot,Vector3(0,2.461,6.017),"A   ·   장비 대여","21655b",0.0072)
	desk.visibility_range_end = 27.0
	field.sign_at(awning,Vector3(0,5.761,6.267),"차량 대여  ·  장비 수령",INK,0.0074)
	for k in 2:
		labels.append(field.sign_at(depot,Vector3((k*2-1)*4.891,1.441,-1.716),"",INK,0.0068))
	compile(awning)
	field.game.village.index.reserve(R.OFFICE,R.HUB,"출동 창고의 차량 통로예요")
	reserve_row = field.game.village.index.fixed.back()

func sightline(camera: Vector3,focus: Vector3):
	# Cut the canopy and high shelving away only where they would occlude
	# the crew. The desk, ground markings and physical limits stay put.
	var a := camera-depot.global_position
	var b := focus-depot.global_position
	var close := b.length_squared()<22*22
	awning.visible = not close or (AABB(Vector3(-6.4,2.85,3.78),Vector3(12.8,2.07,5.8)).intersects_segment(a,b)==null and not (a.z>7.39 and b.z<8.26 and b.z> -5.0 and absf(b.x)<6.93))
	shelves.visible = not close or a.z<b.z or AABB(Vector3(-5.52,0,6.465),Vector3(11.04,3.016,1.786)).intersects_segment(a,b)==null

func choose_depot():
	# An existing save can have a park on the new square. In that case the
	# depot opens on the south ring road, leaving all player property intact.
	var point := R.OFFICE
	for row in field.game.village.layout.rows:
		if row[L.OUT] and L.intersects(L.point(row),L.extent(row),L.yaw(row),R.OFFICE,R.HUB*0.5,0):
			point = R.ANNEX
			break
	locate_depot(point)

func locate_depot(point: Vector2):
	depot_at = point
	if reserve_row:
		reserve_row[0] = depot_at
	depot.position = D.point(depot_at)

func release_lot():
	if last_lot:
		fronts[last_lot.number].show()
		last_lot.free()
		last_lot = null

func preserve(g,cars: Array):
	release_lot()
	last_lot = preload("res://village/last_lot.gd").new()
	last_lot.capture(g,cars)
	field.land.add_child(last_lot)

func distant():
	if last_lot:
		var region := R.plot(last_lot.number).grow(163.0)
		for i in 2:
			if region.has_point(field.flat(field.here(i))):
				return
		release_lot()

func interior(id: int,open: bool):
	if closures.has(id):
		closures[id].disabled = open
		fronts[id].visible = not open and not (last_lot and last_lot.number==id)

func activate(id: int,entered:=false):
	if last_lot and last_lot.number==id:
		release_lot()
	if active>=0 and active!=id:
		interior(active,false)
	active = id
	if id>=0:
		interior(id,entered)
