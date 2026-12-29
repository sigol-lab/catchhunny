extends "res://jobs/field.gd"
## The spotter in the cage selects the appropriate lens. The driver can
## adjust the arm throughout the repair. Each socket latches independently.
var SPANS := 8
const EACH := 6
var COUNT := SPANS*EACH*2
const AMBER := "ffc441"
const LENSES := [AMBER,"61ddff","fe8397"]
const TITLES := ["노랑","하늘","분홍"]
var lanterns := []
var rings := []
var bulbs := []
var lights := []
var hues := []
var fixes := PackedFloat32Array()
var focus := [-1,-1]
var flash := [0.0,0.0]
var lit := [0,0]
var beams := []
var arch := []
var indicators := []
var prev_sky := []
var frames := []

func curb(lane: int,i: int) -> Vector3:
	return at(-7.86 if lane==0 else 7.86,45.951-14.0*i)

func station(i: int) -> int:
	return i/(EACH*SPANS)

func lens(i: int) -> int:
	return (i/3+2*i+i/6+(1 if i%5==1 else 0))%3

func mount(where: Vector3,index: int):
	var rod := group(where)
	lanterns.append(rod)
	var hue: String = LENSES[lens(index)]
	var size := 0.587 if station(index)==0 else 0.503
	bulbs.append(orb(rod,Vector3.ZERO,Vector3.ONE*size,INK))
	post(rod,Vector3.UP*size*0.473,size*0.322,0.203,IRON)
	var cage := group(Vector3.ZERO,rod)
	rings.append(cage)
	for j in 3+lens(index):
		var a := TAU*j/(3.0+lens(index))
		var p := at(0.491*cos(a),0,0.491*sin(a))
		if station(index):
			p = at(0,p.x,p.y)
		orb(cage,p,Vector3.ONE*0.242,hue).material_override = hues[lens(index)]
	post(rod,Vector3.DOWN*0.339,0.135,0.164,hue)
	orb(rod,Vector3.DOWN*0.534,Vector3(0.122,0.292,0.122),hue)
	post(rod,Vector3.UP*0.456,0.045,0.324,INK)

# Six suspended sockets on an arched string or a double row of three windows.
func span(lane: int,k: int):
	var base := curb(lane,k)
	var frame := group()
	frames.append(frame)
	pad(base,3.763,6.922 if lane==0 else 4.691,"605b78","cab583")
	for v in [0,1]:
		box(land,base+at((v-0.5)*4.352,0,0.033),Vector3(0.295,0.051,1.849),OAT)
	if lane==0:
		for side in [-1,1]:
			var end := base+at(side*6.016,7.843)
			post(frame,end+Vector3.UP*4.82,0.215,9.65,PLANK)
			post(frame,end+Vector3.UP*1.17,0.268,2.34,IRON)
			orb(frame,end+Vector3.UP*9.829,Vector3.ONE*0.73,GOLD)
			game.solid(ground,end+Vector3.UP*4.86,Vector3(0.433,9.73,0.433))
	else:
		var cases := base+at(2.53,1.316)
		for side in [-1,1]:
			var end := cases+at(0,side*2.144)
			post(frame,end+Vector3.UP*4.331,0.158,8.645,IRON)
			orb(frame,end+Vector3.UP*8.713,Vector3.ONE*0.463,AMBER)
			game.solid(ground,end+Vector3.UP*4.333,Vector3(0.334,8.69,0.334))
		for j in 3:
			box(frame,cases+at(0,0,3.905+j*2.285),Vector3(0.33,0.225,4.627),PLANK)
	var last := base+at(-6.016,7.843,9.53)
	var mean := Vector3.ZERO
	for j in EACH:
		var p := base
		if lane==0:
			var x := (j-2.5)*1.664
			var y := 5.965+2.18*pow(absf(x)/4.16,2)+0.669*sin(0.72*k+j*0.572)
			p += at(x,7.799+0.235*cos(k+j*1.4),y)
			stretch(cord(frame,INK,0.081),last,p+Vector3.UP*0.569)
			last = p+Vector3.UP*0.569
		else:
			p += at(1.927,0.195+2.372*(j%2),3.181+2.306*(j/2)+0.117*cos(k+j*2.8))
			box(frame,p+at(0.323,0,0.619),Vector3(0.668,0.142,0.158),IRON)
		mount(p,lanterns.size())
		mean += p/EACH
	if lane==0:
		stretch(cord(frame,INK,0.081),last,base+at(6.016,7.843,9.53))
	# Only the closest spans have live point lights, all lanterns glow.
	var point := OmniLight3D.new()
	add_child(point)
	point.position = mean-Vector3.UP*1.475
	point.omni_range = 9.52
	point.light_color = Color("ffd2a2")
	point.light_energy = 0.0
	# Street previews and guests defer the first refresh. An unlit bulb
	# should never schedule a point-light pass on the road and buildings.
	point.hide()
	lights.append(point)
	arch.append(orb(self,base+at(-2.863,3.433,1.218),Vector3.ONE*0.417,RED))
	post(land,base+at(-2.863,3.433,0.547),0.084,1.093,PLANK)
	pins.append([base,("별" if not lane else "창")+str(k+1),GOLD if not lane else SKY])

func sightline(cam,dt: float):
	super.sightline(cam,dt)
	var r := vehicle(game.my)
	var active := -1
	if r and r.operating:
		var best := INF
		for k in SPANS:
			var dist := distance(curb(r.machine_id,k),r.position)
			if dist<best:
				active = r.machine_id*SPANS+k
				best = dist
	for index in frames.size():
		var visible_frame := active<0 or active==index or distance(cam.position-global_position,lights[index].position)>8.25
		frames[index].visible = visible_frame
		for i in range(index*EACH,index*EACH+EACH):
			lanterns[i].visible = visible_frame

func dusk(val: bool):
	if not game.day_env:
		return
	if val:
		prev_sky = [game.day_sun.light_energy,game.day_sun.light_color,game.day_env.ambient_light_energy,game.day_env.ambient_light_color,game.day_env.fog_light_color,game.daylight.sky_top_color,game.daylight.sky_horizon_color]
		game.day_sun.light_energy = 0.117
		game.day_sun.light_color = Color("e8d6ff")
		game.day_env.ambient_light_energy = 0.343
		game.day_env.ambient_light_color = Color("cfd8ff")
		game.day_env.fog_light_color = Color("a67c9f")
		game.daylight.sky_top_color = Color("273459")
		game.daylight.sky_horizon_color = Color("df8e88")
	elif not prev_sky.is_empty():
		game.day_sun.light_energy = prev_sky[0]
		game.day_sun.light_color = prev_sky[1]
		game.day_env.ambient_light_energy = prev_sky[2]
		game.day_env.ambient_light_color = prev_sky[3]
		game.day_env.fog_light_color = prev_sky[4]
		game.daylight.sky_top_color = prev_sky[5]
		game.daylight.sky_horizon_color = prev_sky[6]

func leave():
	dusk(false)
	super.leave()

func setup():
	if game.light_order:
		SPANS = 4
		COUNT = SPANS*EACH*2
	await build_land(24,61,"a18781","town")
	if discarded: return
	dusk(true)
	controls = "E 탑승    Q 장치    동승자 G 유리색·좌클릭 수리    N 지도"
	for i in LENSES.size():
		var light: StandardMaterial3D = game.paint(LENSES[i]).duplicate()
		light.emission_enabled = true
		light.emission = Color(LENSES[i])
		light.emission_energy_multiplier = 1.35
		hues.append(light)
	for lane in 2:
		if slice_until and await build_pause(): return
		var p := curb(lane,0 if lane==0 else SPANS-1)
		game.field_art.pave(box(land,at(p.x,0,0.002),Vector3(9.221,0.016,121.32),"645e67",0),game.field_art.TAR,"615f67")
		if slice_until and await stage_model(Rig.LADDER if lane==0 else Rig.SKYLIFT): return
		var r := spawn(Rig.LADDER if lane==0 else Rig.SKYLIFT,p)
		indicators.append(orb(r.bucket,at(0.662,0.263,1.284),Vector3.ONE*0.245,AMBER))
		beams.append(cord(self,OAT,0.072))
		for i in SPANS:
			if slice_until and await build_pause(): return
			span(lane,i)
			if slice_until and await build_pause(): return
			var where := curb(lane,i)+at(-11.462 if not lane else 10.517,2)
			shack(where,PI*0.5*(1 if lane==0 else -1),"c19b77",PALETTE[(i+lane)%6])
			game.tree(where+at(2.46,4.38),land)
		marker(p+at(-3.33,6.642),"달빛 마루" if lane==0 else "반딧불 길",SEA)
	for i in range(-11,12):
		if slice_until and await build_pause(): return
		var point := at(0,i*4.87)
		box(land,point+Vector3.UP*0.428,Vector3(1.744,0.836,3.48),"784c48",0.23)
		for k in [-1,1]:
			game.field_art.stamp(land,"garden","hydrangea" if i%3 else "azalea",Scenery.pose(point+at(0,.848*k,.8),PI*.5),79.)
		game.solid(ground,point+Vector3.UP*0.58,Vector3(1.721,1.16,3.38))
	fixes.resize(COUNT)
	pair_start(at(-7.86,51.15),1.082)
	progress(0,COUNT)

func vehicle_action(r: Rig,pn: int,key: String) -> bool:
	if key=="punch":
		if r.rider==pn and r.operating:
			tool[pn] = (tool[pn]+1)%3
			latch(pn)
		return true
	return false

func nearest_lantern(r: Rig) -> int:
	if r.rider<0 or not r.operating:
		return -1
	var lane := r.machine_id
	var point := Space.point(self,r.bucket)+Vector3.UP*1.106
	var best := 1.199 if lane==0 else 0.964
	var choice := -1
	for i in range(lane*EACH*SPANS,(lane+1)*EACH*SPANS):
		if fixes[i]>=1 or absf(lanterns[i].position.z-point.z)>3.4:
			continue
		var d: Vector3 = lanterns[i].position-point
		# Reach outside the railing, perpendicular to the wire or window.
		if lane==0:
			d.z -= 1.523
		else:
			d.x -= 1.91
		var dist := d.length()
		if dist<best and point.distance_to(lanterns[i].position)<2.737:
			best = dist
			choice = i
	return choice

func recount():
	lit = [0,0]
	for i in COUNT:
		lit[station(i)] += int(fixes[i]>=1)

func step(dt: float):
	# Lower one lantern at a time from its span, nearest first.
	for pn in 2:
		if not by_hand(pn):
			continue
		var best := 2.23
		var chosen := -1
		for j in COUNT:
			var gap := distance(here(pn),lanterns[j].position)
			if fixes[j]<1 and gap<best:
				best = gap
				chosen = j
		if chosen>=0:
			fixes[chosen] = minf(1,fixes[chosen]+dt*0.221)
			if fixes[chosen]>=1:
				latch(pn)
	for r in rigs:
		var lane := r.machine_id
		var i := nearest_lantern(r)
		var mate := r.rider
		flash[lane] = maxf(0,flash[lane]-dt*2.386)
		focus[lane] = i
		if i<0 or not game.acting[mate]:
			continue
		if lens(i)!=tool[mate]:
			flash[lane] = 1.0
			continue
		var powered: bool = r.pilot>=0 and game.acting[r.pilot]
		var cap := 1.0 if powered else 0.64
		fixes[i] = maxf(fixes[i],minf(cap,fixes[i]+dt*0.386))
		if fixes[i]>=1:
			latch(mate)
	recount()
	progress(lit[0]+lit[1],COUNT)

func refresh():
	for k in lights.size():
		var tally_lit := 0
		for i in range(k*EACH,k*EACH+EACH):
			var complete := fixes[i]>=1
			var chosen := focus.has(i)
			tally_lit += int(complete)
			var tint: int = lens(i)
			bulbs[i].material_override = hues[tint] if complete else game.paint(LENSES[tint] if chosen else INK)
			bulbs[i].scale = Vector3.ONE*(1.0+fixes[i]*0.327)
			lanterns[i].rotation.z = sin(game.elapsed*1.94+i*0.3)*0.161
			rings[i].rotation.y = sin(game.elapsed*0.74+i)*0.205
			rings[i].scale = Vector3.ONE*(1.141+0.326*sin(game.clock_time*7)) if chosen else Vector3.ONE
		arch[k].material_override = game.paint("91ff8c" if tally_lit==EACH else RED)
		var focus_here := distance(lights[k].position,here(game.my))<19.0
		lights[k].visible = focus_here and tally_lit>0
		lights[k].light_energy = 0.546*tally_lit
	for r in rigs:
		var lane := r.machine_id
		var i: int = focus[lane]
		var pn := r.rider
		indicators[lane].visible = pn>=0 and r.operating
		if pn>=0:
			indicators[lane].material_override = hues[clampi(tool[pn],0,2)]
		beams[lane].visible = i>=0 and pn>=0
		if i>=0 and pn>=0:
			stretch(beams[lane],Space.point(self,indicators[lane]),lanterns[i].position)
			beams[lane].material_override = game.paint(RED if flash[lane]>0.03 else OAT)

func keys(pn: int) -> String:
	var r := vehicle(pn)
	if r and r.operating and r.pilot==pn:
		return r.tool.keys().replace("Q 주행","Q 접기")+"    좌클릭 전원"
	if r and r.operating and r.rider==pn:
		return ("W·S 길이" if r==rigs[0] else "A·D 발판")+"    G 유리색    좌클릭 수리·함께 점등    Q 접기"
	return super.keys(pn)

func seat_pose(pn: int,d: Dictionary):
	super.seat_pose(pn,d)
	var r := vehicle(pn)
	if not r or r.rider!=pn or not r.operating:
		return
	var lane := r.machine_id
	var i: int = focus[lane]
	if i>=0:
		var diff: Vector3 = lanterns[i].position-Space.point(self,r.bucket)
		d.root.global_basis = Basis(Vector3.UP,atan2(diff.x,diff.z)).scaled(Vector3.ONE*0.91)
		d.head.rotation.x = -clampf((diff.y-1.14)*0.41,-0.29,0.37)
		if game.acting[pn]:
			for k in 2:
				var hand: Node3D = d.hands[k]
				var pos: Vector3 = lanterns[i].position+d.root.global_basis.x*(k-0.5)*0.325
				pos.y += 0.053*sin(14.36*game.clock_time+PI*k)
				var arm := pos-Space.point(self,hand)
				hand.global_basis = Basis(Quaternion(Vector3.DOWN,arm.normalized())).scaled(Vector3(1.0,clampf(arm.length()/0.31,1,5.82),1.0))
	elif lane:
		d.root.global_basis = Basis(Vector3.UP,PI/2).scaled(Vector3.ONE*0.91)

func tally(pn: int) -> String:
	var text := "별등 %d/48    창등 %d/48"%[lit[0],lit[1]]
	var r := vehicle(pn)
	if r and r.rider>=0 and r.operating:
		var i: int = focus[r.machine_id]
		if i>=0:
			text += "     %s 유리 · %d%%"%[TITLES[clampi(tool[r.rider],0,2)],roundi(fixes[i]*100)]
			if flash[r.machine_id]>0.08:
				text += "   색이 달라요"
			elif fixes[i]>=0.639 and fixes[i]<1:
				text += "   둘이 좌클릭 점등"
		else:
			text += "     %s 유리"%TITLES[clampi(tool[r.rider],0,2)]
	return text

func pack_extra(f: PackedFloat32Array):
	f.append_array(fixes)
	f.append_array([focus[0],focus[1],flash[0],flash[1]])

func restore_extra(f: PackedFloat32Array,k: int):
	for i in COUNT:
		fixes[i] = clampf(f[k+i],0,1)
	for lane in 2:
		focus[lane] = clampi(int(f[k+COUNT+lane]),-1,COUNT-1)
		flash[lane] = f[k+COUNT+2+lane]
	recount()
