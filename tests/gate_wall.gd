extends "res://tests/rig_dynamics.gd"
## The floor and a narrow obstacle share a StaticBody. A shortcut that
## skips the whole collider would let the blades pass the wall as well.
func start():
	setup_pair()
	g.book.memory_only = true
	peer.book.memory_only = true
	g.started = true
	g.online = true
	await stage_site(g.Job.VILLAGE)
	var fork: Rig = yard.rigs[8]
	line(fork,Vector3(-114,0,114.5))
	await board(fork,0)
	var bundle := StaticBody3D.new()
	yard.add_child(bundle)
	bundle.collision_layer = 1
	var pos := fork.position
	g.solid(bundle,pos+Vector3(0,-.51,-10.),Vector3(8,1.02,12)).set_meta(&"base_floor",true)
	var blade: Array = fork.contacts.links[0]
	var low := fork.contacts.pose(blade).origin
	var stop := Vector3(low.x,low.y,pos.z-9.)
	var wall: CollisionShape3D = g.solid(bundle,stop,Vector3(1.85,.35,.048))
	await advance(4)
	await drive(Vector2.UP,218)
	var d := fork.contacts.pose(blade).origin.z-stop.z
	print("Gate wall gap ",d," blocked ",fork.dynamics.blocked," travel ",pos.z-fork.position.z)
	check(fork.dynamics.blocked and d>.79 and d<1.02 and pos.z-fork.position.z>4.1,"passed overlapping floor, stopped at 48 mm panel")
	wall.disabled = true
	await advance(3)
	await drive(Vector2.UP,120)
	check(fork.position.z<stop.z-.1 and not fork.dynamics.blocked,"no stale barrier after opening")
	if not errors: print("PASS crossed coplanar seam, stopped on a 48 mm wall on the same body, cleared after opening")
	quit(int(errors>0))
