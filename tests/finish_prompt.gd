extends "res://tests/solo.gd"
## The final pane or last lamp can pay while the operator is still
## supported. Recreate just that instant and use actual keyboard input.
func start():
	await stage(20)
	var s = g.site
	var base: Vector3 = s.base(0)
	g.players[0].position = base+Vector3(1.2,0,1.15)
	key(KEY_F)
	await frames(4)
	check(s.aboard[0],"mount")
	s.cable = [1.5,1.5]
	g.finished = true
	await frames(4)
	check(g.hint.visible and g.hint.text.contains("내려오고"),"show automatic return "+g.hint.text)
	key(KEY_F)
	await frames(3)
	check(s.aboard[0],"cannot exit at height")
	await frames(55)
	check(s.cable.max()<.02 and g.hint.text.contains("F  승강대"),"ready to leave "+g.hint.text)
	g.binds.bound.ride = KEY_J
	await frames(2)
	check(g.hint.text.contains("J  승강대"),"rebind")
	key(KEY_J)
	await frames(4)
	check(not s.aboard[0] and g.players[0].collision_layer==8 and not g.hint.text.contains("승강대"),"back on ground")
	await reset(38)
	s = g.site
	s.slot[0] = 0
	s.state[0] = s.RESTING
	s.climber[0] = 0
	g.players[0].position = s.platform(0,0)+Vector3.UP*2.13
	g.finished = true
	await frames(4)
	check(g.hint.visible and g.hint.text.contains("F  사다리"),"ladder "+g.hint.text)
	key(KEY_F)
	await frames(24)
	check(s.climber[0]<0 and not g.hint.text.contains("사다리"),"off ladder")
	if not errors: print("PASS finish hint, descending deck, early F, rebound exit, service ladder and walk away")
	quit(int(errors>0))
