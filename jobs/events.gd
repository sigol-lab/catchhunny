extends "res://jobs/route_job.gd"
## A worker, a loose parcel and an axle can operate the same foot switch.
## Its position is local to this ticket even when the second contract moves.
var burst_root: Node3D
var burst_age := -1.
var burst_span := 0.
var flash_index := 0
var lamps := []
var powered := -1
var time_here := 0.

var name_plates := {}

func physical(j: int):
	super.physical(j)
	if not name_plates.has(j):
		var names := []
		for piece in skin[j].get_children():
			if piece is Label3D: names.append(piece)
		name_plates[j] = names
	for label in name_plates[j]: label.visible = state[j]!=FIXED

func pressed_on(spot: Vector3,w:=1.5,d:=1.25) -> bool:
	for p in 2:
		if not game.seat[p]:
			var q := here(p)-spot
			if absf(q.x)<w and absf(q.z)<d and absf(q.y)<.42: return true
	for j in goods.size():
		if state[j]!=LOOSE or hand.has(j): continue
		var b := goods[j]
		var a := b.position-spot
		if absf(a.x)<w+dims[j].x*.36 and absf(a.z)<d+dims[j].z*.36 and a.y<dims[j].y*.5+.32 and a.y>-.16 and b.linear_velocity.length_squared()<4.6: return true
	if car_on(rigs,spot,w,d): return true
	return game.parked_town and car_on(game.parked_town.rigs,spot,w,d)

func car_on(fleet: Array,spot: Vector3,w: float,d: float) -> bool:
	for r in fleet:
		if not r.available or not r.visible or not r.collision_layer: continue
		var q: Vector3 = r.to_local(to_global(spot))
		if absf(q.x)<r.spec[0]*.46+w and absf(q.z)<r.spec[1]*.475+d and absf(q.y)<.39: return true
	return false

func switch_pad(pt: Vector3,caption: String,paint: String):
	pad(pt,3.,2.5,"554c49",paint)
	for x in [-1.,1.]:
		box(land,pt+at(1.28*x,0,.057),Vector3(.121,.067,1.46),paint)
	var led := post(self,pt+Vector3.UP*.099,.68,.13,paint)
	lamps.append(led)
	post(land,pt+Vector3.UP*.174,.43,.039,OAT)
	sign_at(land,pt+Vector3.UP*.85,caption,INK,.0061)

func display_switches(bits: int):
	if powered==bits: return
	powered = bits
	for i in lamps.size():
		lamps[i].material_override = game.lens("62d992" if bits&(1<<i) else "faac3c",1.28)

func swag(parent: Node3D,a: Vector3,b: Vector3,tint: String,n:=12,dip:=.41,lights:=false):
	var prior := a
	for i in n:
		var t := (i+1.)/float(n)
		var next := a.lerp(b,t)+Vector3.DOWN*dip*sin(t*PI)
		var wire := cord(parent,INK if lights else tint,.044)
		stretch(wire,prior,next)
		var pos := prior.lerp(next,.51)+Vector3.DOWN*.094
		if lights:
			orb(parent,pos,Vector3(.13,.179,.13),tint)
		else:
			box(parent,pos,Vector3(.187,.271,.039),[tint,OAT,SEA,"ef917e"][i%4]).rotation.y = -atan2(b.z-a.z,b.x-a.x)
		prior = next

func scatter(pos: Vector3,index: int,seconds:=2.6):
	if not is_visible_in_tree() or not ("cam" in game) or not game.cam or game.cam.global_position.distance_squared_to(to_global(pos))>12100.: return
	if not is_instance_valid(burst_root):
		burst_root = group()
		for i in 58:
			var paper := box(burst_root,Vector3.ZERO,Vector3(.074,.136,.024),[OAT,RED,GOLD,"f596aa",SEA,SKY][i%6],.007)
			paper.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	burst_root.position = pos
	burst_age = 0.
	burst_span = seconds
	flash_index = index
	burst_root.show()

func animate(dt: float):
	time_here += dt
	super.animate(dt)
	if burst_age<0.: return
	burst_age += dt
	if burst_age>burst_span:
		burst_age = -1.
		burst_root.hide()
		return
	var f := burst_age/burst_span
	for i in burst_root.get_child_count():
		var a := i*2.39+flash_index*.314
		var k := 1.+.71*sin(i*4.842)
		var pos := Vector3(cos(a)*k*.7,1.47+cos(7.14*i)*.48,sin(a)*k*.68)
		var particle: Node3D = burst_root.get_child(i)
		particle.position = pos*(1.-exp(-f*3.7))*4.-Vector3.UP*(f*f*9.32)
		particle.rotation = Vector3(i+11.8*f,6.5*f,3.*i+16.7*f)
		particle.visible = particle.position.y> -burst_root.position.y

func blossom(parent: Node3D,pt: Vector3,tint: String,r:=.104):
	for j in 5:
		var a := j*.4*PI
		orb(parent,pt+Vector3(cos(a),sin(a),0)*r,Vector3(1.39,1.4,.88)*r,tint)
	orb(parent,pt+Vector3.BACK*r*.34,Vector3.ONE*r*1.16,GOLD)
