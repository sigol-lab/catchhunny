extends "res://tests/field_replay.gd"

var r: Rig

func swing(point: Vector3):
	for k in 930:
		var diff := r.to_local(point)-Vector3.BACK*0.83
		var angle := wrapf(atan2(-diff.x,-diff.z)-r.yaw_arm,-PI,PI)
		var length: float = s.flat(diff).length()-0.15
		g.motion[0] = Vector2(-clampf(angle*3.5,-0.86,0.86),clampf((r.reach-length)*3,-0.92,0.92)).limit_length(1.0)
		if absf(angle)<0.035 and absf(length-r.reach)<0.083 and s.distance(r.bucket.position,point)<0.46 and r.pendulum.length()<0.8:
			stop(0)
			return
		await advance()
	print(r.helper," ",r.reach," ",r.yaw_arm," ",r.sway)
	check(false,"swing "+str(r.bucket.position)+" to "+str(point))

func hoist(level: float):
	g.acting[0] = true
	action(0,"grab")
	for k in 320:
		var v := r.height-level
		if absf(v)<0.042:
			stop(0)
			return
		g.motion[0] = Vector2(0,signf(v))
		await advance()
	check(false,"hoist")

func run():
	await begin(24)
	r = s.crane
	await walk(at(-1.98,94),at(2.44,s.mark(0)))
	action(0,"ride")
	check(r.pilot==0,"crane")
	for j in s.COUNT:
		var z: float = s.mark(j)
		await straight(0,r,at(0,z-0.83),false)
		await advance(10)
		if j>0:
			await one(1,at(2.54,z))
		action(1,"punch")
		action(0,"strap")
		check(r.operating,"legs")
		if r.magnetic!=s.iron(j):
			action(0,"punch")
		for k in 2:
			await one(1,s.peg(j,k))
			action(1,"grab")
		check(int(s.amount[j])==7,"marker and net")
		await swing(s.anchor(j))
		action(1,"strap")
		check(r.helper==1,"guide")
		await hoist(-0.06)
		await advance(15)
		check(r.snare==j,"hook")
		if j==0:
			action(0,"punch")
			check(r.snare==-1 and int(s.amount[0])==7,"dropped buoy")
			await advance(90)
			check(r.snare==j,"hook again")
		await hoist(3.6)
		if j==8:
			save_resume()
			r = s.crane
			check(r.snare==j and r.helper==1,"resumed winch")
		await one(1,at(1.85,z+2.94))
		await swing(s.berth(j))
		check(r.snare==j,"clear quay")
		await hoist(s.winch_level(j))
		await advance(43)
		check(s.state[j]==s.FIXED,"bunk")
		action(0,"strap")
		await advance(4)
		if j%4==0:
			print("Loaded ",j+1," at ",floori(g.elapsed))
	await end()
