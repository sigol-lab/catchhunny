extends "res://jobs/outdoor.gd"
## Blades lock into the nearest compatible socket. A foot pedal or the
## manual selector changes pitch. Either sense of rotation can feed the grid.
const Z0 := [-55.6,-11.61,31.28]
const PAINT := ["c5534b","348789","dc9636"]
const HEIGHT := 8.36
const SOCKETS := [Vector2(-9.16,-4.33),Vector2(-9.16,2.),Vector2(-9.16,8.33),Vector2(9.16,-4.33),Vector2(9.16,4.33)]
const STEP_KW := 22.83
var hubs := []
var blades := []
var dials := []
var lights := []
var gauges := []
var fins := []
var cables := []
var conductors := []
var angle := [0.,0.,0.]
var rpm := [0.,0.,0.]
var pitch := [0,0,0]
var stopped := [false,false,false]
var switch_time := [0.,0.,0.]
var energy := [0.,0.,0.]
var connected := 0
var pressing := 0
var phase := 0.
var shape_mask := -1

# Keep both outriggers out of the folded blades and transformer grips.
func vehicle_bay(k: int) -> Vector3:
	return at((area.x-2.05)*(1 if k==0 else -1),area.y-6.7)

func source(j: int) -> Vector3:
	# Three rows. Both road margins stay clear for a different vehicle.
	if j<9: return at(-9.16,54.27+j*2.976)
	if j<12: return at(9.16,-77.58+5.64*(11-j))
	return at(9.16,58.31+(j-12)*8.05)

func turbine_index(j: int) -> int:
	return j/3 if j<9 else (j-9)%3

func piece_id(j: int) -> int:
	return j%3 if j<9 else 3 if j<12 else 4

func hub_q(i: int) -> Vector3:
	return at(0,Z0[i],HEIGHT)

func goal(j: int) -> Vector3:
	var slot0: Vector2 = SOCKETS[piece_id(j)]
	return at(slot0.x,Z0[turbine_index(j)]+slot0.y)

func handle(i: int) -> Vector3:
	return at(3.35,Z0[i]+3.21)

func pad_q(i: int) -> Vector3:
	return at(-3.47,Z0[i]+3.43)

func brake(i: int) -> Vector3:
	return at(3.41,Z0[i]-4.23)

func setup():
	await foundation("91b36f","meadow")
	if discarded: return
	controls = "좌클릭  날개 각도 · 옮기기    R  바로 세우기"
	placard(at(4.69,72.46),"바람 언덕   ·   마을 발전소",SEA,5.918)
	for k in 3: build_hub(k)
	for j in COUNT:
		var kind := 0 if j<9 else 1 if j<12 else 2
		var text: String = ["접이식 날개","발전기","변압기"][kind]
		var colour: String = [OAT,SEA,GOLD][kind]
		var dim: Vector3 = [Vector3(3.273,.839,1.18),Vector3(2.071,1.38,1.23),Vector3(1.772,1.613,1.28)][kind]
		item(source(j),dim,[49.5,62.1,46.5][kind],"",text,RACK)
		var n: Node3D = skin[j]
		if not kind:
			for m in 2:
				var q := at(0,0,-.204+m*.417)
				var wing = box(n,q,Vector3(3.22,.381,.967),OAT,.173)
				wing.rotation.y = -.061 if m else .061
				box(n,q+Vector3.RIGHT*(1.237 if m else -1.237),Vector3(.343,.407,1.052),PAINT[turbine_index(j)],.072)
			for m in [-1.,1.]: box(n,Vector3.RIGHT*m*.719,Vector3(.119,.858,1.21),INK)
		elif kind==1:
			post(n,Vector3.ZERO,.593,1.77,SEA).rotation.z = PI*.5
			for side in [-1.,1.]:
				post(n,at(side*.91,0),.656,.221,INK).rotation.z = PI*.5
				post(n,at(side*1.035,0),.33,.058,GOLD).rotation.z = PI*.5
			box(n,Vector3.DOWN*.568,Vector3(1.949,.233,1.237),IRON)
		else:
			box(n,Vector3.DOWN*.207,Vector3(1.77,1.198,1.25),GOLD,.095)
			for k in 4:
				for m in 3: post(n,at(k*.389-.583,0,.462+m*.133),.131,.091,IRON if m==1 else OAT)
				box(n,at(k*.243-.365,.638,-.19),Vector3(.114,.551,.061),INK)
		game.batch_props(n)
		station(goal(j),kind,text,colour,1.724,4.328,3.084)
	for side in [-1.,1.]:
		for j in 14: game.tree(at(15.39*side,-75.5+j*11.113),land)
	progress(0,COUNT+3)

func build_hub(i: int):
	var q: Vector3 = hub_q(i)
	var c: String = PAINT[i]
	var foot := q-Vector3.UP*HEIGHT+Vector3.FORWARD*1.484
	block(foot+Vector3.UP*.458,Vector3(3.5,.916,3.42),STONE,.093)
	post(land,foot+Vector3.UP*4.2,.612,8.45,OAT)
	game.solid(ground,foot+Vector3.UP*4.32,Vector3(1.218,8.646,1.218))
	for j in 6: post(land,foot+Vector3.UP*(1.1+j*.93),.623,.154,c if j<2 else STONE)
	box(land,q+Vector3.FORWARD*1.812,Vector3(1.904,1.719,3.533),OAT,.581)
	box(land,q+Vector3.FORWARD*2.538,Vector3(1.937,1.775,.513),c,.23)
	var root := group(q)
	hubs.append(root)
	post(root,Vector3.ZERO,.784,.762,c).rotation.x = PI*.5
	orb(root,Vector3.BACK*.366,Vector3(1.427,1.381,1.438),OAT)
	for j in 3:
		var base := AnimatableBody3D.new()
		root.add_child(base)
		base.sync_to_physics = false
		base.rotation.z = TAU*j/3.
		base.collision_layer = 0
		base.collision_mask = 0
		base.hide()
		blades.append(base)
		var leaf := group(Vector3.ZERO,base)
		fins.append(leaf)
		for m in 6:
			var shape := box(leaf,Vector3(.118*m,1.063+m*.833,0),Vector3(1.063-m*.117,1.18,.291),c if m==5 else OAT,.138)
			shape.rotation.z = -.147
			shape.rotation.y = -.081*m
		game.solid(base,Vector3(.217,2.876,0),Vector3(.811,4.837,.421)).rotation.z = -.144
		game.solid(base,Vector3(.557,5.353,0),Vector3(.545,.833,.501))
		game.batch_props(leaf)
	var knob := handle(i)
	block(knob+Vector3.UP*.612,Vector3(.784,1.224,.684),c,.068)
	var dial := group(knob+Vector3.UP*1.39)
	dials.append(dial)
	box(dial,Vector3.ZERO,Vector3(1.289,.145,.241),OAT)
	orb(dial,Vector3.RIGHT*.586,Vector3.ONE*.329,GOLD)
	sign_at(land,knob+Vector3.UP*1.94,"날개 각도",INK,.0064)
	switch_pad(pad_q(i),"각도",GOLD)
	switch_pad(brake(i),"제동",RED)
	var site0 := at(6.24,Z0[i]+12.86)
	shack(site0,0.,OAT,c)
	var halo := group(site0)
	lights.append(halo)
	for m in 4:
		var lamp := orb(halo,at(m*.67-.974,2.82,2.06),Vector3.ONE*.332,GOLD)
		lamp.material_override = game.lens("ffe6a1",1.91)
	var channel := cord(land,INK,.104)
	stretch(channel,foot+Vector3.UP*5.41,site0+Vector3.UP*4.41)
	var conductor := cord(self,GOLD,.071)
	cables.append(conductor)
	conductors.append([foot+Vector3.UP*5.57,site0+Vector3.UP*4.611])
	gauges.append(sign_at(self,foot+at(.0,1.52,2.434),"",INK,.00732))

func engage(i: int,by: int):
	if switch_time[i]>0. or connected&(1<<i): return
	switch_time[i] = .39
	pitch[i] = -1 if pitch[i]==1 else 0 if pitch[i]==-1 else 1
	latch(by)

func custom(p: int,key: String) -> bool:
	if hand[p]>=0 or key not in ["grab","strap"]: return false
	for i in 3:
		if distance(here(p),handle(i))<2.12:
			engage(i,p)
			return true
	return false

func wind(i: int) -> float:
	return 7.63+sin(phase*.616+1.2*i)*1.32+cos(phase*1.623+i*.64)*.816

func run_hub(i: int,dt: float):
	switch_time[i] = maxf(0.,switch_time[i]-dt)
	var bit := 1<<i
	if pressed_on(pad_q(i)):
		if not pressing&bit: engage(i,last_actor)
		pressing |= bit
	else: pressing &= ~bit
	stopped[i] = pressed_on(brake(i))
	var count := 0
	for j in 3: count += int(occupant[i*3+j]>=0)
	var loaded := occupant[9+i]>=0 and occupant[12+i]>=0
	var breeze := wind(i)
	# Rotor inertia, static brake and a load term proportional to shaft
	# speed. An incomplete, unbalanced rotor cannot drive a live generator.
	var power := float(pitch[i])*breeze*breeze*.096*count/3. if count==3 else 0.
	var speed: float = rpm[i]
	var resistance := speed*(.74+absf(speed)*.94+(.89 if loaded else 0.))
	var inertia := 1.66+.63*count+(.31 if loaded else 0.)
	speed += dt*(power-resistance)/inertia
	speed = move_toward(speed,.0,dt*(2.81 if stopped[i] else .018))
	rpm[i] = clampf(speed,-2.87,2.87)
	angle[i] = fposmod(angle[i]+dt*rpm[i],TAU)
	if connected&bit: return
	var output := maxf(.0,absf(rpm[i])-.416)*breeze*.753 if loaded and count==3 and not stopped[i] else 0.
	energy[i] = clampf(energy[i]+dt*(output-.136),.0,STEP_KW)
	if energy[i]>=STEP_KW:
		connected |= bit
		latch(last_actor)
		scatter(hub_q(i),i)

func recount():
	progress(placements+(connected&1)+((connected>>1)&1)+((connected>>2)&1),COUNT+3)

func tick(dt: float):
	var paid: bool = game.finished
	super.tick(dt)
	if paid: step(dt)

func step(dt: float):
	phase = fposmod(phase+dt,500.)
	settle(dt)
	for i in 3: run_hub(i,dt)
	set_blades()
	move_blades()
	recount()

func set_blades():
	var bits := 0
	for j in 9:
		if occupant[j]>=0: bits |= 1<<j
	if shape_mask==bits: return
	shape_mask = bits
	for j in 9:
		var on := bool(bits&(1<<j))
		var b: AnimatableBody3D = blades[j]
		b.visible = on
		b.collision_layer = 1 if on else 0
		skin[j].visible = seats[j]<0

func move_blades():
	for i in 3:
		var n: Node3D = hubs[i]
		if not is_equal_approx(n.rotation.z,angle[i]): n.rotation.z = angle[i]

func refresh():
	super.refresh()
	if occupant.size()!=COUNT: return
	set_blades()
	if game.guest_view: move_blades()
	var mask := 0
	for i in 3:
		var bit := 1<<i
		if pitch[i]: mask |= 1<<(i*2)
		if stopped[i]: mask |= 1<<(i*2+1)
		dials[i].rotation.y = pitch[i]*.964
		for j in 3: fins[i*3+j].rotation.y = pitch[i]*.47
		lights[i].visible = connected&bit
		var fraction: float = energy[i]/STEP_KW
		cables[i].visible = fraction>.006
		if fraction>.006:
			var line: Array = conductors[i]
			stretch(cables[i],line[0],line[0].lerp(line[1],fraction))
		var a := "송전" if connected&bit else "제동" if stopped[i] else "중립" if not pitch[i] else ("정방향" if pitch[i]>0 else "역방향")
		var status := "%s  %d%%"%[a,floori(fraction*100.)]
		if gauges[i].text!=status: gauges[i].text = status
	display_switches(mask)

func tally(p: int) -> String:
	var status := "전력 %d/3   ·   조립 %d/%d"%[completed-carried(),carried(),needed()]
	for i in 3:
		if absf(here(p).z-Z0[i])<11.86:
			status += "   ·   %.1f m/s  %d rpm"%[wind(i),roundi(rpm[i]*60./TAU)]
			break
	return status

func pack_extra(f: PackedFloat32Array):
	super.pack_extra(f)
	f.append_array([phase,connected,pressing])
	for i in 3: f.append_array([angle[i],rpm[i],pitch[i],int(stopped[i]),switch_time[i],energy[i]])

func restore_extra(f: PackedFloat32Array,k: int):
	super.restore_extra(f,k)
	phase = clampf(f[k+4],0.,500.)
	connected = int(f[k+5])&7
	pressing = int(f[k+6])&7
	for i in 3:
		var off := k+7+i*6
		angle[i] = clampf(f[off],0.,TAU+.0001)
		rpm[i] = clampf(f[off+1],-2.87,2.87)
		pitch[i] = clampi(int(f[off+2]),-1,1)
		stopped[i] = bool(f[off+3])
		switch_time[i] = clampf(f[off+4],0.,.39)
		energy[i] = clampf(f[off+5],0.,STEP_KW+.0001)
	recount()
