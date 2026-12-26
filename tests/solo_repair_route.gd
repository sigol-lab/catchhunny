extends "res://tests/solo_path.gd"
## A player at the service job entrance calls a helper from one of
## three rooms. The openings in the long partitions are off centre.
func start():
	await stage(38)
	await reset_pair(Vector3(-1.84,.05,77.94), Vector3(13.83,.05,24.30))
	await walk_pair("bath east",1600)
	key(KEY_F2)
	await reset_pair(Vector3(1.84,.05,77.94), Vector3(16.19,.05,24.30))
	await walk_pair("bath right",1600)
	await reset(39)
	await reset_pair(Vector3(1.84,.05,77.94), Vector3(23.21,.05,19.47))
	await walk_pair("kitchen east",1750)
	key(KEY_F2)
	await reset_pair(Vector3(-1.84,.05,77.94), Vector3(-26.81,.05,11.69))
	await walk_pair("kitchen west",1900)
	print("trips ",trips," largest step ",longest)
	check(trips==4,"all four distant calls")
	check(longest<.18,"continuous approach")
	if not errors: print("PASS F3 through three long repair bays")
	quit(int(errors>0))
