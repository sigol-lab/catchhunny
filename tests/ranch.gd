extends "res://tests/field_replay.gd"
var r: Rig
var wheel := 0

func bundle(row: int):
	for n in 2:
		var j := row*4+n*2
		var rack: Vector3 = s.rack(j)
		var trail := r.trail.position
		await walk(at(-2.84,rack.z+1.58),at(2.84,rack.z+1.58))
		await walk(rack+at(0,1.58),s.rack(j+1)+at(0,1.58))
		await walk(rack+at(0,0.96),s.rack(j+1)+at(0,0.96))
		action(0,"grab")
		action(1,"grab")
		check(s.hand==[j,j+1],"bales")
		await advance(25)
		await walk(rack+at(0,1.81),s.rack(j+1)+at(0,1.81))
		await walk(at(-2.39,rack.z+1.81),at(2.39,rack.z+1.81))
		await walk(at(-2.21,trail.z),at(2.21,trail.z))
		await walk(at(-1.51,trail.z),at(1.51,trail.z),0.095)
		await advance(31)
		action(0,"grab")
		action(1,"grab")
		check(s.cargo_count(r)==(n+1)*2,"trailer load "+str(trail))
		await advance(12)

func patch(j: int):
	var store: Vector3 = s.field_store(j)
	var a := at(-2.16,0)
	var b := at(2.16,0)
	var dest: Vector3 = s.hole(j)
	var z := store.z-1.83
	await walk(at(-2.11,z),at(2.11,z))
	await walk(at(store.x,z)+a,at(store.x,z)+b)
	await walk(store+a,store+b)
	action(0,"grab")
	action(1,"grab")
	check(s.hand==[j+s.FOOD,j+s.FOOD],"rail")
	await advance(18)
	var pt := at(dest.x,store.z)
	await walk(pt+a,pt+b,0.23)
	await walk(dest+a+at(0,-1.06),dest+b+at(0,-1.06),0.23)
	await advance(32)
	action(1,"grab")
	check(s.state[s.FOOD+j]==s.FIXED,"close side")
	await walk(pt+a,pt+b)

func drive(place: float,reverse: bool):
	await walk(at(-1.96,r.position.z),at(1.96,r.position.z))
	action(wheel,"ride")
	check(r.pilot==wheel,"pilot")
	if not reverse:
		action(wheel,"grab")
		check(s.tied,"strap")
	var start := g.elapsed
	var old := 0
	while absf(r.position.z-place)>0.65:
		var dist := absf(place-r.position.z)
		g.motion[wheel] = Vector2(0,minf(0.68,dist*0.16) if reverse else -minf(1.0,dist*0.28))
		toward(1-wheel,at(-3.05 if wheel else 3.05,place))
		await advance()
		old += 1
		if old>5400:
			check(false,"driving "+str(r.position)+" from "+str(start))
			return
	stop(0)
	stop(1)
	await advance(21)
	if not reverse:
		action(wheel,"grab")
		check(not s.tied,"unstrap")
	action(wheel,"ride")
	check(not g.seat[wheel],"exit")
	if wheel==1:
		await one(1,at(-2,place-4.17))
		await one(1,at(2.15,place-4.17))
		await walk(at(-2.42,place),at(2.45,place))
	wheel = 1-wheel

func feed(row: int):
	var z: float = s.center(row*2)
	for k in 2:
		if foot:
			var rack: Vector3 = s.rack(row*4+2*k)
			await walk(at(-2.84,rack.z+1.58),at(2.84,rack.z+1.58),.17,3000)
			await walk(rack+at(0,1.58),s.rack(row*4+2*k+1)+at(0,1.58))
			await walk(rack+at(0,.96),s.rack(row*4+2*k+1)+at(0,.96))
		else:
			var trail := r.trail.position
			await walk(at(-1.39,trail.z),at(1.39,trail.z))
		action(0,"grab")
		action(1,"grab")
		check(s.hand.min()>=0,"unloaded")
		await advance(21)
		if foot:
			await walk(at(-2.75,pos(0).z+.72),at(2.75,pos(1).z+.72))
			await walk(at(-2.65,z),at(2.65,z),.18,4000)
		await walk(at(-5.19,z),at(5.19,z))
		await walk(at(-33.15,z),at(33.15,z))
		await walk(at(-38.14,z+k*2.76-1.38),at(38.14,z+k*2.76-1.38))
		await advance(27)
		for pn in 2:
			action(pn,"grab")
			check(s.fed[row*2+pn]==k+1,"trough")
		await walk(at(-33.14,z),at(33.14,z))
		await walk(at(-27.45,z),at(27.45,z))
		if k==1:
			break
		if foot:
			await walk(at(-2.65,z),at(2.65,z))
	await walk(at(-28.78,z-3.21),at(28.78,z-3.21))
	for pn in 2:
		action(pn,"punch")
	for i in 910:
		var together := true
		for pn in 2:
			var id: int = (row*2+pn)*s.herd
			if s.leads[pn]>=0 or s.home(row*2+pn,s.critters[id].position):
				stop(pn)
				continue
			together = false
			if toward(pn,s.critters[id].position,2.32):
				action(pn,"grab")
		if together:
			break
		await advance()
	if row==s.PENS/2-1:
		save_resume()
		r = s.hauler
	await walk(at(-25.16,z),at(25.16,z))
	await walk(at(-34.63,z),at(34.63,z))
	await walk(at(-27.21,z),at(27.21,z))
	await walk(at(-28.85,z-3.21),at(28.85,z-3.21))
	for i in 1250:
		if s.flock_count(row*2)==s.herd and s.flock_count(row*2+1)==s.herd and not s.near_doorway(row*2) and not s.near_doorway(row*2+1):
			break
		if i==1120:
			for c in s.critters:
				print("animal ",c.position)
		await advance()
	for pn in 2:
		action(pn,"strap")
		check(s.flock_count(row*2+pn)==s.herd and s.closed[row*2+pn],"flock")

func run():
	await begin(28)
	r = s.hauler
	for row in int(s.PENS/2):
		if not foot:
			await bundle(row)
			if row==1:
				save_resume()
				r = s.hauler
				check(s.cargo_count(r)==4,"resume cargo")
			await drive(s.center(row*2)-3.89,false)
		else:
			await walk(at(-2.41,s.center(row*2)-3.89),at(2.41,s.center(row*2)-3.89),.17,3000)
		for pn in 2:
			await patch(row*2+pn)
		await walk(at(-2.47,s.center(row*2)-10.3),at(2.47,s.center(row*2)-10.3))
		await feed(row)
		print("Paddock ",row," ",floori(g.elapsed))
		if foot:
			await walk(at(-2.6,s.center(row*2)),at(2.6,s.center(row*2)))
		elif row<s.PENS/2-1:
			await drive(67.91,true)
	await advance(44)
	await end()
