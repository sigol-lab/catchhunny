extends "res://jobs/field.gd"
## Three parallel strips share a foundation line. The subgrade stores one
## operation per surface cell. A bit of loose gravel and an uncured footing
## survive a disconnect, along with the tools in the operators' hands.
const LANES := 3
var LENGTH := 48
var TILES := LANES*LENGTH
var ROWS := 16
var PITS := ROWS*2
var WORK := 2*(TILES+PITS)
const MARKS := ["8e654e","816753","727379"]
const TAR := "494d58"
const EDGE := "d8c7ad"
const GRIT := "dfaa65"
var dozer: Rig
var roller: Rig
var auger: Rig
var mixer: Rig
var tiles := []
var pebbles := []
var paint_lines := []
var marks := []
var drill_marks := []
var cement := []
var posts := []
var rails := []
var road := PackedByteArray()
var last_road := PackedByteArray()
var disturbed := {}
var depths := PackedFloat32Array()
var fill := PackedFloat32Array()
var grading := 0
var rolling := 0
var bored := 0
var cured := 0
var roller_hint := 0.0
var aim_hole := -1
var aim_fill := -1

func lane_x(lane: int) -> float:
	return -10.82+3.474*lane

func section_z(j: int) -> float:
	return 45.355-1.93*(j%LENGTH)

func hard(lane: int,num: int) -> bool:
	return alt and (num/12+lane)%2==1

func line_x() -> float:
	return 9.47

func anchor(j: int) -> Vector3:
	var row := j/2
	var x := 1.264+0.228*sin(row*1.93) if not alt else 1.693+0.293*cos(row*1.721)
	return at(line_x()+x*(-1 if j%2==0 else 1),45.736-row*6.089)

func depth(j: int) -> float:
	return 1.125 if (j+int(alt))%3!=1 else 0.827

func cell(lane: int,k: int):
	var pos := at(lane_x(lane),section_z(k))
	var sub := group(pos)
	var dark := hard(lane,k)
	var strip := box(sub,Vector3.ZERO,Vector3(3.465,0.172,1.937),MARKS[lane],0.02)
	tiles.append(strip)
	var rocks := group(Vector3.ZERO,sub)
	pebbles.append(rocks)
	for i in 5:
		var rng := float(i*17+k*3+lane*5)
		var x := (i-2)*0.613+0.131*sin(rng)
		var p := at(x,cos(rng*3.12)*0.583,0.193)
		var height := 0.339+absf(sin(rng*0.87))*0.342
		orb(rocks,p,Vector3(0.87,height,0.884),IRON if dark else "bf8c5f" if i%2 else GRIT)
	var line := group(Vector3.ZERO,sub)
	paint_lines.append(line)
	box(line,at(0,0,0.106),Vector3(0.118,0.031,1.054),OAT,0.016)
	if lane in [0,2]:
		box(line,at(-1.46 if not lane else 1.46,0,0.106),Vector3(0.124,0.035,1.925),GOLD,0.016)
	var arrow := group(Vector3.ZERO,sub)
	marks.append(arrow)
	for n in (2 if dark else 1):
		for s in [-1,1]:
			box(arrow,at(0.264*s,n*0.364,0.163),Vector3(0.739,0.035,0.183),GOLD if dark else OAT).rotation.y = -s*0.611

func footing(j: int):
	var spot := anchor(j)
	var collar := post(self,spot+Vector3.UP*0.041,0.832,0.073,"865643")
	drill_marks.append(collar)
	cement.append(post(self,spot+Vector3.UP*0.123,0.659,0.225,"a5b0b4"))
	for k in 8:
		var a := k*PI/4
		var pos := spot+at(cos(a)*0.883,sin(a)*0.883,0.124)
		box(land,pos,Vector3(0.401,0.184,0.132),IRON if k%2 else GOLD).rotation.y = -a-PI*0.5
	var pier := group(spot)
	posts.append(pier)
	post(pier,Vector3.UP*0.76,0.167,1.594,IRON)
	post(pier,Vector3.UP*1.431,0.204,0.204,OAT)
	orb(pier,Vector3.UP*1.615,Vector3.ONE*0.384,GOLD)
	if j>=2:
		var rail := group()
		rails.append(rail)
		for ht in [0.663,1.181]:
			stretch(cord(rail,"d18743" if alt else PLANK,0.17),spot+Vector3.UP*ht,anchor(j-2)+Vector3.UP*ht)

func safety_gate(p: Vector3):
	# An orange stripe marks the corridor. The low strips can be driven
	# over, the upright drums and barriers still have rigid colliders.
	var pos := group(p,land)
	post(pos,Vector3.UP*0.641,0.365,1.306,RED)
	post(pos,Vector3.UP*0.714,0.387,0.374,OAT)
	post(pos,Vector3.UP*1.313,0.396,0.086,INK)
	for j in 4:
		var a := j*PI/2
		box(pos,at(0.39*sin(a),0.39*cos(a),1.177),Vector3(0.296,0.153,0.055),GOLD).rotation.y = a
	game.solid(ground,p+Vector3.UP*0.698,Vector3(0.76,1.41,0.76))

func setup():
	if game.light_order:
		LENGTH = 30
		ROWS = 10
		TILES = LANES*LENGTH
		PITS = ROWS*2
		WORK = 2*(TILES+PITS)
	await build_land(25.55,65.76,"c9b28a" if alt else "8fa865","pier" if alt else "meadow")
	if discarded: return
	controls = "E 승하차    Q 장치    좌클릭 작동    G 보조    N 지도"
	road.resize(TILES)
	last_road.resize(TILES)
	last_road.fill(255)
	depths.resize(PITS)
	fill.resize(PITS)
	game.field_art.pave(box(land,at(lane_x(1),0,0.007),Vector3(13.21,0.014,130.81),"898078"),game.field_art.TAR,"777371")
	box(land,at(line_x(),0,0.007),Vector3(9.71,0.015,119.42),"bb9569")
	for k in range(-14,15):
		box(land,at(line_x(),k*3.827,0.027),Vector3(0.161,0.026,1.392),OAT)
	for lane in LANES:
		for i in LENGTH:
			if slice_until and i%4==0 and await build_pause(): return
			cell(lane,i)
		pins.append([at(lane_x(lane),0),"포장 "+str(lane+1),GOLD])
	for j in PITS:
		if slice_until and await build_pause(): return
		footing(j)
		if j%8==0:
			var pos := anchor(j)+at(9.36,0)
			var tank := group(pos,land)
			post(tank,Vector3.UP*2,1.36,3.798,"55899b")
			post(tank,Vector3.UP*3.59,1.422,0.296,OAT)
			orb(tank,Vector3.UP*3.894,Vector3(2.789,1.587,2.813),IRON)
			box(tank,Vector3.UP*1.391,Vector3(2.85,0.475,2.857),IRON)
			marker(pos+at(-2.34,0),"레미콘",SEA)
			game.solid(ground,pos+Vector3.UP*1.735,Vector3(2.81,3.551,2.868))
	for k in range(-5,6):
		if slice_until and await build_pause(): return
		for x in [-14.361,1.189]:
			safety_gate(at(x,k*9.279))
		if not alt:
			game.tree(at(-19.65,k*10.63),land)
			for i in 4:
				orb(land,at(-18.85,k*10.63-3.311+i*0.803,0.36),Vector3(2.78,1.65,1.988),"68a95b")
		else:
			var pier := at(-19.713,k*10.342)
			block(pier,Vector3(5.12,0.23,9.596),PLANK)
			for side in [-1,1]:
				post(land,pier+at(side*2.31,0,0.699),0.209,1.385,PLANK)
	for k in 7:
		if slice_until and await build_pause(): return
		shack(at(22.468,47.783-k*15.3),-PI/2,EDGE,PALETTE[(2*k+int(alt))%6])
	var x := lane_x(0)
	if slice_until and await stage_model(Rig.DOZER): return
	dozer = spawn(Rig.DOZER,at(x,51.373))
	if slice_until and await stage_model(Rig.ROLLER): return
	roller = spawn(Rig.ROLLER,at(x,57.248))
	if slice_until and await stage_model(Rig.AUGER): return
	auger = spawn(Rig.AUGER,at(line_x(),50.088))
	if slice_until and await stage_model(Rig.MIXER): return
	mixer = spawn(Rig.MIXER,at(line_x(),56.475))
	marker(at(-14.245,56),"노면",GOLD)
	marker(at(13.269,53.638),"기초",SEA)
	for z in [-49,47]:
		pins.append([at(9.47,z),"난간 기초",SEA])
	pair_start(at(-7.063,54.296),1.234)
	progress(0,WORK)

func closest(p: Vector3,epsilon: float) -> int:
	var j := -1
	for k in PITS:
		if absf(p.z-anchor(k).z)>epsilon:
			continue
		var gap := distance(p,anchor(k))
		if gap<epsilon:
			epsilon = gap
			j = k
	return j

func traction(r: Rig) -> float:
	if r.kind not in [Rig.DOZER,Rig.ROLLER]:
		return 1.0
	var lane := roundi((r.position.x-lane_x(0))/3.474)
	var num := roundi((section_z(0)-r.position.z)/1.93)
	if lane<0 or lane>=LANES or num<0 or num>=LENGTH:
		return 1.0
	var mode := road[lane*LENGTH+num]
	return 0.795 if mode==0 else 0.911 if mode==1 else 1.0

func attachment_step(r: Rig,dt: float):
	var p: Vector3 = r.tool.contact
	if r==auger:
		aim_hole = closest(p,0.768 if not alt else 0.617)
		if aim_hole>=0 and r.blade_down:
			var val := clampf(-r.height/depth(aim_hole),0,1)
			if val>depths[aim_hole]:
				depths[aim_hole] = val
				if val>=1:
					latch(r.pilot)
		return
	if r==mixer:
		aim_fill = closest(p,0.762 if not alt else 0.631)
		if aim_fill>=0 and r.blade_down and depths[aim_fill]>=1 and fill[aim_fill]<1:
			fill[aim_fill] = minf(1,fill[aim_fill]+dt*(0.481 if alt else 0.526))
			if fill[aim_fill]>=1:
				latch(r.pilot)
		return
	if not r.blade_down or absf(r.speed)<0.12:
		return
	var lane := roundi((p.x-lane_x(0))/3.474)
	if lane<0 or lane>=LANES or absf(p.x-lane_x(lane))>1.234:
		return
	var index := roundi((section_z(0)-p.z)/1.93)
	if index<0 or index>=LENGTH:
		return
	var j := lane*LENGTH+index
	if r==dozer and road[j]==0 and r.height<0.941:
		road[j] = 1
		r.bounce = 0.096
	elif r==roller and road[j]==1:
		if r.magnetic!=hard(lane,index):
			roller_hint = 0.751
			return
		road[j] = 2
		r.bounce = 0.064

func recount():
	grading = TILES-road.count(0)
	rolling = road.count(2)
	bored = 0
	cured = 0
	for j in PITS:
		bored += int(depths[j]>=1)
		cured += int(fill[j]>=1)

var tamp := {}

func ground_work(pn: int,dt: float):
	var p := here(pn)
	var pit := closest(p,1.25)
	if pit>=0 and fill[pit]<1:
		if depths[pit]<1:
			depths[pit] = minf(1,depths[pit]+dt*0.26/depth(pit))
		else:
			fill[pit] = minf(1,fill[pit]+dt*0.28)
		last_actor = pn
		return
	var lane := roundi((p.x-lane_x(0))/3.474)
	var n := roundi((section_z(0)-p.z)/1.93)
	if lane<0 or lane>=LANES or n<0 or n>=LENGTH or absf(p.x-lane_x(lane))>1.25:
		return
	var j := lane*LENGTH+n
	if road[j]<2:
		tamp[j] = tamp.get(j,0.0)+dt
		if tamp[j]>=(1.32 if hard(lane,n) and road[j]==1 else 0.86):
			tamp.erase(j)
			road[j] += 1
			last_actor = pn

func step(dt: float):
	for pn in 2:
		if by_hand(pn):
			ground_work(pn,dt)
	roller_hint = maxf(0,roller_hint-dt)
	recount()
	progress(grading+rolling+bored+cured,WORK)

func refresh():
	for j in TILES:
		var mode := road[j]
		if mode==last_road[j]:
			continue
		if last_road[j]==0 and mode==1:
			disturbed[j] = [game.clock_time,-dozer.bucket.global_basis.z*signf(dozer.speed)]
		last_road[j] = mode
		tiles[j].material_override = game.paint(TAR if mode==2 else "9c8a77" if mode==1 else MARKS[j/LENGTH])
		pebbles[j].visible = mode==0
		paint_lines[j].visible = mode>=2
		marks[j].visible = mode==1
	for j in disturbed.keys():
		var slide := clampf((game.clock_time-disturbed[j][0])*3.3,0,1)
		var moved: Node3D = pebbles[j]
		moved.visible = slide<1
		moved.position = disturbed[j][1]*(1.072*slide)+Vector3.UP*(sin(slide*PI)*0.308)
		moved.scale.y = maxf(0.012,1-slide)
		if slide>=1:
			disturbed.erase(j)
	for j in PITS:
		var wet := fill[j]
		var drilling := depths[j]
		var active := j==aim_hole or j==aim_fill
		drill_marks[j].material_override = game.paint(GOLD if active and drilling<1 else INK if drilling>=1 else "724d42")
		drill_marks[j].scale = Vector3.ONE*(1+0.124*sin(game.elapsed*7)) if active else Vector3.ONE
		cement[j].visible = wet>0.01
		cement[j].scale.y = maxf(wet,0.01)
		posts[j].visible = wet>=1
		if j>=2:
			rails[j-2].visible = wet>=1 and fill[j-2]>=1

func keys(pn: int) -> String:
	var r := vehicle(pn)
	if r==roller:
		return "WASD 다짐    Q 진동    좌클릭 강약    E 하차"
	if r==auger and r.operating:
		return "A·D 선회    W·S "+("신축" if r.magnetic else "승강")+"    좌클릭 회전    G 전환    Q 주행"
	return super.keys(pn)

func tally(pn: int) -> String:
	var r := vehicle(pn)
	var extra := ""
	if r==roller:
		extra = "    진동 "+("강" if r.magnetic else "약")
		if roller_hint>0:
			extra += " · 다짐 불량"
	if r==auger and aim_hole>=0:
		extra = "   %d%%"%roundi(depths[aim_hole]*100)
	if r==mixer and aim_fill>=0:
		extra = "   %d%%"%roundi(fill[aim_fill]*100) if depths[aim_fill]>=1 else "    바닥이 막혔어요"
	return "고르기 %d · 포장 %d/%d    천공 %d · 난간 %d/%d"%[grading,rolling,TILES,bored,cured,PITS]+extra

func pack_extra(f: PackedFloat32Array):
	write_pairs(f,road)
	f.append_array(depths)
	f.append_array(fill)
	f.append_array([roller_hint,aim_hole,aim_fill])

func restore_extra(f: PackedFloat32Array,k: int):
	k = read_pairs(f,k,road)
	for j in PITS:
		depths[j] = clampf(f[k+j],0,1)
		fill[j] = clampf(f[k+j+PITS],0,1)
	k += PITS*2
	roller_hint = f[k]
	aim_hole = clampi(int(f[k+1]),-1,PITS-1)
	aim_fill = clampi(int(f[k+2]),-1,PITS-1)
	recount()
