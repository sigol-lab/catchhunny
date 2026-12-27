extends RefCounted
## Slender ribbons, rocks, mist and moving ornaments are only streamed
## near the viewer. The road-side clearances are always simulated.
const MILK := "fff1cf"
const PINK := "ef9a99"
const RED := "dc544f"
const SKY := "97d1e3"
const TEAL := "2a8c81"
const GOLD := "ffba47"
const WOOD := "9d6041"
const DECK := "e6b679"
const INK := "395069"
const WATER := "60c0c7"
const ROCK := "777b82"
const LEAF := "589964"
const SNOW := "f1f8fb"
const A := ["fba790","faaf64","f1dd8a","6cdab5","73b9ec","a89ef5"]
const Soil = preload("res://village/field_art.gd")
const Fire = preload("res://jobs/firelight.gd")
const Y := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK

func plank(s,n,a: Vector3,b: Vector3,w: float,c: String):
	var line = s.box(n,(a+b)*.5,Vector3(w,w,maxf(.001,a.distance_to(b))),c,w*.19)
	line.quaternion = Quaternion(Z,(b-a).normalized())
	return line

func canopy(s,n,center: Vector3,w: float,color: String):
	for d in [-1.,1.]:
		s.post(n,center+Vector3(d*w*.444,1.37,0.),.09,2.76,WOOD)
		s.box(n,center+Vector3(0,2.81,d*.684),Vector3(w,.18,1.58),color,.084).rotation.x = d*.455
	for j in 8:
		var tone := MILK if j%2 else color
		var pos := center+Vector3(w*(float(j)-3.5)/8.,2.39,1.389)
		s.box(n,pos,Vector3(w*.125,.411,.161),tone,.073)
		s.orb(n,pos-Y*.154,Vector3(w*.125,.217,.16),tone)

func kiosk(s,n,x: float,z: float,c: String):
	var q := Vector3(x,0.,z)
	canopy(s,n,q,3.891,c)
	s.box(n,q+Y*.47,Vector3(3.47,.944,1.561),WOOD,.095)
	s.box(n,q+Y*.951,Vector3(3.75,.185,1.728),DECK,.072)
	for j in 7:
		s.box(n,q+Vector3((j-3)*.473,.493,.781),Vector3(.392,.7,.069),c)
	for j in 8:
		s.orb(n,q+Vector3((j-3.5)*.36,1.161,.393),Vector3(.312,.211,.312),MILK if j%3 else GOLD)

func arch(s,n,w: float,z: float,color: String):
	for d in [-1.,1.]:
		s.post(n,Vector3(d*w,1.37,z),.136,2.765,DECK)
		s.post(n,Vector3(d*w,.34,z),.245,.683,color)
	for j in 19:
		var q := Vector3(w*cos(PI*j/18.),2.65+w*.565*sin(PI*j/18.),z)
		s.orb(n,q,Vector3(.594,.451,.45),color if j%2 else MILK)

func obstacles(g,b,i: int):
	match i:
		0:
			for d in [-1.,1.]: g.solid(b,Vector3(d*4.143,.136,0),Vector3(.226,.292,14.76))
		2: g.solid(b,Vector3(0,1.2,-1.88),Vector3(1.69,2.6,1.69))
		5:
			for d in [-1.,1.]: g.solid(b,Vector3(d*2.51,1.37,-.57),Vector3(.3,2.77,.3))
		6: g.solid(b,Vector3(0,.845,-1.36),Vector3(12.53,1.694,.688))
		7: g.solid(b,Vector3(0,1.99,-4.88),Vector3(9.29,4.08,.23))
		8,9: g.solid(b,Vector3(0,.52,-.85),Vector3(1.61,1.1,1.45))
		10:
			for j in 3: g.solid(b,Vector3(4.36*(j-1),.57,-1.63),Vector3(3.6,1.14,1.6))
		11:
			for j in 3: g.solid(b,Vector3((j-1)*3.62,1.48,-3.168),Vector3(.61,3.19,.61))
		12: g.solid(b,Vector3(0,2.64,-3.43),Vector3(11.28,6.234,3.48))
		13,20:
			var w := 3.64 if i==13 else 3.16
			for d in [-1.,1.]:
				g.solid(b,Vector3(d*w,1.56,-1.48),Vector3(.46 if i==13 else 1.59,3.134,7.31))
			g.solid(b,Vector3(0,1.56,-4.61),Vector3(7.26,3.156,.603))
			g.solid(b,Vector3(0,4.23,-1.43),Vector3(7.86,.641,7.72))
			if i==13: g.solid(b,Vector3(0,.82,-3.7),Vector3(2.24,1.64,.98))
		14: g.solid(b,Vector3(0,.57,-1.61),Vector3(3.61,1.13,1.611))
		15,19:
			for d in [-1.,1.]: g.solid(b,Vector3(d*2.42,1.68,-.45),Vector3(.331,3.38,.341))
		16: g.solid(b,Vector3(0,.691,-.24),Vector3(.71,1.395,.664))
		17:
			for j in 9:
				var a := .54+j*.254
				g.solid(b,Vector3(cos(a)*3.29,.46,-sin(a)*3.29),Vector3(1.41,.96,1.43))
		18: g.solid(b,Vector3(0,2.27,-2.33),Vector3(5.44,4.62,1.97))

func steam(s,n,center: Vector3,foam: bool):
	var mist := CPUParticles3D.new()
	n.add_child(mist)
	mist.position = center
	mist.amount = 29 if foam else 15
	mist.lifetime = 1.19 if foam else 2.01
	mist.preprocess = mist.lifetime
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	mist.emission_box_extents = Vector3(1.71,.16,.81) if foam else Vector3(1.57,.07,.61)
	mist.direction = Y
	mist.spread = 35
	mist.gravity = Vector3(0,-5.35,.407) if foam else Vector3(.168,.317,-.12)
	mist.initial_velocity_min = 1.61 if foam else .71
	mist.initial_velocity_max = 3.65 if foam else 1.51
	mist.scale_amount_min = .45
	mist.scale_amount_max = 1.12
	var cloud := SphereMesh.new()
	cloud.radial_segments = 7
	cloud.rings = 4
	cloud.radius = .253 if foam else .438
	cloud.height = .331
	var mat = s.game.paint(SNOW).duplicate()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1,1,1,.64 if foam else .237)
	cloud.material = mat
	mist.mesh = cloud
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mist.emitting = true
	return mist

func drive(s,n,m,i: int):
	match i:
		12:
			for j in 8:
				var h := 6.21+1.41*cos(j*1.61)
				var rock := Vector3((j-3.5)*1.351,h*.429,-4.01+.617*sin(j*2.))
				s.box(n,rock,Vector3(2.27,h,3.34),ROCK if j%3 else "918782",.85).rotation.z = sin(j)*.143
				s.orb(n,rock+Y*(h*.49),Vector3(2.68,.913,3.083),LEAF)
			var basin = s.orb(n,Vector3(0,.025,-1.15),Vector3(10.43,.203,4.27),WATER)
			basin.material_override = Soil.ground(Soil.LAGOON,WATER)
			s.box(n,Vector3(0,5.76,-3.189),Vector3(4.72,2.851,2.94),ROCK,.713)
			s.orb(n,Vector3(0,7.032,-3.098),Vector3(4.97,.703,2.95),LEAF)
			var fall = s.box(n,Vector3(0,3.51,-1.61),Vector3(3.98,7.19,1.149),SKY,.412)
			fall.rotation.x = -.082
			var veil := ShaderMaterial.new()
			veil.shader = preload("res://village/cascade.gdshader")
			veil.set_shader_parameter("grain",Soil.Surfaces.noise_texture())
			fall.material_override = veil
			var drops: Node3D = s.group(Vector3(0,0,-.842),m)
			for j in 15:
				s.orb(drops,Vector3((j%5-2)*.618,.5,.16*sin(j)),Vector3(.415,.31,.492),SNOW)
			var arc: Node3D = s.group(Vector3.ZERO,m)
			for j in A.size():
				for k in 18:
					var a := PI*k/18.
					var radius := 5.62-j*.193
					plank(s,arc,Vector3(cos(a)*radius,sin(a)*radius,-.54),
						Vector3(cos(a+PI/18.)*radius,sin(a+PI/18.)*radius,-.54),.212,A[j])
			s.game.batch_props(arc)
			steam(s,n,Vector3(0,.27,-1.18),true)
		13:
			var floor0 = s.box(n,Vector3(0,.013,-.673),Vector3(7.8,.087,8.847),WOOD)
			floor0.material_override = Soil.ground(Soil.BOARDS,"996143")
			s.box(n,Vector3(0,.067,-1.103),Vector3(4.532,.028,3.07),TEAL)
			for j in [-1.,1.]:
				s.box(n,Vector3(0,.086,-1.103+j*1.328),Vector3(4.47,.012,.091),MILK)
				s.box(n,Vector3(j*2.69,1.34,-4.403),Vector3(1.253,1.517,.149),SKY)
				s.box(n,Vector3(j*2.69,1.34,-4.308),Vector3(.09,1.517,.085),DECK)
				s.box(n,Vector3(j*2.69,1.34,-4.308),Vector3(1.253,.09,.085),DECK)
			for d in [-1.,1.]:
				for j in 11:
					var q := Vector3(d*3.64,.161+.31*j,-1.48)
					s.post(n,q,.195,7.56,WOOD if j%2 else DECK).rotation.x = PI*.5
				s.box(n,Vector3(d*2.04,4.26,-1.54),Vector3(4.881,.35,8.113),TEAL,.125).rotation.z = -d*.421
			s.box(n,Vector3(0,1.71,-4.64),Vector3(7.34,3.46,.371),WOOD)
			s.box(n,Vector3(0,.764,-3.75),Vector3(2.36,1.566,1.05),ROCK,.175)
			s.post(n,Vector3(0,3.97,-3.75),.292,4.864,INK)
			s.box(n,Vector3(0,.638,-3.18),Vector3(1.88,1.06,.14),INK)
			var fire := Fire.new()
			fire.ignite(m,Vector3(0,.201,-2.967),1.63,1.161,7.336,true)
			fire.illuminate(4.98,1.006)
			for j in 3: s.box(n,Vector3(0,3.467+j*.341,-4.573),Vector3(6.65-j*1.51,.396,.313),DECK)
		14:
			kiosk(s,n,0.,-1.61,TEAL)
			var tray: Node3D = s.group(Vector3(0.,1.117,-1.38),m)
			for d in [-1.,1.]:
				s.post(tray,X*d*.32,.174,.351,MILK)
				s.post(tray,X*d*.32+Y*.19,.156,.028,WOOD)
		15,19:
			arch(s,n,2.42,-.45,GOLD if i==19 else SKY)
			var notes: Node3D = s.group(Vector3(0,3.42,-.45),m)
			if i==15:
				for j in 11:
					var b := X*(j-5)*.308
					s.post(notes,b-Y*.53,.018,1.12,INK)
					s.post(notes,b-Y*.98,.093,.69+.27*sin(j),A[j%6])
			else:
				s.post(notes,-Y*.442,.58,.859,GOLD)
				s.post(notes,-Y*.869,.728,.159,DECK)
				s.orb(notes,-Y,Vector3.ONE*.336,WOOD)
		16:
			for j in 3: plank(s,n,Vector3(0,1.39,-.24),Vector3(.66*cos(TAU*j/3.),0,.66*sin(TAU*j/3.)-.24),.106,WOOD)
			var tube: Node3D = s.group(Vector3(0,1.46,-.24),m)
			s.post(tube,Vector3.ZERO,.181,1.96,TEAL).rotation.x = PI*.5+.24
			s.post(tube,Vector3(0,.204,-.88),.282,.534,INK).rotation.x = PI*.5+.24
			s.post(tube,Vector3(0,-.215,.93),.109,.387,GOLD).rotation.x = PI*.5+.24
			var islet: Node3D = s.group(Vector3(0,1.2,-5.),m)
			s.orb(islet,Vector3.ZERO,Vector3(2.91,.713,1.92),DECK)
			s.orb(islet,Vector3(0,.25,0),Vector3(2.43,.447,1.8),LEAF)
			s.post(islet,Vector3(-.56,1.05,0),.257,1.38,MILK)
			s.post(islet,Vector3(-.56,1.68,0),.322,.22,RED)
			s.post(islet,Vector3(-.56,1.468,0),.284,.238,GOLD)
			for j in 3: s.orb(islet,Vector3(.57+.24*sin(j*4.),.56,.31*cos(j*4.)),Vector3(.473,.677,.433),TEAL)
		17:
			for j in 21:
				var a := TAU*j/21.
				var h := .34 if j>=10 else .97
				s.orb(n,Vector3(cos(a)*3.29,.17*h,-sin(a)*3.29),Vector3(1.41,h*1.42,1.4),ROCK if j%2 else "978678")
			s.post(n,Y*.11,3.22,.219,WATER)
			var spring = s.post(n,Y*.225,2.91,.02,"99dce1")
			spring.material_override = Soil.ground(Soil.LAGOON,"70c4bd")
			for j in 10:
				var q := Vector3(-3.41+j*.751,.912,-4.293)
				s.box(n,q,Vector3(.731,1.89,.115),WOOD if j%2 else DECK)
			for j in 2:
				var base := Vector3(-3.69,.036,1.73+j*.584)
				s.post(n,base+Y*.196,.277,.394,DECK)
				for h in 2: s.post(n,base+Y*(.117+h*.196),.292,.058,WOOD)
			s.post(n,Vector3(-2.69,1.246,-2.17),.126,2.49,WOOD)
			s.post(n,Vector3(-2.547,2.38,-1.906),.121,1.433,DECK).rotation.x = -1.27
			steam(s,m,Vector3(0,.27,-.78),false)
		18:
			var center := Vector3(0,2.29,-2.1)
			var rotor: Node3D = s.group(center,m)
			for j in 16:
				var r := TAU*j/16.
				var ray := Vector3(cos(r),sin(r),0)
				plank(s,rotor,Vector3.ZERO,ray*2.111,.12,DECK)
				s.box(rotor,ray*2.123,Vector3(.256,.62,1.26),WOOD).rotation.z = r
			s.post(n,center,.327,2.61,INK).rotation.x = PI*.5
			s.post(n,Vector3(0,1.146,-1.18),.193,2.46,WOOD)
			s.box(n,Vector3(0,.066,-2.16),Vector3(8.63,.132,2.74),SKY)
		20:
			var floor0 = s.box(n,Vector3(0,.013,-1.46),Vector3(7.36,.081,7.865),ROCK)
			floor0.material_override = Soil.ground(Soil.SLAB,"50556b")
			for k in 7:
				var z := .99-1.12*k
				for d in [-1.,1.]:
					s.orb(n,Vector3(3.41*d,1.52,z),Vector3(2.65,5.71,2.513),INK if k%2 else ROCK)
				s.orb(n,Vector3(0,4.86,z),Vector3(7.28,2.33,2.78),INK)
			s.box(n,Vector3(0,1.79,-4.77),Vector3(7.31,4.6,1.23),INK,.512)
			var gems: Node3D = s.group(Vector3.ZERO,m)
			for j in 28:
				var loc := Vector3(2.08*(-1. if j%2 else 1.),.4+.56*(j%7),1.562-j*.181)
				var crystal = s.post(gems,loc,.173,.76,A[j%6])
				var stone := CylinderMesh.new()
				stone.radial_segments = 6
				stone.rings = 1
				stone.top_radius = .031
				stone.bottom_radius = .204
				stone.height = .934
				crystal.mesh = stone
				crystal.material_override = s.game.lens(A[j%6],.435)
				crystal.rotation = Vector3(.52*sin(j),.52,sin(j*2.58))

func scenic_move(m,i: int,t: float,active: bool):
	var item = m.get_child(0)
	match i:
		12:
			for j in item.get_child_count():
				item.get_child(j).position.y = .124+(.45 if active else .25)*absf(sin(t*3.45+2.143*j))
			m.get_child(1).visible = active
		13:
			item.flow(1. if active else 0.,false,t)
		14:
			item.visible = active
			if active: item.position.y = 1.47+sin(t*2.3)*.044
		15,19: item.rotation.z = (.44 if active else .036)*sin(t*3.533)
		16:
			item.rotation.y = .41*sin(t*1.132) if active else 0.
			m.get_child(1).visible = active
			if active: m.get_child(1).rotation.y = t*.83
		17: item.emitting = active
		18: item.rotation.z = t*(.89 if active else .021)
		20:
			item.visible = active
			if active: item.scale.y = .91+.073*sin(t*2.61)
