extends RefCounted
## Only used when the steering or parking pilot detects no progress.
static func probe(s,car):
	var body := KinematicCollision3D.new()
	if car.test_move(car.global_transform,-car.global_basis.z*1.34,body,.003,true,6):
		for k in body.get_collision_count():
			var n = body.get_collider(k)
			var shape = body.get_collider_shape(k)
			print("Blocked ",n," at ",shape.global_position if shape is Node3D else n.global_position," parent ",n.get_parent()," point ",body.get_position(k)," normal ",body.get_normal(k))
	for i in s.traffic.N:
		if s.traffic.centre[i].distance_to(s.flat(car.position))<13.:
			var body_i = s.contacts.users[i]
			print("Nearby ",i," at ",s.traffic.centre[i]," axis ",s.traffic.forward[i]," speed ",s.traffic.pace[i]," back ",body_i.backing," wait ",body_i.retry," body ",body_i.position," target ",s.traffic.limit(i)," shoulder ",s.traffic.shoulder[i])
