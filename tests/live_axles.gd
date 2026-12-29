extends RefCounted
const T = preload("res://valley/trailer.gd")
const F = preload("res://valley/finds.gd")
const ENTRY := Vector2(600,-11)
const JACK := Vector2(599,-11)
const RIDE := Vector2(598,-11)
const FINISH := Vector2(597,-11)
var checked := false
var k := -1
var drive := 0.
var peak := .0
var bar := 0.
var frames := 0
var start := Vector3.INF

func pickup(g):
	for r in g.street().rigs:
		if r.available and r.visible and r.pickup: return r
	return null

func near(g,r,j: int):
	var pos: Vector3 = r.springs[j][1]
	g.set_actor(1,F.flat(r.to_global(Vector3(signf(pos.x)*1.86,.055,pos.z))))

func prepare(g):
	var r = pickup(g)
	var shop = g.life.motor
	var wagon = shop.trailer
	var h = g.life.haul
	if not r or not r.axles or not wagon: return g.fail("no driver")
	wagon.load_at(g.street(),[60600,-1200,1571])
	r.position = wagon.position-wagon.basis.z*(T.HITCH+r.spec[1]*.5+.31)
	r.rotation.y = wagon.rotation.y
	r.force_update_transform()
	r.update_gear()
	g.set_actor(0,F.flat(wagon.to_global(T.OFF+Vector3(1.85,-.41,.1))))
	shop.request(shop.hook_tag())
	if wagon.socket!=r.machine_id: return g.fail("hitch")
	var body = h.make(0,0,0,wagon.cargo(F.A.SIZE[0]).origin,wagon.rotation)
	g.set_actor(0,F.flat(wagon.to_global(Vector3(1.88,.11,.17))))
	var strap: String = h.local_action(0,"strap")
	h.request(strap)
	if not body or h.units[0].rig!=60: return g.fail("strap "+strap)
	r.controls_cab.impact(8.2,r.axles.anchors[0].global_position)
	if r.axles.leaks!=1: return g.fail("front tyre")
	g.life.checkpoint()

func step(g,dt: float) -> bool:
	var r = pickup(g)
	var shop = g.life.motor
	var wagon = shop.trailer
	var h = g.life.haul
	var actor: bool = g.my==0
	if not r or not r.axles or not wagon: return false
	if g.marker>27.:
		print("freight ",h.pack()," wagon ",wagon.pack()," car ",r.axles.row()," seats ",g.seat," cursor ",g.life.cursor," rack ",h.units.keys()," k ",k," near ",shop.here(1)," frames ",frames," gap ",peak," hitch ",bar)
		g.fail("towing timer")
		return false
	if g.step_id>0 and h.body(0) and wagon.socket==r.machine_id and absf(r.speed)>2.:
		if wagon.cargo(F.A.SIZE[0]).origin.distance_to(h.body(0).global_position)>.16 and peak<=.16:
			print("Field QA spatial mismatch ",g.my," frames ",frames," pose ",r.position," trailer ",wagon.position," cargo ",h.body(0).position," locked ",h.units[0].rig)
		peak = maxf(peak,wagon.cargo(F.A.SIZE[0]).origin.distance_to(h.body(0).global_position))
		bar = maxf(bar,wagon.to_global(T.OFF).distance_to(wagon.position_of(r)))
		frames += 1
	match g.step_id:
		0:
			if g.marker<.57 or not h.body(0) or wagon.socket!=r.machine_id: return false
			if r.axles.leaks!=1 or h.units[0].rig!=60: return false
			k = 0
			start = wagon.position
			if actor:
				near(g,r,k)
				g.set_actor(0,F.flat(r.to_global(Vector3(1.97,.08,r.spec[5]))))
				g.mark(ENTRY)
			else:
				if g.life.cursor[0]!=ENTRY or shop.selected(1)!=r: return false
				var tag = shop.stamp(r,"jack")
				shop.request(tag)
				shop.request(tag)
			g.step_id = 1
		1:
			if not r.controls_cab.raised or not r.axles.on_jack(): return false
			if actor: g.mark(JACK)
			else:
				if g.life.cursor[0]!=JACK: return false
				shop.request(shop.stamp(r,"swap",k))
				shop.request(shop.stamp(r,"swap",k))
			g.step_id = 2
		2:
			if r.axles.leaks or r.axles.kpa[k]!=228: return false
			if not actor: shop.request(shop.stamp(r,"jack"))
			g.step_id = 3
		3:
			if r.controls_cab.raised or r.axles.service_rise>.01: return false
			if actor:
				g.set_actor(1,F.flat(r.to_global(Vector3(-1.89,.09,r.spec[5]))))
				g.mark(RIDE)
			else:
				if g.life.cursor[0]!=RIDE: return false
				g.request("ride")
			g.step_id = 4
		4:
			if r.pilot!=1 or not g.seat[1]: return false
			if not actor:
				drive += dt
				g.motion[1] = Vector2(.19 if drive>1.1 and drive<1.47 else (-.19 if drive>1.47 and drive<1.84 else 0.),-1.)
				if drive<3.68: return false
				g.motion[1] = Vector2.ZERO
				g.mark(FINISH)
			elif g.life.cursor[1]!=FINISH: return false
			g.step_id = 5
		5:
			if absf(r.speed)>.03: return false
			if frames<40:
				g.fail("missing load or hitch during motion %d of 40, %s"%[frames,wagon.pack()])
				return false
			if wagon.position.distance_to(start)<14. or peak>.16 or bar>.38 or wagon.socket!=r.machine_id or g.book.data.cash!=130:
				g.fail("missed deck %d gap %.3f bar %.3f dist %.1f"%[frames,peak,bar,wagon.position.distance_to(start)])
				return false
			if not checked:
				print("Receipt 32 side ",g.my," truck ticks ",frames," load error ",peak," bar ",bar," metres ",wagon.position.distance_to(start))
				if actor: g.life.checkpoint()
				checked = true
			return true
	return false
