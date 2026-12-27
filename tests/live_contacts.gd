extends "res://tests/live_village.gd"
## Loopback QA only. The host stages the approaches while the guest sends
## walking and carry inputs across the real invite-code connection.
const D = preload("res://tests/drive_steps.gd")
var bumped := false
var observed := false
var retries := 0

# Retry only on an actual message on the guest HUD. A lost input without
# a response must still fail the original ten-second deadline.
func pet_reply(note: String,ok: bool):
	if ok or phase!=3 or not sent or retries>=2: return
	if not note.contains("다시"): return
	retries += 1
	sent = false
	print("Pet out of reach, approach again ",retries)

func aim(s,i: int,at: Vector2,speed: float):
	var sim = s.traffic
	s.contacts.users[i].retire()
	sim.phase[i] = sim.paths[i].closest(at)
	sim.pace[i] = speed
	sim.locate(i)

func set_player(g,at: Vector3):
	D.stand(g,1,at)
	g.players[1].velocity = Vector3.ZERO

func step(g,p: int,dt: float,send: Callable) -> bool:
	g.motion[p] = Vector2.ZERO
	age += dt
	if phase==16:
		return age>1.95-.96*p
	if g.job!=g.Job.VILLAGE or not g.site or (p==1 and g.target.is_empty()):
		return false
	var s = g.site
	var sim = s.traffic
	var road = s.contacts
	var actor: Vector3 = g.players[1].position
	var pet = s.pets.animals[0]
	var body = road.users[sim.N]
	var walker = road.users[28]
	var car = road.users[0]
	if age>10.:
		print("FAIL contacts ",p," phase ",phase," actor ",actor," walker ",walker.position," pet ",pet.pos," car ",car.position," gentle ",g.playtime.gentle[1]," carry ",s.pets.carried," seen ",observed," bump ",bumped)
		g.get_tree().quit(1)
		return false
	match phase:
		0:
			if not p and age>.82:
				D.stand(g,0,Vector3(-380.,0,290.))
				set_player(g,Vector3(-70.,0,-5.85))
				aim(s,28,Vector2(-70.,-7.),0.)
				advance(1)
			elif p and actor.x< -69. and walker.active and walker.position.x< -69.:
				advance(1)
		1:
			if walker.active and walker.lean.length()>.043 and walker.offset.length()>.02:
				observed = true
			if p and not sent:
				if observed:
					send.call("gentle")
					sent = true
				else:
					g.motion[1] = Vector2.UP
			if observed and g.playtime.gentle[1]:
				print("walker yielded on ",p," shift ",walker.offset)
				if not p:
					set_player(g,Vector3(-58.,0,-10.88))
					pet.pos = Vector2(-58.,-12.)
					pet.home = pet.pos
					pet.pace = 0.
					pet.left = 5.
					pet.dir = Vector2.ZERO
				observed = false
				advance(2)
		2:
			if actor.x> -60. and body.active and absf(pet.pos.x+58.)<.5:
				if p: g.village.reply.connect(pet_reply)
				advance(3)
		3:
			if body.lean.length()>.046:
				observed = true
			if p and not sent:
				# A passing vehicle can make the animal dodge into the
				# verge. Follow the actual replicated animal rather than
				# running straight past the place where it used to be.
				var way: Vector2 = pet.pos-s.pets.point(s,p)
				if observed and way.length()<1.16 and s.pets.nearest(s,p)==0 and g.hit[1]<=.1:
					send.call("liftpet")
					sent = true
				else:
					g.motion[1] = way.normalized()*clampf(way.length()*.75,.50,1.)
			if observed and s.pets.carried[1]==0 and not body.active:
				print("pet contact and lift on ",p," retries ",retries)
				advance(4)
		4:
			if p and age>.55 and not sent:
				send.call("liftpet")
				sent = true
			if s.pets.carried[1]<0 and body.active:
				print("pet released on ",p)
				advance(5)
		5:
			if not p and age>.57:
				set_player(g,Vector3(18.,0,-6.))
				aim(s,0,Vector2(18.,-10.28),0.)
				advance(6)
			elif p and actor.x>16. and car.active:
				advance(6)
		6:
			if not p and age>.84:
				sim.elapsed = 0.
				sim.phase[0] = sim.paths[0].closest(s.flat(car.position))
				sim.locate(0)
				sim.pace[0] = minf(6.4,sim.Routes.cruise[0])
				set_player(g,car.position+Vector3.RIGHT*2.22)
				advance(7)
			elif p and g.hit[1]>.01:
				advance(7)
		7:
			bumped = bumped or (g.hit[1]>0 and car.lean.length()>.03 and sim.pace[0]<.01)
			if bumped:
				print("car brake and player reaction on ",p)
				advance(8)
		8:
			if p and actor.z< -6.44:
				g.motion[1] = Vector2.DOWN
			if bumped and car.position.x>22. and sim.pace[0]>1. and g.hit[1]<=0. and g.book.data.cash==0 and g.book.data.rows.is_empty():
				advance(16)
	return false
