extends RefCounted
const G = preload("res://village/gear_target.gd")
const IRON := "435563"
const HONEY := "f9b840"
const WHITE := "faf3de"
const MINT := "279583"
const CORAL := "ee775a"
enum { NONE, CORD, CHAIN, HOIST, RAMP, LADDER, BALLOON, TAPE, MAGNET, SPANNER, CUT }
const PAINT := ["","e5b364","474f60","ed9328","","","f0d39b","eb9c55","db6254","",""]
const P := Vector3.UP

static func span(n: Node3D,a: Vector3,b: Vector3):
	var d := b-a
	n.visible = d.length_squared()>.00003
	if n.visible: n.transform = Transform3D(Basis(Quaternion(Vector3.BACK,d.normalized())).scaled_local(Vector3(1.,1.,d.length())),(a+b)*.5)

static func brace(g,parent: Node3D,a: Vector3,b: Vector3,col: String,w:=.068):
	var bar: Node3D = g.box(parent,Vector3.ZERO,Vector3(w,w,1.),col,w*.22)
	span(bar,a,b)

static func create(g,record: Array,parent: Node3D) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	parent.add_child(body)
	body.position = Vector3(record[3],record[4],record[5])*.01
	body.rotation.y = record[6]*.001
	var k: int = record[2]
	var parts: Node3D = g.group(body)
	if k==HOIST:
		body.set_meta("anchor_height",4.92)
		for side in [-1,1]:
			var x: float = side*1.81
			g.box(parts,Vector3(x,.174,0),Vector3(.291,.3,2.43),HONEY,.064)
			for z in [-1,1]:
				g.cylinder(parts,Vector3(x,.135,z),.159,.376,IRON).rotation.z = PI/2.
				brace(g,parts,Vector3(x,.35,z*1.03),Vector3(x,2.14,0),IRON,.122)
			g.box(parts,Vector3(x,2.81,0),Vector3(.222,5.28,.297),HONEY,.05)
			g.solid(body,Vector3(x,2.76,0),Vector3(.29,5.46,.35))
			for m in 4:
				g.box(parts,Vector3(x,.579+.255*m,0),Vector3(.23,.134,.307),IRON,.035)
		var top := Vector3(0,5.51,0)
		g.box(parts,top,Vector3(4.3,.341,.32),HONEY,.082)
		g.solid(body,top,Vector3(4.3,.341,.32))
		g.cylinder(parts,Vector3(0,5.13,0),.371,.19,IRON).rotation.x = PI/2.
		for z in [-.15,.15]:
			g.cylinder(parts,Vector3(0,5.13,z),.249,.164,CORAL).rotation.x = PI/2.
			g.cylinder(parts,Vector3(0,5.13,1.75*z),.069,.071,WHITE).rotation.x = PI/2.
		for j in 7:
			g.box(parts,Vector3((j-3)*.132,5.51,.18),Vector3(.078,.297,.051),IRON,.018).rotation.z = -.17
	else:
		var stairs := k==LADDER
		var h := 3.51 if stairs else 1.57
		var run := 5.4 if stairs else 6.16
		var w := 1.59 if stairs else 3.65
		var tilt := Basis(Vector3.RIGHT,-atan2(h,run))
		var slope := Vector3(0,h,run)
		var mid := slope*.5-tilt.y*.097
		var plate := Vector3(w,.194,slope.length()+.07)
		g.solid(body,mid,plate).basis = tilt
		if not stairs:
			g.box(parts,mid,plate,IRON,.045).basis = tilt
		var steps := 18 if stairs else 13
		for j in steps:
			var at := slope*((j+.51)/steps)
			var color := WHITE if j in [0,steps-1] else ("e5bd7f" if stairs else "74828a")
			g.box(parts,at-tilt.y*(.049 if stairs else -.017),Vector3(w,.101 if stairs else .03,.253 if stairs else .171),color,.023).basis = tilt
		for sign0 in [-1,1]:
			var a := Vector3(sign0*w*.51,0,0)
			brace(g,parts,a,slope+a,HONEY,.151)
			var leg := a+Vector3.BACK*(run-.14)
			brace(g,parts,leg,a+slope,IRON,.158)
			brace(g,parts,leg+P*.16,a+slope*.6-.1*P,MINT,.132)
			g.cylinder(parts,a+slope,.137,.21,IRON).rotation.z = PI/2.
			if stairs:
				brace(g,parts,a+P*.79,slope+a+P*.79,IRON,.083)
				for j in 5: brace(g,parts,a+slope*j*.25,a+slope*j*.25+P*.79,HONEY,.061)
			else:
				for j in 9: g.box(parts,a+slope*(j+.33)/9.,Vector3(.165,.165,.259),IRON,.03).basis = tilt
	g.batch_props(parts)
	g.detail_ranges(body)
	return body

static func line(g,parent: Node3D,kind: int) -> Node3D:
	var model: Node3D = g.group(parent)
	var w: float = .079 if kind==CHAIN else .046 if kind!=TAPE else .16
	for i in 10:
		var tint: String = "a2b3bb" if kind==CHAIN and i%2 else PAINT[kind]
		var mesh: Node3D = g.box(model,Vector3.ZERO,Vector3(w,w if kind!=TAPE else .04,1.),tint,.012)
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if kind==BALLOON:
		var balloons: Node3D = g.group(model)
		for i in 3:
			var pt := Vector3(.308*cos(i*2.08),.069+i*.213,.308*sin(i*2.08))
			g.ball(balloons,pt,Vector3(.723,.873,.723),[CORAL,HONEY,MINT][i])
			g.ball(balloons,pt+Vector3(-.114,.203,.259),Vector3(.09,.156,.092),WHITE)
			brace(g,balloons,Vector3.DOWN*.761,pt,[WHITE,MINT,HONEY][i],.017)
	elif kind==MAGNET:
		var handle: Node3D = g.group(model)
		g.box(handle,Vector3.ZERO,Vector3(.389,.102,.164),CORAL)
		for x in [-.13,.13]:
			g.box(handle,Vector3(x,-.119,0),Vector3(.127,.261,.164),CORAL)
			g.box(handle,Vector3(x,-.26,0),Vector3(.127,.094,.164),WHITE)
	return model

static func draw(node: Node3D,kind: int,a: Vector3,b: Vector3,guide: Vector3,length: float,time: float):
	var a0 := node.to_local(a)
	var b0 := node.to_local(b)
	var u := node.to_local(guide) if guide.is_finite() else a0.lerp(b0,.5)
	if kind==BALLOON:
		b0 = a0+Vector3(.13*cos(time*1.31),2.496+.074*sin(time*2.4),.16*sin(time*1.1))
		u = a0.lerp(b0,.5)
		node.get_child(10).position = b0
	elif kind==MAGNET:
		node.get_child(10).position = b0
	var first := a0.distance_to(u)
	var second := u.distance_to(b0)
	var drop := 0. if kind in [TAPE,MAGNET,BALLOON] else clampf((length-first-second)*.38,0.,1.61)
	var previous := a0
	for i in 10:
		var t := (i%5+1)*.2
		var end := a0.lerp(u,t) if i<5 else u.lerp(b0,t)
		end.y -= drop*(sin(t*PI) if guide.is_finite() else sin((i+1)*PI*.1))
		span(node.get_child(i),previous,end)
		previous = end
