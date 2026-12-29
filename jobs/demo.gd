extends "res://jobs/field.gd"
## A wing can be braced from either end. The bucket must touch the marked
## joint, never the sign that belongs to the owner. Each board falls free.
var SECTIONS := 3
const WALLS := 6
const ALL := 7
var pads := []
var decks := []
var stacks := []
var struts := []
var cues := []
var cradle := []
var posted := 0
var brace := 0
var diagram := 0
var strike := 0.0
var dig: Rig
var arch := []
var floor_index := -1
var panes := []
var waiting := []
var glow := []

func center(id: int) -> Vector3:
	return at(0,42-id*14)

func target(index: int,i: int) -> Vector3:
	var angle := (i-2.5)*0.462
	var radius := 4.28+(0.47 if (i+index)%3==0 else -0.18)
	return center(index)+at(sin(angle)*radius,-cos(angle)*radius-0.14)

func kind_for(stage_no: int,i: int) -> int:
	return 2 if i==WALLS else (i+stage_no+int(alt))%2

func pile(stage_no: int,category: int) -> Vector3:
	return center(stage_no)+[at(-16.2,-3.18),at(16.2,-3.18),at(13.32,3.88)][category]

func support(stage_no: int,side: int) -> Vector3:
	return center(stage_no)+at(5.69*side,0.3)

func setup():
	SECTIONS = 7 if game.legacy_batch else (2 if game.light_order else 3)
	await build_land(20,55,"dac4a2" if alt else "cab084","town" if alt else "meadow")
	if discarded: return
	controls = "F 운반   G 철거선·지렛대   Q 받침   E 승하차   N 지도   R 복구"
	for stage_no in SECTIONS:
		if slice_until and await build_pause(): return
		var base := center(stage_no)
		var corners := group(base,land)
		decks.append(corners)
		box(corners,at(0,-2.07,0.01),Vector3(13,0.03,8.1),"e7d6b5" if alt else "c59067")
		for k in range(-4,5):
			box(corners,at(k*1.39,-2.04,0.032),Vector3(0.036,0.008,7.99),OAT,0)
		for k in range(-3,4):
			box(corners,at(0,k-2.0,0.03),Vector3(12.86,0.007,0.029),OAT,0)
		marker(base+at(-7.4,3.2),"%02d동"%(stage_no+1),IRON)
		var legs := []
		for side in [-1,1]:
			var where := support(stage_no,side)
			var foot := group(where,land)
			legs.append(foot)
			box(foot,Vector3.UP*0.175,Vector3(0.81,0.35,0.64),GOLD)
			post(foot,Vector3.UP*0.86,0.136,1.22,IRON)
			box(foot,Vector3.UP*1.48,Vector3(0.96,0.18,0.41),RED)
			var brace_beam := cord(foot,SEA,0.15)
			stretch(brace_beam,Vector3.UP*1.41,at(-side*1.45,-1.84,2.54))
		struts.append(legs)
		var boxes := []
		for k in 3:
			var pt := pile(stage_no,k)
			var paint: String = [PLANK,IRON,SEA][k]
			pad(pt,4.1,4.6,paint)
			sign_at(land,pt+at(0,-1.99,1.34),["목재","금속","보존"][k],paint,0.0089)
			var box_set := group(pt)
			boxes.append(box_set)
			for j in (1 if k==2 else 3):
				box(box_set,at(0,0,0.31+j*0.57),Vector3(2.17,0.53,1.71),paint,0.14)
		stacks.append(boxes)
		var cross := group(base,land)
		arch.append(cross)
		for side in [-1,1]:
			box(cross,at(side*5,-3.33,1.57),Vector3(0.23,3.09,0.24),PLANK)
			# A roof over the barn or the scalloped awning of the restaurant.
			for k in 9:
				var width := 0.606
				var x: float = side*(k+0.5)*width
				var height := 3.04+(0.0 if alt else (9-k)*0.122)
				var panel := box(cross,at(x,-4.27,height),Vector3(width+0.04,0.183,2.24),OAT if alt and k%2==0 else RED,0.082)
				panel.rotation.z = 0.0 if alt else -side*0.19
				if alt:
					orb(cross,at(x,-3.16,2.93),Vector3(0.603,0.47,0.23),RED if k%2 else OAT)
		var trim := group(base,land)
		waiting.append(trim)
		for k in WALLS:
			var spot := target(stage_no,k)-base
			var part := box(trim,spot+Vector3.UP,Vector3(1.54,1.97,0.21),PLANK if (k+stage_no)%2 else IRON)
			part.rotation.y = -(k-2.5)*0.462
		for k in [-1,1]:
			box(cross,at(k*2.87,-3.32,2.35),Vector3(5.23,0.23,0.3),PLANK)
			rod_support(cross,k)
		var safe := []
		if alt:
			for k in [-1,1]:
				var door := group(at(4.86*k,-2.96),cross)
				safe.append(door)
				box(door,at(0,-0.95,1.22),Vector3(0.089,2.31,1.81),"8acac3")
				for y in [0.2,1.36,2.38]:
					box(door,at(0,-1.01,y),Vector3(0.16,0.12,2.04),OAT)
				for z in [-2,0]:
					box(door,at(0,z,1.25),Vector3(0.15,2.48,0.17),OAT)
		panes.append(safe)
		game.batch_props(corners)
	if slice_until and await build_pause(): return
	var operator_stand := center(0)
	if slice_until and await stage_model(Rig.DIGGER): return
	dig = spawn(Rig.DIGGER,operator_stand)
	if slice_until and await stage_model(Rig.FORK): return
	spawn(Rig.FORK,operator_stand+at(-10.18,3.5))
	for j in ALL:
		var precious := j==WALLS
		var sz := Vector3(1.12,0.85,0.51) if precious else Vector3(1.53,1.86,0.34)
		var i := item(Vector3.ZERO,sz,7.0 if precious else 15.9,"","",RESTING)
		var n: Node3D = skin[i]
		if precious:
			box(n,Vector3.ZERO,sz,SEA,0.11)
			box(n,at(0,0.24),Vector3(1.04,0.77,0.072),OAT)
			orb(n,at(0,0.29),Vector3(0.43,0.42,0.06),GOLD)
			if alt:
				box(n,at(0,.318),Vector3(.95,.38,.043),"ad4f37",.018)
				var wood := sign_at(n,at(0,.356),"콩이네",PLANK,.0044)
				wood.billboard = BaseMaterial3D.BILLBOARD_DISABLED
			sign_at(n,Vector3.UP*0.71,"간판 보존" if alt else "보존",SEA)
		else:
			var versions := []
			for k in 2:
				var part := group(Vector3.ZERO,n)
				versions.append(part)
				var tint := PLANK if k==0 else IRON
				for plank in 5:
					var hue := tint if plank%2 else "dc9b62" if k==0 else "82949c"
					box(part,at((plank-2)*0.302,0),Vector3(0.286,1.85,0.23),hue)
				for y in [-0.65,0.65]:
					box(part,at(0,0.113,y),Vector3(1.46,0.135,0.102),tint)
					for x in [-0.56,0.56]:
						orb(part,at(x,0.174,y),Vector3.ONE*0.089,OAT)
				if k==0:
					box(part,at(0,0.117),Vector3(0.12,1.81,0.092),OAT).rotation.z = 0.76
			cradle.append(versions)
			var mark := group(Vector3.ZERO,n)
			for signum in [-1,1]:
				box(mark,at(0,0.185),Vector3(0.094,0.86,0.05),GOLD).rotation.z = 0.827*signum
				box(mark,at(0,-0.185),Vector3(0.094,0.86,0.05),GOLD).rotation.z = 0.827*signum
			glow.append(mark)
			cues.append(sign_at(n,Vector3.UP*1.16,"",INK,0.005))
	set_stage(0)
	pair_start(operator_stand+at(0,1.71),2.21)
	progress(0,SECTIONS*ALL)

func rod_support(root: Node3D,k: int):
	var beam := cord(root,PLANK,0.22)
	stretch(beam,at(k*4.93,-3.24,2.27),at(k*0.35,-3.24,4.17 if not alt else 2.98))

func physical(j: int):
	super.physical(j)
	if state[j]==RESTING:
		goods[j].collision_layer = 32

func set_stage(next: int):
	stage = next
	posted = 0
	diagram = 0
	brace = 0
	for i in ALL:
		var origin := center(stage)+at(6.98,2.12,0.57) if i==WALLS else target(stage,i)+Vector3.UP*0.98
		var angle := 0.0 if i==WALLS else -(i-2.5)*0.462
		var initial := Transform3D(Basis(Vector3.UP,angle),origin)
		start_pose[i] = initial
		pin(i,RACK if i==WALLS else RESTING,initial)

func can_carry(_pn: int,j: int) -> bool:
	return state[j] in [RACK,LOOSE,CARGO]

func closest_joint(pn: int) -> int:
	var best := 2.15
	var chosen := -1
	for i in WALLS:
		if state[i]!=RESTING:
			continue
		var dist := distance(here(pn),goods[i].position)
		if dist<best:
			best = dist
			chosen = i
	return chosen

func fall(i: int,dir: Vector3):
	if state[i]!=RESTING or not (diagram&(1<<i)) or not brace or (alt and brace!=3) or state[WALLS]!=FIXED:
		return
	loose(i,dir*1.28+Vector3.UP*0.64)
	goods[i].angular_velocity = Vector3.UP.cross(dir)*2.62
	machine = 1
	strike = 0.38
	latch()

func custom(pn: int,key: String) -> bool:
	if hand[pn]>=0:
		return false
	if key=="strap":
		for k in 2:
			if distance(here(pn),support(stage,k*2-1))<1.86:
				brace |= 1<<k
				latch(pn)
				return true
	if key=="punch":
		var i := closest_joint(pn)
		if i>=0:
			if diagram&(1<<i) and game.acting[1-pn] and distance(here(1-pn),goods[i].position)<2.1:
				fall(i,goods[i].basis.z*-1)
			diagram |= 1<<i
			game.punch[pn] = 0.42
			latch(pn)
			return true
	return false

func tool_action(r: Rig,pn: int) -> bool:
	if r.kind==Rig.FORK:
		for i in WALLS:
			if state[i]==RESTING and Space.point(self,r.bucket).distance_to(goods[i].position)<2:
				return true
	return super.tool_action(r,pn)

func send_piece(i: int):
	store(i)
	state[i] = FIXED
	goods[i].visible = false
	posted += 1
	progress(stage*ALL+posted,SECTIONS*ALL)
	latch()

func drop(pn: int,i: int) -> bool:
	var pt := pile(stage,kind_for(stage,i))
	if distance(goods[i].position,pt)<2.36 and distance(here(pn),pt)<3.5:
		send_piece(i)
		return true
	return false

func return_item(j: int):
	if j==WALLS:
		super.return_item(j)
	else:
		pin(j,LOOSE,start_pose[j].translated(Vector3.UP*0.12))

func step(dt: float):
	strike = maxf(0,strike-dt)
	if strike<=0.0:
		machine = 0
	if dig.operating and dig.pilot>=0 and game.acting[dig.pilot] and dig.height<1.1:
		for i in WALLS:
			var heel := Space.point(self,dig.bucket)
			var contact := Geometry3D.get_closest_point_to_segment(goods[i].position,heel,dig.tool.tip_position())
			if distance(contact,goods[i].position)<1.06:
				fall(i,-goods[i].basis.z)
	for i in ALL:
		if state[i]==LOOSE and resting(i,dt,distance(goods[i].position,pile(stage,kind_for(stage,i)))<2.16,.4):
			send_piece(i)
	if posted==ALL and stage+1<SECTIONS:
		set_stage(stage+1)

func refresh():
	if floor_index!=stage:
		floor_index = stage
		for j in SECTIONS:
			arch[j].visible = j>=stage
			waiting[j].visible = j>stage
		for i in WALLS:
			var category := kind_for(stage,i)
			cradle[i][0].visible = category==0
			cradle[i][1].visible = category==1
			cues[i].text = "목재" if category==0 else "금속"
	for i in ALL:
		if state[i]==FIXED:
			goods[i].hide()
		if i<WALLS:
			glow[i].visible = state[i]==RESTING and diagram&(1<<i)!=0
	for j in SECTIONS:
		for side in 2:
			if alt:
				panes[j][side].rotation.y = (1-2*side)*1.48 if j==stage and brace&(1<<side) else 0.0
			struts[j][side].visible = j>=stage
			struts[j][side].get_child(3).visible = j==stage and brace&(1<<side)!=0
		for k in 3:
			for v in stacks[j][k].get_children():
				v.visible = j<stage
	for k in 3:
		var amount_done := 0
		for i in ALL:
			if state[i]==FIXED and k==kind_for(stage,i):
				amount_done += 1
		for i in amount_done:
			stacks[stage][k].get_child(i).show()
	var remaining := 0
	for j in WALLS:
		remaining += int(state[j]==RESTING)
	arch[stage].position.y = -0.195*(6-remaining)
	arch[stage].rotation.z = 0.07*sin(stage*1.79)*float(6-remaining)
	arch[stage].visible = remaining>0

func keys(pn: int) -> String:
	if vehicle(pn)==dig and not dig.operating:
		return "WASD 주행·회전    Q 버킷 작업    E 하차    R 복구    V 시점"
	return super.keys(pn)

func tally(_pn: int) -> String:
	return "%d동    보존 %d    받침 %d/%d   ·   자재 %d / %d"%[stage+1,int(state[WALLS]==FIXED),(brace&1)+(brace>>1),2 if alt else 1,game.work_done,ALL*SECTIONS]

func pack_extra(f: PackedFloat32Array):
	f.append_array([posted,brace,diagram,strike])

func restore_extra(f: PackedFloat32Array,k: int):
	stage = mini(stage,SECTIONS-1)
	posted = clampi(int(f[k]),0,ALL)
	brace = int(f[k+1])&3
	diagram = int(f[k+2])&63
	strike = f[k+3]
	machine = int(strike>0)
	for i in ALL:
		var origin := center(stage)+at(6.98,2.12,0.57) if i==WALLS else target(stage,i)+Vector3.UP*0.98
		start_pose[i] = Transform3D(Basis(Vector3.UP,0 if i==WALLS else -(i-2.5)*0.462),origin)
	progress(stage*ALL+posted,SECTIONS*ALL)
