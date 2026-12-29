extends "res://tests/field_replay.gd"
# Put workers at the contact points. Simulate sustained inputs in 100 ms
# increments for stationary work. Moving cargo uses full physics steps.
func stand(p: int,pt: Vector3,on:=true):
	g.players[p].position = Vector3(pt.x,0.06,pt.z)
	g.players[p].force_update_transform()
	g.sprinting[p] = on
	g.acting[p] = on

func hold_at(pt: Vector3,n: int):
	stand(0,pt)
	for i in n:
		s.step(0.1)

func start_lot(id: int):
	stand(0,Vector3.ZERO,false)
	stand(1,Vector3.ZERO,false)
	choose(6)
	choose(id)
	check(g.job==id,"switch jobs "+str(id))
	s = g.site
	for rig in s.rigs:
		rig.available = false
		rig.position = at(2400,2400)
		rig.force_update_transform()
	await advance(3)
	sync()

func run():
	await begin(12)
	for id in [12,13]:
		await start_lot(id)
		var car = s.goods[0]
		var start: Vector3 = car.position
		stand(0,start+at(0,2.35))
		await advance(15)
		check(car.position.is_equal_approx(start),"chocked vehicle")
		for side in [-1,1]:
			stand(0,start+car.basis*at(1.57*side,1.),false)
			action(0,"punch")
		action(0,"strap")
		stand(0,start+at(0,2.35))
		await advance(45)
		check(car.position.z<start.z-0.1,"manual shove "+str([car.position,start,s.brakes[0],s.neutral[0]]))
		stand(0,at(0,10),false)
		s.pin(0,s.LOOSE,Transform3D(Basis.IDENTITY,s.destination(0)+at(2.6,0,.86)))
		await advance(74)
		check(s.collected==0,"overhanging vehicle")
		s.pin(0,s.LOOSE,Transform3D(Basis.IDENTITY,s.destination(0)+at(0,0,.86)))
		await advance(110)
		check(s.collected==1 and s.amount[0]==0,"no hook history")
		sync()
	for id in [20,21]:
		await start_lot(id)
		var window: Vector3 = s.base(0)+at(-5.5,1.6)
		hold_at(window,26)
		check(s.swept[0]==0,"still dirty at edges")
		for offset in [-.33,.33]:
			hold_at(window+Vector3.RIGHT*offset,10)
		check(s.swept[0]==1 and not s.aboard.has(true),"street clean")
		sync()
	for id in [38,39]:
		await start_lot(id)
		var point: Vector3 = s.platform(0,0)
		hold_at(point,31)
		check(s.lamps[0]==0,"short of height")
		stand(1,point+Vector3.RIGHT)
		hold_at(point,31)
		check(s.lamps[0]==1 and s.climber==[-1,-1],"lift partner to lamp")
		sync()
	for id in [24,25]:
		await start_lot(id)
		stand(0,at(2.6,s.mark(0)),false)
		action(0,"punch")
		for k in 2:
			stand(0,s.peg(0,k),false)
			action(0,"grab")
		hold_at(at(2.72,s.mark(0)),90)
		check(s.state[0]!=s.FIXED,"still on bank")
		for i in range(1,11):
			hold_at(at(2.72,s.mark(0)).lerp(s.berth(0),i*.1),14)
		check(s.state[0]==s.FIXED,"haul "+str(s.goods[0].position))
		sync()
	for id in [30,31]:
		await start_lot(id)
		hold_at(at(0.1,0.3),10)
		check(s.mown==1 and s.clippings==1,"one square only")
		hold_at(at(0,57),1)
		check(s.clippings==0,"empty by hand")
		stand(0,at(0,50),false)
		s.pin(0,s.LOOSE,Transform3D(Basis.IDENTITY,s.deposit_pad(0)+Vector3.UP*1.68))
		await advance(6)
		check(s.state[0]==s.LOOSE,"falling")
		await advance(136)
		check(s.state[0]==s.FIXED,"loose garden pickup")
		sync()
	await start_lot(43)
	hold_at(s.debris[0].position,1)
	check(s.swept[0]==1,"sweep")
	hold_at(at(-4.49,s.CHUTES[0]),1)
	check(s.swept[0]==2,"empty sweepings")
	hold_at(s.goods[0].position,32)
	check(s.amount[0]>=.94,"compact")
	stand(0,at(0,0),false)
	s.pin(0,s.LOOSE,Transform3D(Basis.IDENTITY,s.depot(0,s.band(0))+Vector3.UP*.85))
	await advance(6)
	check(s.state[0]==s.LOOSE and s.sorted==0,"no sorting in mid-air")
	for i in 100:
		if s.state[0]==s.FIXED: break
		await advance(1)
	check(s.state[0]==s.FIXED and s.sorted==1,"sorted once after landing")
	await start_lot(44)
	for j in [1,0]:
		s.pin(j,s.LOOSE,Transform3D(Basis.IDENTITY,s.mill(0)+Vector3.UP*.84))
		await advance(72)
		check(s.state[j]==s.FIXED,"no loader history")
	check(s.stage==1 and s.state[2]==s.RACK,"next pair")
	await start_lot(45)
	for lamp in s.lanterns:
		hold_at(lamp.position,46)
	await advance(2)
	check(g.finished and s.completed==(48 if g.light_order else 96),"all lights")
	sync()
	for id in [46,47]:
		await start_lot(id)
		for j in s.PITS:
			hold_at(s.anchor(j),85)
		for lane in s.LANES:
			for row in s.LENGTH:
				hold_at(at(s.lane_x(lane),s.section_z(row)),24)
		await advance(2)
		check(g.finished and s.completed==(220 if g.light_order else 352),"road and foundations")
		sync()
	for id in [48,49]:
		await start_lot(id)
		hold_at(s.hotspot(0),50)
		check(s.finished_count==0,"closed hydrant")
		stand(0,s.pump(0),false)
		action(0,"grab")
		hold_at(s.hotspot(0),65)
		hold_at(s.vent_pos(1),65)
		check(s.finished_count==2,"ground and overhead")
		hold_at(s.hotspot(6),65)
		check(s.finished_count==2,"solo cannot finish twin target")
		stand(1,s.hotspot(6)+Vector3.RIGHT*.86)
		hold_at(s.hotspot(6),65)
		check(s.finished_count==3,"twin hoses")
		sync()
	check(g.book.data.rows.size()==3,"no premature payments")
	g.free()
	viewer.free()
	await process_frame
	if not failures: print("PASS 17 manual sites, chocks, overhang, stacking, cold hydrant, double hose, three payouts and guest agreement")
	quit(int(failures>0))
