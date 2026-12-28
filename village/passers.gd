extends "res://village/painter.gd"
## Civilian vehicles are scenery. The player fleet, cargo, tool slots and
## persistent fuel tanks stay separate. Nose = +Z. Metres from the wheel line.
const GLASS := "49647b"
const RUBBER := "363443"
const CHROME := "d2dee0"
const SILVER := "a9bac2"
const PAINT := ["ee8366","71b5bb","ebc950","8aab78","e592ae","e2b883","649abf","bf7765","e4d4ac","8396bb"]
const PEOPLE := ["bunny","bear","fox","cat","duck","hound","otter"]
const Resident = preload("res://village/resident.gd")
enum { MINI, TAXI, FLORIST, SHUTTLE, WAGON, CAMPER }
const TYPE := [MINI,FLORIST,SHUTTLE,TAXI,WAGON,MINI,CAMPER,TAXI,FLORIST,SHUTTLE,WAGON,MINI]
const BODY := [1.67,1.91,1.92,2.22,1.97,2.12]
const ROOF := [1.56,1.53,1.96,2.255,1.72,2.06]

const COACHES := ["pollen","cab","florist","bus","estate","caravan"]
var collection := preload("res://village/collection.gd").new()
static var glass: StandardMaterial3D
static var hub_mesh: ArrayMesh

# The windscreens all use one colour. Keep the startup sample and
# passing vehicles on the same transparent instancing program.
static func windscreen() -> StandardMaterial3D:
	if glass: return glass
	glass = StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color("9bcdec",.21)
	glass.roughness = .25
	return glass

func init(game):
	super.init(game)
	shapes[ROUND] = game.rounded(Vector3.ONE,.08,2)
	shapes[SOFT] = game.rounded(Vector3.ONE,.209,3)
	shapes[BALL].radial_segments = 20
	shapes[BALL].rings = 10
	shapes[DRUM].radial_segments = 24

static func style(i: int) -> int:
	return TYPE[i%TYPE.size()] if i<24 else [CAMPER,WAGON,FLORIST,MINI][i-24]

static func walker_scale(i: int) -> float:
	return .69+.037*(i%5)

func pedestrian(s,i: int) -> Node3D:
	var person := Resident.new()
	s.scenery.add_child(person)
	person.create(s,(i*7+4)%21+int(i/3.)%5,["","",Vector2.ZERO,(i*5+4)%7,PEOPLE[(i*3+1)%7]])
	person.scale = Vector3.ONE*walker_scale(i)
	s.game.detail_ranges(person)
	return person

# Split the front glass from the dark rear windows to leave a real cabin
# under the roof. A little driver, dash and steering wheel sit behind the glass.
func driver(g,cabin: Node3D,i: int,front: float,roof: float,tint: String):
	var enclosed := pieces.is_empty()
	var space := roof-1.
	var at := Vector3(.362,1.051+space*.41,front-.529)
	var scale := clampf(space*1.15,.64,1.)
	var face: String = ["bb7955","ffd477","f1b17b","fff4cc","cea491","f49754"][i%6]
	var bear: bool = i%3==0
	b(Vector3(0,1.014,front-.084),1.514,.132,.286,INK,Vector3.ZERO,SOFT)
	for s in [-1,1]:
		b(Vector3(s*.39,1.085+space*.144,front-.839),.59,space*.65,.124,"6d5452",Vector3.ZERO,SOFT)
	o(at-Y*.255*scale,.48*scale,.423*scale,.378*scale,tint)
	o(at,.684*scale,.572*scale,.543*scale,face)
	o(at+Vector3(0,-.087,.206)*scale,.39*scale,.238*scale,.197*scale,CREAM)
	o(at+Vector3(0,-.047,.287)*scale,.076*scale,.063*scale,.034*scale,INK)
	for side in [-1,1]:
		var eye := at+Vector3(.118*side,.013,.253)*scale
		o(eye,.061*scale,.082*scale,.043*scale,INK)
		dot(eye+Vector3(.008,.014,.016)*scale,.019*scale,"ffffff")
		o(at+Vector3(.178*side,-.071,.22)*scale,.087*scale,.047*scale,.032*scale,"ea907f")
		var ear := at+Vector3(.211*side,.212,0)*scale
		o(ear,.194*scale,(.191 if bear else .249)*scale,.178*scale,face,Z*(-.419*side))
		dot(ear+Z*.051*scale,.105*scale,"edac88")
		o(at+Vector3(side*.172,-.214*scale,.317),.123,.127,.118,face)
	var steering := at+Vector3(0,-.238*scale,.304)
	part(RING,steering,Vector3(.376,.356,.376),INK,X*.88)
	bar(steering,steering+Z*.125-Y*.068,.047,IRON)
	var first := cabin.get_child_count()
	compile(cabin)
	# When the car body is present its closed roof and doors already cast
	# the cabin shadow. Never apply this to the procedural body fallback.
	if enclosed:
		for j in range(first,cabin.get_child_count()):
			var detail := cabin.get_child(j) as GeometryInstance3D
			detail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The inside of the cabin is open. Use a single layer on the outside
	# surfaces so an angled view through two windows stays legible.
	var wind := g.group(cabin) as Node3D
	var r := clampf(.169/space,.132,.28)
	b(Vector3(0,1.0+space*.49,front-.063),1.59,space,.023,"b2e2ef",X*-r,CUBE)
	for s in [-1.,1.]:
		b(Vector3(s*.827,1.0+space*.497,front-.536),.018,space,.769,"acd4e6",Vector3.ZERO,CUBE)
	compile(wind,false,windscreen())
	for child in wind.get_children():
		child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# Five chrome spokes form one rigid hub. Bake the same rounded faces
# once, then turn the four hubs about their own axles in a single batch.
func hubs(model: Node3D,centres: PackedVector3Array) -> MultiMeshInstance3D:
	if not hub_mesh:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var source: Array = shapes[ROUND].surface_get_arrays(0)
		var points: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = source[Mesh.ARRAY_NORMAL]
		var indices: PackedInt32Array = source[Mesh.ARRAY_INDEX]
		for j in 5:
			var angle := TAU*j/5.
			var base0 := Vector3(0,.138*sin(angle),.138*cos(angle))
			var basis := Basis(X,-angle).scaled_local(Vector3(.022,.041,.103))
			var normal := basis.inverse().transposed()
			for i in points.size():
				tool.set_normal((normal*normals[i]).normalized())
				tool.add_vertex(base0+basis*points[i])
			for idx in indices: tool.add_index(j*points.size()+idx)
		hub_mesh = tool.commit()
	var batch := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = hub_mesh
	mm.instance_count = centres.size()
	for i in centres.size():
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,centres[i]))
		mm.set_instance_color(i,tone(CHROME))
	# Traffic is already interpolated along its lane at render time.
	# A second physics interpolation here would lag behind the tyre.
	batch.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	batch.multimesh = mm
	batch.material_override = plain
	model.add_child(batch)
	return batch

func roadster(g,holder: Node3D,i: int) -> Dictionary:
	var k := style(i)
	var tint: String = "ffc63c" if k==TAXI else PAINT[(i*3+int(i/5.))%PAINT.size()]
	if k==WAGON and tint=="ebc950":
		tint = "658b82"
	var panel: String = CREAM if k!=WAGON else tint
	var tall := k in [FLORIST,SHUTTLE,CAMPER]
	var nose: float = BODY[k]
	var glass_h: float = ROOF[k]-.903
	var roof: float = ROOF[k]
	var axle := nose-.537
	var front := nose-(.23 if tall else .76)
	var rear := -nose+(.694 if k==TAXI else .191)
	var span := front-rear
	var mid := (front+rear)*.5
	var model: Node3D = g.group(holder)
	var cabin: Node3D = g.group(model)
	# Preserve each original movement pivot, including sprung cab lean,
	# the turning hubs, lights and the resident behind the windscreen.
	if not collection.stamp(cabin,"traffic",COACHES[k],Transform3D.IDENTITY,236.,true,false,"@"+tint):
		# Belt line, painted wheel arches, curved windshield and two-tone roof.
		b(Y*.357,1.535,.222,nose*1.84,RUBBER,Vector3.ZERO,SOFT)
		b(Y*.68,1.805,.741,nose*2,tint,Vector3.ZERO,SOFT)
		b(Y*.735,1.824,.227,nose*2.003,tint)
		b(Vector3(0,.964+glass_h*.438,mid-.457),1.686,glass_h,span-.914,panel,Vector3.ZERO,SOFT)
		b(Vector3(0,.986+glass_h*.436,mid-.484),1.709,glass_h*.821,span-.914,GLASS,Vector3.ZERO,SOFT)
		b(Vector3(0,roof+.026,mid),1.731,.15,span+.013,panel,Vector3.ZERO,SOFT)
		b(Vector3(0,.568,nose),.793,.206,.087,RUBBER,Vector3.ZERO,SOFT)
		for side in [-1,1]:
			b(Vector3(0,.448,side*nose),1.717,.16,.147,CHROME,Vector3.ZERO,SOFT)
			b(Vector3(0,.442,side*(nose+.081)),.448,.165,.042,GLOW)
			for h in [-1,0,1]:
				b(Vector3(h*.091,.45,side*(nose+.105)),.035,.063,.012,INK)
			for j in [-1,1]:
				var dx: float = side*.796
				b(Vector3(dx,.975+glass_h*.452,front-.071 if j==1 else rear+.12),.145,glass_h*.981,.151,panel,X*(-.156/roof if j==1 else .11),SOFT)
				o(Vector3(dx,.577,axle*j),.303,.531,.912,tint)
				c(Vector3(side*.864,.345,axle*j),.716,.193,RUBBER,Z*PI*.5)
				c(Vector3(.963*side,.345,axle*j),.48,.026,CHROME,Z*PI*.5)
				c(Vector3(.982*side,.345,axle*j),.38,.024,IRON,Z*PI*.5)
				c(Vector3(.992*side,.345,axle*j),.18,.037,CREAM,Z*PI*.5)
			b(Vector3(side*.857,.949+glass_h*.439,front-.912),.062,glass_h,.091,panel)
			b(Vector3(side*.917,.872,front-.712),.06,.064,.242,CHROME)
			b(Vector3(side*.921,.614,0),.025,.054,nose*1.625,CREAM)
			bar(Vector3(side*.82,1.018,front-.239),Vector3(side*.975,1.164,front-.223),.047,INK)
			b(Vector3(side*.993,1.164,front-.198),.223,.176,.142,tint,Vector3.ZERO,SOFT)
			b(Vector3(side*.993,1.163,front-.269),.19,.117,.03,SILVER)
			c(Vector3(.598*side,.763,nose-.014),.353,.107,IRON,X*PI*.5)
			b(Vector3(side*.641,.755,-nose),.306,.232,.105,"a7454c",Vector3.ZERO,SOFT)
			b(Vector3(side*.625,.885,-nose),.251,.065,.06,CREAM)
			b(Vector3(.699*side,1.217,front-.035),.025,.173,.018,"abc3c7",Vector3(-.173,0,-.367))
			if k in [SHUTTLE,CAMPER,WAGON]:
				b(Vector3(.857*side,1.016+glass_h*.382,mid-.341),.065,glass_h*.892,.085,panel)
			if k==TAXI:
				for j in 9:
					b(Vector3(side*.916,.742 if j%2 else .655,(j-4)*.133),.032,.1,.134,INK)
			elif k==FLORIST:
				var width := span-1.09
				var at := Vector3(side*.859,1.271,mid-.489)
				b(at,.109,1.41,width,CREAM)
				for j in 6:
					var a := TAU*j/6
					o(at+Vector3(side*.05,sin(a)*.208,cos(a)*.208),.087,.237,.243,tint)
				o(at+X*.068*side,.087,.251,.254,HONEY)
				b(at+Vector3(side*.054,-.454,0),.042,.091,width*.59,tint)
			elif k==SHUTTLE:
				b(Vector3(side*.873,roof-.147,mid),.05,.097,span*.856,HONEY)
				b(Vector3(side*.889,.854,front-1.793),.098,.836,.705,panel)
				for j in 2:
					b(Vector3(side*.884,1.448,front-1.624-j*.323),.075,.99,.274,GLASS)
			elif k==CAMPER:
				b(Vector3(.877*side,1.426,-.77),.117,1.219,1.769,CREAM)
				b(Vector3(.937*side,1.562,-.713),.052,.487,1.062,GLASS,Vector3.ZERO,SOFT)
				b(Vector3(.941*side,1.063,-.737),.051,.122,1.477,tint)
				b(Vector3(.759*side,roof+.169,-.278),.085,.085,2.187,IRON)
		# Front trim, wipers, route board and luggage.
		for j in 2:
			b(Vector3(0,.61+j*.069,nose+.055),.721,.023,.021,SILVER)
			b(Vector3(-.298+j*.616,1.079,front+.082),.517,.024,.019,INK,Z*.166)
		c(Vector3(0,.795,nose+.015),.163,.045,CHROME,X*PI*.5)
		if k==TAXI:
			b(Vector3(0,roof+.198,-.13),.642,.233,.247,GLOW,Vector3.ZERO,SOFT)
			for j in 4:
				b(Vector3((j-1.5)*.096,roof+.205,-.002),.054,.068,.02,INK)
		elif k==SHUTTLE:
			b(Vector3(0,roof-.237,front+.035),1.146,.294,.063,INK)
			b(Vector3(0,roof-.237,front+.07),.681,.094,.057,HONEY)
			b(Vector3(0,roof+.166,.137),1.133,.194,1.234,CHROME)
		elif k==CAMPER:
			b(Vector3(0,roof+.243,-.26),1.271,.349,1.698,DARK,Vector3.ZERO,SOFT)
			for z in [-.92,.354]:
				b(Vector3(0,roof+.248,z),1.305,.387,.1,WOOD)
		elif k==WAGON:
			for x in [-.55,.55]:
				b(Vector3(x,roof+.114,mid),.076,.103,span*.791,IRON)
			b(Vector3(0,roof+.226,mid),1.053,.293,span*.746,CREAM,Vector3.ZERO,SOFT)
	driver(g,cabin,i,front,roof,tint)
	var wheels := PackedVector3Array()
	for side in [-1.,1.]:
		for end in [-1.,1.]:
			wheels.append(Vector3(side*1.029,.345,end*axle))
	var rims := hubs(model,wheels)
	var lights := []
	for j in 4:
		var group: Node3D = g.group(cabin)
		if j==0:
			for side in [-1,1]:
				c(Vector3(.598*side,.763,nose+.051),.287,.055,GLOW,X*PI*.5)
		elif j==1:
			for side in [-1,1]:
				b(Vector3(side*.641,.765,-nose-.064),.271,.132,.05,RED)
		else:
			for end in [-1,1]:
				b(Vector3((2*j-5)*.814,.75,end*(nose-.052)),.124,.112,.111,HONEY)
		compile(group)
		lights.append(group.get_child(0))
		lights[-1].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return {"root":model,"cabin":cabin,"spokes":wheels,"rims":rims,"lights":lights,"headlights":false,"stopping":false,"nose":nose}

func running(g,car: Dictionary,meters: float,velocity: float,bend: float,brake: bool,t: float,night: bool,near: bool,tilt:=Vector2.ZERO):
	var cabin: Node3D = car.cabin
	var roll := clampf(-bend*velocity*.011,-.042,.042)-tilt.x*.105
	var turn := Vector3(tilt.y*.086,0,roll)
	if cabin.rotation!=turn: cabin.rotation = turn
	var bounce := .008*sin(meters*2.4)*minf(velocity*.2,1.)
	if cabin.position.y!=bounce: cabin.position.y = bounce
	var rims: MultiMeshInstance3D = car.rims
	if rims.visible!=near: rims.visible = near
	if near and car.get("wheel_at",-1.)!=meters:
		car.wheel_at = meters
		var turn_hub := Basis(X,fmod(meters/.345,TAU))
		var hubs_at: PackedVector3Array = car.spokes
		var mm := rims.multimesh
		for i in hubs_at.size(): mm.set_instance_transform(i,Transform3D(turn_hub,hubs_at[i]))
	var blink := (1 if bend>0 else -1) if absf(bend)>.122 and fposmod(t,.83)<.422 else 0
	var state := (4 if night else 0)+(8 if brake else 0)+blink
	if car.get("lamp_state",99)!=state:
		car.lamp_state = state
		car.lights[0].material_override = g.lens("ffe7a2",1.9) if night else g.paint("ffeecd")
		car.lights[1].material_override = g.lens("fe4732",2.1 if brake else .47) if brake or night else g.paint("d35948")
		for j in 2:
			var active := blink==2*j-1
			car.lights[j+2].material_override = g.lens("ffae28",1.72) if active else g.paint("e5953f")
	# The active street owns one reflected-light batch for all passers.
	car.headlights = night and near
	car.stopping = brake and near
