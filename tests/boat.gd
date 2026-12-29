extends "res://tests/field_replay.gd"
var pilot := 0
var ship: Rig

func patch_side(i: int,pn: int):
	var other := 1-pn
	await one(other,s.pump(i,other))
	action(other,"grab")
	g.acting[other] = true
	for m in 3:
		var k := pn+m*2
		await one(pn,s.repair_pad(i,k))
		for n in 3:
			if not foot and s.tool[pn]!=s.patch_kind(i,k):
				action(pn,"strap")
				await advance(8)
		for n in 545:
			if s.gauge[i]<0.389:
				break
			await advance()
		g.sprinting[pn] = foot
		action(pn,"punch")
		g.sprinting[pn] = false
		check(s.holes[i]&(1<<k)!=0,"patch")
		await advance(18)
	stop(other)
	await one(pn,s.pump(i,pn))

func move_water(i: int):
	await one(1,s.port(i)+at(4.04,5.98))
	await one(0,s.put_barrel(i,2)+at(-0.82,0) if variant else s.port(i)+at(-2.97,0.37))
	action(0,"grab")
	check(s.hand[0]==i*2+1,"stern barrel")
	await advance(21)
	check(s.hand[0]==i*2+1,"fell while lifting "+str(s.goods[i*2+1].position))
	await one(0,s.port(i)+at(-2.53,5.31))
	check(s.hand[0]==i*2+1,"fell by pump")
	await one(0,s.port(i)+at(2.71,5.31))
	check(s.hand[0]==i*2+1,"fell on deck")
	await one(0,s.port(i)+at(2.51,1.58))
	await advance(11)
	face(0,Vector3.LEFT)
	await advance(13)
	stop(0)
	await advance(24)
	check(s.hand[0]==i*2+1,"lost on return")
	action(0,"grab")
	check(s.slot[2*i+1]==3,"balance at %s %s %s"%[ship.to_local(s.goods[2*i+1].position),s.state,s.slot])
	await one(0,s.port(i)+at(2.48,4.53))
	await one(0,s.port(i)+at(-2.41,4.53))
	await walk(s.port(i)+at(-2.46,0),s.port(i)+at(2.46,0))
	for n in 671:
		if s.stable[i]>=10:
			break
		await advance()
	check(s.stable[i]>=10,"water level")

func voyage(point: Vector3,reverse: bool,id: int,k: int):
	var sense := -1 if reverse else 1
	for t in 1650:
		var diff := point-ship.position
		var dist := diff.length()
		if k==7 and dist<3.11:
			stop(pilot)
			action(pilot,"jump")
			await advance(11)
			if absf(ship.speed)<1.14:
				action(pilot,"grab")
				if s.moored[id]:
					return
			continue
		if s.trial[id]>k:
			return
		var dir := at(diff.x,-sense*maxf(2.76,absf(diff.z)))
		var desired := atan2(-dir.x*sense,-dir.z*sense)
		var err := wrapf(desired-ship.rotation.y,-PI,PI)
		var steer := clampf(-sense*err*1.61-ship.wheel_input*0.14,-0.71,0.71)
		var drive := -sense*(0.66 if reverse else 0.95)
		if (k==3 and dist<6.86) or (k==7 and dist<10.1):
			drive *= 0.43
		g.motion[pilot] = Vector2(steer,drive).limit_length(1.0)
		g.motion[1-pilot] = Vector2(clampf(ship.wheel_input*ship.speed*0.14,-1,1),0.0)
		if absf(diff.z)>5.7 and diff.z*sense>5.7:
			break
		await advance()
	check(false,"gate %d.%d "%[id,k]+str(ship.position)+" to "+str(point))

func run():
	await begin(34)
	for i in s.BOATS:
		ship = s.rigs[i]
		var base: Vector3 = s.port(i)
		await walk(base+at(-2.45,5.28),base+at(2.45,5.28))
		await walk(s.pump(i,0),s.pump(i,1))
		action(0,"ride")
		check(ship.pilot<0,"too wet")
		await patch_side(i,0)
		await patch_side(i,1)
		check(s.holes[i]==63,"six plugs")
		await move_water(i)
		pilot = i%2
		action(pilot,"ride")
		action(1-pilot,"ride")
		check(ship.pilot==pilot and ship.rider==1-pilot,"board")
		if i==0:
			g.motion[pilot] = Vector2.UP
			await advance(108)
			stop(pilot)
			action(pilot,"recover")
			check(s.on_dock(i) and s.holes[i]==63,"tow home")
		for k in s.GATES:
			await voyage(s.checkpoint(i,k),k>3,i,k)
			if k==3:
				stop(pilot)
				action(pilot,"jump")
				await advance(21)
				if i==s.BOATS-1:
					save_resume()
					ship = s.rigs[i]
					check(s.trial[i]==4 and ship.pilot==pilot,"buoy save")
		await voyage(base,true,i,7)
		stop(0)
		stop(1)
		await advance(12)
		check(s.moored[i]==1,"moor")
		action(1-pilot,"ride")
		action(pilot,"ride")
		check(not g.seat[0] and not g.seat[1],"exit")
		if pilot==1:
			await one(0,base+at(2.51,6.36))
			await one(1,base+at(-2.51,4.19))
			await one(1,base+at(4.23,4.19))
		await walk(base+at(-2.7,6.21),base+at(2.7,4.86))
		print("Boat ",i," at ",floori(g.elapsed))
	await end()
