extends RefCounted
## Only a starting layout. After spawning, every lever, seat, object and
## collision uses the exact same simulation and controls as an online room.
const V = preload("res://jobs/rig.gd")
const Fleet = preload("res://village/fleet.gd")
const Space = preload("res://jobs/space.gd")
enum { FREE, FORK, SWING, TRANSFER, WINCH, CREST, FREIGHT, ROLL, GATE }

static func place(r: V,pos: Vector3,yaw:=0.):
	r.transform = Transform3D(Basis(Vector3.UP,yaw),pos)
	r.starting = r.transform
	r.update_gear()
	r.contacts.sync_guard()
	Space.place_vehicle(r)
	r.reset_physics_interpolation()

static func near_door(g,p: int,r: V,side: int):
	var person = g.players[p]
	person.position = r.to_global(Vector3((r.spec[0]*.5+.82)*side,.08,r.spec[5]))
	person.velocity = Vector3.ZERO
	person.force_update_transform()
	person.reset_physics_interpolation()

static func roll_lane(g) -> bool:
	var dig: V = g.site.rigs[V.DIGGER]
	var cart: V = g.site.rigs[V.CART]
	# At the normal automatic rest position the time between Q and G
	# does not change the initial height. Inputs remain unassisted.
	dig.height = V.REST_BUCKET
	place(dig,Vector3(0,0,3))
	var pivot := dig.bucket.global_position
	place(cart,Vector3(pivot.x+1.84,0,pivot.z))
	for j in [2,4]:
		var slot: int = g.site.fit_slot(cart,j)
		if slot<0: return false
		g.site.mount_item(cart,j,slot)
	g.site.settling.clear()
	g.site.follow_cargo()
	near_door(g,0,dig,-1)
	near_door(g,1,cart,1)
	return true

static func open(g,layout: int) -> bool:
	if not g.solo or g.cloud or g.link.active or not g.book.memory_only: return false
	if g.job==g.Job.TEST_YARD and layout in [FORK,SWING]:
		var car: V = g.site.rigs[V.MINI]
		if layout==FORK:
			var lift: V = g.site.rigs[V.FORK]
			lift.height = .116
			place(lift,Vector3(0,0,2.65))
			place(car,Vector3.ZERO,PI*.5)
			near_door(g,0,lift,-1)
			near_door(g,1,car,1)
		else:
			var dig: V = g.site.rigs[V.DIGGER]
			place(dig,Vector3(0,0,3))
			var pivot := dig.bucket.global_position
			place(car,Vector3(pivot.x+1.97,0,pivot.z))
			near_door(g,0,dig,-1)
			near_door(g,1,car,1)
		return true
	if layout==GATE and g.job==g.Job.VILLAGE:
		var lift: V = g.site.rigs[Fleet.FIRST]
		var car: V = g.site.rigs[3]
		if lift.kind!=V.FORK or car.kind!=V.MINI: return false
		# Use the actual barn contract entrance, including traffic, save
		# logic and physical handoff. Neither player starts in a seat.
		g.site.new_ticket(14)
		var start: Vector3 = g.site.gate()+Vector3(1.8,0,16.)
		lift.height = .116
		place(lift,start)
		place(car,start+Vector3.FORWARD*2.65,PI*.5)
		near_door(g,0,lift,-1)
		near_door(g,1,car,1)
		return true
	if layout==ROLL and g.job==g.Job.TEST_YARD:
		return roll_lane(g)
	if layout==FREIGHT and g.job==g.Job.VILLAGE:
		var pickup: V = g.site.rigs[2]
		if not pickup.pickup: return false
		place(pickup,Vector3(-61,0,-15))
		for j in 2: g.site.mount_item(pickup,j,j)
		g.site.settling.clear()
		g.site.follow_cargo()
		near_door(g,0,pickup,-1)
		near_door(g,1,pickup,1)
		return true
	if layout==CREST and g.job==g.Job.VILLAGE:
		# A real open stretch of the southern highlands. Start on the flat,
		# at rest, with no scripted speed, jump or steering.
		var car: V = g.site.rigs[3]
		var start := Vector3(180,0,1001)
		start.y = g.floor_at(start)
		place(car,start)
		near_door(g,0,car,-1)
		near_door(g,1,car,1)
		return true
	if layout==WINCH and g.job==g.Job.TEST_YARD:
		var tow: V = g.site.rigs[V.TOW]
		var car: V = g.site.rigs[V.MINI]
		place(tow,Vector3(0,0,-4))
		place(car,Vector3(0,0,4))
		near_door(g,0,tow,-1)
		near_door(g,1,car,1)
		return true
	if layout==TRANSFER and g.job==g.Job.VILLAGE:
		var crane: V = g.site.rigs[Fleet.FIRST]
		var tipper: V = g.site.rigs[Fleet.FIRST+1]
		if crane.kind!=V.CRANE or tipper.kind!=V.TIPPER: return false
		var origin := Vector3(-61,0,-16)
		var sweep := 5.99
		place(crane,origin)
		place(g.site.rigs[3],origin+Vector3(0,0,sweep+crane.head.position.z))
		place(tipper,origin+Vector3(sweep+.84,0,crane.head.position.z-.97))
		near_door(g,0,crane,-1)
		near_door(g,1,tipper,1)
		return true
	return false

static func setup(g):
	var layout: int = g.get_tree().get_meta("practice_layout",FREE)
	var scene: int = g.get_tree().get_meta("practice_job",g.Job.VILLAGE)
	if layout==TRANSFER and scene==g.Job.VILLAGE and g.book.memory_only:
		g.book.data.garage = [Fleet.BONUS|(1<<V.CRANE)|(1<<V.TIPPER),V.CRANE,V.TIPPER]
	g.configure_work(scene,false)
	return open(g,layout)
