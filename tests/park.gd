extends "res://tests/field_replay.gd"

const ORDER := [0,1,2,3,4,5,7,8,6,11,9,10]

func crank(k: int):
	action(0,"grab")
	check(s.driver==0,"control")
	action(0,"strap")
	check(not s.locked,"disengage")
	for i in 360:
		var delta := wrapf(-k*s.DELTA-s.phase,-PI,PI)
		if absf(delta)<0.054 and absf(s.angular)<0.217:
			break
		g.motion[0] = Vector2(clampf(delta*2.74-s.angular*0.24,-0.89,0.89),0)
		await advance()
	stop(0)
	action(0,"strap")
	check(s.locked and s.engaged()==k,"lock "+str(k))
	action(0,"grab")
	await advance(10)

func run():
	await begin(32)
	if from_town:
		# The straight line to the crank cuts through a stack of new seats.
		await walk(at(-1.19,18.5),at(1.19,18.5))
	for k in s.COUNT:
		await walk(s.CONTROL,at(2.38,4.63))
		if k>0:
			await crank(k)
		await walk(s.support(0),s.support(1))
		action(0,"punch")
		action(1,"punch")
		check(s.state[k+s.COUNT]==s.RACK,"release old")
		await advance(19)
		await one(1,at(1.22,0.65))
		action(1,"grab")
		check(s.hand[1]==k+s.COUNT,"take old")
		var j: int = [0,1,2,3,5,6,4,7][k] if s.COUNT==8 else ORDER[k]
		var rack: Vector3 = s.shelf(j)
		await walk(at(-2.21,10.48),s.SALVAGE+at(-0.72,0))
		await advance(19)
		action(1,"grab")
		check(s.state[k+s.COUNT]==s.FIXED,"return old")
		var x := at(1.91,0)
		var mid := at(rack.x,rack.z-2.21)
		await walk(mid-x,mid+x)
		await walk(rack-x,rack+x)
		action(0,"grab")
		action(1,"grab")
		check(s.hand==[j,j],"pick")
		await advance(19)
		await walk(mid-x,mid+x,0.27)
		await walk(at(-1.91,10.51),at(1.91,10.51),0.28)
		await walk(s.support(0),s.support(1),0.22)
		await advance(24)
		action(0,"grab")
		check(s.paired[k]==j,"mount")
		await advance(13)
		for turn in s.notch(k):
			action(0,"strap")
			await advance(6)
		action(0,"punch")
		check(int(s.amount[j])%4==0,"loose")
		for p in 2:
			g.acting[1-p] = true
			action(1-p,"grab")
			await advance(13)
			action(p,"punch")
			await advance(12)
			stop(1-p)
		check(s.fixed_at(k),"pin")
		if k==s.pairs_needed-1:
			save_resume()
			check(s.fixed_at(k),"resume pins")
		if k%3==0:
			print("Bay ",k," at ",floori(g.elapsed))
	await walk(s.CONTROL,at(2.34,4.76))
	check(not s.ready_for_test(),"missing supports")
	var width: int = s.pairs_needed/2
	for k in width:
		var a: Vector3 = s.dial_stock(k)
		var b: Vector3 = s.dial_stock(k+width)
		await walk(at(-11.26,7.67),at(11.26,7.67))
		await walk(at(-11.46,-33.44),at(11.46,-33.44))
		await walk(a+at(0,1.29),b+at(0,1.29))
		action(0,"grab")
		action(1,"grab")
		check(s.hand==[s.COUNT*2+k,s.COUNT*2+width+k],"balance parts")
		await advance(21)
		await walk(at(-12.46,-31.8),at(12.46,-31.8))
		await walk(at(-12.12,-8.4),at(12.12,-8.4))
		await walk(s.base(k)+at(0,-0.95),s.base(k+width)+at(0,-0.95))
		await advance(21)
		action(0,"grab")
		action(1,"grab")
		check(s.loaded(k) and s.loaded(k+width),"balance")
		await advance(12)
	# The job may end with either worker still holding the crank.
	var operator := int(variant)
	var mate := 1-operator
	var watch := at(2.34,4.76)
	if operator:
		await walk(at(-7.42,7.08),watch)
		await one(1,s.CONTROL)
		await one(0,watch)
	else:
		await walk(s.CONTROL,watch)
	check(s.ready_for_test(),"pairs")
	action(operator,"grab")
	action(operator,"punch")
	sync()
	check(s.driver==operator and peer.site.driver==operator,"same lever on both screens")
	await advance(125)
	check(s.trial and s.lap>0.0,"start")
	await one(mate,s.support(1))
	var lap: float = s.lap
	await advance(23)
	check(is_equal_approx(s.lap,lap),"safety stop")
	await one(mate,watch)
	await advance(1160)
	check(s.lap>=TAU,"complete revolution")
	sync()
	check(g.finished and s.driver<0 and peer.site.driver<0 and s.locked and not s.trial,"disengage after trial")
	# A delayed click, dial and test arriving after payment cannot
	# reclaim the crank or change the paid state.
	for key in ["grab","strap","punch"]: action(operator,key)
	await advance(5)
	sync()
	check(s.driver<0 and peer.site.driver<0 and s.locked and not s.trial and s.lap>=TAU,"late lever input")
	var was := pos(operator)
	g.motion[operator] = Vector2.DOWN
	await advance(29)
	stop(operator)
	print("Park exit by ",operator," after final rotation ",pos(operator).distance_to(was))
	check(pos(operator).z>was.z+.91,"walking away without a hidden release")
	await end()
