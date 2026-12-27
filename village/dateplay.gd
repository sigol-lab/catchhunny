extends "res://village/datebook.gd"
## Authority only changes results. Display clocks extrapolate from sparse
## samples. The usual position stream carries riders, including late joiners.
const GATES := [[-4.,17.],[0.,8.],[4.,-2.],[-1.,-12.],[2.,-21.]]
const SKY := [Vector2(-2.1,1.8),Vector2(-.6,2.6),Vector2(.4,1.3),Vector2(1.7,2.2),Vector2(2.5,.62),Vector2(1.38,-.8),Vector2(-1.12,-.4)]
const RADIUS := Vector2(39.,17.)
var changed := false
var until_push := 0.
var last_touch := [-5.,-5.]
var last_choice := [-5.,-5.]
var trigger := [0,0]
var transient := [[],[]]

func new_game() -> Dictionary:
	return {"t":0.,"stage":0,"score":0,"step":0,"next":0.,"last":-10.,"speed":0.,"angle":0.,"pos":Vector2.ZERO,"v":Vector2.ZERO,"target":Vector2.ZERO,"stars":0,"flashes":0}

func target(p: int) -> int:
	if not prepared or not can_walk(p): return -1
	var pos := here(p)
	if not pos.is_finite(): return -1
	var idx := -1
	var closest := 3.11*3.11
	for i in destinations.size():
		if not destinations[i].is_finite(): continue
		var d := pos.distance_squared_to(destinations[i])
		if d<closest:
			idx = i
			closest = d
	return idx

func local_action(p: int,key: String) -> String:
	if active(p):
		if key in ["ride","jump","escape"]: return "out/%d"%stamp[p]
		if key=="grab":
			if control[p]==PHOTO: photograph(p,stamp[p])
			return "tap/%d/%d"%[stamp[p],trigger[p]]
		if key=="strap": return "next/%d"%stamp[p]
	elif key=="grab":
		var k := target(p)
		if k>=0: return "start/%d/%d"%[k,stamp[p]]
	return ""

func photograph(p: int,token: int):
	# Only a local key press may take a picture. No received packet can ask
	# the album to save, and an abandoned strip is discarded without a file.
	if taking or game.album.busy or DisplayServer.get_name()=="headless": return
	taking = true
	var epoch: int = game.album.remote.epoch if game.album.remote else -1
	game.sound.cue("snap",-20)
	var previous: bool = game.ui.visible
	game.ui.hide()
	await RenderingServer.frame_post_draw
	game.ui.visible = previous
	taking = false
	if not game.online or game.my!=p or control[p]!=PHOTO or stamp[p]!=token or (game.album.remote and epoch!=game.album.remote.epoch): return
	var frame: Image = game.get_viewport().get_texture().get_image()
	if not frame or frame.is_empty(): return
	frame.convert(Image.FORMAT_RGB8)
	frame.resize(864,486,Image.INTERPOLATE_LANCZOS)
	private_photos[p].append(frame)
	if private_photos[p].size()<4: return
	var paper := Image.create(1776,1020,false,Image.FORMAT_RGB8)
	paper.fill(Color("fdf3d9"))
	for j in 4:
		var start := Vector2i(16+j%2*880,16+j/2*502)
		paper.fill_rect(Rect2i(start-Vector2i(4,4),Vector2i(872,494)),Color(["eb927e","569c98","497e94","dfac51"][j]))
		paper.blit_rect(private_photos[p][j],Rect2i(0,0,864,486),start)
	private_photos[p].clear()
	game.album.capture(NAMES[PHOTO],paper)

func act(p: int,parts: PackedStringArray):
	if parts.size()<2 or not parts[1].is_valid_int(): return
	var id := int(parts[1])
	match parts[0]:
		"pitch","fold": camp(p,id,parts[0]=="pitch")
		"start":
			if active(p) or parts.size()!=3 or not parts[2].is_valid_int() or int(parts[2])!=stamp[p]: return
			if id>=0 and id<NAMES.size() and target(p)==id: join(p,id)
		"out":
			if active(p) and id==stamp[p]: leave(p)
		"tap","next":
			if not active(p) or id!=stamp[p]: return
			if parts[0]=="next":
				if game_time-last_choice[p]<.132: return
				last_choice[p] = game_time
				choose(p)
			elif parts.size()==3 and parts[2].is_valid_int() and int(parts[2])==trigger[p]:
				if game_time-last_touch[p]<.132: return
				last_touch[p] = game_time
				if control[p] not in [KAYAK,SWIM,SWAN,SPARKS,CAROUSEL,KART]: trigger[p] += 1
				tap(p)
			changed = true

func join(p: int,i: int):
	var u = game.current(p)
	if u.playtime.kind[p] or not u.playtime.free_hands(u,p) or game.life.rigging.mode[p] or u.hit[p]>.1: return
	control[p] = i
	stamp[p] += 1
	trigger[p] = 0
	last_touch[p] = -5.
	last_choice[p] = -5.
	var a := new_game()
	var side := float(p*2-1)
	if control[1-p]==i and i in [WHEEL,CAROUSEL,CASTLE,KAYAK,SWAN]:
		a = duties[1-p].duplicate(true)
		if i in [KAYAK,SWAN]:
			if p==0: duties[1].v = Vector2.ZERO
			else: a.v = Vector2.ZERO
	elif i in [KAYAK,SWAN]:
		a.pos = Vector2(59.,sites[i].y)
		a.angle = PI
	elif i==SWIM:
		a.pos = Vector2(44.+p*1.3,588.32)
	elif i==BOWL:
		bowling.setup(self,p)
	elif i==KART:
		a.pos = Vector2(0.,RADIUS.y+side*1.7)
	elif i==SLED:
		a.pos = Vector2(side*2.,29.)
	elif i in [CAMP,CAMPER,PITCH]: a.step = 1
	elif i==COOK: a.step = 2
	elif i==ARCADE: a.step = 1
	duties[p] = a
	var b: CharacterBody3D = u.players[p]
	b.collision_layer = 0
	b.velocity = Vector3.ZERO
	u.impulses[p] = Vector3.ZERO
	u.acting[p] = false
	u.pulling[p] = false
	place_actor(p,0.)
	b.reset_physics_interpolation()
	say(p,NAMES[i]+"  ·  "+GUIDE[i])
	send()
	game.life.update_ui = 0.

func detach(p: int):
	if not active(p): return
	var u = game.current(p)
	if not is_instance_valid(u) or not is_instance_valid(u.players[p]): return
	var body: CharacterBody3D = u.players[p]
	body.collision_layer = 8
	body.velocity = Vector3.ZERO
	u.impulses[p] = Vector3.ZERO
	if u.on_road(p) and u.road_origin().is_finite() and destinations.size()>control[p]:
		var v: Vector2 = destinations[control[p]]+Vector2((p*2-1)*.78,.87)
		body.position = point(v,.137)-u.road_origin()
	body.reset_physics_interpolation()
	u.motion[p] = Vector2.ZERO

func leave(p: int):
	if not active(p): return
	var i: int = control[p]
	var time: float = duties[p].t
	detach(p)
	control[p] = -1
	stamp[p] += 1
	private_photos[p].clear()
	duties[p] = {}
	bowling.release(p)
	visual.remove_rider(p)
	if time>=3.: discover(p,"datebook",i)
	send()
	game.life.update_ui = 0.

func peer_left(p: int):
	leave(p)

func discover(p: int,key: String,n: int):
	var data: Dictionary = game.life.state().duplicate()
	var mask := int(data.get(key,0))
	if mask&(1<<n): return
	data[key] = mask|(1<<n)
	game.life.commit(p,data)

func choose(p: int):
	var a: Dictionary = duties[p]
	match control[p]:
		PICNIC,CAMP,COOK,PITCH,CAMPER:
			a.step = (int(a.step)+1)%PLATES.size()
			a.stage = 0
			a.next = 0.
			say(p,PLATES[a.step])
		SPARKS:
			a.step = (int(a.step)+1)%4
		KART,SLED:
			a.pos = Vector2((p*2-1)*2.,29.) if control[p]==SLED else Vector2(0.,RADIUS.y+(p*2-1)*1.7)
			a.speed = 0.
			a.step = 0
			a.angle = 0.
			a.score = 0
			a.stage = 0
			a.t = 0.
			a.next = 0.
		BOWL:
			if a.stage!=1:
				bowling.setup(self,p)
				a.stage = 0
				a.angle = 0.
		PHOTO: a.step = (int(a.step)+1)%4

func tap(p: int):
	var a: Dictionary = duties[p]
	var i: int = control[p]
	var shared: bool = control[1-p]==i
	var credit := .32 if p==1 and not game.solo else 0.
	a.last = a.t
	a.flashes += 1
	match i:
		WHEEL:
			a.step = 1-int(a.step)
			if shared: duties[1-p].step = a.step
		CAROUSEL:
			if absf(sin(a.t*3.))<.69:
				a.score += 1
				say(p,"박자가 딱 맞았어요!  × %d"%a.score)
		ARCADE:
			if absi(int(a.stage)-int(a.step))==0 and a.t>=a.next-.02:
				a.score += 1
				a.next = a.t+.51
				say(p,"퐁!  %d점"%a.score)
			else: a.score = maxi(0,a.score-1)
		BOWL:
			if a.stage==1: return
			if a.stage==2:
				bowling.setup(self,p)
				a.stage = 0
				return
			bowling.launch(p,a.angle,.5+sin(a.t*2.)*.5)
			a.next = a.t+3.85
			a.stage = 1
		PICNIC,CAMP,COOK,CAMPER,PITCH:
			var catch_mask := int(game.life.state().get("fish",0))
			if (a.step==3 and not (catch_mask&63)) or (a.step==4 and not (catch_mask&4032)):
				say(p,"강물고기를 먼저 낚아 봐요." if a.step==3 else "바닷물고기를 먼저 낚아 봐요.")
				return
			if a.stage!=1:
				a.stage = 1
				a.next = a.t+1.7+a.step*.37
			elif a.t>=a.next and a.t<a.next+1.85+credit:
				a.stage = 2
				a.score += 1
				discover(p,"dishes",a.step)
				game.life.broadcast(game.CREW[p]+"의 "+PLATES[a.step]+" 완성!  ·  식기 전에 같이 먹어요")
			else: say(p,"조금 더 기다려 볼까요?")
		STARS:
			if a.score>=SKY.size(): a.score = 0
			if a.pos.distance_to(SKY[a.score])<.565:
				a.score += 1
				if a.score==SKY.size(): game.life.broadcast("일곱 개의 별에 불이 들어왔어요!")
		SPARKS:
			if a.t>=a.next:
				a.next = a.t+2.45
				a.score += 1
				if shared and duties[1-p].next-duties[1-p].t>1.28:
					a.next += .6
					duties[1-p].next = duties[1-p].t+3.05
					game.life.broadcast("둘이 쏘아 올린 커다란 하트!")
		KAYAK,SWAN,SWIM:
			var dir: Vector2 = game.motion[p]
			if dir.length()<.1: dir = Vector2.RIGHT.rotated(a.angle)
			a.v = (a.v+dir*(2.33 if i==KAYAK else 1.75)).limit_length(7.3)
		FISH,DEEP:
			if a.stage==0:
				a.stage = 1
				a.next = a.t+randf_range(2.58,5.93)
				a.step = mini(5,floori(pow(randf(),1.48)*6.))+(6 if i==DEEP else 0)
			elif a.t>=a.next and a.t<=a.next+2.2+credit:
				a.score += 1
				a.stage = 0
				discover(p,"fish",a.step)
				game.life.broadcast(game.CREW[p]+"의 낚싯줄에 "+SPECIES[a.step]+" 한 마리!")
			else:
				a.stage = 0
				say(p,"빈 바늘이에요. 찌가 가라앉을 때 당겨요.")
		CASTLE:
			if a.t<a.next: return
			if a.score==8: a.score = 0
			a.score += 1
			a.next = a.t+.74
			a.stage = 0
			if a.score==8: game.life.broadcast("모래성 꼭대기에 깃발을 올렸어요!")
			if shared:
				duties[1-p].score = a.score
				duties[1-p].last = duties[1-p].t
		KART:
			if a.speed>2.: a.speed *= .61
		SLED:
			if a.stage==0: a.stage = 1
		PHOTO:
			a.score = (a.score+1)%4

func place_actor(_p: int,_dt: float):
	pass
