extends RefCounted
## After a real paid contract, leave through the street on foot, close it,
## reload the persisted ledger and take the same offer again. Only the last
## walk back to the resident is staged unless --full-route is selected.
const Nav = preload("res://net/follow_route.gd")
const D = preload("res://tests/drive_steps.gd")
const DT := 1./60.

static func vote(g,id: int):
	for p in [id%2,1-id%2]:
		g.decide(p,"vote41")

static func fail(g,label: String) -> bool:
	print("FAIL homeward ",label," job=",g.job," at=",g.players[0].position," and ",g.players[1].position," seats=",g.seat," hands=",[g.holding_work(0),g.holding_work(1)]," votes=",g.votes)
	return false

static func paid(g,cash: int,count: int,id: int) -> bool:
	var wallet = g.Wallet.new()
	if g.book.memory_only or g.book.cloud:
		# Practice and the disposable SQL test must never fall back to user://.
		if not wallet.restore(JSON.parse_string(JSON.stringify(g.book.data))): return false
	else:
		wallet.path = g.book.path
		wallet.load_book()
	for book in [wallet,g.book]:
		if book.data.cash!=cash or book.data.rows.size()!=count or book.data.get("shifts",{}).has(str(id)): return false
	return true

static func gap(a: Vector3,b: Vector3) -> float:
	return Vector2(a.x-b.x,a.z-b.z).length()

static func check_trip(g,grid=null,close_only:=false) -> bool:
	var id: int = g.job
	if not g.finished or not g.street_plot or not g.online or g.book.data.rows.is_empty(): return fail(g,"unfinished")
	var count: int = g.book.data.rows.size()
	var cash: int = g.book.data.cash
	var previous: int = g.round_id
	var lot: Array = D.R.LOTS[id]
	var path := [Nav.new(),Nav.new()]
	var markers := [g.players[0].position,g.players[1].position]
	var travel := [0.,0.]
	var done := [false,false]
	var walked := 0
	var routes := [[],[]]
	if grid:
		# The two-storey house has intact partitions longer than a solo
		# follower's local search radius. Trace both sides of the hallway.
		for p in 2:
			routes[p] = grid.path(g.players[p].position,Vector3(1.84 if p else -1.84,0,lot[2]-.4))
	g.acting = [false,false]
	g.sprinting = [false,false]
	g.motion = [Vector2.ZERO,Vector2.ZERO]
	# Both may click Close immediately. Neither a teleport nor a second
	# payment is valid while anyone remains inside with work in hand.
	vote(g,id)
	if g.job!=id or not g.finished or g.round_id!=previous or not paid(g,cash,count,id): return fail(g,"closed early")
	for n in 6500:
		var before := [g.players[0].position,g.players[1].position]
		for p in 2:
			g.motion[p] = Vector2.ZERO
			g.sprinting[p] = false
			if done[p]: continue
			if g.seat[p] or g.holding_work(p):
				if n%35==0:
					if g.seat[p] or (g.field_job() and (g.site.fixed_view(p) or g.site.pushing[p]>=0)): g.decide(p,"ride")
					else: g.decide(p,"grab")
				continue
			var pos: Vector3 = before[p]
			if g.visit.off_property(g,pos,1.3):
				done[p] = true
				continue
			var goal := Vector3(1.84 if p else -1.84,0,lot[2]+3.)
			if grid and n<80*p: continue
			while not routes[p].is_empty() and gap(pos,routes[p].front())<.14: routes[p].pop_front()
			if not routes[p].is_empty(): goal = routes[p].front()
			var aim: Vector3 = path[p].next(g,p,pos,goal,goal)
			var v := Vector2(aim.x-pos.x,aim.z-pos.z)
			g.motion[p] = (v*4.5).limit_length()
			g.sprinting[p] = v.length()>1.
			if n%400==399:
				if markers[p].distance_to(pos)<1.:
					return fail(g,"stalled "+str([p,goal,aim,path[p].searches,path[p].unreachable]))
				markers[p] = pos
		await g.get_tree().physics_frame
		g.tick(DT)
		walked += 1
		if g.job!=id: return fail(g,"lost job")
		for p in 2: travel[p] += before[p].distance_to(g.players[p].position)
		if done[0] and done[1]: break
	if not done[0] or not done[1] or not g.visit.gate_ready(g): return fail(g,"cannot leave")
	vote(g,id+1)
	if g.job!=41 or g.street_plot or g.street().ticket>=0 or g.round_id<=previous or g.seat.has(true) or not paid(g,cash,count,id): return fail(g,"return")
	for n in 12:
		await g.get_tree().physics_frame
		g.tick(DT)
	if close_only:
		print("CLOSED ",id," frames ",walked," travel ",travel," paid ",cash," rows ",count)
		return paid(g,cash,count,id)
	if "--full-route" in OS.get_cmdline_user_args():
		if not await preload("res://tests/resident_walk.gd").request(g,id,true): return fail(g,"revisit")
	else:
		D.ask(g,id)
	if g.job!=41 or g.street().ticket!=id or not paid(g,cash,count,id): return fail(g,"repeat")
	vote(g,id)
	if g.street().ticket>=0 or not paid(g,cash,count,id): return fail(g,"cancel repeat")
	print("HOMEWARD ",id," frames ",walked," travel ",travel," paid ",cash," rows ",count," plans ",[path[0].searches,path[1].searches])
	return true
