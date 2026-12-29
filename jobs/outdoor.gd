extends "res://jobs/events.gd"
## Interchangeable pieces find a free berth by their type, not by their
## original index. The actual object keeps its identity through transport.
const COUNT := 15
var seats := PackedInt32Array()
var occupant := PackedInt32Array()
var group_id := PackedInt32Array()
var zones := PackedFloat32Array()
var placed := -1
var placements := 0

func install_resident(j: int):
	seats[j] = j
	occupant[j] = j
	placements += 1
	super.install_resident(j)

func carried() -> int:
	return placements-onsite.size()

func supplied_in(kind: int) -> int:
	var amount_here := 0
	for j in onsite:
		if group_id[j]==kind: amount_here += 1
	return amount_here

func station(q: Vector3,kind: int,text: String,color: String,range0:=1.58,width:=3.72,depth:=2.44):
	seats.append(-1)
	occupant.append(-1)
	group_id.append(kind)
	zones.append(range0)
	slot_tag(q,text,color,width,depth)

func match_seat(j: int) -> int:
	var pos := goods[j].position
	var best := INF
	var found := -1
	for k in COUNT:
		if occupant[k]>=0 or group_id[j]!=group_id[k]: continue
		var v := pos-center(k)
		if absf(v.y)>.79: continue
		var d := v.x*v.x+v.z*v.z
		if d>=zones[k]*zones[k] or d>=best: continue
		best = d
		found = k
	return found

func seated(j: int,k: int):
	seats[j] = k
	occupant[k] = j
	placements += 1
	pin(j,FIXED,Transform3D(Basis.IDENTITY,center(k)))
	latch(last_owner.get(j,last_actor))

func settle(dt: float):
	for j in COUNT:
		if state[j]!=LOOSE or hand.has(j): continue
		var k := match_seat(j)
		if resting(j,dt,k>=0,.32): seated(j,k)

func refresh():
	if occupant.size()!=COUNT or placed==placements: return
	placed = placements
	for i in COUNT: tags[i].visible = occupant[i]<0

func total_in(kind: int) -> int:
	var n := 0
	for i in seats.size():
		if group_id[i]==kind and seats[i]!=-1: n += 1
	return n

func pack_extra(f: PackedFloat32Array):
	for block0 in 4:
		var bits := 0
		for i in 4:
			var j := 4*block0+i
			if j<seats.size(): bits |= (seats[j]+1)<<(i*4)
		f.append(bits)

func restore_extra(f: PackedFloat32Array,k: int):
	placements = 0
	seats.fill(-1)
	occupant.fill(-1)
	for i in seats.size():
		var d := ((int(f[k+i/4])>>(4*(i%4)))&15)-1
		if d<0 or d>=COUNT or state[i]!=FIXED or occupant[d]>=0 or group_id[d]!=group_id[i]: continue
		placements += 1
		occupant[d] = i
		seats[i] = d
	placed = -1
