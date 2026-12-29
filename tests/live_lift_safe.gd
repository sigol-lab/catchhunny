extends RefCounted
## Park a public pickup with a strapped safe near the yard. Both players
## take it off the side. Drop the guest process during that very lift,
## then use a fresh process and both movement streams for final delivery.
const F = preload("res://valley/finds.gd")
const SET := Vector2(-84,-22)
const UP := Vector2(-84,-25)
const BACK := Vector2(-84,-26)
const HELLO := Vector2(-84,-27)
const WALK := Vector2(-84,-30)
const FINISH := Vector2(-84,-35)
var duration := .0
var shared := 0
var highest := 0.
var airborne := 0

func above_ground(body: RigidBody3D) -> float:
	var box: Vector3 = F.A.SIZE[0]*.5
	var row := Vector3(body.basis.x.y,body.basis.y.y,body.basis.z.y)
	return body.position.y-row.abs().dot(box)

var notice := 0.
var raised := false
var departure := Vector3.ZERO
var sent := false
var old := ""

func pickup(g):
	for r in g.street().rigs:
		if r.available and r.visible and r.pickup: return r
	return null

func stage(g):
	var r = pickup(g)
	var h = g.life.haul
	var f = g.life.finds
	r.position = Vector3(-81.66,.0,-24.398)
	r.rotation = Vector3(0.,-PI*.5,.0)
	r.force_update_transform()
	r.update_gear()
	var d = f.initial()
	d.seen = 1
	if not f.save(0,d): return g.fail("missing inventory")
	var b: RigidBody3D = h.make(0,0,0,r.to_global(Vector3(0,2.11,r.plate.position.z)),r.rotation)
	var at: Vector3 = h.hook(r,h.units[0]).origin
	b.global_position = at
	h.latch(0,r.machine_id)
	for p in 2:
		g.set_actor(p,F.flat(at)+Vector2(1.12-p*2.24,-1.63))
		g.players[p].rotation.y = PI
	h.publish()
	f.checkpoint_now()
	g.mark(SET)

func grab(h,p: int) -> bool:
	var cmd: String = h.local_action(p,"grab")
	if not cmd.begins_with("up/0/"): return false
	h.request(cmd)
	h.request(cmd)
	return true

func seating(g,dt: float) -> bool:
	var h = g.life.haul
	var f = g.life.finds
	var guest: bool = g.my==1
	if g.book.data.cash!=130 or not g.life.help.done(): return false
	if g.marker>44.:
		g.fail("safe timeout")
		return false
	if g.marker>notice:
		print("Field QA lift ",g.round_stage," ",g.life.cursor," grip ",h.grip," high ",h.high," ",f.where(0)," ",f.where(1)," safe ",h.body(0).position if h.body(0) else null," pad ",f.active_pad())
		notice = g.marker+4.5
	if h.body(0) and h.grip==[0,0] and g.restarted:
		shared += 1
		if above_ground(h.body(0))>.13: airborne += 1
		highest = maxf(highest,h.body(0).position.y)
	match g.round_stage:
		2:
			if guest:
				if g.life.cursor[0]!=SET or not h.body(0) or h.units[0].rig<0 or h.locate(1,1.96)!=0: return false
				if not grab(h,1): return false
			else: stage(g)
			g.round_stage = 3
		3:
			if h.grip[1]!=0: return false
			if guest:
				if g.life.cursor[0]!=UP or h.grip[0]!=0 or not h.high[0] or not h.high[1]: return false
				print("Verified drop ",h.grip,h.high," height ",h.body(0).position.y)
				g.ok("exit while sharing 300kg")
			else:
				duration += dt
				if duration<.77: return false
				if not grab(h,0):
					g.fail("host second")
					return false
				g.mark(UP)
				g.round_stage = 4
		10:
			if g.marker<.81 or not h.body(0): return false
			if h.grip[1]!=-1 or h.body(0).mass!=300. or h.units[0].rig!=-1:
				g.fail("stale hand or lost safe")
				return false
			# A heavy load can break the other grip too, depending on which
			# physics frame saw the disconnection. Re-grab at its actual
			# resting place. Never repair the world by placing the object.
			if not guest:
				if h.grip[0]!=0:
					if not grab(h,0): return false
					print("Field QA regained dropped safe ",h.body(0).position)
				g.mark(BACK)
			else:
				if g.life.cursor[0]!=BACK or h.grip[0]!=0: return false
				if not grab(h,1): return false
				g.mark(HELLO)
			g.round_stage = 11
		11:
			if h.grip!=[0,0] or g.life.cursor[1]!=HELLO: return false
			if not h.high[g.my] and not sent:
				var lift: String = h.local_action(g.my,"strap")
				if lift.begins_with("lift/"):
					h.request(lift)
					sent = true
				return false
			if not h.high[0] or not h.high[1]: return false
			if above_ground(h.body(0))<.21: return false
			if not guest:
				if airborne<12: return false
				g.mark(WALK)
			elif g.life.cursor[0]!=WALK: return false
			departure = h.body(0).position
			raised = true
			g.round_stage = 12
		12:
			if h.grip!=[0,0]:
				g.fail("lost lifted safe "+str(h.pack()))
				return false
			var goal := F.Yard.SHOP+Vector2(1.12-g.my*2.24,.45)
			var v: Vector2 = goal-f.here(g.my)
			# Keep pace with the other carrier, including the initial
			# half round trip before the peer sees the departure marker.
			if f.here(g.my).y<f.here(1-g.my).y-.68: v = Vector2.ZERO
			g.motion[g.my] = (v*1.42).limit_length(.74)
			if goal.distance_to(f.here(g.my))>.58: return false
			g.motion[g.my] = Vector2.ZERO
			g.mark(FINISH)
			g.round_stage = 13
		13:
			if g.life.cursor[1-g.my]!=FINISH or not h.body(0) or h.grip[g.my]!=0: return false
			if F.flat(h.body(0).position).distance_to(F.Yard.SHOP)>2.3: return false
			old = h.local_action(g.my,"grab")
			if not old.begins_with("down/0/"):
				g.fail("unload")
				return false
			h.request(old)
			h.request(old)
			g.round_stage = 14
		14:
			if f.active_pad()!=0 or h.body(0) or h.grip!=[-1,-1]: return false
			if not raised or shared<100 or airborne<100 or F.flat(departure).distance_to(F.Yard.SHOP)<5. or g.book.data.rows.size()!=1:
				g.fail("unverified carry")
				return false
			print("Receipt lift side ",g.my," safe back at pad, ticks ",shared," airborne ",airborne," peak ",highest," from ",departure," entries ",g.book.data.rows.size())
			return true
	return false
