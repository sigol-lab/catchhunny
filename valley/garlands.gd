extends "res://valley/commons_art.gd"
## The plaza uses the running village clock. A joining guest sees the same
## place in the choreography and the same lights without per-frame RPCs.
const PALETTE := [
	["d94e39","ebb049","f48455","ffe0a0"],
	["cd6584","dc923a","739a51","f9c270"],
	["54447d","66b8bd","9061b8","ebaf59"]]
const SPRING := [["c1dafa","f1fcff","75b3df"],["fca584","ffcfcd","f093a4"],["53c9d0","f4da8a","4594ba"],["ec9953","bd574a","edbd6d"]]
const SPARKS := 112

func make(game,parent: Node3D,status: Array) -> Dictionary:
	connect_to(game,parent)
	var result := {"root":parent,"party":status[1],"season":status[4],"live":status[3],"wish":status[5],
		"crowd":[],"sky":null,"petals":null,"cranes":[],"floor":null}
	var cohort: int = status[1]
	var mask0: int = status[2]
	var live: bool = status[3]
	var season: int = status[4]
	var build0 = game.group(parent)
	node = build0
	if cohort>=0:
		var dyes: Array = PALETTE[cohort]
		for j in 3:
			if mask0&(1<<j):
				match j:
					0: hang(dyes,live)
					1: treats(dyes,cohort)
					2: dancing(dyes,cohort,live)
			else:
				var at: Vector3 = C.BOOTHS[j]
				S.pad(field,node,at+Vector3.UP*.039,2.174,1.644,SLATE,LAMP)
				S.plaque(field,node,at+Vector3(0,.917,-.6),C.INSTRUMENTS[j],2.08,.5,dyes[0])
		if live:
			S.plaque(field,node,C.CENTER+Vector3(0.,4.71,-2.6),C.PARTY_TITLES[cohort],4.573,.754,dyes[0])
			result.sky = stars(parent,dyes,0)
			S.light(node,C.CENTER+Vector3.UP*3.43,10.56,dyes[3],1.734)
	if season>=0:
		var deco: Array = SPRING[season]
		heart(deco,result,status[5])
		if status[5]:
			result.petals = stars(parent,deco,1)
			for p in 2:
				var option: int = status[6+p]
				var token = g.group(parent)
				node = token
				crane(deco[p],option)
				g.batch_props(token)
				result.cranes.append(token)
			node = build0
	g.batch_props(build0)
	g.detail_ranges(build0)
	return result

func garland(pos: Vector3,paint0: String,detailed: bool):
	ball(pos,Vector3(.394,.494,.394),paint0,12)
	for sign0 in [-1.,1.]:
		cylinder(pos+Vector3.UP*.228*sign0,.103,.058,BRASS)
	if not detailed: return
	for i in [0,1,2,3]:
		var a = TAU*i/4.
		box(pos+Vector3(cos(a)*.18,.0,sin(a)*.18),Vector3(.021,.244,.021),LAMP,.006)
	box(pos-Vector3.UP*.329,Vector3(.07,.173,.072),PETAL)

func hang(dyes: Array,live: bool):
	var left: Vector3 = C.BOOTHS[0]
	for side in [-1.,1.]:
		var p := left*Vector3(side,1.,1.)+Vector3(side*1.587,.0,-1.15)
		cylinder(p+Vector3.UP*2.255,.085,4.418,NUT)
		cylinder(p+Vector3.UP*.201,.266,.313,SLATE)
		ball(p+Vector3.UP*4.496,Vector3(.287,.35,.287),GOLD)
		var old := p+Vector3.UP*4.338
		var next := Vector3(side*14.24,4.061,13.061)
		for i in 13:
			var r := (i+1)/13.
			var pt := (p+Vector3.UP*4.338).lerp(next,r)-Vector3.UP*sin(r*PI)*.689
			plank(old,pt,.037,NUT)
			if live or i%2==0: garland(pt-Vector3.UP*.263,dyes[i%4],i%2==0)
			old = pt
	var past := Vector3(-5.947,4.314,7.25)
	for i in 15:
		var r := (i+1)/15.
		var v := Vector3(lerpf(-5.947,5.947,r),4.31-.655*sin(r*PI),7.25)
		plank(past,v,.051,NUT)
		if i<14: garland(v-Vector3.UP*.25,dyes[(i+1)%4],live)
		past = v

func treats(dyes: Array,theme: int):
	var at: Vector3 = C.BOOTHS[1]+Vector3(1.817,.0,.854)
	for side in [-1.,1.]:
		box(at+Vector3(side*1.224,1.17,.0),Vector3(.113,2.291,.122),WOOD)
		cylinder(at+Vector3(side*1.011,.571,-.391),.104,1.02,NUT)
		cylinder(at+Vector3(side*1.011,.571,.365),.104,1.02,NUT)
	box(at+Vector3.UP*.896,Vector3(2.732,.173,1.124),BARK,.04)
	box(at+Vector3(.0,.481,.391),Vector3(2.479,.671,.105),dyes[2])
	for i in 9:
		var pt := at+Vector3((i-4)*.336,2.349,.0)
		box(pt,Vector3(.343,.119,1.523),dyes[0] if i%2 else CREAM,.054,Vector3(.1,.0,.0))
		ball(pt+Vector3(0.,-.103,.663),Vector3(.33,.345,.149),dyes[0] if i%2 else CREAM)
	for side in [-1.,1.]:
		box(at+Vector3(side*.533,1.053,.0),Vector3(.926,.153,.753),COPPER,.051)
		for i in 6:
			var pt := at+Vector3(side*.533+(i%3-1)*.276,1.211,(i/3-.5)*.32)
			if side<0 and theme!=1:
				cylinder(pt,.118,.223,dyes[i%4])
				cylinder(pt+Vector3.UP*.112,.138,.045,SALT)
			else:
				ball(pt,Vector3(.269,.24,.28),BREAD if theme!=1 or side>=0 else dyes[i%4])
				for a in [-1.,1.]: box(pt+Vector3(a*.053,.107,.0),Vector3(.046,.027,.161),LAMP,.009,Vector3(.0,.29,.0))

func dancing(dyes: Array,theme: int,live: bool):
	var at: Vector3 = C.BOOTHS[2]
	for j in 28:
		var a := (j/28.)*TAU
		var v := at+Vector3(cos(a)*2.49,.071,sin(a)*1.451)
		box(v,Vector3(.377,.039,.144),dyes[j%4],.014,Vector3(.0,-a+PI*.5,.0))
	for i in 9:
		for j in 4:
			box(at+Vector3((i-4)*.45,.063,(j-1.5)*.426),Vector3(.43,.034,.414),dyes[(j+i)%4] if live or theme==2 else WOOD,.013)
	for side in [-1.,1.]:
		var pt := at+Vector3(side*1.764,.0,-1.441)
		box(pt+Vector3.UP*.519,Vector3(.707,1.013,.556),DARK,.087)
		for y in [.385,.808]:
			ball(pt+Vector3(.0,y,.279),Vector3(.394,.394,.086),BRASS)
			ball(pt+Vector3(.0,y,.316),Vector3(.294,.294,.091),dyes[2] if live else SLATE)

func heart(palette: Array,result: Dictionary,active: bool):
	var at := C.CENTER+Vector3(0.,3.52,1.313)
	for j in 38:
		var r := TAU*j/38.
		var h0 := 13.*cos(r)-5.*cos(2.*r)-2.*cos(3.*r)-cos(4.*r)
		var v := at+Vector3(1.803*pow(absf(sin(r)),3.)*signf(sin(r)),h0*.096,.0)
		ball(v,Vector3.ONE*(.176 if active else .122),palette[j%3],10)
	if active: S.light(node,at,7.28,palette[1],1.149)
	for side in [-1.,1.]:
		for j in 4:
			var v := C.CENTER+Vector3(side*(1.591+.281*j),.067,2.424-.319*j)
			cylinder(v+Vector3.UP*.158,.176,.252,palette[j%3])
			ball(v+Vector3.UP*.311,Vector3(.09,.185,.09),LAMP)
	result.floor = S.pad(field,node,C.CENTER+Vector3.UP*.072,2.867,1.987,TEA,palette[0])

func crane(paint0: String,kind: int):
	var line: Color = Color(paint0).lerp(Color("ffffff"),.43)
	var milk := line.to_html(false)
	ball(Vector3.ZERO,Vector3(.374,.311,.453),milk)
	if kind==0:
		for j in [-1.,1.]:
			box(Vector3(j*.288,.085,.0),Vector3(.573,.05,.346),paint0,.024,Vector3(.0,.413*j,.482*j))
		ball(Vector3(.0,.126,.212),Vector3(.241,.255,.246),LAMP)
	elif kind==1:
		box(Vector3.ZERO,Vector3(.495,.341,.473),milk)
		for j in [-1.,1.]:
			box(Vector3(.165*j,.208,0.),Vector3(.416,.081,.584),paint0,.033,Vector3(.0,.0,-.581*j))
		box(Vector3(.0,-.061,.246),Vector3(.16,.198,.045),NUT)
	else:
		for k0 in 5:
			var a := PI*k0/2.5
			ball(Vector3(cos(a)*.234,sin(a)*.234,.0),Vector3(.299,.314,.271),paint0)
		ball(Vector3.BACK*.126,Vector3.ONE*.333,LAMP)

func stars(parent: Node3D,palette: Array,shape0: int) -> MultiMesh:
	var res := MultiMeshInstance3D.new()
	var mesh := MultiMesh.new()
	var block := BoxMesh.new()
	var color := StandardMaterial3D.new()
	color.vertex_color_use_as_albedo = true
	color.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	block.material = color
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.use_colors = true
	mesh.mesh = block
	mesh.instance_count = SPARKS
	mesh.custom_aabb = AABB(Vector3(-16.,-.5,-10.),Vector3(32.,24.,28.))
	res.multimesh = mesh
	res.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in SPARKS:
		mesh.set_instance_color(i,Color(palette[i%palette.size()]).lightened(.211 if shape0==0 else .122))
		mesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.001),Vector3.ZERO))
	parent.add_child(res)
	return mesh

static func falling(mesh: MultiMesh,t: float):
	for j in SPARKS:
		var phase := fposmod(t*.193+float(j)*.6642,1.)
		var a := j*4.217+t*.291
		var v := C.CENTER+Vector3(sin(a)*(2.46+.76*sin(t+j)),5.98*(1.-phase),cos(a)*2.862)
		var pose0 := Basis.from_euler(Vector3(t*2.+j,a,t*1.42))
		var m := Vector3(.069,.03,.121)*minf(1.,sin(phase*PI)*4.)
		mesh.set_instance_transform(j,Transform3D(pose0*Basis.from_scale(m),v))

static func bursting(mesh: MultiMesh,t: float,aspect: int):
	for i in 4:
		var k := fposmod(t*.34+i*.28,1.)
		var v := Vector3((i-1.5)*4.746,8.87+sin(i*3.721)*2.,4.272+cos(i*2.5)*2.)
		for j in 28:
			var r := TAU*j/28.+sin(i*17.43)
			var dir := Vector3(sin(r),cos(r),sin(r*2.67)*.5)
			var position0 := v+dir*(4.16+.331*aspect)*(1.-pow(1.-k,2.4))-Vector3.UP*3.4*k*k
			var size0 := Vector3(.098,.263,.087)*minf(1.,(1.-k)*1.91)
			var basis0 := Basis(Vector3.FORWARD,r)*Basis.from_scale(size0)
			mesh.set_instance_transform(i*28+j,Transform3D(basis0,position0))

static func animate(game,page: Dictionary,dist: float,t: float,bell: float):
	if t>=0.:
		bursting(page.sky,t,page.party)
		# Stream in one neighbour at a time. These are festival visitors,
		# independent of the residents who remain behind their counters.
		if page.crowd.size()<6 and dist<36.:
			page.crowd.append(Shop.actor(game.street(),page.root,1+page.crowd.size()*3,"축제 손님",Vector3.ZERO))
		for j in page.crowd.size():
			var a = page.crowd[j]
			a.visible = dist<45.
			if not a.visible: continue
			var angle: float = TAU*j/6.+t*(.263 if page.party==2 else .128)
			var beat = t*4.711-j
			var pos := C.CENTER+Vector3(3.462*cos(angle),.073,1.691*sin(angle)-3.021)
			if page.wish: pos.z -= .896
			if page.party==2:
				pos.y += .196*absf(sin(beat))
			elif page.party==1:
				pos.x += .79
			else:
				pos.x -= .718
			var entry0 := Vector3(float(j%2)*4.4-2.2,.063,14.317+.165*j)
			var motion := minf(smoothstep(.0,4.18,t),1.-smoothstep(101.,105.,t))
			a.position = entry0.lerp(pos,motion)
			a.rotation.y = -PI*.5-angle+.332*sin(beat*.5)
			a.walk = .667
			a.pose(t,dist,beat)
			a.body.rotation.z = .113*sin(beat)
			a.hands[0].rotation.x = -1.31+sin(beat)*.72
			a.hands[1].rotation.x = -1.82+cos(beat)*.453
	if bell>=0.:
		falling(page.petals,bell)
		for j in page.cranes.size():
			var k = j*PI+bell*.88
			var v := Vector3(1.448*cos(k),2.283+.519*sin(k),.796*sin(k))
			page.cranes[j].position = C.CENTER+v
			page.cranes[j].rotation.y = k
			page.cranes[j].rotation.z = .141*sin(k*4.)
