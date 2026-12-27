extends SceneTree
## Run two independently steered heavy vehicles down the roads selected by
## the game map. Only the approaches on foot are shortened by the fixtures.
const D = preload("res://tests/drive_steps.gd")
const R = D.R
const DT := 1.0/60
var g := preload("res://net/session.gd").new()
var s
var routes := []
var next := [1,1]
var distances := [0.0,0.0]
var give_way := [0,0]

func _initialize():
	call_deferred("run")

func pilot(k: int,slot: int=-1):
	var car = s.rigs[10+k if slot<0 else slot]
	var points: PackedVector2Array = routes[k]
	var p: Vector2 = s.flat(car.position)
	g.motion[k] = Vector2.ZERO
	if next[k]>=points.size():
		return
	var n: int = next[k]
	var a := points[n-1]
	var b := points[n]
	var direction := a.direction_to(b)
	var left := (b-p).dot(direction)
	var last := n==points.size()-1
	if left<(0.905 if last else 4.65):
		next[k] += 1
		if not last:
			pilot(k,slot)
		return
	var target := b-direction*maxf(0,left-7.67)
	# Pull to our own right as we clear oncoming traffic after reversing.
	if not last and give_way[k]>0:
		target -= direction.orthogonal()*minf(2.6,left*0.24)
		give_way[k] -= 1
	var gap := target-p
	var heading := atan2(-gap.x,-gap.y)
	var error := wrapf(heading-car.rotation.y,-PI,PI)
	var turn := clampf(-error*2.79,-1.0,1.0)
	var top := 4.42 if left<22 or absf(error)>0.733 else 11.03
	if last and left<5:
		top = 2.78
	var throttle := clampf((top-car.speed)*0.457+0.379,0.0,1.0)
	g.motion[k] = Vector2(turn,-throttle).limit_length()

func status():
	for i in routes.size():
		var r = s.rigs[10+i]
		print("  ",r.NAMES[r.kind]," at ",r.position," heading ",r.rotation.y," speed ",r.speed," node ",next[i],"/",routes[i].size()," m ",s.amount[5+i]," hand ",s.hand[i]," parked ",s.parked_at_gate(i))

func outing(id: int) -> String:
	D.ask(g,id)
	var issue := D.equip(g)
	if issue:
		return issue
	next = [1,1]
	routes.clear()
	give_way.fill(0)
	for k in s.models().size():
		var r = s.rigs[10+k]
		D.stand(g,k,r.to_global(Vector3((2*k-1)*(r.spec[0]*0.5+0.798),0,-0.83)))
		g.decide(k,"ride")
		if r.pilot!=k or not g.seat[k]:
			return "board "+str(k)
		var off := Vector2((2*k-1)*4.621,0)
		var route: PackedVector2Array = s.path.trace(s.flat(r.position),R.gate(id)+Vector2.DOWN*10+off,R.road(id)+off)
		# Westbound heavy vehicles need clearance from the depot curb.
		for n in range(1,route.size()-1):
			if route[n].y==-12.0 and route[-1].x<route[0].x:
				route[n].y -= 1.85
		routes.append(route)
		print("route ",id," ",k," ",route)
	var single := routes.size()==1
	if single and s.rigs[10].two_seats():
		D.stand(g,1,s.rigs[10].to_global(Vector3(s.rigs[10].spec[0]*0.5+0.78,0,-0.72)))
		g.decide(1,"ride")
		if s.rigs[10].rider!=1:
			return "passenger"
	var leader := 0 if single or s.rigs[10].spec[2]>s.rigs[11].spec[2] else 1
	# Keep a separate progress watchdog for each driver. A fast second
	# vehicle must not mask the first one wedged against a crossing car.
	var checkpoint := [-1,-1]
	var closest := [INF,INF]
	var last_gain := [0,0]
	var backing_until := [0,0]
	# The alternate depot adds two long straightaways to the island
	# approach. Budget distance at 5.5 m/s plus manoeuvres, without
	# relaxing the independent 35 s lack-of-progress check below.
	var budget := 14400
	for line in routes:
		var metres := 0.
		for j in range(1,line.size()): metres += line[j-1].distance_to(line[j])
		budget = maxi(budget,ceili(metres*60./5.5)+1800)
	for tick in budget:
		if tick==1256 and id==63 and "--queue" in OS.get_cmdline_user_args(): stage_turn()
		for i in routes.size():
			if i!=leader and tick<=326:
				continue
			var car = s.rigs[10+i]
			var aim: Vector2 = routes[i][mini(next[i],routes[i].size()-1)]
			var left: float = s.flat(car.position).distance_to(aim)
			if checkpoint[i]!=next[i] or left<closest[i]-1.5:
				checkpoint[i] = next[i]
				closest[i] = left
				last_gain[i] = tick
			var waiting: int = tick-last_gain[i]
			if waiting>2100 and not s.parked_at_gate(i):
				status()
				return "no route progress for 35 s, driver "+str(i)
			if next[i]<routes[i].size() and waiting>360 and absf(car.speed)<0.15 and tick-backing_until[i]>360:
				print("backing up ",id," ",i," at ",car.position," tick ",tick)
				if "--debug" in OS.get_cmdline_user_args(): preload("res://tests/traffic_probe.gd").probe(s,car)
				backing_until[i] = tick+44
				give_way[i] = 274
			if tick<backing_until[i]:
				g.motion[i] = Vector2.DOWN
			else:
				pilot(i)
		g.tick(DT)
		if tick%6==0:
			g.animate(6*DT)
		await physics_frame
		if s.parked_at_gate(0) and next[0]==routes[0].size() and (single or s.parked_at_gate(1) and next[1]==routes[1].size()):
			break
	for i in routes.size():
		if next[i]!=routes[i].size() or not s.parked_at_gate(i) or not s.travelled(i):
			status()
			return "trip time exceeded after %d ticks on job %d"%[budget,id]
		if s.flat(s.rigs[10+i].position).distance_to(routes[i][-1])>2.22:
			status()
			return "wrong stall"
		distances[i] += s.amount[5+i]
	for i in [1,0]:
		if g.seat[i]:
			g.decide(i,"ride")
	if g.seat!=[false,false]:
		return "disembark"
	issue = D.deliver(g)
	if issue:
		return "handover "+issue
	# On farm, snow and lawn jobs the extra pickup carries supplies. It
	# must stay in the bay while the tractor/mower works on the lot.
	var support := id in [26,27,28,29,30,31]
	if not single and (g.visit.incoming_cars.size()!=(1 if support else 2) or s.rigs[11].visible!=support):
		return "missing or duplicate machine"
	g.decide(0,"vote41")
	g.decide(1,"vote41")
	if g.job!=41 or s.ticket>=0:
		return "return"
	await physics_frame
	return ""

func run():
	root.add_child(g)
	g.create_game(false)
	g.setup_work()
	g.book.path = "res://.tests/convoy_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	if "--annex" in OS.get_cmdline_user_args():
		# Pre-expansion layout with a player-owned lamp on the new square.
		g.book.data.village = {"last":1,"rev":1,"night":false,"rows":[[1,0,136,4,0,0,1,1]]}
	g.started = true
	g.online = true
	g.configure_work(41,true)
	s = g.site
	g.physics_pause(false)
	await physics_frame
	var list := [14,28,48]
	if "--all" in OS.get_cmdline_user_args():
		list = R.LOTS.keys().filter(func(k):return not R.vehicles(k).is_empty())
	else:
		var picks := Array(OS.get_cmdline_user_args()).filter(func(k):return k.is_valid_int())
		if picks:
			list = picks.map(func(k):return int(k))
	var depot := R.ANNEX if "--annex" in OS.get_cmdline_user_args() else R.OFFICE
	if s.art.belt.depot_at!=depot:
		print("FAIL wrong depot")
		quit(1)
		return
	var issue := ""
	for id in list:
		issue = await outing(id)
		if issue:
			print("FAIL ",id," ",issue)
			break
	g.started = false
	g.online = false
	g.free()
	await process_frame
	if not issue:
		print("PASS route steering from ",depot,", loads, parking bays and transfer on ",list," for %.1f and %.1f m"%distances)
	quit(int(not issue.is_empty()))

# A turning queue encountered on a 15-stop run with both tall vehicles.
# Reproduce it without having to replay the first thirteen drives.
func stage_turn():
	var traffic = s.traffic
	for i in JAM:
		s.contacts.users[i].retire()
		traffic.pace[i] = 0.
		traffic.phase[i] = traffic.paths[i].closest(JAM[i])
		traffic.locate(i)
	print("Traffic queue ahead of ",s.rigs[10].position," and ",s.rigs[11].position)

const JAM := {
	5:Vector2(92.94877,-103.581),
	11:Vector2(106.3434,-108.0041),
	12:Vector2(101.7831,-105.8709),
	13:Vector2(99.11961,-102.7205)
}
