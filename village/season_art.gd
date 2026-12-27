extends "res://village/stop_art.gd"
## Moving parts are never merged into static batches. The sign, stamp,
## invitation lights and activity all share one physical origin.
var loaded := {}
var quarter := -1

func clear():
	loaded.clear()
	quarter = -1

func stream(d):
	var viewer: Vector2 = d.here(d.game.my)
	if not viewer.is_finite(): viewer = Vector2.INF
	var ids := []
	for i in d.COUNT:
		var distance := viewer.distance_squared_to(d.places[i])
		if distance>126.*126.:
			if loaded.has(i):
				if is_instance_valid(d.stands[i]): d.stands[i].queue_free()
				d.stands[i] = null
				loaded.erase(i)
		elif distance<93.*93. and not loaded.has(i): ids.append([distance,i])
	if ids:
		ids.sort_custom(func(a,b): return a[0]<b[0])
		for n in mini(ids.size(),2): build(d,ids[n][1])
	var season: int = d.game.calendar.season()
	if quarter!=season or ids:
		quarter = season
		for i in loaded:
			loaded[i][1].visible = i<d.SOUTH and i/3==season

func build(d,i: int):
	var s = d.game.street()
	var root: Node3D = s.group(Vector3.ZERO,d.area)
	d.stands[i] = root
	root.name = "RoadTrip"+str(i)
	root.transform = d.anchor(i)
	var fixed := s.group(Vector3.ZERO,root) as Node3D
	var moving := s.group(Vector3.ZERO,root) as Node3D
	var flags := s.group(Vector3.ZERO,root) as Node3D
	var color: String = d.accents[i]
	var q := Vector3(5.68 if i>=d.SOUTH else 6.76,0,3.33 if i>=d.SOUTH else 5.66)
	s.post(fixed,q+Y*.906,.088,1.92,WOOD)
	s.box(fixed,q+Y*1.74,Vector3(3.16,.96,.212),MILK,.086)
	s.box(fixed,q+Y*1.74,Vector3(3.016,.828,.243),color,.084)
	var sign0 = s.sign_at(fixed,q+Vector3(0,1.731,.132),d.NAMES[i],INK,.007613)
	sign0.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sign0.visibility_range_end = 43.
	var stamp := s.group(q+Y*2.44,root) as Node3D
	s.orb(stamp,Vector3.ZERO,Vector3(.55,.55,.211),GOLD)
	plank(s,stamp,Vector3(-.13,.01,.13),Vector3(-.016,-.081,.13),.054,MILK)
	plank(s,stamp,Vector3(-.016,-.081,.13),Vector3(.137,.111,.13),.054,MILK)
	if i<d.SOUTH:
		for side in [-1.,1.]:
			s.post(fixed,Vector3(side*7.337,1.753,-6.81),.117,3.5,WOOD)
		for j in 21:
			var a := float(j-10)
			var h := 2.92+a*a*.005
			var pos := Vector3(a*.698,h,-6.81)
			s.box(fixed,pos,Vector3(.766,.061,.064),WOOD,.024).rotation.z = a*.014
			s.orb(flags,pos-Y*.322,Vector3(.411,.55,.411),A[j%6]).material_override = d.game.lens(A[j%6],1.2)
		booth(d,s,fixed,moving,i)
	else:
		drive(s,fixed,moving,i)
	d.game.batch_props(fixed)
	d.game.batch_props(flags)
	loaded[i] = [moving,flags,stamp]

func booth(d,s,n,m,i: int):
	match i:
		d.ICE:
			s.box(n,Y*.028,Vector3(8.342,.066,14.74),"bedfe8",.034)
			for k in 4:
				s.post(n,Vector3(0,.07+k*.019,-4.85),1.86-k*.447,.018,[SKY,SNOW,RED,SNOW][k])
			for side in [-1.,1.]:
				s.box(n,X*side*4.14+Y*.141,Vector3(.259,.306,14.81),TEAL,.097)
			s.box(n,Vector3(0,.072,6.),Vector3(7.98,.029,.16),SNOW)
			var stone := s.group(Vector3.ZERO,m) as Node3D
			s.post(stone,Y*.131,.434,.262,INK)
			s.post(stone,Y*.271,.345,.102,RED)
			s.box(stone,Y*.404,Vector3(.387,.124,.139),GOLD)
		d.BODY:
			s.post(n,Y*.031,5.596,.064,SNOW)
			var snow := s.group(Vector3.ZERO,m) as Node3D
			s.orb(snow,Y*.861,Vector3(2.17,1.967,2.17),SNOW)
			s.orb(snow,Y*2.26,Vector3.ONE*1.568,SNOW)
			for side in [-1.,1.]:
				plank(s,snow,Vector3(.749*side,1.1,0),Vector3(1.78*side,1.91,.22),.111,WOOD)
				s.orb(snow,Vector3(.246*side,2.41,.739),Vector3.ONE*.12,INK)
			s.post(snow,Y*1.69,.816,.23,RED)
			s.orb(snow,Vector3(0,2.217,.864),Vector3(.164,.164,.521),"e58c3c")
			s.post(snow,Y*3.082,.73,.156,INK)
			s.post(snow,Y*3.33,.557,.528,INK)
		d.TREE,d.BUNCH,d.FLOOD,d.MARKET:
			if i==d.TREE:
				s.post(n,Vector3(0,1.,-1.88),.326,2.31,WOOD)
				for j in 4:
					s.orb(n,Vector3(0,1.61+1.024*j,-1.88),Vector3(4.82-.872*j,2.223,4.82-.872*j),TEAL if j%2 else LEAF)
				for j in 32:
					var dist := 2.22-.044*j
					s.orb(n,Vector3(cos(j*1.723)*dist,1.45+j*.117,-1.88+sin(j*1.723)*dist),Vector3.ONE*.327,A[j%6])
				for k in 4:
					s.box(n,Vector3(0,5.87,-1.88),Vector3(.304,1.316,.257),GOLD).rotation.z = k*PI*.25
			elif i==d.FLOOD:
				s.box(n,Vector3(0,.859,-1.36),Vector3(12.64,1.723,.727),ROCK)
				for k in 6: s.box(n,Vector3((k-2.5)*1.83,.087,3.07),Vector3(1.63,.163,1.02),DECK)
			for j in 3:
				var c: String = [RED,TEAL,GOLD][j]
				var base: Vector3 = d.point(d.marker(i,j))
				var tag := s.group(base,m) as Node3D
				match i:
					d.TREE:
						s.box(n,base+Y*.344,Vector3(1.084,.724,.906),c,.054)
						s.box(n,base+Y*.352,Vector3(.211,.758,.935),MILK)
						s.orb(tag,Y*1.16,Vector3.ONE*.599,c).material_override = d.game.lens(c,1.696)
					d.BUNCH:
						s.post(n,base+Y*.12,.72,.239,"96b961")
						for k in 5:
							var tip := Vector3(.396*cos(k*2.39),.61+.11*cos(k),.396*sin(k*2.39))
							s.post(n,base+tip*.5+Vector3(tip.x*.5,.046,tip.z*.5),.033,tip.y,LEAF)
							for k0 in 5:
								s.orb(tag,tip+.112*Vector3(cos(1.26*k0),sin(1.26*k0),0),Vector3.ONE*.174,c)
							s.orb(tag,tip+Z*.084,Vector3.ONE*.123,GOLD)
					d.FLOOD:
						s.box(n,base+Vector3(0,1.26,-2.31),Vector3(2.29,2.59,.207),INK)
						s.box(tag,-Z*2.181,Vector3(2.038,2.073,.311),c)
						for k in 4: s.box(tag,Vector3(0,(k-1.5)*.47,-2.016),Vector3(2.114,.082,.073),MILK)
						s.post(n,base+Y*.417,.298,.778,WOOD)
						s.post(n,base+Y*.901,.41,.18,c)
					d.MARKET:
						kiosk(s,n,base.x,-1.632,c)
						s.orb(tag,Vector3(0,2.74,-.302),Vector3(.521,.763,.419),c).material_override = d.game.lens(c,1.37)
			if i==d.FLOOD: s.box(m,Vector3(0,.16,1.89),Vector3(12.69,.176,5.33),WATER)
		d.LUNCH:
			s.box(n,Y*.032,Vector3(4.439,.073,3.626),PINK,.181)
			for j in 8:
				s.box(n,Vector3(0,.073,(j-3.5)*.44),Vector3(4.32,.012,.074),MILK)
				s.box(n,Vector3((j-3.5)*.52,.084,0),Vector3(.086,.012,3.583),MILK)
			s.box(n,Vector3(0,.341,-.705),Vector3(1.23,.621,.923),DECK,.14)
			for j in 2:
				var plate := s.group(Vector3(1.086 if j else -1.086,.151,0),m) as Node3D
				s.post(plate,Vector3.ZERO,.44,.08,MILK)
				for k in 4: s.box(plate,Y*(.104+k*.069),Vector3(.526,.079,.451),[DECK,LEAF,RED,DECK][k])
		d.VOW:
			arch(s,n,2.51,-.57,PINK)
			s.box(n,Vector3(0,.025,.826),Vector3(3.46,.058,8.61),PINK,.07)
			for k in 13:
				for side in [-1.,1.]: s.orb(n,Vector3(side*1.86,.263,-3.+k*.63),Vector3.ONE*.446,MILK if k%2 else GOLD)
			for j in 2:
				var ring := s.group(Vector3(.3 if j else -.3,2.63,-.59+j*.14),m) as Node3D
				var gold := TorusMesh.new()
				gold.inner_radius = .507
				gold.outer_radius = .668
				gold.rings = 36
				gold.ring_segments = 12
				s.game.piece(ring,gold,Vector3.ZERO,GOLD).rotation.x = PI*.5
				s.orb(ring,Y*.633,Vector3(.271,.314,.197),SKY)
				s.game.batch_props(ring)
		d.VOLLEY:
			s.box(n,Vector3(0,.031,.837),Vector3(9.61,.067,12.31),"eac990")
			s.box(n,Vector3(0,2.,-4.88),Vector3(9.273,4.054,.239),TEAL)
			for j in 12: s.box(n,Vector3((j-5.5)*.739,2.,-4.714),Vector3(.668,3.86,.172),SKY if j%2 else WATER)
			for d0 in [-1.,1.]:
				s.box(n,Vector3(d0*4.55,.074,.82),Vector3(.163,.026,12.2),MILK)
			s.box(n,Vector3(.0,.078,2.76),Vector3(8.971,.026,.188),MILK)
			var b := s.group(Vector3.ZERO,m) as Node3D
			s.orb(b,Vector3.ZERO,Vector3.ONE*.521,MILK)
			s.post(b,Vector3.ZERO,.271,.15,RED)
		d.BUCKET:
			for d0 in [-1.,1.]:
				s.post(n,Vector3(.843*d0,1.52,-.812),.15,3.16,WOOD)
				s.post(n,Vector3(1.76*d0,.428,1.13),.291,.857,TEAL)
				s.post(n,Vector3(1.76*d0,.994,1.13),.353,.223,RED)
			var tub := s.group(Vector3(0,2.61,-.812),m) as Node3D
			s.post(tub,-Y*.21,.759,1.056,DECK)
			s.post(tub,Y*.312,.773,.079,INK)
			s.post(tub,Y*.362,.66,.038,WATER)
			s.box(m,Y*1.59,Vector3(.39,2.69,.49),SKY,.142)
		d.CHESTNUT:
			for k in 11:
				var a := TAU*k/11.
				s.orb(n,Vector3(cos(a),.277,sin(a)-.84),Vector3(.799,.692,.744),ROCK)
			for j in 4:
				s.box(n,Vector3(0,.231+j*.059,-.838),Vector3(1.54,.226,.222),WOOD,.091).rotation.y = .818*j
			var camp := Fire.new()
			camp.ignite(n,Vector3(0,.37,-.848),1.32,1.48,4.12)
			var pan := s.group(Vector3(0,1.34,-.81),m) as Node3D
			s.post(pan,Vector3.ZERO,.829,.141,INK)
			plank(s,pan,Z*.641,Z*1.954,.142,WOOD)
			for j in 8:
				s.orb(pan,Vector3(.516*sin(.79*j),.166,.514*cos(.79*j)),Vector3(.294,.23,.322),WOOD)
		d.FRUIT:
			for j in 3:
				var q := Vector3((j-1)*3.62,0,-3.168)
				s.post(n,q+Y*1.53,.326,3.11,WOOD)
				s.orb(n,q+Y*3.371,Vector3(4.71,3.348,4.19),LEAF)
				for k in 8: s.orb(n,q+Vector3(1.71*cos(2.32*k),2.451+.154*k,1.52+.402*sin(k*2.4)),Vector3.ONE*.462,RED)
			s.post(m,Y*.064,.849,.074,"bd7c43")
			s.orb(m,Y*4.46,Vector3.ONE*.64,RED)

func animate(d,dt: float):
	var t: float = d.active_at
	var stamps := int(d.game.life.state().get("travel",0))
	for i in loaded:
		var a: int = d.level[i]
		var m: Node3D = loaded[i][0]
		loaded[i][2].visible = stamps&(1<<i)!=0
		if i>=d.SOUTH:
			scenic_move(m,i,t,a==8)
			continue
		match i:
			d.ICE:
				m.get_child(0).position = d.point(d.stone,.081)
			d.BODY:
				var body := m.get_child(0)
				body.scale = Vector3.ONE*(.191+.809*d.snow)
				for j in body.get_child_count(): body.get_child(j).visible = j==0 or a==8
			d.TREE,d.BUNCH,d.MARKET,d.FLOOD:
				for j in 3:
					var yes: bool = a==8 or (a&(1<<j))!=0
					if i==d.FLOOD: m.get_child(j).position.y = 1.026 if yes else 2.17
					else: m.get_child(j).visible = not yes if i==d.BUNCH else yes
				if i==d.FLOOD:
					m.get_child(3).position.y = move_toward(m.get_child(3).position.y,-.101 if a==8 else .289-.087*d.count3(a),dt*.274)
			d.LUNCH,d.VOW:
				for j in 2: m.get_child(j).visible = (a==8 or a==j+1) if i==d.VOW else (a==1 or (a==8 and j==0))
			d.VOLLEY:
				m.get_child(0).position = d.ball if a==1 else Vector3(0,.332,3.27)
				if a==1: m.get_child(0).rotation.z = t*8.13
			d.BUCKET:
				m.get_child(0).rotation.x = 2.063 if a==8 else .594*d.water
				m.get_child(1).visible = a==8
				if a==8: m.get_child(1).scale.y = .921+.205*sin(t*23.4)
			d.CHESTNUT:
				m.visible = a>0
				if a: m.get_child(0).rotation.z = .165*sin(t*6.82)
			d.FRUIT:
				m.visible = a==1
				if a==1:
					m.get_child(0).position = d.point(d.apple,.065)
					m.get_child(1).position = d.point(d.apple,4.56-4.17*pow(1.-clampf(d.drop/2.24,0.,1.),2.))
