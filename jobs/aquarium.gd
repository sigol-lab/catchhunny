extends "res://jobs/route_job.gd"
## The water surface is a damped, driven oscillator in the tank's local frame.
## The server integrates fill, inertia and torque. Guests ease toward the same
## two signed 9-bit slopes without simulating a second spill.
const WATER = preload("res://jobs/tank.gdshader")
const COUNT := 10
const NEED := .55
const SPECIES := ["노을금붕어","초록복어","파랑나비"]
const COLOR := ["e06438","51aa67","4575b7"]
const BAY := [Vector3(-12,0,-.5),Vector3(12,0,-.5),Vector3(0,0,-41.1)]
var wave := PackedVector2Array()
var flow := PackedVector2Array()
var velocity := PackedVector3Array()
var draw_wave := PackedVector2Array()
var jars := []
var fish := []
var splash := PackedFloat32Array()
var gauges := []
var focus := -1
var shimmer := 0.

func set_for(n: int) -> int:
	return (n*7+3)%COUNT

func destination(n: int) -> Vector3:
	var k := set_for(n)
	return at((k%5-2)*6.12,-27.3-9.42*(k/5))

func source(n: int) -> Vector3:
	return at((n%5-2)*6.,23.+9.2*(n/5))

func setup():
	await foundation("e0d1aa","town")
	if discarded: return
	wave.resize(COUNT)
	draw_wave.resize(COUNT)
	flow.resize(COUNT)
	splash.resize(COUNT)
	velocity.resize(COUNT)
	game.field_art.pave(box(land,at(0,0,.013),Vector3(11.3,.024,41.6),"939a9d",0),game.field_art.TAR,"738080")
	placard(at(-5.4,40.),"해안 수족관 이사",SEA,4.2)
	for i in BAY.size():
		var p: Vector3 = BAY[i]
		pad(p,4.7,4.9,"83bbb4")
		var pump := p+at(-1.86,0)
		post(land,pump+Vector3.UP*.98,.197,1.96,IRON)
		post(land,pump+Vector3.UP*1.42,.247,.31,SEA)
		post(land,pump+at(.751,0,1.92),.111,1.59,IRON).rotation.z = PI*.5
		post(land,pump+at(1.45,0,1.77),.114,.41,SEA)
		sign_at(land,pump+Vector3.UP*2.53,"물 보충",SEA,.0063)
		for k in 3:
			orb(land,pump+at(1.45,0,1.37-.23*k),Vector3(.103,.192,.103),"55bee5")
	for sign0 in [-1,1]:
		var x: float = 16.*sign0
		for z in [-20,-8,7,18]:
			game.tree(at(x,z),land)
		for n in 3:
			var z := 12.-11.*n
			var extent := 11.4 if (n+(1 if sign0==1 else 0))%2 else 5.48
			var middle: float = sign0*(16.-extent*.5)
			block(at(middle,z,.41),Vector3(extent,.82,.76),"ed885a",.076)
			for k in int(extent/1.25):
				box(land,at(middle-extent*.5+.62+1.25*k,z,.53),Vector3(.71,.225,.784),OAT)
	for n in COUNT:
		if slice_until and await build_pause(): return
		var tint: String = COLOR[n%3]
		var label: String = "%02d  "%(set_for(n)+1)+SPECIES[n%3]
		var p := source(n)
		var size := Vector3(2.47,1.35,1.28) if n%3!=1 else Vector3(1.3,1.01,1.)
		var j := item(p,size,47. if n%3!=1 else 21.5,"","",RACK)
		sensitive[j] = true
		amount[j] = .79
		goods[j].center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
		goods[j].center_of_mass = Vector3(0,-.085,0)
		tank(j,size,label,tint)
		pad(p,3.91,2.92,"b2a18a")
		var goal := destination(n)
		var tag0 := slot_tag(goal,label,tint,4.13,3.38,1.92)
		for x in [-1,1]:
			post(tag0,at(1.91*x,-1.49,.68),.084,1.36,tint)
		pad(goal,4.1,3.36,"c7d6be",tint)
	for j in 2:
		var k := item(at(j*6.-3.,17.),Vector3(.59,.77,.51),6.7,"","물통",RACK)
		box(skin[k],Vector3.ZERO,dims[k],"71c5ca",.139)
		box(skin[k],Vector3.UP*.43,Vector3(.352,.17,.162),IRON)
		post(skin[k],at(-.196,0,.4),.072,.155,RED)
	placard(at(7.58,-41.),"산호관  ·  55% 이상",SKY,4.69)
	progress(0,COUNT)

func stock_material(index: int) -> int:
	return Flotation.GLASS if index<COUNT else Flotation.FOAM

func tank(n: int,size: Vector3,label: String,tint: String):
	var model = skin[n]
	var h := size*.5
	var inner := size-Vector3(.128,.21,.128)
	for side in [-1,1]:
		if side<0: box(model,Vector3(0,-h.y+.048,0),Vector3(size.x,.096,size.z),tint,.032)
		box(model,Vector3(0,h.y-.043,side*(h.z-.04)),Vector3(size.x,.086,.08),IRON,.025)
		box(model,Vector3(side*(h.x-.04),h.y-.043,0),Vector3(.08,.086,size.z),IRON,.025)
		for end0 in [-1,1]:
			box(model,Vector3((h.x-.043)*side,0,(h.z-.043)*end0),Vector3(.086,size.y,.086),IRON,.034)
		box(model,Vector3(h.x*side,.014,0),Vector3(.144,.13,.62),OAK,.044)
	# Open top between the rails. A single glass pass and a small shader
	# keep the surface continuous instead of stacking translucent particles.
	var glass := box(model,Vector3.ZERO,size-Vector3(.061,.141,.061),"aee5e4",.015)
	var mat: StandardMaterial3D = game.paint("aee5e4").duplicate()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color.a = .117
	mat.roughness = .106
	mat.render_priority = 2
	glass.material_override = mat
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mesh := BoxMesh.new()
	mesh.size = inner
	mesh.subdivide_width = 9
	mesh.subdivide_depth = 6
	var part := MeshInstance3D.new()
	part.mesh = mesh
	model.add_child(part)
	var water := ShaderMaterial.new()
	water.shader = WATER
	water.set_shader_parameter("extent",inner)
	water.set_shader_parameter("tint",Color("49acc66f"))
	part.material_override = water
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	jars.append(water)
	var swimmer := group(Vector3.ZERO,model)
	fish.append(swimmer)
	orb(swimmer,Vector3.ZERO,Vector3(.46,.268,.212),["fc7d42","a0ba42","5e85d7"][n%3])
	orb(swimmer,at(-.246,0,.03),Vector3(.189,.207,.08),"ffbd42").rotation.z = -.55
	orb(swimmer,at(-.217,0,-.08),Vector3(.153,.172,.077),"f19952").rotation.z = .44
	orb(swimmer,at(-.026,0,.113),Vector3(.13,.1,.06),OAT)
	for z in [-1,1]:
		orb(swimmer,at(.127,z*.095,.041),Vector3.ONE*.046,INK)
	for j in 6:
		var a := j*2.7+n
		var pt := at(cos(a)*(h.x-.221),sin(a)*(h.z-.23),-h.y+.156)
		orb(model,pt,Vector3(.25,.15,.145),"e4cfa3" if j%2 else "cfab7c")
		if j%2: orb(model,pt+Vector3.UP*.136,Vector3(.082,.331,.09),"68ac7b").rotation.z = sin(a)*.55
	var tag0 := sign_at(model,Vector3.UP*(h.y+.192),label,tint,.0056)
	tag0.visibility_range_end = 18.
	gauges.append(tag0)

func adjust_water(j: int,dt: float):
	var b := goods[j]
	var v := b.linear_velocity
	if state[j] in [CARGO,HOOK] and owner_id[j]>=0:
		var r := rigs[owner_id[j]]
		v = -r.basis.z*r.speed
	var accel := b.basis.transposed()*((v-velocity[j])/maxf(.002,dt)).limit_length(24.)
	velocity[j] = v
	var weight := b.basis.transposed()*Vector3.UP
	var inertial := Vector2(-accel.x,-accel.z)*.045
	var desired := Vector2(-weight.x,-weight.z)*1.77+inertial
	flow[j] = (flow[j]+(desired.limit_length(1.8)-wave[j])*dt*27.)*exp(-3.02*dt)
	wave[j] = (wave[j]+flow[j]*dt).limit_length(1.9)
	var crest := amount[j]+(absf(wave[j].x)+absf(wave[j].y))*.51
	var flood := maxf(0.,crest-.994)+maxf(.0,.41-b.basis.y.y)
	var refill := false
	for tap in BAY:
		if distance(b.position,tap)<2.85 and b.position.y<3.: refill = true
	for k in range(COUNT,goods.size()):
		if b.position.distance_to(goods[k].position)<2.61: refill = true
	if flood>.039:
		amount[j] = maxf(.195,amount[j]-dt*minf(.57,flood*.37))
		splash[j] = .42
	elif refill:
		amount[j] = minf(.81,amount[j]+dt*.26)
	splash[j] = maxf(0.,splash[j]-dt)
	if state[j]==LOOSE and not b.freeze:
		var offset := Vector3(wave[j].x*.102,-.12,wave[j].y*.076)
		if b.center_of_mass.distance_squared_to(offset)>.000041: b.center_of_mass = offset
		var mass0 := (28.2 if j%3!=1 else 12.1)+amount[j]*(23.86 if j%3!=1 else 11.9)
		if absf(b.mass-mass0)>.18: b.mass = mass0

func drop(pn: int,j: int) -> bool:
	if j<COUNT and inside(j,1.96): return false
	return super.drop(pn,j)

func step(dt: float):
	for j in COUNT:
		if state[j] in [FIXED,RACK]: continue
		adjust_water(j,dt)
		if resting(j,dt,rest_zone(j,1.77) and amount[j]>=NEED,.42):
			fix(j)
			wave[j] = Vector2.ZERO
			flow[j] = Vector2.ZERO
	progress(count_fixed(),COUNT)

func tally(pn: int) -> String:
	var j: int = hand[pn]
	var line := "산호관   %d / %d"%[completed,COUNT]
	if j>=0 and j<COUNT:
		line += "   ·   수위 %d%%  "%roundi(amount[j]*100.)+("물 보충" if amount[j]<NEED else "물결 주의" if splash[j]>0. else SPECIES[j%3])
	return line

func refresh():
	var settled := count_fixed()
	if marked_done!=settled:
		marked_done = settled
		for j in COUNT:
			tags[j].visible = state[j]!=FIXED
			gauges[j].visible = state[j]!=FIXED
	var now: float = game.elapsed
	if absf(shimmer-now)<.032: return
	var dt := minf(.08,absf(shimmer-now))
	shimmer = now
	var eye := here(game.my)
	for j in COUNT:
		if eye.distance_squared_to(goods[j].position)>1120.: continue
		var volume := clampf(amount[j],.19,.85)
		var w := wave[j]
		draw_wave[j] = draw_wave[j].lerp(w,1.-exp(-dt*12.))
		var swimmer: Node3D = fish[j]
		swimmer.position = Vector3(sin(now*1.31+j)*dims[j].x*.221,(volume-.84)*.47+sin(now*3.+j)*.052,.2*cos(now*1.12+j))
		swimmer.rotation.y = cos(now*1.31+j)*1.38+1.57
		jars[j].set_shader_parameter("slope",draw_wave[j])
		jars[j].set_shader_parameter("fill",volume)
		if state[j]!=FIXED:
			gauges[j].text = "%02d  %s  ·  %d%%"%[set_for(j)+1,SPECIES[j%3],roundi(volume*100.)]
			gauges[j].modulate = Color("ffb488" if volume<NEED else "fff9df")

func pack_extra(f: PackedFloat32Array):
	for i in COUNT:
		f.append((roundi(wave[i].x*120.)+256)|((roundi(wave[i].y*120.)+256)<<9)|(int(splash[i]>0.)<<18))

func restore_extra(f: PackedFloat32Array,k: int):
	for i in COUNT:
		var raw := int(f[k+i])
		wave[i] = Vector2((raw&511)-256,((raw>>9)&511)-256)/120.
		splash[i] = .31 if raw&(1<<18) else 0.
		amount[i] = clampf(amount[i],.195,.81)
	progress(count_fixed(),COUNT)
