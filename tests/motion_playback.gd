extends SceneTree
enum Job {MOVE, HOME}
var job := 5
var failed := false
var players := [Node3D.new(),Node3D.new()]
var sofa := Node3D.new()
var truck := Node3D.new()
var seat := [true,true]
var driver := 0
var street_driver := -1
func in_cab(p: int) -> bool:
	return seat[p] and street_driver!=p
func moving_job() -> bool:
	return true
func seat_z() -> float:
	return -1.16

var target := [Transform3D.IDENTITY,Transform3D.IDENTITY,Transform3D.IDENTITY,Transform3D.IDENTITY]
func _initialize():
	for hz in [60,120,144,165]:
		var v = preload("res://net/guest_view.gd").new()
		var prev := 0.0
		var error := 0.0
		for i in hz*6:
			target[2] = Transform3D(Basis.IDENTITY, Vector3(floori(float(i)*30/hz)*0.2,0,0))
			v.render(self,1.0/hz)
			for p in 2:
				var local: Vector3 = truck.transform.affine_inverse()*players[p].position
				if local.distance_to(Vector3(-.59 if p==driver else .59,1.1,seat_z()))>.001:
					failed = true
			if i==hz*3: driver = 1-driver
			var x:float = truck.position.x
			if i>=hz:
				error += pow((x-prev)*hz-6,2)
			prev=x
		var rms := sqrt(error/(5*hz))
		print(hz," Hz, speed RMS error ",rms," m/s")
		if rms>0.5 or absf(prev-35.8)>0.4:
			failed = true
		for i in hz:
			v.render(self,1.0/hz)
		if truck.transform!=target[2]:
			failed = true
		target[2] = Transform3D(Basis.IDENTITY,Vector3(-30,0,0))
		v.render(self,1.0/hz)
		if truck.transform!=target[2]:
			failed = true
		# Both are seated, but one is driving a separate village vehicle.
		street_driver = 1-driver
		target[street_driver] = Transform3D(Basis.IDENTITY,Vector3(41,1,12))
		v.render(self,.3)
		if players[street_driver].position!=target[street_driver].origin:
			failed = true
		street_driver = -1
		v.restart()
	players[0].free()
	players[1].free()
	truck.free()
	sofa.free()
	print("FAIL motion playback" if failed else "PASS 30 Hz snapshots at four display rates, both seats, driver switch, stop and teleport")
	quit(int(failed))
