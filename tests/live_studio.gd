extends RefCounted
const K = preload("res://valley/build_kit.gd")
var side := 0
var rise := 0
var fall := 0
var max_error := 0.
var max_gaps := 0.
var duplicate := ""
var first := true
var trace := 11.

func prepare(g):
	# The first client will disconnect in town. The new client must
	# receive both full backup sheets before it can construct the garage.
	var plans := [[],[],[]]
	for j in range(1,3):
		for i in 240:
			var row := K.row(63,Vector2(i%20-10,int(i/20)-6),-1,(i*3+j)%72,i+1)
			row[K.TONE] = (i*3+j)%11
			plans[j].append(row)
	if not g.life.studio.save(0,{"v":0,"next":241,"rows":[],"plans":plans}): g.fail("prepare")
	var b: PackedByteArray = JSON.stringify(g.life.snapshot()).to_utf8_buffer()
	if b.size()<=g.life.PLAIN or g.life.pack_state(b).size()*3>b.size(): g.fail("compression")

func move_to(g,p: int,pos: Vector3):
	g.players[p].position = pos
	g.players[p].velocity = Vector3.ZERO
	g.players[p].reset_physics_interpolation()
	g.motion[p] = Vector2.ZERO

func note(g):
	var s = g.life.studio
	print("Field QA 38 ",[g.step_id,g.votes,g.job,g.life.stage_id,g.round_id,s.rev(),s.cache,s.match_serial,s.gear.pack(),s.seated,g.players[0].position,g.players[1].position,g.seat,g.truck.position,s.cue(1),g.life.notice_line.text])

func step(g,_dt: float) -> bool:
	var s = g.life.studio
	var guest: bool = g.my==1
	if g.marker>=trace:
		trace += 9.
		note(g)
	if g.marker>36.:
		note(g)
		g.fail("home deadline")
		return false
	if s.rev()<1 or s.plan().plans[1].size()!=240 or s.plan().plans[2].size()!=240: return false
	var id := 241
	if s.gear.tools.has(id):
		var t: Dictionary = s.gear.tools[id]
		if t.cargo and t.y>.015 and t.y<.985:
			if t.goal: fall += 1
			else: rise += 1
			max_error = maxf(max_error,absf(g.truck.position.y-t.height*t.y))
			for p in 2:
				if g.seat[p]: max_gaps = maxf(max_gaps,absf(g.players[p].position.y-1.1-g.truck.position.y))
	match g.step_id:
		0:
			if not guest:
				var npc = g.street().residents[g.Residents.resident(6)]
				g.set_actor(0,K.axis(npc.position)+Vector2(0,1.13))
				g.request("vote6")
			g.step_id = 1
		1:
			if guest and g.job!=6 and g.votes[0]==6 and g.votes[1]!=6 and first:
				g.request("vote6")
				first = false
			if not s.home() or s.cache<1: return false
			if not guest:
				s.request("example/1")
				s.request("example/1")
			g.step_id = 2
		2:
			if s.pieces.size()!=10 or s.rev()!=2: return false
			if guest:
				var put := "put/2/"+"/".join(K.row(61,Vector2(-5.7,6.73)))
				s.request(put)
				s.request(put)
			g.step_id = 3
		3:
			if s.pieces.size()!=11: return false
			if not guest:
				s.request("save/3/0")
				for p in 2: move_to(g,p,Vector3(5.254+p*5.53,.087,-5.216))
				g.request("ride")
				if g.driver!=0: g.fail("control box blocks cab")
			g.step_id = 4
		4:
			if s.rev()!=4 or g.driver!=0 or g.players[1].position.x<9.8: return false
			if guest and not g.seat[1]: g.request("ride")
			g.step_id = 5
		5:
			if not (g.seat[0] and g.seat[1]): return false
			if guest:
				duplicate = s.local_action(1,"strap")
				if not duplicate: return false
				s.request(duplicate)
				s.request(duplicate)
			g.step_id = 6
		6:
			if s.gear.tools[id].y<.999: return false
			if guest:
				s.request(duplicate)
				s.request("erase/3/241")
				g.life.ask("pin/route/48/40")
			g.step_id = 7
		7:
			if g.life.cursor[1]!=Vector2(12,10): return false
			if not guest: g.life.intercept("strap")
			g.step_id = 8
		8:
			if s.gear.lock!=-1 or s.gear.tools[id].y>.001 or rise<10: return false
			g.request("ride")
			g.step_id = 9
		9:
			if g.seat.has(true): return false
			if not guest:
				for p in 2: move_to(g,p,Vector3(-6.19+.98*p,.068,7.941))
			g.step_id = 10
		10:
			var action: String = s.local_action(g.my,"grab")
			if not action.begins_with("sit/"): return false
			s.request(action)
			s.request(action)
			g.step_id = 11
		11:
			if not s.seated[0] or not s.seated[1]: return false
			if s.places[0]==s.places[1]: g.fail("same seat")
			g.marker = 0.
			g.step_id = 12
		12:
			if g.marker<1.2: return false
			print("Receipt 38 side ",g.my," ticks ",[rise,fall,max_error,max_gaps,s.seated,s.places,s.rev(),g.life.packed_at])
			if g.seat.has(true) or rise<115 or fall<115 or max_error>.115 or max_gaps>.147 or s.rev()!=4 or s.plan().plans[0]!=s.rows() or g.book.data.cash!=130:
				g.fail("deck/seat accuracy")
				return false
			return true
	return false
