extends "res://tests/contract_play.gd"
## Capture actual 3D movement from the isolated solo build. This never opens
## the player's album. Pass --scout for three angle checks per take instead.
const I = preload("res://village/islet.gd")
const CAPTIONS := {
	"tank":["01   /   물결 따라 수족관 이사","하나, 둘, 같이 들어!"],
	"float":["02   /   달빛 수레 행진","꽃수레에 불을 밝히고"],
	"post":["03   /   무지개 열기구 우편","오늘은 하늘로 배달 갑니다"],
	"pets":["04   /   둘만의 마을","산책은 셋이서"],
	"coast":["05   /   남쪽 강변","한 바퀴만 더 탈까?"],
	"boat":["06   /   동쪽 선착장","픽업도 함께 타는 배"],
	"home":["07   /   달조개섬","다음 집은 바다가 보이는 곳으로"],
	"cove":["08   /   둘이 보낸 하루","Catch hunny    2.0"]
}
const BASE := "res://.tests/road20/reel/"
var take := "tank"
var shot_folder := BASE
var scout := false
var recorded := 0
var bar := Panel.new()
var cut := Label.new()
var nameplate := Label.new()

func base_style(words:=[]):
	if not words: words = CAPTIONS[take]
	var layer := CanvasLayer.new()
	layer.layer = 110
	g.add_child(layer)
	layer.add_child(bar)
	var box := StyleBoxFlat.new()
	box.bg_color = Color("153337eb")
	box.set_corner_radius_all(14)
	bar.add_theme_stylebox_override("panel",box)
	bar.position = Vector2(44.,559.)
	var rule := ColorRect.new()
	rule.color = Color("ffca64")
	rule.position = Vector2(19.,19.)
	rule.size = Vector2(4,61)
	bar.add_child(rule)
	for h in [cut,nameplate]:
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_theme_font_size_override("font_size",17 if h==cut else 29)
		h.add_theme_color_override("font_color",Color("ffce70" if h==cut else "fff9ed"))
		h.position = Vector2(37.,13. if h==cut else 40.)
		h.text = words[0 if h==cut else 1]
		bar.add_child(h)
	bar.size = Vector2(maxf(nameplate.get_combined_minimum_size().x,cut.get_combined_minimum_size().x)+64.,99.)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE

func step(a:=Vector2.ZERO,b:=Vector2.ZERO):
	await physics_frame
	g.my = 0
	g.motion[0] = a.limit_length()
	g.motion[1] = b.limit_length()
	g.life.tick(DT)
	g.calendar.run(g,DT)
	g.tick(DT)
	g.shifts.advance(g,DT)
	g.animate(DT)
	clock_ticks += 1

func camera(t: int,length: int,center: Vector3,eye: Vector3):
	if t%2==1: return
	var last := length-2
	if scout and t not in [0,2*(length/4),last]: return
	for tag in g.tags: tag.hide()
	g.ui.hide()
	g.cam.global_position = eye
	g.cam.look_at(center)
	g.cam.reset_physics_interpolation()
	bar.modulate.a = 1. if scout else clampf(mini(t+1,last-t+1)/19.,0.,1.)
	await RenderingServer.frame_post_draw
	var path := shot_folder+take+("_scout_" if scout else "_")+"%04d.jpg"%recorded
	check(root.get_texture().get_image().save_jpg(path,.952)==OK,path)
	recorded += 1

func start():
	var inputs = OS.get_cmdline_user_args()
	for code in CAPTIONS:
		if "--"+code in inputs: take = code
	if DisplayServer.get_name()=="headless" or "--tour" not in inputs:
		print("This camera needs the rendered solo practice scene.")
		quit(2)
		return
	scout = "--scout" in inputs
	DirAccess.make_dir_recursive_absolute(BASE)
	await town()
	g.album.enabled = false
	g.solo.assist = false
	g.calendar.restore(100*2400.+994.)
	base_style()
	for p in 2:
		switch(p)
		key(KEY_N)
		g.life.journal.select(12)
		key(KEY_RIGHT)
		key(KEY_RIGHT)
		key(KEY_1)
		key(KEY_ENTER)
		await frames(4)
	switch(0)
	await frames(5)
	g.cam.fov = 57.
	match take:
		"tank","float","home": await moving_load()
		"boat": await voyage()
		"post": await post()
		"pets": await stroll()
		"coast","cove": await holiday()
	check(recorded==(3 if scout else 150),"captured frame count "+str(recorded))
	await end("on-location "+take+" frames "+str(recorded))

func moving_load():
	var number := 50 if take=="tank" else 57 if take=="float" else 64
	if not await arrive(number): return
	var j := 2 if take=="tank" else 1 if take=="float" else 0
	if take=="float":
		for k in range(3,15):
			drop_near(k,s.center(k)+Vector3.UP*.16)
		await run_for(110)
		check(s.count_fixed()==12,"decorate floats")
	if not await stage_hand(j): return
	g.ui.hide()
	var n := 300
	var start: Vector3 = s.goods[j].global_position
	for tick in n:
		var dir := Vector2.UP*.87
		var f := tick/float(n)
		if take=="float": dir = Vector2(-.3,-.64)
		await step(dir,dir)
		var point: Vector3 = s.goods[j].global_position
		var axis := Vector3(1.61-f*4.83,1.62+.54*f,-6.75+f*.97)
		if take=="float": axis = Vector3(4.66-6.42*f,2.69+.61*f,7.21+f*.77)
		if take=="home": axis = Vector3(-4.7+4.9*f,2.31+f,6.45+f*1.8)
		await camera(tick,n,point+Vector3.UP*.13,point+axis)
	check(s.hand==[j,j] and s.goods[j].global_position.distance_to(start)>3.,"walking shot "+str([s.hand,start,s.goods[j].global_position]))

func voyage():
	s = g.street()
	var f = g.life.voyage.ferry
	var r = s.rigs[2]
	r.transform = Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(742.7,0,I.SEA))
	r.force_update_transform()
	r.update_gear()
	place(0,Vector2(743.,I.SEA-1.79))
	place(1,Vector2(743.,I.SEA+1.79))
	await run_for(23)
	g.request("ride")
	switch(1)
	g.request("ride")
	switch(0)
	await run_for(20)
	check(g.seat==[true,true],"take seats")
	for j in 529:
		await step(Vector2.UP if r.position.x<765.34 else Vector2.DOWN if r.speed>.352 else Vector2.ZERO)
		if r.position.x>765.3 and r.speed<=.203: break
	await run_for(58)
	click()
	check(f.moving,"sailing")
	await run_for(343)
	for t in 300:
		await step()
		var center := Vector3(f.x,1.13,I.SEA)
		var a := float(t)/299.
		var eye := center+Vector3(-17.+11.*a,8.43+a*2.21,18.53+2.53*a)
		await camera(t,300,center,eye)
	check(g.seat==[true,true] and f.x>823.,"crossing")

func post():
	if not await arrive(61): return
	for j in 15:
		drop_near(j,s.center(j)+Vector3.UP*.39)
	await run_for(120)
	check(s.completed==15,"balloon loads")
	for p in 2:
		here(p,s.goal(1)+s.at(1.03 if p==0 else -1.03,1.84))
	await run_for(7)
	for p in 2:
		switch(p)
		key(KEY_F)
		await frames()
	switch(0)
	check(s.riders==[1,1],"balloon basket")
	click()
	for t in 300:
		await step()
		var h: float = s.rise[1]
		var a := float(t)/299.
		var point := Vector3(.0,h+2.9+a*3.21,-18.6)
		await camera(t,300,s.to_global(point),s.to_global(point+Vector3(3.+a*9.,.58+a*5.,12.+a*13.)))
	check(s.rise[1]>3.,"flight")

func stroll():
	s = g.street()
	var village = s.pets
	var id := 0
	var by := Vector2(-11.,22.1)
	place(0,by)
	place(1,by+Vector2(1.78,.6))
	s.contacts.users[s.traffic.N+id].retire()
	var animal: Dictionary = village.animals[id]
	animal.pos = by+Vector2(0.,1.12)
	animal.pace = 0.
	animal.yaw = PI
	animal.dir = Vector2.ZERO
	animal.left = 2.
	await frames(5)
	g.request("liftpet")
	await frames(4)
	check(village.carried[0]==id,"pick up")
	key(KEY_N)
	g.life.journal.select(6)
	key(KEY_2)
	await frames(3)
	key(KEY_ESCAPE)
	g.request("liftpet")
	await frames(4)
	var family = g.life.companions
	family.submit("leash",id,family.rev())
	await frames(4)
	check(family.leash[0],"take leash")
	for t in 300:
		var steer := Vector2(0.,.61)
		await step(steer,steer)
		var a := float(t)/299.
		var point: Vector3 = g.players[0].global_position+Vector3(.63,.87,0.)
		await camera(t,300,point,point+Vector3(-3.391-1.71*a,1.53+.56*a,4.81-.71*a))

func holiday():
	var outings = g.life.outings
	var choice: int = outings.WHEEL if take=="coast" else outings.SWAN
	for p in 2:
		switch(p)
		place(p,outings.destinations[choice]+Vector2((p*2-1)*.597,.169))
		await frames(3)
		click()
		await frames(4)
		check(outings.control[p]==choice,"out to sea "+str(p))
	switch(0)
	await frames(30)
	for t in 300:
		var steer := Vector2(.10,-.681) if choice==outings.SWAN else Vector2.ZERO
		await step(steer,steer)
		var a := float(t)/299.
		var point: Vector3 = (g.players[0].global_position+g.players[1].global_position)*.5+Vector3.UP*.79
		var eye: Vector3 = point+Vector3(-5.51+1.33*a,2.27,-5.751-1.49*a)
		if choice==outings.WHEEL:
			var base: Vector3 = Chapter.point(outings.sites[choice]+Vector2(1.,0.),6.94)
			point = point.lerp(base,.45+.49*a)
			eye = point+Vector3(3.81+6.445*a,2.16+5.07*a,12.+a*15.)
		await camera(t,300,point,eye)
