extends SceneTree
## All rear-clearance checks go through the same physics shapes and layer
## masks as the live town. No rendering, culling or steering controller.
const Street = preload("res://village/street_physics.gd")
const Body = Street.Body
var flow := Street.new()
var failures := 0
var road := Node3D.new()

func _initialize():
	call_deferred("run")

func check(condition: bool,label: String):
	if condition: return
	print("FAIL ",label)
	failures += 1

func place(role: int,z: float,heading:=0.) -> Body:
	var body := Body.new()
	body.setup(road,role,2.1 if role==Body.CAR else 1.)
	body.put(Transform3D(Basis(Vector3.UP,heading),Vector3(0,0,z)))
	return body

func run():
	root.add_child(road)
	var first := place(Body.CAR,0.)
	var second := place(Body.CAR,-4.32)
	var third := place(Body.CAR,-8.64)
	await physics_frame
	for role in [Body.WALKER,Body.PET,Body.RESIDENT,Body.CAR]:
		var stop := place(role,-8.64-(4.32 if role==Body.CAR else 2.66),PI)
		for body in [first,second,third]:
			body.backing = 0.
			body.retry = 0.
		first.backing = 3.
		first.retry = 3.
		await physics_frame
		check(not flow.can_reverse(first,.0315) and second.backing>0.,"first waits for space")
		check(not flow.can_reverse(second,.0315) and third.backing>0.,"second waits for space")
		check(not flow.can_reverse(third,.0315) and third.backing==0. and stop.backing==0.,"tail aborts for "+str(role))
		check(stop.velocity.is_zero_approx() and stop.drift.is_zero_approx(),"no forced movement")
		stop.free()
	third.retry = 0.
	third.velocity = Vector3.BACK*4.3
	second.backing = 3.
	second.retry = 2.
	check(not flow.can_reverse(second,.0315) and third.backing==0.,"moving car is never ordered into reverse")
	check(flow.can_reverse(third,.0315),"rear space free")
	third.free()
	second.free()
	var parked := CharacterBody3D.new()
	parked.collision_layer = 2
	root.add_child(parked)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.024,1.68,5.52)
	shape.shape = box
	parked.add_child(shape)
	parked.position = Vector3(0,.87,-5.07)
	await physics_frame
	first.backing = 2.8
	check(not flow.can_reverse(first,.0315) and first.backing==0. and parked.velocity.is_zero_approx(),"player car has priority")
	if not failures: print("PASS three-car queue, walker, pet, resident, opposing and moving traffic, parked driver, free exit")
	quit(int(failures>0))
