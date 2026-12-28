extends "res://village/models.gd"
## Fixed scenery surrounds a gate at the same position in driving and work
## simulation. Only the fenced interior changes with the current contract.
const D = preload("res://village/directory.gd")
const R = D.Roads
const L = preload("res://village/layout.gd")
const Flooring = preload("res://village/field_art.gd")
var field
var art
var fronts := {}
var posts := {}
var closures := {}
var active := -1
var last_lot: Node3D
var depot := Node3D.new()
var upgrades := []
var progress := []
var refresh_in := 0.

func rebuild_view(dt: float):
	refresh_in -= dt
	if refresh_in>0 or not upgrades: return
	refresh_in = .5
	var done: Array = field.game.book.standings().stages
	if progress==done: return
	progress = done.duplicate()
	for j in upgrades.size():
		upgrades[j].visible = j%3<done[j/3]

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
	preload("res://village/harbour_art.gd").new().build(site,art,self)
	orchards()
	terraces()
	waymarks()
	compile(field.land,true,null,78.0)
	supply_yard()
	choose_depot()
	art = null

const ORCHARD := ["oak","apple","pear","gingko","cypress","aspen","willow"]
const HEIGHTS := {"maple":7.914,"oak":6.757,"apple":4.789,"pear":5.238,"gingko":6.18,"cypress":5.211,"aspen":8.171,"willow":5.764,"sakura":5.19,"cedar":8.71,"spruce":5.47}
func add_leaf(p: Vector3,h: float,leaf: String,parent: Node3D=null,frost:=false):
	if art.collection.enabled:
		var phase := p.dot(Vector3(1.853,0,1.194))
		var name: String = ORCHARD[posmod(roundi(phase*9.),ORCHARD.size())]
		if leaf in ["ffb5b1","efaba3"]: name = "sakura"
		elif leaf in ["729e8e","86b8ae"]: name = "cedar" if h>6 else "spruce"
		elif absf(p.x-62)<19 and not parent: name = "willow"
		elif leaf=="93b866" and p.z>50 and not parent: name = "maple"
		var size := clampf(h/float(HEIGHTS[name]),.55,1.56)
		var pose := shift(p.x,p.y,p.z,phase).scaled_local(Vector3(size,h/float(HEIGHTS[name]),size))
		if art.collection.stamp(parent if parent else field.land,"trees",name,pose,188.,true,true,Flooring.FROSTED if frost else ""): return
	c(p+Y*h*.22,h*.119,h*.5,WOOD,Vector3.ZERO,WEDGE)
	for i in 3:
		var side := X.rotated(Y,2.094*i+p.x)
		bar(p+Y*h*.28,p+Y*h*.58+side*h*.223,h*.047,WOOD)
		part(Foliage.GRASS,p+side*h*.079,Vector3.ONE*.97,"a3bf5b",Y*i)
	part(Foliage.CROWN,p+Y*h*.61,Vector3(.672,.727,.702)*h,leaf,Y*p.x)
	part(Foliage.CROWN,p+Y*h*.834+X*h*.074,Vector3(.493,.491,.484)*h,leaf,Y*p.z)
	o(p+Y*h*0.61,h*0.672,h*0.727,h*0.702,leaf)
	o(p+Y*h*0.834+X*h*0.074,h*0.493,h*0.491,h*0.484,leaf)

func plot_floor(entry: Node3D,at: Vector3,size: Vector3,tone: String,kind: int):
	if not art.collection.enabled:
		b(at,size.x,size.y,size.z,tone,Vector3.ZERO,CUBE)
		return
	# This replaces the old flat box without putting a second skin on top.
	# Local metre coordinates remain attached when a co-op plot is rebased.
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = Flooring.ground(kind,tone)
	var layer := MeshInstance3D.new()
	layer.name = "PlotFloor"
	layer.mesh = mesh
	layer.position = at
	layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	entry.add_child(layer)

func paddock(entry: Node3D,size: Vector2):
	# Exactly close the run at all four corners. The front rail disappears
	# with this lot when the door opens, both gate lights stay on the road.
	var p := Vector3(-size.x*.5,0,0)
	for i in 4:
		var along := X.rotated(Y,PI*.5*i)
		var span := size.x if i%2==0 else size.y
		var pieces0 := ceili(span/4.48)
		var pitch := span/pieces0
		for j in pieces0:
			var pose := Transform3D(Basis(Y,PI*.5*i),p+along*(pitch*(j+.5)))
			art.collection.stamp(entry,"lanes","paddock",pose.scaled_local(Vector3(pitch*.25,1,1)),154.,true,true)
		p += along*span

func stoop(entry: Node3D,pose: Transform3D,house: String):
	# Plant against the two solid cheeks, leaving the centre path open.
	var front := pose.origin+Z*4.632
	var trim := "topiary" if house.begins_with("guesthouse") else "urn"
	for s in [-1,1]:
		var box := "rail_bed" if s<0 else "copper_basket"
		art.collection.stamp(entry,"garden",box,Transform3D(Basis.IDENTITY,front+X*s*3.221),81.,true,true)
		art.collection.stamp(entry,"garden",trim,Transform3D(Basis.IDENTITY,front+X*s*1.582),77.,true,true)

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
	var dock := id in [20,24,25,34,35,48,64]
	var snow := id in [26,27]
	var grove := id in [22,23,28,29,30,31,49]
	var plant := id in [4,7,8,12,13,14,15,40,42,43,44,46,47]
	var terrain := "5fa9b6" if dock else "daeaf4" if snow else "88ae62" if grove else "ac9c84" if plant else "d6ac83"
	var ground_type := Flooring.LAGOON if dock else Flooring.DRIFT if snow else Flooring.MEADOW if grove else Flooring.SLAB if plant else Flooring.BRICK
	plot_floor(entry,-Z*size.y*.5-Y*.071,Vector3(size.x,.142,size.y),terrain,ground_type)
	if dock:
		plot_floor(entry,-Z*size.y*.5+Y*.021,Vector3(8.217,.044,size.y),"c99265",Flooring.JETTY)
		if not art.collection.enabled:
			for i in int(size.y/5):
				o(Vector3((5.74+absf(sin(i))*3.437)*(1 if i%2 else -1),0.047,-i*4.813-0.114),3.132,0.035,0.542,"d1f0de")
	var rail: bool = art.collection.enabled and art.collection.shape("lanes","paddock")!=null
	if rail: paddock(entry,size)
	for s in [-1,1]:
		if not rail:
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
				if not art.collection.stamp(entry,"shore","basalt",shift(p.x,0,p.z,j*.932).scaled_local(Vector3(1.784,1.564,.817)),117.,true,true):
					o(p,3.761,1.855,3.293,"84979a")
			else:
				var h := 3.75+absf(sin(j+id))*2
				add_leaf(p,h,"729e8e" if snow else "63976a" if j%2 else "62995a",entry,snow)
				if snow and not art.collection.enabled:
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
		if not art.improved_landmark(7,shift(0,0,-21),entry):
			add(model(7),shift(0,0,-21))
		for j in mini(4,1+floori((size.y-16.)/22.)):
			plot_floor(entry,Vector3(0,.147,-14-j*22),Vector3(size.x*.97,.334,3.538),"b48258",Flooring.JETTY)
		for s in [-1,1]:
			art.collection.stamp(entry,"shore","bollard",shift(s*2.796,.316,-12.891,.742*s),76.,true,true)
		art.collection.stamp(entry,"shore","skiff",shift(-6.375,.069,-10.423,1.84),133.,true,true)
		art.collection.stamp(entry,"shore","cool_box",shift(1.865,.045,-3.396,-.341),67.,true,true)
		art.improved_landmark(79,shift(-2.977,.045,-3.41),entry)
	elif grove:
		for j in 3:
			var kind := 72 if id in [22,23,49] else 84 if id in [28,29] else 13
			var pose := shift(-9+j*9,0,-13-5*(j%2),0.356*j)
			if not art.improved_landmark(kind,pose,entry,j+1):
				add(model(kind,j+1),pose)
			elif kind==84:
				art.moving_parts(entry,kind,pose.translated_local(art.HINGES[kind][0]),j+1)
		if id in [28,29,30,31]:
			art.improved_landmark(83,shift(-4.05,.021,-4.894,.348),entry)
			art.improved_landmark(85,shift(6.436,0,-6.439,-.684),entry)
		else:
			art.improved_landmark(75,shift(-4.05,.021,-5.734,.348),entry)
			art.collection.stamp(entry,"shore","cool_box",shift(1.172,.021,-5.463,-.363),53.,true,true)
	else:
		var floors := 2 if id in [9,19,21,36,37,38,39] else 1
		for i in 2 if size.x>=31 else 1:
			base = shift(0 if size.x<31 else (-1 if i==0 else 1)*8,0,-13-i*8)
			var house: String = (["spares","works","recovery","suds"] if plant else ["guesthouse","posthouse","linen","snowbell"] if floors>1 else ["honeysuckle","netloft","orchard_barn","cabinetry"])[(id+i)%4]
			var fit := Vector3(9.61/(7.574 if plant else 6.1 if house=="posthouse" else 6.9),3.877*floors/(6.469 if floors>1 else 3.37),8./(5.424 if plant else 5.24))
			if floors>1: house += "_loft"
			if art.collection.stamp(entry,"houses",house,base.scaled_local(fit),179.):
				if floors>1: stoop(entry,base,house)
				continue
			cottage(9.61,8,3.877*floors,"fde0ae" if i%2 else "ffcc8c",tint if i==0 else RED,"garage" if plant else "inn" if floors>1 else "home")
		base = Transform3D.IDENTITY
		if plant:
			if not art.improved_landmark(68,shift(-3,0,-6),entry): add(model(68),shift(-3,0,-6))
			art.improved_landmark(64 if id%2 else 66,shift(-3.88,.014,-3.324,.14),entry)
			art.improved_landmark(65,shift(-2.637,.014,-3.143,-.17),entry)
			art.improved_landmark(67 if id%3 else 69,shift(1.43,.014,-5.741,.363),entry)
	# Gate scenery belongs to the closed footprint. Open the site and it
	# disappears with its facade, never covering a live tool, exit or NPC.
	var feature: int = [42,56,57,59,60,61,62][id%7]
	if not dock:
		art.improved_landmark(feature,shift(3.613,.047,-2.455),entry)
		art.improved_landmark(51,shift(-1.083,.023,-2.041),entry)
		if not plant and not grove:
			art.merchandise(entry,Transform3D.IDENTITY,"chalkboard",-2.781,.045,-2.334)
	art.collection.flush()
	compile(entry)
	for part_node in entry.get_children():
		if part_node.visibility_range_end<=0 or part_node.visibility_range_end>179.:
			part_node.visibility_range_end = 179.
			part_node.visibility_range_end_margin = 17.
	pieces = reserve

const Paving = preload("res://village/paving.gd")

func front(id: int,tint: String):
	var pos := D.point(R.gate(id))
	# Parking and the loading bench do not disappear when the barrier opens.
	art.paving.bed(Paving.SITE,pos+Y*.012,tint,4.621)
	for s in [-1,1]:
		var pillar: Vector3 = pos+X*10.071*s
		if not art.collection.stamp(field.land,"lanes","gate_pier",Transform3D(Basis.IDENTITY,pillar),144.,true,true,tint):
			b(pillar+Y*1.944,0.458,3.93,0.478,tint)
			b(pillar+Y*3.979,0.727,0.15,0.713,CREAM)
			dot(pillar+Y*4.413,0.637,GLOW,true)
		field.game.solid(field.ground,pillar+Y*1.918,Vector3(0.52,3.856,0.52))
		art.lights.append(pillar+Y*4.531)
		for j in 4:
			var bush: Vector3 = pos+X*s*12.534+Z*(1.652+j*4.653)
			var planting := "azalea" if j%2 else "hydrangea"
			var scale := Vector3(1.664,1.316,1.774) if j%2 else Vector3(1.922,1.182,1.854)
			if art.collection.stamp(field.land,"garden",planting,Transform3D(Basis(Y,j*.809).scaled_local(scale),bush),73.,true,true): continue
			o(bush+Y*0.25,3.142,1.186,3.445,LEAF)
			o(bush+Y*0.795+X*0.475,1.352,0.53,1.218,HONEY if j%2 else RED)
		var stick: Vector3 = pos+X*10.784*s+Z*18.332
		if not art.collection.stamp(field.land,"lanes","plot_board",Transform3D(Basis.IDENTITY,stick),126.,true,true,tint):
			c(stick+Y*1.068,0.211,2.155,WOOD)
			b(stick+Y*2.178,3.536,1.061,0.197,tint)
			b(stick+Y*2.761,3.691,0.188,0.418,CREAM)
		field.game.solid(field.ground,stick+Y*1.121,Vector3(0.253,2.26,0.255))
		var t: Label3D = field.sign_at(field.land,stick+Vector3(0,2.205,0.131),R.address(id) if s<0 else R.M.TITLE[id],tint,0.0072)
		t.visibility_range_end = 42
		t.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		t.double_sided = false
	var marker: Label3D = field.sign_at(field.land,pos+Y*5.461,R.M.TITLE[id],tint,0.0093)
	preload("res://village/viewfinder.gd").guide(marker)
	marker.visibility_range_end = 53
	posts[id] = marker

func rest_stop(p: Vector2,heading: Vector2,right: Vector2,angle: float,index: int):
	# The six picnic stops each have a different silhouette on approach.
	var extras := [
		[[86,12,4],[80,8,4],[80,7,6],[81,-11,3],[84,-17,7],[82,-13,6]],
		[[78,12,4],[79,-10,1],[76,-6,7],[77,-9,5],[78,-15,7],[72,6,7]],
		[[38,14,5],[77,-13,0],[76,-11,3],[76,-14,3],[78,9,4],[90,18,1]],
		[[37,11,4],[12,-10,4],[12,6,5],[12,17,6],[12,-17,0],[43,-6,8]],
		[[94,13,4],[79,-11,1],[78,-14,5],[79,10,0],[76,-9,2],[78,16,1]],
		[[72,11,4],[74,8,4],[72,-10,7],[14,13,8],[75,-13,2],[72,6,9]]]
	for data in extras[index]:
		var at := p+right*float(data[1])-heading*float(data[2])
		art.landmark(data[0],at.x,at.y,angle)
	for i in [-1,1]:
		for j in 6:
			var at: Vector2 = p+right*(4.0+j*1.92)*i-heading*12.0
			art.landmark(48 if index in [0,3,5] else 53,at.x,at.y,angle)
			if index in [0,3,5]:
				art.landmark(11 if index==0 else 8,at.x+heading.x,at.y+heading.y,angle)
	for j in 38:
		var at := p-heading*(float(j)*0.69-1.0)
		if not R.Coast.contains(at-heading*1.8):
			break
		if index==4:
			b(D.point(at)+Y*0.036,4.35,0.083,0.674,"bc8a5a" if j%2 else "d2a066",Y*angle)
			if j%5==0:
				for side in [-1,1]:
					var post := D.point(at+right*2.05*side)
					c(post+Y*0.52,0.245,1.18,WOOD)
					c(post+Y*1.048,0.251,0.144,CREAM)
		if j%4:
			continue
		for side in [-1,1]:
			var pos: Vector2 = at+right*side*(22+sin(j)*2.7)
			if not R.Coast.contains(pos) or R.Coast.near_lane(pos,10):
				continue
			if index in [0,3,5]:
				art.landmark(12 if index==3 else 14,pos.x,pos.y)
			else:
				o(D.point(pos),4.5,1.75+sin(j),3.26,"9c907c")
	if index==0:
		for j in 14:
			var center := D.point(p-heading*18.0+right*(j-6.5)*1.8)
			b(center,1.67,0.14,8.02,"d69b51" if j%2 else "eec567",Y*angle)
			for i in 8:
				var w := center+D.point(heading)*(i-3.5)
				c(w+Y*0.265,0.073,0.56,"988841")
				o(w+Y*0.66,0.28,0.49,0.284,"f6d064")

# Low cropped rows can be crossed by a truck. Only the fixed farm machinery
# and clear roadside marker posts reserve collisions outside the carriageway.
func terraces():
	var coast = R.Coast
	for j in coast.fields.size():
		var patch: Dictionary = coast.fields[j]
		var axis: Vector2 = patch.axis
		var inward: Vector2 = patch.side
		var centre: Vector2 = patch.mid
		var rot := atan2(-axis.y,axis.x)
		var tint: String = coast.FIELD_TINT[patch.kind]
		var rows := floori(patch.depth*1.69)
		for i in rows:
			var along := float(i)*1.09-(rows-1)*0.545
			var p := D.point(centre+inward*along)
			var ht := 0.231+0.123*sin(i*0.72)
			if patch.kind==3:
				ht *= 0.57
			b(p+Y*ht*0.24,patch.width*1.92,ht,0.62,tint,Y*rot)
			if patch.kind==3 or (j+i)%4:
				continue
			for n in 6:
				var at := p+D.point(axis)*(n-2.51)*3.79
				o(at+Y*ht*0.74,1.477,ht,0.569,"f1cb6a" if patch.kind==0 else "ca98c5" if patch.kind==1 else "a4c461",Y*rot)
		var barn: Vector2 = centre+inward*(patch.depth+2.8)
		if j%3==0:
			art.landmark([86,87,85,84][patch.kind],barn.x,barn.y,rot)
		else:
			art.landmark([80,83,81,82][patch.kind],barn.x,barn.y,rot)
		for i in 4:
			var v: Vector2 = centre-inward*(patch.depth+0.73)+axis*(float(i)-1.5)*2.681
			c(D.point(v)+Y*0.407,0.131,0.814,WOOD)
			if i:
				for y in [0.36,0.65]:
					b(D.point(v-axis*1.34)+Y*y,2.78,0.093,0.089,CREAM if j%2 else WOOD,Y*rot)

func direction_board(where: Vector2,towards: Vector2,name: String,tint: String):
	# Double-sided wooden board, facing the approaching lane.
	var base_point := D.point(where)
	var yaw := atan2(towards.x,towards.y)
	var right := Vector2(towards.y,-towards.x)
	for s in [-1,1]:
		var foot := D.point(where+right*s*1.106)
		c(foot+Y*1.181,0.147,2.361,WOOD)
		c(foot+Y*0.251,0.244,0.494,IRON)
		dot(foot+Y*2.55,0.147,CREAM,true)
	var board := base_point+Y*2.12
	b(board,3.176,0.864,0.154,CREAM,Y*yaw)
	b(board,3.013,0.719,0.171,tint,Y*yaw)
	for side in [-1,1]:
		var text: Label3D = field.sign_at(field.land,board+D.point(towards)*0.097*side,name,tint,0.0081)
		text.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		text.rotation.y = yaw+(PI if side<0 else 0.0)
		text.double_sided = false
		text.visibility_range_end = 46
		text.outline_size = 3
	art.block(where,Vector2(absf(right.x)*2.72+0.12,absf(right.y)*2.72+0.12),2.391,"안내 표지판이에요")

func waymarks():
	var coast = R.Coast
	var signs := ["솔안 풍차","북쪽 솔숲","북쪽 솔숲","달빛 등대","달빛 등대","산호 해안","산호 해안","산호 전망대","산호 전망대","봄꽃 쉼터","봄꽃 쉼터","봄꽃 쉼터","노을 해안","노을 부두","노을 부두","솔바람 고개","솔바람 고개","솔바람 고개"]
	for j in signs.size():
		var spur: PackedVector2Array = coast.roads[j+1]
		var n := clampi(floori((spur.size()-1)*0.639),1,spur.size()-2)
		var direction := spur[n-1].direction_to(spur[n+1])
		var place := spur[n]+direction.orthogonal()*8.65
		if (absf(place.x)<695 and absf(place.y)<473) or coast.near_lane(place,7.0):
			continue
		direction_board(place,-direction,signs[j],"2d766b" if j%3 else "8e5c3a")
	# Chevrons alternate on the outside of the tighter turns.
	var ring: PackedVector2Array = coast.roads[0]
	for n in range(3,ring.size()-3):
		var here := ring[n]
		var tangent := ring[n-2].direction_to(ring[n+2])
		var bend := ring[n-2].direction_to(here).angle_to(here.direction_to(ring[n+2]))
		if absf(bend)<0.41 or n%2:
			continue
		var sign_pos := here+tangent.orthogonal()*8.15*signf(bend)
		if coast.near_lane(sign_pos,7.3) or not coast.contains(sign_pos) or coast.Country.on_span(sign_pos,9.):
			continue
		var post := D.point(sign_pos)
		var yaw := atan2(tangent.x,tangent.y)
		c(post+Y*0.777,0.082,1.574,IRON)
		b(post+Y*1.638,1.176,0.593,0.092,HONEY,Y*yaw)
		for side in [-1,1]:
			var front: Vector3 = post+D.point(tangent)*0.061*side+Y*1.635
			for off in [-0.235,0.235]:
				var pos: Vector3 = front+D.point(tangent.orthogonal())*off
				for end in [-1,1]:
					bar(pos+D.point(tangent.orthogonal())*signf(bend)*0.084,pos-D.point(tangent.orthogonal())*signf(bend)*0.098+Y*0.201*end,0.083,INK)

func borders():
	# The inner grid stays in its old position. Beyond its former fence,
	# windswept pines and lit overlooks line a single continuous coastal drive.
	var coast = R.Coast
	coast.prepare()
	var random := RandomNumberGenerator.new()
	random.seed = 496134
	for index in coast.STOPS.size():
		var spot: Array = coast.STOPS[index]
		var p: Vector2 = spot[2]
		var road: Vector2 = spot[1]
		var heading := p.direction_to(road)
		var angle := atan2(heading.x,heading.y)
		var right := heading.orthogonal()
		var car_park := road.lerp(p,0.58)
		art.landmark(spot[3],p.x,p.y,angle)
		rest_stop(p,heading,right,angle,index)
		for sign in [-1,1]:
			var bench: Vector2 = p+right*5.23*sign
			art.landmark(35 if p.y>150 else 32,bench.x,bench.y,angle)
			var light_pos: Vector2 = p+right*8.42*sign
			art.landmark(1,light_pos.x,light_pos.y,angle)
		for i in 4:
			b(D.point(car_park)+Vector3((i-1.5)*3.61,0.011,0),0.113,0.015,6.62,CREAM)
		var board: Vector2 = car_park+Vector2(-6.7,2.6)
		art.landmark(20,board.x,board.y,angle)
		var label: Label3D = field.sign_at(field.land,D.point(p)+Y*(10.3 if index in [0,2] else 7.45),spot[0],"2f554c",0.012)
		label.visibility_range_end = 78
	var road: PackedVector2Array = coast.roads[0]
	for i in road.size()-1:
		var p := road[i]
		var tangent := p.direction_to(road[i+1])
		var across := tangent.orthogonal()
		var station := false
		for spot in coast.STOPS:
			if p.distance_squared_to(spot[1])<50*50:
				station = true
		if station or absf(p.x-62.0)<26 or coast.Country.on_span(p,22.):
			continue
		var junction := false
		for j in range(1,coast.roads.size()):
			if p.distance_squared_to(coast.roads[j][-1])<27*27 or p.distance_squared_to(coast.roads[j][0])<27*27:
				junction = true
				break
		if junction:
			continue
		var shoulder := D.point(p+across*7.19)
		if i%6==0:
			var pad: Vector2 = p+across*7.26
			art.landmark(0,pad.x,pad.y)
		else:
			c(shoulder+Y*0.386,0.138,0.778,CREAM)
			c(shoulder+Y*0.661,0.158,0.148,IRON)
			dot(shoulder+Y*0.72,0.141,HONEY,true)
		if i%5==0 and p.y>100:
			b(shoulder+Y*0.48,0.166,0.19,7.7,IRON,Y*atan2(tangent.x,tangent.y))
			for s in [-1,1]:
				c(shoulder+D.point(tangent)*s*3.56+Y*0.3,0.174,0.61,WOOD)
		for j in 3:
			var v: Vector2 = p-across*random.randf_range(10.2,43.0)+tangent*random.randf_range(-5,5)
			if absf(v.x)<702 and absf(v.y)<477 or absf(v.x-62)<14:
				continue
			if not coast.contains(v) or coast.near_lane(v,9.5) or coast.Country.on_span(v,9.):
				continue
			var pos := D.point(v)
			var h := random.randf_range(3.71,8.26)
			# Preserve the seeded sequence outside the lot even when a
			# new venue reserves one of the old coastal tree locations.
			if at_promenade(v): continue
			var tint: String = ["569374","70995d","83ad69","497555"][i%4]
			if (v.y< -390 or v.x< -710) and art.collection.enabled:
				add_leaf(pos,h,"86b8ae")
			elif v.y< -390 or v.x< -710:
				c(pos+Y*h*0.31,0.414,h*0.62,WOOD)
				for tier in 3:
					c(pos+Y*h*(0.42+tier*0.212),h*(0.596-tier*0.106),h*0.477,tint if tier!=2 else "79a676",Vector3.ZERO,CONE)
			else:
				add_leaf(pos,h,("ffb5b1" if v.y>455 and i%3 else tint))
			art.block(v,Vector2(0.52,0.52),h*0.52,"해안 숲의 나무예요")
			o(pos+Vector3(1.2,0.27,0.4),1.72,1.08,1.43,tint)
			for k in 3:
				dot(pos+Vector3(k*0.326+1.0,0.63+0.15*cos(k),0.854),0.237,"ed9a76" if i%3 else CREAM)
	for i in range(1,coast.shore.size()):
		var a: Vector2 = coast.shore[i-1]
		var end: Vector2 = coast.shore[i]
		var along := a.direction_to(end)
		var sea := along.orthogonal()
		if absf(a.x-62)<24 or coast.Country.on_span(a,31.) or coast.Islet.reserved(a) or coast.Islet.reserved(end):
			continue
		for j in 5:
			var rock := D.point(a.lerp(end,j*0.2)+sea*random.randf_range(-1.08,1.89))
			var h := random.randf_range(0.73,2.31)
			o(rock-Y*0.149,4.88,h,4.65,"c19e76" if a.y>420 else "85958c")
			b(rock+D.point(sea)*random.randf_range(10.0,13.6)-Y*0.045,0.38,0.048,random.randf_range(2.33,6.47),"c5efe8",Y*atan2(along.x,along.y))
		if i%5==1:
			var island := D.point(a+sea*random.randf_range(63,164))
			if Rect2(732,-526,444,398).has_point(Vector2(island.x,island.z)) or coast.Country.on_span(Vector2(island.x,island.z),78.) or coast.Country.land(Vector2(island.x,island.z)):
				continue
			o(island-Y*4,68,22+22*sin(i*0.941),61,"60998b")
			o(island+D.point(along)*28,39,10,31,"91b887")

static func at_promenade(v: Vector2) -> bool:
	if v.y<425: return false
	for site in preload("res://village/datebook.gd").SITES:
		if absf(v.x-site[0])<site[2]*.5+2.9 and absf(v.y-site[1])<site[3]*.5+2.9: return true
	return false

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
			var k := 84 if i%22 else 87
			if not art.improved_landmark(k,shift(pos.x,0,pos.z)):
				add(model(k),shift(pos.x,0,pos.z))
			elif k==84:
				art.rotors.append([shift(pos.x,0,pos.z),84,0])
			art.block(p,Vector2(3.48,3.42),4.34,"농가가 있어요")
		else:
			var h := rng.randf_range(3.48,7.689)
			add_leaf(pos,h,"efaba3" if coral and i%3 else tone,null,cold)
			art.block(p,Vector2(0.55,0.55),h*0.534,"나무가 있어요")
			if cold and not art.collection.enabled:
				o(pos+Y*h*0.874,h*0.501,1.691,h*0.494,"e2f1ea")
		if not art.collection.enabled:
			o(pos-Y*0.097,8.61,0.281,8.312,"bddeca" if cold else "83b966")
		for j in 4:
			var shrub := pos+Vector3(cos(i+j*3.452),0.265,sin(i+j*3.452))*Vector3(2.437,1,3.212)
			var species: String = ["privet","fern","azalea","hydrangea"][i%4]
			var factor := .661+.071*sin(j*4.086)
			var pose := shift(shrub.x,0,shrub.z,1.81*i+j).scaled_local(Vector3.ONE*factor)
			if art.collection.stamp(field.land,"garden",species,pose,58.,false,true,Flooring.FROSTED if cold else ""): continue
			o(shrub,1.133,0.852,1.233,tone)
			dot(shrub+Y*0.417,0.239,CREAM if j%2 else HONEY)
	for lane in R.STREETS:
		for i in 43:
			var x := -650+i*30.826
			if absf(x-62)<12 or R.intersection(roundi(x),lane) or (absf(x)<192 and absf(lane)<166):
				continue
			var p := Vector3(x,0,lane+7.261)
			var kind := 1 if i%3 else 4
			if not art.improved_landmark(kind,Transform3D(Basis.IDENTITY,p)):
				add(model(kind),Transform3D(Basis.IDENTITY,p))
			art.lights.append(p+Y*3.116)
			art.block(Vector2(p.x,p.z),Vector2(0.47,0.47),3.55,"가로등이 있어요")

const SHELF_KEYS := ["toolbox","paint_tins","hose_reel","compressor","battery","first_aid",
	"work_lamp","twin_can","safety_set","shop_vac","chain_block","spray_kit",
	"clamp","radio","rotary_saw","cordless","roller_tray","flask_rack"]

func supply_yard():
	field.add_child(depot)
	var yard := Paving.new()
	yard.bed(Paving.DEPOT,Y*.016,MINT,4.891)
	yard.finish(depot)
	for s in [-1,1]:
		for j in 0 if art.improved_landmark(69,shift(s*9.442,.022,5.631),depot) else 3:
			var tire := Vector3(s*(9.442+0.068*sin(j*4)),0.144+0.263*j,5.631)
			c(tire,0.984,0.17,INK)
			c(tire+Y*0.082,0.956,0.638,"403b48",Vector3.ZERO,RING)
			c(tire-Y*0.082,0.956,0.638,"403b48",Vector3.ZERO,RING)
			if j==2:
				c(tire+Y*0.094,0.611,0.052,IRON)
				c(tire+Y*0.125,0.263,0.111,CREAM)
		if not art.improved_landmark(1,shift(s*9.498,0,-6.235),depot):
			add(model(1),shift(s*9.498,0,-6.235))
	compile(depot)
	depot.add_child(awning)
	depot.add_child(shelves)
	var body := StaticBody3D.new()
	depot.add_child(body)
	var counter := Vector3(0,0,7.626)
	for s in [-1,1]:
		field.game.solid(body,counter+Vector3(s*5.2,2.244,-0.468),Vector3(0.245,4.56,0.245))
		if not art.collection.stamp(shelves,"workshop","shelf",shift(3.174*s,0,counter.z-.268,PI),78.):
			b(counter+X*3.174*s+Y*1.164,3.448,2.324,0.423,WOOD)
			for j in 4:
				b(counter+X*3.174*s+Y*(0.134+j*0.724)-Z*0.346,3.461,0.127,0.844,CREAM)
		for j in 9:
			var key: String = SHELF_KEYS[j+(9 if s>0 else 0)]
			var slot := shift(s*(2.05+1.125*(j%3)),.199+.724*(j/3),counter.z-.477,PI)
			if art.collection.stamp(shelves,"workshop",key,slot,39.): continue
			b(counter+Vector3(s*(2.05+1.125*(j%3)),0.467+0.724*(j/3),-0.292),0.926,0.561,0.573,D.HUES[(j+(1 if s>0 else 3))%7])
	compile(shelves)
	if art.collection.stamp(depot,"workshop","dispatch",shift(0,.0,counter.z,PI),74.):
		art.collection.stamp(depot,"workshop","rental_terminal",shift(0,1.377,counter.z-.135,PI),41.)
	else:
		b(counter+Y*0.625,3.263,1.25,1.396,"27776f")
		b(counter+Y*1.302,3.511,0.149,1.562,CREAM)
		b(counter+Y*1.572,0.764,0.407,0.464,INK)
	field.game.solid(body,counter+Y*0.612,Vector3(10.16,1.224,1.32))
	compile(depot)
	if not art.collection.stamp(awning,"workshop","dispatch_roof",shift(0,0,counter.z-.468,PI),149.):
		for s in [-1,1]:
			c(counter+Vector3(s*5.2,2.244,-0.468),0.237,4.5,DARK)
		for j in 19:
			var p := Vector3(0.633*(j-9),4.158,6.725)
			b(p,0.647,0.274,4.770,CREAM if j%2 else RED,X*0.146)
			b(p-Z*2.279-Y*0.557,0.646,0.522,0.169,CREAM if j%2 else RED)
		b(Vector3(0,3.726,4.22),5.675,1.231,0.237,MINT)
	var board: Label3D = field.sign_at(awning,Vector3(0,3.839,4.021),"출동 창고",INK,.0094)
	board.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	board.double_sided = false
	board.rotation.y = PI
	var caption: Label3D = field.sign_at(awning,Vector3(0,3.49,4.021),"차량 대여    ·    장비 수령",INK,.00483)
	caption.visibility_range_end = 51.
	caption.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	caption.double_sided = false
	caption.rotation.y = PI
	for k in 2:
		labels.append(field.sign_at(depot,Vector3((k*2-1)*4.891,1.441,-1.716),"",INK,0.0068))
	compile(awning)
	for section in 3:
		for k in 3:
			var layer := Node3D.new()
			awning.add_child(layer)
			upgrades.append(layer)
			layer.hide()
			for side in [-1,1]:
				var x: float = (1.95+1.31*k)*side
				if section==0:
					var p := Vector3(x,2.46,7.49)
					b(p,1.14,.24,.53,WOOD)
					for j in 4:
						var stem := p+Vector3(.25*j-.37,.26,.03*sin(j))
						c(stem,.117,.31,MINT)
						b(stem+Y*.16,.23,.19,.23,[RED,HONEY,CREAM][(j+k)%3])
				elif section==1:
					var p := Vector3((.91+1.85*k)*side,4.41,6.48)
					b(p,1.81,.11,3.61,INK,X*.146)
					for j in 4:
						b(p+Y*.08+Vector3(0,-.126,.86)*(j-1.5),1.72,.067,.8,"386888",X*.146)
				else:
					for j in 3:
						var p := Vector3(side*(3.1+k*.96+j*.306),3.12-.14*sin(j*1.57),4.56)
						c(p+Y*.18,.044,.42,DARK)
						c(p,.237,.233,[RED,CREAM,HONEY][j])
			compile(layer)
	rebuild_view(0.)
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
	if depot_at!=point:
		field.path.walk.reset()
		field.path.last_start = Vector2.INF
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
