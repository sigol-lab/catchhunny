extends RefCounted
## Ship and train riders share the interpolated floor transform, including
## rotation, instead of chasing different world-position snapshots.
const C = preload("res://valley/chapter.gd")
var relative := {}
var targets := {}
var time := .0
var snap := true
var mount_pose := Transform3D.IDENTITY
var showing_between_ticks := false

func clear():
	relative.clear()
	targets.clear()
	time = 0.
	snap = true
	mount_pose = Transform3D.IDENTITY
	showing_between_ticks = false

func frame(g,floor0) -> Array:
	var rows := []
	for i in 2:
		var u = g.current(i)
		if not floor0.crew(g,i) and not (u.on_road(i) and not u.seat[i] and floor0.contains(u.players[i].global_position,.09,1.45)): continue
		var pos := floor0.to_local(u.players[i].global_position) as Vector3
		rows.append([i,roundi(pos.x*100),roundi(pos.y*100),roundi(pos.z*100)])
	var h = g.life.haul
	for j in h.units:
		if h.units[j].rig>=0 or not h.body(j): continue
		var b: RigidBody3D = h.body(j)
		if not floor0.contains(b.global_position,.22,3.22): continue
		var pos: Vector3 = floor0.to_local(b.global_position)
		rows.append([j+2,roundi(pos.x*100),roundi(pos.y*100),roundi(pos.z*100)])
	return rows

static func valid(data) -> bool:
	return C.rows_ok(data,62,[[0,61],[-1500,1500],[-80,440],[-1500,1500]],0)

func read(data: Array):
	targets.clear()
	for row in data: targets[int(row[0])] = Vector3(row[1],row[2],row[3])*.01
	for id in relative.keys():
		if not targets.has(id): relative.erase(id)
	for id in targets:
		if snap or not relative.has(id) or relative[id].distance_squared_to(targets[id])>2.4: relative[id] = targets[id]
	snap = false
	time = 0.

func smooth(dt: float):
	time += dt
	var blend := 1.-exp(-24.*dt)
	for id in targets: relative[id] = relative[id].lerp(targets[id],blend)

func render(g,floor0,carrier: int,display:=false):
	if not is_instance_valid(floor0) or not floor0.is_inside_tree(): return
	# A guest can advance several simulation ticks between two draws.
	# Strapped objects do not show up in relative, so pin them as soon
	# as their floor moves. Ignore other decks and repeated pose packets.
	# On high-refresh clients the 60 Hz simulation may not advance at all
	# between draws. Sample the carrier once, then place all remote bodies
	# relative to it. Only use this pose in the final visual pass.
	var tr: Transform3D = floor0.presented_pose() if display else floor0.global_transform
	showing_between_ticks = display and tr!=floor0.global_transform
	if mount_pose!=tr:
		mount_pose = tr
		var haul = g.life.haul
		for id in haul.units:
			if haul.units[id].rig==carrier and haul.body(id): haul.follow(id,display)
	for k in relative:
		var n: Node3D
		if k<2:
			var u = g.current(k)
			if not u.on_road(k) or u.seat[k]: continue
			n = u.players[k]
		else:
			n = g.life.haul.body(k-2)
			if not n or g.life.haul.units[k-2].rig>=0: continue
		if is_instance_valid(n) and n.is_inside_tree():
			n.global_position = tr*relative[k]
