extends RefCounted
## Inertial frame riding with the van. Feed delta-v, including real crash
## impulses, through Coulomb friction. Each body sweeps both axes against
## fixed pieces, the other moving furniture and the hatch before moving on.
const Art = preload("res://valley/caravan.gd")
var bodies := []
var seat := -1
var belt := true
var rider := -1
var flip := 0.
var bounce := 0.
var speed0 := Vector3.ZERO
var pose0 := Transform3D.IDENTITY
var sleeping := true
var changed := false
var waking := true
var occupied := false
var clock := 0.
var cabin_at := Vector2.ZERO
var braked := 0.

static func halves(k: int,q: int) -> Vector2:
	var info: Array = Art.PIECES[k]
	return Vector2(info[2],info[1])*.005 if q%2 else Vector2(info[1],info[2])*.005

static func allowed(rows: Array) -> bool:
	for i in rows.size():
		var a: Array = rows[i]
		var p := Vector2(a[1],a[2])
		var size := halves(a[0],a[3])*100.
		if absf(p.x)+size.x>135.01 or absf(p.y)+size.y>192.01: return false
		for j in i:
			var b: Array = rows[j]
			var gap := (Vector2(b[1],b[2])-p).abs()+Vector2(.01,.01)
			var space := size+halves(b[0],b[3])*100.
			if gap.x<space.x and gap.y<space.y: return false
	return true

func setup(rows: Array):
	bodies.clear()
	seat = -1
	for row: Array in rows:
		var pos := Vector2(row[1],row[2])*.01
		if seat<0 and row[0] in [2,5]: seat = bodies.size()
		bodies.append({"at":pos,"to":pos,"v":Vector2.ZERO,"radius":halves(row[0],row[3]),"kg":float(Art.PIECES[row[0]][4]),"pin":bool(row[4]),"k":row[0],"turn":row[3]})
	bodies.append({"at":Vector2.ZERO,"to":Vector2.ZERO,"v":Vector2.ZERO,"radius":Vector2(.187,.187),"kg":66.,"pin":true,"k":-1,"turn":0})
	flip = 0.
	braked = 0.
	waking = true
	changed = true
	place_seat()

func place_seat():
	if bodies.is_empty(): return
	var a: Dictionary = bodies.back()
	a.pin = true
	a.v = Vector2.ZERO
	if seat>=0:
		a.at = bodies[seat].at
		a.turn = bodies[seat].turn
	else:
		a.at = Vector2(.82,1.57)
		a.turn = 2
	a.to = a.at

func toggle():
	belt = not belt
	if belt:
		flip = 0.
		place_seat()
	changed = true

func snapshot(source: Array) -> Array:
	var d := source.duplicate(true)
	if d.size()+1!=bodies.size(): return d
	for k in d.size():
		var at: Vector2 = bodies[k].at
		d[k][1] = roundi(at.x*100.)
		d[k][2] = roundi(at.y*100.)
	return d if allowed(d) else source

func sweep(j: int,axis: int,seconds: float,extent:=Vector2(1.35,1.92)):
	var b: Dictionary = bodies[j]
	var velocity: float = b.v[axis]
	if absf(velocity)<.00001: return
	var direction := signf(velocity)
	var size: float = b.radius[axis]
	var edge := extent[axis]-size
	var reach = edge-direction*b.at[axis]
	var nearest := -1
	for k in bodies.size():
		if j==k: continue
		var other: Dictionary = bodies[k]
		if other.k<0 and other.pin: continue
		if (j==seat and other.k<0) or (b.k<0 and k==seat): continue
		if absf(b.at[1-axis]-other.at[1-axis])>=b.radius[1-axis]+other.radius[1-axis]-.00001: continue
		var range0: float = direction*(other.at[axis]-b.at[axis])-size-other.radius[axis]
		if range0>=-.0001 and range0<reach:
			reach = maxf(0.,range0)
			nearest = k
	var distance := absf(velocity)*seconds
	b.at[axis] += minf(distance,maxf(0.,reach))*direction
	if distance>reach:
		var impact := absf(velocity)
		if nearest>=0 and not bodies[nearest].pin:
			var other: Dictionary = bodies[nearest]
			var closing: float = (velocity-other.v[axis])*direction
			if closing<=0: return
			var normal: float = closing*1.14/(1./b.kg+1./other.kg)
			b.v[axis] -= direction*normal/b.kg
			other.v[axis] += direction*normal/other.kg
			impact = closing
		else:
			b.v[axis] *= -.106 if impact>.26 else 0.
		if b.k==-1 or (nearest>=0 and bodies[nearest].k==-1):
			bounce = maxf(bounce,minf(1.,impact*.21))

func run(r,dt: float):
	if dt<=0. or bodies.is_empty(): return
	var flow: Vector3 = -r.global_basis.z*r.speed
	if rider!=r.rider:
		rider = r.rider
		belt = true
		place_seat()
		changed = true
		flip = 0.
	var dv: Vector3 = r.global_basis.inverse()*(speed0-flow)
	if waking or pose0.origin.distance_squared_to(r.global_position)>16.: dv = Vector3.ZERO
	speed0 = flow
	pose0 = r.global_transform
	waking = false
	var impulse := Vector2(dv.x,dv.z).limit_length(13.)
	var hits := false
	var body: Dictionary = bodies.back()
	if rider>=0 and not belt and body.pin and impulse.length()>dt*4.9:
		body.pin = false
		braked = .8
		changed = true
	braked = maxf(0.,braked-dt)
	bounce = move_toward(bounce,0.,dt*1.48)
	if sleeping and impulse.length()<dt*1.5 and body.pin: return
	var drift: Vector3 = r.global_basis.inverse()*Vector3.DOWN*9.81*dt
	var transfer := impulse+Vector2(drift.x,drift.z)
	for b in bodies:
		if b.pin: continue
		b.v = (b.v+transfer).move_toward(Vector2.ZERO,dt*(2.42 if b.k>=0 else 2.93))
		b.v = b.v.limit_length(9.42)
		if b.v.length_squared()>.000001: hits = true
	if hits:
		var count := clampi(ceili(dt*100.),1,8)
		for index in count:
			for i in bodies.size():
				if bodies[i].pin: continue
				sweep(i,index%2,dt/count)
				sweep(i,1-index%2,dt/count)
		changed = true
	if body.pin: place_seat()
	else:
		var prior := flip
		flip += body.v.y*dt*3.14
		if body.v.length_squared()<.018:
			flip = rotate_toward(flip,0.,dt*2.)
		if not is_equal_approx(prior,flip): changed = true
	sleeping = not hits

func chair(r) -> Transform3D:
	var a: Dictionary = bodies.back()
	var up := .043
	if a.pin and seat>=0: up = .154 if bodies[seat].k==2 else .047
	if not a.pin: up += .318+absf(sin(flip))*.107+bounce*.116
	var pivot := Basis(Vector3.UP,a.turn*PI*.5)
	var roll := Basis(Vector3.RIGHT,flip)
	var offset := Vector3(a.at.x,up,a.at.y)
	if not a.pin: offset += (Vector3.UP-roll.y)*.304
	return r.shell.global_transform*Transform3D(roll*pivot,Art.ORIGIN+offset)

func network() -> Array:
	var packet := [rider,int(belt),int(bodies.is_empty() or bodies.back().pin),roundi(wrapf(flip,-PI,PI)*1000),roundi(bounce*100)]
	for b in bodies:
		packet.append(roundi(b.at.x*1000))
		packet.append(roundi(b.at.y*1000))
	return packet

func receive(row: Array,snap: bool):
	if row.size()!=5+2*bodies.size() or bodies.is_empty(): return
	rider = int(row[0])
	belt = bool(row[1])
	bodies.back().pin = bool(row[2])
	flip = row[3]*.001
	bounce = row[4]*.01
	for i in bodies.size():
		var b: Dictionary = bodies[i]
		b.to = Vector2(row[5+i*2],row[6+i*2])*.001
		if snap: b.at = b.to

func smooth(dt: float):
	var factor := 1.-exp(-dt*24.)
	for b in bodies:
		if b.at!=b.to:
			b.at = b.to if b.at.distance_squared_to(b.to)<.000001 else b.at.lerp(b.to,factor)
