extends RefCounted
## Surfaces are anchored to the island, even while the origin is rebased.
const Coast = preload("res://village/coast.gd")
enum { GRASS, SAND, WATER, ASPHALT, SHOULDER, FIELDS, LANE, WHEAT, LAVENDER, LEAVES, FURROWS, TIDE }
static var grain: ImageTexture
static var shader: Shader
static var chart: ImageTexture
const TINT := ["78a566","efd099","449fad","757676","c6ac86","9dc678","787878"]
var site
var buffers := {}
const PROGRAM := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform int surface;
uniform vec4 base : source_color;
float noise_at(vec2 p) {
	return texture(grain,p).r-0.5;
}
void fragment() {
	vec2 p = UV;
	float detail = noise_at(p * 0.085);
	float field = noise_at(p * 0.0071);
	float grit = noise_at(p * 0.493);
	vec3 col = base.rgb;
	ROUGHNESS = 0.91;
	if (surface==11) {
		// The same continuous shore as the physical barriers. A thin
		// shallow-water band covers the 10 m height grid at sea level.
		float d = -UV2.x-5.5;
		float surge = .36*sin(TIME*1.16+field*4.+p.y*.33+p.x*.24)+detail*.49+grit*.28;
		float wet = smoothstep(-1.55,.42,d+surge);
		vec2 drift = vec2(TIME*.013,TIME*.007);
		float water = noise_at(p*vec2(.035,.19)+drift)+noise_at(p*vec2(.091,.21)-drift);
		vec3 sand = vec3(.885,.75,.526)*(1.+detail*.16+field*.12+grit*.18);
		vec3 surf = base.rgb*(1.+field*.19+water*.3);
		surf += vec3(.18,.24,.225)*smoothstep(.38,.66,water);
		surf = mix(surf,vec3(.432,.79,.745),.71*(1.-smoothstep(.3,4.48,d)));
		col = mix(sand*(1.-.21*wet),surf,smoothstep(-.21,.96,d+surge));
		float froth = (1.-smoothstep(.076,.41,abs(d+surge-.51)))*(.58+grit);
		col += vec3(.51,.48,.41)*froth;
		ROUGHNESS = mix(.91,.39,wet);
	} else if(surface>=7) {
		float plant = sin(UV2.x*5.77+detail*0.35)*0.5+0.5;
		float light = smoothstep(0.31,0.69,plant);
		vec3 stem = surface==10 ? vec3(0.26,0.122,0.051) : vec3(0.109,0.244,0.056);
		col = mix(stem,col,0.15+0.85*light);
		col *= 1.0+0.16*field+0.13*detail+0.29*grit;
	} else if(surface==0 || surface==5) {
		float soil = smoothstep(-0.33,0.23,field+detail*0.34);
		vec3 sunlit = vec3(1.09,1.026,0.94);
		col *= mix(vec3(0.86,0.96,1.11),sunlit,soil);
		col *= 1.0+0.12*field+0.11*detail+0.15*grit;
		float blades = noise_at(p*vec2(1.69,0.536)+detail*0.022);
		col += vec3(0.091,0.092,0.019)*smoothstep(0.24,0.42,blades+0.151*field);
		if (surface==5) {
			col *= 1.0+0.087*sin(p.x*2.0+p.y*0.61);
		}
	} else if(surface==2) {
		vec2 drift = vec2(TIME*0.013, TIME*0.007);
		float water = noise_at(p*vec2(0.035,0.19)+drift)+noise_at(p*vec2(0.091,0.21)-drift);
		col *= 1.0+field*0.19+water*0.3;
		col += vec3(0.18,0.24,0.225)*smoothstep(0.38,0.66,water);
		ROUGHNESS = 0.39;
	} else if(surface==3 || surface==6) {
		float distance_to_middle = abs(UV2.x);
		float rut = 1.0-smoothstep(0.04,0.58,abs(abs(distance_to_middle-2.63)-0.868));
		float edge = smoothstep(4.2,5.55,distance_to_middle+detail*0.91);
		float aggregate = noise_at(p*1.28);
		float seams = smoothstep(0.284,0.367,detail+grit*0.164);
		col *= 1.0+detail*0.081+field*0.078+grit*0.177-0.103*rut+0.103*aggregate;
		col *= 1.0-seams*0.09;
		col = mix(col,col*vec3(1.23,1.125,0.97),edge);
		float stripe = 1.0-smoothstep(0.037,0.089,abs(distance_to_middle-4.91));
		if (surface==3) {
			col = mix(col,vec3(0.84,0.82,0.69),stripe*(0.69+aggregate*0.126));
			float dash = smoothstep(0.1,0.17,abs(fract(UV2.y/5.2)-0.5));
			float line = 1.0-smoothstep(0.053,0.1,distance_to_middle);
			col = mix(col,vec3(0.91,0.63,0.21),line*dash*(0.87+grit*0.21));
		}
		ROUGHNESS = 0.73+grit*0.14;
	} else {
		col *= 1.0+0.17*field+0.135*detail+0.21*grit;
	}
	ALBEDO = col;
}
"""

static func noise_texture() -> ImageTexture:
	if not grain:
		var n := FastNoiseLite.new()
		n.seed = 65732
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.045
		n.fractal_octaves = 5
		n.fractal_gain = 0.57
		var image := n.get_seamless_image(256,256,false,false,0.24)
		image.generate_mipmaps()
		grain = ImageTexture.create_from_image(image)
	return grain

static func paper() -> ImageTexture:
	if not chart:
		var n := FastNoiseLite.new()
		n.seed = 3127
		n.frequency = 0.019
		n.fractal_octaves = 5
		var image := n.get_image(768,512)
		# One-channel image reused for the island, water and town plan.
		image.generate_mipmaps()
		chart = ImageTexture.create_from_image(image)
	return chart

func material(mode: int) -> ShaderMaterial:
	if not shader:
		shader = Shader.new()
		shader.code = PROGRAM
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("grain",noise_texture())
	mat.set_shader_parameter("surface",mode)
	mat.set_shader_parameter("base",Color(TINT[WATER] if mode==TIDE else Coast.FIELD_TINT[mode-WHEAT] if mode>=WHEAT else TINT[mode]))
	return mat

func buffer(mode: int) -> SurfaceTool:
	if not mode in buffers:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_normal(Vector3.UP)
		buffers[mode] = st
	return buffers[mode]

func point(st: SurfaceTool,p: Vector2,y: float,lane:=Vector2.ZERO):
	st.set_uv(p)
	st.set_uv2(lane)
	st.add_vertex(Vector3(p.x,y,p.y))

func polygon(outline: PackedVector2Array,mode: int,y: float):
	var st := buffer(mode)
	var tri := Geometry2D.triangulate_polygon(outline)
	for i in tri:
		point(st,outline[i],y)

func ribbon(path: PackedVector2Array,half_width: float,y: float,mode: int):
	var st := buffer(mode)
	var closed := path[0]==path[-1]
	var prev_left := Vector2.ZERO
	var prev_right := Vector2.ZERO
	var length := 0.0
	var prior := 0.0
	for i in path.size():
		var a: Vector2 = path[i-1] if i else path[-2] if closed else path[0]
		var b: Vector2 = path[i+1] if i+1<path.size() else path[1] if closed else path[-1]
		var across := a.direction_to(b).orthogonal()*half_width
		var left := path[i]+across
		var right := path[i]-across
		if i:
			length += path[i-1].distance_to(path[i])
			point(st,prev_left,y,Vector2(-half_width,prior))
			point(st,left,y,Vector2(-half_width,length))
			point(st,right,y,Vector2(half_width,length))
			point(st,prev_left,y,Vector2(-half_width,prior))
			point(st,right,y,Vector2(half_width,length))
			point(st,prev_right,y,Vector2(half_width,prior))
		prior = length
		prev_left = left
		prev_right = right

# Street, trail and shoulder triangles share a grade. Cut the footprint of
# earlier surfaces out of later ones, even for a diagonal or through trail.
# Changing height by millimetres leaves the two materials fighting at range.
const GRADE := -0.0025
var city_masks := []
var streets: Array[Rect2] = []
var verges: Array[Rect2] = []

func uncovered(outline: PackedVector2Array) -> Array[PackedVector2Array]:
	var bounds := Rect2(outline[0],Vector2.ZERO)
	for p in outline:
		bounds = bounds.expand(p)
	var parts: Array[PackedVector2Array] = [outline]
	for mask in city_masks:
		if not bounds.intersects(mask[0]):
			continue
		var cut: Array[PackedVector2Array] = []
		for part in parts:
			cut.append_array(Geometry2D.clip_polygons(part,mask[1]))
		parts = cut
		if parts.is_empty():
			break
	city_masks.append([bounds,outline])
	return parts

func lane(a: Vector2,b: Vector2,width: float,edge: float):
	var axis := a.direction_to(b)
	var normal := axis.orthogonal()
	var side := normal.abs()
	var half_span := side*width*.5
	var region := Rect2(a-half_span,b-a+half_span*2.)
	streets.append(region)
	var st := buffer(LANE)
	for part in uncovered(rectangle(region)):
		for i in Geometry2D.triangulate_polygon(part):
			var delta: Vector2 = part[i]-a
			point(st,part[i],GRADE,Vector2(delta.dot(normal),delta.dot(axis)))
	# Two narrow rims only. No dirt slab beneath the whole carriageway.
	var size := b-a+side*edge
	verges.append(Rect2(region.position-side*edge,size))
	verges.append(Rect2(a+half_span,size))

func trail(a: Vector2,b: Vector2,width: float):
	var side := a.direction_to(b).orthogonal()*width*.5
	for part in uncovered(PackedVector2Array([a+side,b+side,b-side,a-side])):
		polygon(part,SHOULDER,GRADE)

func on_asphalt(p: Vector2,radius: float) -> bool:
	for rect in streets:
		if rect.grow(radius).has_point(p):
			return true
	return false

func crop(patch: Dictionary):
	var corners: PackedVector2Array = patch.outline
	var st := buffer(WHEAT+int(patch.kind))
	# A patch's own coordinates keep the furrows aligned with the bend.
	for j in [0,1,2,0,2,3]:
		var local: Vector2 = corners[j]-patch.mid
		point(st,corners[j],-0.015,Vector2(local.dot(patch.side),local.dot(patch.axis)))

func terrain(s):
	site = s
	Coast.prepare()
	var sea := Rect2(-Coast.EXTENT-Vector2.ONE*940,Coast.EXTENT*2+Vector2.ONE*1880)
	polygon(rectangle(sea),WATER,-0.106)
	for coastline in [Coast.Country.rim,Coast.Country.lagoon]:
		var edge: PackedVector2Array = coastline.duplicate()
		if coastline==Coast.Country.lagoon:
			edge.reverse()
		var strip := PackedVector2Array()
		for k in edge.size()-1:
			var along := (edge[k-1] if k else edge[-2]).direction_to(edge[k+1])
			strip.append(edge[k]-along.orthogonal()*5.5)
		strip.append(strip[0])
		ribbon(strip,10.,-.038,TIDE)
	var shape := Coast.shore.slice(0,Coast.shore.size()-1)
	for x in [-1600,70]:
		var bank := Rect2(x,-820,1654 if x<0 else 1530,1640)
		for section in Geometry2D.intersect_polygons(shape,rectangle(bank)):
			polygon(section,GRASS,-0.02)
	# Beach and tidal band meet the same line as the solid shore.
	ribbon(Coast.shore,9.8,-0.017,SAND)
	ribbon(Coast.shore,1.77,-0.016,SHOULDER)
	for i in range(1,Coast.shore.size()):
		var a := Coast.shore[i-1]
		var b := Coast.shore[i]
		Coast.Country.barrier(s,a,b)
	for i in Coast.roads.size():
		var route: PackedVector2Array = Coast.roads[i]
		ribbon(route,6.51,-0.014,SHOULDER)
		ribbon(route,5.6,(-0.009 if i%2 else -0.0085) if i else -0.007,LANE if i else ASPHALT)
		for j in range(1,route.size()):
			var a := route[j-1]
			var b := route[j]
			s.game.village.index.reserve((a+b)*0.5,(b-a).abs()+Vector2.ONE*10.6,"해안 순환도로는 비워 두세요",true)
	for patch in Coast.fields:
		crop(patch)
	for place in Coast.STOPS:
		var stop: Vector2 = place[2]
		var slip: Vector2 = place[1].lerp(stop,0.58)
		ribbon(PackedVector2Array([place[1],slip]),5.12,-0.011,SHOULDER)
		polygon(rectangle(Rect2(slip-Vector2(7.5,4.7),Vector2(15,9.4))),LANE,-0.006)
		s.game.village.index.reserve(slip,Vector2(15,9.4),"전망대 주차칸이에요",true)

static func rectangle(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)])

func finish():
	for strip in verges:
		for part in uncovered(rectangle(strip)):
			polygon(part,SHOULDER,GRADE)
	city_masks.clear()
	streets.clear()
	verges.clear()
	for mode in buffers:
		var builder: SurfaceTool = buffers[mode]
		var node := MeshInstance3D.new()
		node.name = "Terrain"+str(mode)
		node.mesh = builder.commit()
		node.material_override = material(mode)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		site.land.add_child(node)
	buffers.clear()
