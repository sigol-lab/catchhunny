extends "res://tests/solo_path.gd"
## F3 was off during unloading. A stationary friend now waits by the
## exit. The helper must find the hall even when it exceeds local sight.
func start():
	await stage(10)
	await reset_pair(Vector3(-1.84,.1,12.), Vector3(-7.77,.05,-32.94))
	await walk_pair("ivy west",1550)
	key(KEY_F2)
	await reset_pair(Vector3(1.84,.10,12.),Vector3(7.14,.05,-50.02))
	await walk_pair("ivy east",1750)
	await reset(11)
	await reset_pair(Vector3(-1.84,.1,12.),Vector3(-9.72,1.0,-60.02))
	await walk_pair("hill west",1880)
	key(KEY_F2)
	await reset_pair(Vector3(1.84,.1,12.),Vector3(1.64,.05,-11.59))
	await walk_pair("hill east",1300)
	print("trips ",trips," largest step ",longest)
	check(trips==4,"all four distant calls")
	check(longest<.18,"continuous approach")
	if not errors: print("PASS F3 after waiting by the partition, hill and obstructed hall")
	quit(int(errors>0))
