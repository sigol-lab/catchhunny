extends "res://jobs/field.gd"
## Physical contracts share the ordinary street, freight, saves and payout.
## A correct end pose can be achieved by dropping, pulling, tipping a bed or
## pushing; only the actual load and its resting pose matter.
const R = preload("res://village/addresses.gd")
const OAK := "996344"
const STONE := "88959a"
var goals: Array[Vector3] = []
var tags: Array[Node3D] = []
var labels: Array[Label3D] = []
var marked_done := -1
var phase_hint := ""
var feet_on := [0.,0.]
var loose_flags := {}
var sensitive := {}
var last_owner := {}

# Stock already at the destination on a new, shorter booking. Keep every
# stable ID and functional station in the snapshot. The regular placement
# rules still see a physical piece, but neither credit nor a latch is sent.
const SUPPLIED := {
	50:[3,4,5,9], 51:[9,10,11], 52:[4,6,8,9], 53:[2,6,10],
	54:[1,4,7,10], 55:[5,6,7,8,9], 56:[7,9,11,12,13],
	57:[4,6,8,10,12,14], 58:[3,6,9,10,11,12], 59:[2,5,8,9,11,13],
	60:[6,7,8,12,13,14], 61:[6,7,8,9,10,11], 62:[0,1,2,8,9],
	63:[1,4,7,9,10,11], 64:[1,3,6,8,11,13]
}
var onsite: Array = []

func prepare_order():
	if not game.light_order or not onsite.is_empty(): return
	onsite = SUPPLIED.get(order_id,[])
	for j in onsite: install_resident(j)
	progress(onsite.size(),total)

func install_resident(j: int):
	pin(j,FIXED,Transform3D(Basis.IDENTITY,center(j)))

func progress(count: int,overall: int):
	super.progress(maxi(0,count-onsite.size()),overall-onsite.size())

func needed() -> int:
	return goals.size()-onsite.size()

func net_fixed_count() -> int:
	return count_fixed()-onsite.size()

func foundation(col: String,style: String):
	var dimensions: Array = R.LOTS[order_id]
	await build_land(dimensions[0],dimensions[2],col,style)
	if discarded: return
	for k in R.vehicles(order_id).size():
		var kind: int = R.vehicles(order_id)[k]
		if slice_until and await stage_model(kind): return
		spawn(kind,vehicle_bay(k))
	controls = "좌클릭  잡기 · 놓기    N  마을 수첩    R  바로 세우기"
	pair_start(at(0,area.y-6.),1.41,PI)

func vehicle_bay(k: int) -> Vector3:
	return at((area.x-4.5)*(1 if k==0 else -1),area.y-6.7)

func placard(base: Vector3,words: String,tint: String,width:=3.26):
	for side in [-1,1]:
		post(land,base+Vector3(side*width*.37,.765,0),.069,1.53,OAK)
	box(land,base+Vector3.UP*1.48,Vector3(width,.728,.183),tint,.073)
	var node := sign_at(land,base+Vector3(0,1.509,.116),words,tint,.0076)
	node.billboard = BaseMaterial3D.BILLBOARD_DISABLED

func rail(a: Vector3,b: Vector3,metal:=false,blocker:=true):
	var delta := b-a
	if delta.length()<.08: return
	var n := ceili(delta.length()/2.3)
	var mat := IRON if metal else OAK
	for k in n+1:
		post(land,a.lerp(b,float(k)/n)+Vector3.UP*.58,.059,1.16,mat)
	for h in [.36,1.11]:
		var line := cord(land,mat,.095)
		stretch(line,a+Vector3.UP*h,b+Vector3.UP*h)
	if blocker:
		var angle := Basis(Quaternion(Vector3.BACK,delta.normalized()))
		var fence0: CollisionShape3D = game.solid(ground,(a+b)*.5+Vector3.UP*.55,Vector3(.105,1.099,delta.length()))
		fence0.basis = angle

# A continuous inclined collision surface under visible treads. A person,
# an unsupported crate and the extended end of a fork use the same ramp.
func flight(a: Vector3,b: Vector3,width: float,tone: String,treads:=false):
	var p := (a+b)*.5
	var d := b-a
	var rise := d.y
	var axis := d.normalized()
	var side := Vector3.UP.cross(axis).normalized()
	var tilt := Basis(side,axis.cross(side).normalized(),axis)
	var mid := p-tilt.y*.134
	var dim := Vector3(width,.268,d.length()+.09)
	box(land,mid,dim,tone,.046).basis = tilt
	game.solid(ground,mid,dim).basis = tilt
	var count := ceili(absf(rise)/.145) if treads else ceili(d.length()/1.32)
	for j in count:
		var foot := a.lerp(b,(j+.5)/count)
		if treads:
			var step0 := box(land,foot-Vector3.UP*.072,Vector3(width,.118,Vector2(d.x,d.z).length()/count+.018),"bf9368" if j%2 else "d4a779",.016)
			step0.rotation.y = atan2(d.x,d.z)
		else:
			var band := box(land,foot+tilt.y*.018,Vector3(width-.1,.025,.088),"ecdaab",.01)
			band.basis = tilt

func slot_tag(pos: Vector3,label: String,tint: String,width:=3.,depth:=2.4,height:=1.65) -> Node3D:
	var root := group(pos)
	var node := sign_at(root,Vector3.UP*height,label,tint,.0059)
	tags.append(root)
	labels.append(node)
	for side in [-1,1]:
		box(root,Vector3(side*width*.5,.039,0),Vector3(.097,.048,depth),tint,.021)
		box(root,Vector3(0,.041,side*depth*.5),Vector3(width,.049,.092),tint,.024)
	goals.append(pos)
	return root

func center(j: int) -> Vector3:
	return goals[j]+Vector3.UP*(dims[j].y*.5+.057)

func inside(j: int,radius:=1.57,y_range:=1.26) -> bool:
	var gap: Vector3 = goods[j].position-center(j)
	return gap.x*gap.x+gap.z*gap.z<=radius*radius and absf(gap.y)<y_range

func fix(j: int,yaw:=0.):
	pin(j,FIXED,Transform3D(Basis(Vector3.UP,yaw),center(j)))
	latch(last_owner.get(j,last_actor))

func count_fixed() -> int:
	return state.count(FIXED)

func tally(_pn: int) -> String:
	return (phase_hint+"   ·   " if phase_hint else "")+"%d / %d"%[completed,total]

func refresh():
	if goods.size()!=goals.size(): return
	var n := count_fixed()
	if n==marked_done: return
	marked_done = n
	for j in tags.size(): tags[j].visible = state[j]!=FIXED

func rest_zone(j: int,radius: float,y_range:=.72) -> bool:
	return inside(j,radius,y_range) and goods[j].basis.y.y>.86

func take(pn: int,j: int):
	super.take(pn,j)
	last_owner[j] = pn

func can_carry(pn: int,j: int) -> bool:
	return super.can_carry(pn,j) and not loose_flags.has(j)

func recover(pn: int):
	var j: int = hand[pn] if hand[pn]>=0 else nearest(pn)
	if j<0 or state[j]!=LOOSE or hand[1-pn]==j:
		super.recover(pn)
		return
	# Re-level the item on the current deck, not through the floor below it.
	var b := goods[j]
	var start := b.position+Vector3.UP*.15
	var ray := Space.ray(self,start,start+Vector3.DOWN*(dims[j].length()+2.7),1)
	var floor0 := get_world_3d().direct_space_state.intersect_ray(ray)
	var dest := b.position
	var base: float = to_local(floor0.position).y if not floor0.is_empty() else maxf(0.,b.position.y-dims[j].y*.5)
	dest.y = base+dims[j].y*.5+.117
	var pose := Transform3D(Basis(Vector3.UP,b.rotation.y),dest)
	if base>=0.: pin(j,LOOSE,pose)
	else: return_item(j)

func speed(pn: int) -> float:
	var j: int = hand[pn]
	if j<0 or not heavy(j): return super.speed(pn)
	var ratio := clampf(47./goods[j].mass,.66,1.13)
	return (.79 if high[pn] else 1.)*ratio*(2.55 if hand[1-pn]==j else 1.07)

# Preserve a load's rotation and act at the actual handles. There is no
# angular lock on a two-person ascent. A soft restoring moment damps roll
# while allowing one end to climb ahead or slip around a corner.
func carry(pn: int,dt: float):
	var j: int = hand[pn]
	if j<0: return
	if not heavy(j) and not sensitive.has(j):
		super.carry(pn,dt)
		return
	var b := goods[j]
	var side: int = grip_side[pn]
	var pair: bool = hand[1-pn]==j
	var firm := pair or not heavy(j)
	var arm: Vector3 = grab_point(j,side)-b.position
	var lead: Vector3 = here(pn)+Vector3.UP*(maxf(1.10,dims[j].y*.5+.52) if firm else .88)
	if heavy(j): lead -= b.basis.x*side*.72
	else: lead += actor(pn).basis.z*1.11
	if high[pn]: lead.y += .69
	var error := lead-b.position-arm
	var velocity := b.linear_velocity+b.angular_velocity.cross(arm)
	var gain: float = (.5 if pair else 1.)*b.mass
	var acceleration := (error*48.-velocity*10.3+Vector3.UP*9.81).limit_length(24.5)
	acceleration.y = minf(acceleration.y,21.6 if firm else 7.0)
	b.apply_force(acceleration*gain,arm)
	var restoring := b.basis.y.cross(Vector3.UP)*(5.8 if firm else 1.61)
	if not heavy(j):
		restoring.y = wrapf(turned[pn]*PI*.5-b.rotation.y,-PI,PI)*7.
	var lean := b.angular_velocity
	lean.y *= .21 if pair else .65
	b.apply_torque((restoring-lean*1.64)*gain)
	strained[pn] = strained[pn]+dt if error.length_squared()>6.6 else 0.
	if strained[pn]>.71: unhold(pn)
