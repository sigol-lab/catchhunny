extends "res://village/collection.gd"
## Decorations in the portable work sites. Never add a collider, consume
## simulation randomness, write a job field or move the transform of a prop.
const Soil = preload("res://village/field_finish.gdshader")
enum { BRICK, SLAB, TAR, MEADOW, DIRT, LAGOON, DRIFT, ICE, BLADE, TURF, RIDGE, BOARDS }
const GROVE := ["apple","pear","sakura","gingko","mandarin","cypress","maple","oak","aspen"]
const ROAD := ["honeysuckle","linen","netloft","cabinetry","guesthouse","orchard_barn","posthouse","bath"]
const BEDS := ["rose","lavender","lupine","poppy","aster","iris"]
static var terrains := {}
static var patches := {}
static var winter: ShaderMaterial

static func climate(rain: float,frost: float):
	if is_equal_approx(rain,wet) and is_equal_approx(frost,snow): return
	for mat in terrains.values():
		mat.set_shader_parameter("wet",rain)
		mat.set_shader_parameter("snow",frost)

static func ground(kind: int,tone: String) -> ShaderMaterial:
	var key := str(kind,"/",tone)
	if not terrains.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = Soil
		mat.set_shader_parameter("grain",Surfaces.noise_texture())
		mat.set_shader_parameter("soil",kind)
		mat.set_shader_parameter("base",Color(tone))
		mat.set_shader_parameter("snow",snow)
		mat.set_shader_parameter("wet",wet)
		terrains[key] = mat
	return terrains[key]

func pave(piece: MeshInstance3D,kind: int,tone: String):
	if enabled: piece.material_override = ground(kind,tone)

func surface(piece: MeshInstance3D,tone: String,edge: String):
	if not enabled: return
	var kind := DIRT
	if tone in ["4baec1","50b7ac","52b6c1","499ab7","60bdc4"]: kind = LAGOON
	elif edge=="snow": kind = DRIFT
	elif tone in ["91be74","b0c98a","82ac6e","98c975","9bcc7e","afcb85","8ab968","95bf71","c5cb7a"]: kind = MEADOW
	elif edge=="town": kind = BRICK if tone in ["e3bc8f","d9a999","e0cca6","a18781","c6aa84","d8b88c"] else SLAB
	var shade := Color(tone).darkened(.085 if kind==MEADOW else .108 if kind not in [DRIFT,LAGOON] else .05)
	pave(piece,kind,shade.to_html(false))

static func pose(at: Vector3,angle:=0.,scale:=Vector3.ONE) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,angle).scaled_local(scale),at)

static func pick(at: Vector3) -> int:
	return absi(roundi(at.x*1039.)+roundi(at.z*7657.)+roundi(at.z*at.x*41.))

func plant(parent: Node3D,at: Vector3,variety: String) -> bool:
	if not enabled: return false
	var idx := pick(at+parent.position)
	var cold := variety=="winter"
	var key: String = ("spruce" if idx%3 else "cedar") if cold else (GROVE[idx%GROVE.size()] if variety=="" else variety)
	var tree := shape("trees",key)
	if not tree: return false
	var size := tree.get_aabb().size
	var factor := minf(4.25/maxf(size.x,size.z),(4.45+.081*(idx%13))/size.y)
	var basis := pose(at,(idx%51)*.123,Vector3.ONE*factor)
	if not stamp(parent,"trees",key,basis,171.): return false
	if cold:
		if not winter:
			winter = material().duplicate()
			winter.set_shader_parameter("snow",1.)
		parent.get_child(-1).material_override = winter
	return true

func home(n: Node3D,roof: String,win: bool,coast: bool,cold: bool) -> bool:
	if not enabled: return false
	var idx := pick(n.position)
	var key: String = ROAD[(idx+roof.hex_to_int())%ROAD.size()]
	if not win: key = "cabinetry"
	elif cold: key = "snowbell"
	elif coast: key = "sailmaker" if idx%2 else "netloft"
	elif roof=="546974": key = "granary"
	elif roof=="578eb6": key = ["posthouse","linen","spares","honeysuckle"][idx%4]
	# Preserve the original 6.1 by 4.8 walls and the frontage of the signs.
	var wall := 6.1 if key=="posthouse" else 7.574 if key=="spares" else 6.9
	var span := Vector3(6.1/wall,.86 if key=="guesthouse" else .94,4.8/(5.424 if key=="spares" else 5.24))
	return stamp(n,"houses",key,pose(Vector3.ZERO,0.,span),181.)

func bush(parent: Node3D,p: Vector3,index: int,cold: bool):
	var idx := pick(p)
	if index==0:
		var key: String = ["privet","azalea","hydrangea","fern"][idx%4]
		if stamp(parent,"garden",key,pose(p,idx*.017,Vector3.ONE*.75),94.,false) and cold:
			if not winter:
				winter = material().duplicate()
				winter.set_shader_parameter("snow",1.)
			parent.get_child(-1).material_override = winter
	elif index==2 and not cold:
		stamp(parent,"garden",BEDS[idx%BEDS.size()],pose(p,idx*.029,Vector3.ONE*.81),52.,false)

func wreath(parent: Node3D,id: int):
	stamp(parent,"garden","hydrangea" if id%2 else "azalea",pose(Vector3.UP*.45),78.)
	for k in 9:
		var a := TAU*k/9
		var v := Vector3(1.216*sin(a),.449,1.216*cos(a))
		stamp(parent,"garden",BEDS[(id+k%2)%BEDS.size()],pose(v,a),52.,false,true)
	flush()

func rock(parent: Node3D,p: Vector3):
	var j := pick(p)
	var scale := Vector3(.724,.375+.043*(j%8),.425+.059*(j%5))
	stamp(parent,"shore","basalt",pose(p-Vector3.UP*.31,j*.037,scale),114.,false)

# Seven mesh and material pairs cover 1,296 plots and all snow states.
# Grass is tapered in two curved segments. Only the tip sways. The game
# still exposes exactly the same per-cell cut, deposit and ice transforms.
static func patch(dim: Vector3,kind: int,tone: String) -> ArrayMesh:
	var key := str(dim,kind,tone)
	if patches.has(key): return patches[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if kind==BLADE:
		for i in 5:
			var a := 2.374*i
			var side := Vector3(cos(a),0,sin(a))
			var n := side.cross(Vector3.UP)
			var center := n*.022-Vector3.UP*.108
			var drift := n*(.085+i*.029)
			var high := Vector3.UP*(dim.y*(.711+i*.084))
			var foot := dim.x*.318*side
			var bend := center+drift*.181+high*.642
			var blade := [center-foot,center+foot,bend+foot*.786,bend-foot*.786,center+high+drift]
			for k in [0,1,2,2,3,0,3,2,4]:
				var t := .0 if k<2 else .524 if k<4 else 1.
				st.set_normal((n*.31+Vector3.UP*(.6+t*.41)).normalized())
				st.set_color(Color(t,t,t))
				st.set_uv(Vector2(0.,t))
				st.add_vertex(blade[k])
	else:
		var count := 16
		var rings := [Vector2(.977,-.481),Vector2(1.,.061),Vector2(.924,.414),Vector2(.74,.483)]
		var lawn := kind==TURF
		if lawn: rings = [Vector2(1.,-.481),Vector2(1.,.308),Vector2(.999,.436),Vector2(.82,.439)]
		var half := dim*.5
		if lawn:
			half.x = .5
			half.z = .5
		for j in rings.size():
			for k in count:
				var a := TAU*k/count
				var v := Vector3(cos(a),0,sin(a))
				var x := signf(v.x)*pow(absf(v.x),.313)
				var z := signf(v.z)*pow(absf(v.z),.313)
				var u: float = [.0,.247,.771,1.][j]
				if lawn:
					var limit := maxf(absf(v.x),absf(v.z))
					x = v.x/limit
					z = v.z/limit
					if j>=2: u = .991
				var wall := Vector3(v.x*absf(v.x),0,v.z*absf(v.z)).normalized()
				st.set_normal(wall.lerp(Vector3.UP,u).normalized())
				st.set_color(Color(u,u,u))
				st.add_vertex(Vector3(half.x*x*rings[j].x,dim.y*rings[j].y,half.z*z*rings[j].x))
				var first := k+j*count
				var next := (k+1)%count+j*count
				if j:
					for vtx in [first-count,next-count,next,next,first,first-count]: st.add_index(vtx)
				if j==rings.size()-1:
					for vtx in [first,next,count*rings.size()]: st.add_index(vtx)
		st.set_normal(Vector3.UP)
		st.set_color(Color.WHITE)
		st.add_vertex(Vector3.UP*half.y)
	var mesh := st.commit()
	mesh.surface_set_material(0,ground(kind,tone))
	patches[key] = mesh
	return mesh

# A closed, two-layer sweep around the whole play rectangle. The footprint
# is rounded by a superellipse, with plenty of margin beyond the fence.
func skyline(parent: Node3D,w: float,d: float,cold: bool,water: bool,center:=Vector3.ZERO):
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := [Vector2(5.,-2.1),Vector2(11.,1.3),Vector2(19.,4.9),Vector2(27.,6.3),Vector2(34.,1.8),Vector2(40.,7.),Vector2(53.,12.2),Vector2(66.,16.2),Vector2(82.,6.)]
	var count := 292
	for j in rows.size():
		for i in count:
			var a := TAU*i/count
			var v := Vector3(cos(a),0,sin(a))
			var span: Vector2 = rows[j]
			var depth := span.x+(11. if water else 0.)
			var correction := pow(pow(absf(v.x),5.)+pow(absf(v.z),5.),-.2)
			var x := (w+depth)*v.x*correction
			var z := (d+depth)*v.z*correction
			var phase := a+(.611 if j>4 else .0)+sin(a*3.)*.073
			var rise := .826+.206*sin(phase*7+.744)+.108*cos(phase*13.)+.263*sin(phase*4.)+.034*cos(27.*phase)
			var high := span.y*rise-.814
			var point := center+Vector3(x,high,z)
			if j==2 and i%2==0 and sin(a*5.71)+.37*cos(a*15.)>-.166:
				var tip := .286+.144*(1.+cos(a*68.))
				var key := "cedar" if i%4 else "spruce"
				var scale := tip*(1. if key=="cedar" else 1.411)
				stamp(parent,"trees",key,pose(point-Vector3.UP*.709,a,Vector3.ONE*scale),195.,false,true)
			var up := Vector3.UP.lerp(-v,.264 if j<3 or j>4 else .016).normalized()
			var tint := Color("e2edf2" if cold else "759d5d").lerp(Color("abc5d8" if cold else "4b7f78"),clampf(high*.233,0.,1.))
			if j>4: tint = tint.lerp(Color("93b8ce"),.38+.068*(j-4))
			if water: tint = tint.lerp(Color("85afb9"),.251)
			st.set_color(tint)
			st.set_normal(up)
			st.add_vertex(point)
			if j:
				var here := j*count+i
				var after := j*count+(i+1)%count
				for vtx in [here-count,here,after,here-count,after,after-count]: st.add_index(vtx)
	flush()
	var hills := MeshInstance3D.new()
	hills.mesh = st.commit()
	hills.material_override = ground(RIDGE,"ffffff")
	hills.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(hills)
	preload("res://village/lookouts.gd").add_clouds(parent)

func valley(g,parent: Node3D):
	skyline(parent,8.,20.,false,false,Vector3(0,0,-10))
	for k in 7:
		var x := 18.6 if k%2 else -19.85
		var z := -32.7+6.94*k
		stamp(parent,"houses",ROAD[(k*3)%ROAD.size()],pose(Vector3(x,-.47,z),-signf(x)*1.34,Vector3.ONE*.886),159.)
	for k in 16:
		var x := -14.52 if k%2 else 14.52
		plant(parent,Vector3(x,0.,-34.62+3.101*k),"")
	stamp(parent,"houses","orchard_barn",pose(Vector3(2.9,-.32,-38.8),-.25,Vector3.ONE*.824),145.)
	stamp(parent,"public","twin_light",pose(Vector3(-4.92,.0,-31.7)),104.)
	for x in [-9.86,10.]:
		var mill: Node3D = g.group(parent,Vector3(x,-.34,-36.))
		stamp(mill,"shore","wind_house",Transform3D.IDENTITY,156.)
		var ax: Node3D = g.group(mill,Vector3(0,5.49,2.534))
		stamp(ax,"shore","wind_sails",Transform3D.IDENTITY,156.)
		ax.create_tween().set_loops().tween_property(ax,"rotation:z",-TAU,26.+x*.44).from(0.)
	for k in 6:
		var at := Vector3((k-2.5)*2.36,-.01,-33.351+cos(k)*1.211)
		stamp(parent,"garden","privet" if k%3 else "azalea",pose(at,cos(k)*.49,Vector3.ONE*1.37),88.)
	for k in 9:
		plant(parent,Vector3(k*2.71-11.,.0,16.3+k%2*.77),"spruce")

func storefront(g,n: Node3D,workshop: bool) -> bool:
	if not enabled: return false
	var key := "granary" if workshop else "honeysuckle"
	var yaw := PI*.5 if workshop else -PI*.5
	if not stamp(n,"houses",key,pose(Vector3.ZERO,yaw,Vector3(.917,1.,1.171)),154.): return false
	var signboard: Node3D = g.group(n)
	signboard.rotation.y = yaw
	var z := 3.514 if workshop else 3.929
	# The familiar shop names face the yard. Narrow brackets fix them to
	# the gable. Keep both roof and porch within the old fence line.
	for s in [-1,1]:
		g.box(signboard,Vector3(1.23*s,3.867,(z+3.)*.5),Vector3(.085,.127,z-2.878),"66402d",.021)
	g.box(signboard,Vector3(0,3.865,z),Vector3(3.756,.726,.125),"c88d4f",.064)
	g.box(signboard,Vector3(0,3.865,z+.059),Vector3(3.611,.604,.081),"554338" if workshop else "934735",.039)
	var word := Label3D.new()
	signboard.add_child(word)
	word.text = "HUNNY & CO." if workshop else "HONEY LOAF"
	word.position = Vector3(0,3.873,z+.107)
	word.pixel_size = .0056
	word.font_size = 84
	word.modulate = Color("fff1cd")
	word.outline_size = 0
	return true

func rails(parent: Node3D):
	for side in [-1,1]:
		var door := 0 if side==-1 else -22
		for k in 20:
			var z := k*2-29
			if absi(z-door)<2: continue
			var loc := Vector3(8.*side,0.,z)
			stamp(parent,"public","picket",pose(loc,-PI*.5*side,Vector3(1.014,.946,1.)),116.,true,true)
			var key: String = ["hydrangea","azalea","privet","fern","azalea"][(k*3+side+1)%5]
			stamp(parent,"garden",key,pose(loc+Vector3(.69*side,-.082,.08),PI*.5,.93*Vector3.ONE),94.,true,true)
			for j in 2:
				var offset := Vector3(-.321*side,.007,j-.483)
				stamp(parent,"garden",BEDS[(k+j*3)%BEDS.size()],pose(loc+offset,k+.84*j,Vector3.ONE*.722),49.,false,true)
		for k in [-1,1]:
			var p := Vector3(side*8.41,.011,door+k*1.436)
			stamp(parent,"garden","urn",pose(p,PI*.5*side),68.)
	for z in [-12,-4,5]:
		stamp(parent,"public","parcel_post",pose(Vector3(6.75,.01,z),-1.08),82.)
	flush()

func counters(parent: Node3D,index: int):
	# Counter walls inside each mesh fill the same wooden obstacle.
	var key: String = ["toast_stall","arcade","cafe_bar","milk_ice"][index%4]
	var wide: float = [1.594,1.593,.962,1.813][index%4]
	var depth := .852 if index==2 else 1.337
	stamp(parent,"merchants",key,pose(Vector3.ZERO,0.,Vector3(wide,.988,depth)),113.)
	for side in [-1,1]:
		var goods: String = ["fruit_crate","bread_bin","flower_pail","honey_crate"][((index+1)+side+1)%4]
		stamp(parent,"merchants",goods,pose(Vector3(side*1.822,1.028,.847),-.147*side,Vector3.ONE*.777),67.)
