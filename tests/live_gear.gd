extends RefCounted
## The returning guest uses its own notebook and selection. Both processes
## must agree on the ramp, its transform and a later removal.
const SPOT := Vector2(-8.4,-12.)
const ASK := Vector2(40,42)
const ACK := Vector2(51,41)
const OK := Vector2(53,42)
const Art = preload("res://village/gear_art.gd")

func prepare(g):
	var kit = g.life.rigging
	g.set_actor(0,Vector2(28.,-12.))
	g.players[0].rotation.y = 0.
	kit.choose(Art.HOIST)
	if not g.life.intercept("grab") or kit.devices.size()!=1: g.fail("install before disconnect")
	kit.choose(0)

func before_return(g):
	if g.life.rigging.devices.size()!=1 or not g.life.rigging.supports.has(501): g.fail("initial guest missing hoist")

func step(g,dt: float) -> bool:
	var kit = g.life.rigging
	if g.marker>21.:
		print("tools ",kit.devices," ",kit.mode," ",kit.picked)
		g.fail("shared ramp")
		return false
	if g.my==0:
		match g.step_id:
			0:
				if g.marker<.8: return false
				if not kit.supports.has(501): g.fail("missing host hoist")
				g.set_actor(0,SPOT+Vector2.LEFT*5.)
				g.set_actor(1,SPOT)
				g.players[1].rotation.y = 0.
				g.mark(ASK)
				g.step_id = 1
			1:
				if kit.devices.size()<2: return false
				if kit.devices.size()!=2 or kit.devices[1][2]!=Art.RAMP or kit.devices[1][7]!=1: g.fail("extra installation")
				var b = kit.supports[kit.devices[1][0]]
				if b.global_position.distance_to(Vector3(SPOT.x,0.,SPOT.y))>1.58: g.fail("remote origin")
				if g.life.cursor[1]!=ACK: return false
				# The host can fold equipment installed by the other player.
				g.set_actor(0,SPOT+Vector2.RIGHT*1.5)
				kit.choose(Art.CUT)
				if not g.life.intercept("grab") or kit.devices.size()!=1: g.fail("host removal")
				kit.collect_mine()
				kit.choose(0)
				g.step_id = 2
			2:
				if g.life.cursor[1]==OK and kit.devices.is_empty(): return true
	else:
		match g.step_id:
			0:
				if g.life.cursor[0]!=ASK or not kit.near(1,SPOT,.35): return false
				if not kit.supports.has(501) or kit.devices[0][2]!=Art.HOIST: g.fail("fresh guest lost hoist")
				kit.choose(Art.RAMP)
				if not g.life.intercept("grab") or not g.life.intercept("grab"): g.fail("remote equip")
				g.step_id = 1
			1:
				if kit.devices.size()<2: return false
				var d: Array = kit.devices[1]
				if kit.devices.size()!=2 or d[2]!=Art.RAMP or d[7]!=1: g.fail("guest installation")
				var b = kit.supports.get(d[0])
				if not is_instance_valid(b) or b.position.distance_to(Vector3(SPOT.x,0.,SPOT.y))>1.58 or b.collision_layer!=1: g.fail("no collision ramp")
				var bad: Dictionary = kit.pack()
				bad.d[0][2] = -9
				kit.read(bad)
				if kit.devices.size()!=2 or kit.devices[1]!=d or kit.supports.get(d[0])!=b: g.fail("malformed replication")
				kit.choose(0)
				g.mark(ACK)
				g.step_id = 2
			2:
				if kit.devices.is_empty() and kit.supports.is_empty():
					g.mark(OK)
					g.step_id = 3
			3:
				if g.life.cursor[1]==OK: return true
	return false
