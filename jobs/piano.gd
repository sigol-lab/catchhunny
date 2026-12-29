extends "res://jobs/route_job.gd"
## A two-flight dogleg, open balcony and freight lift allow very different
## solutions. Check the actual floor of every delivery, including the top deck.
const HEIGHT := 3.24
const LIFT := Vector3(19.22,0,-21.8)
const COUNT := 12
const FINISH := ["793f35","2e404b","e5d4b1"]
const GROUPS := ["살구","바다","달빛"]
var platform: AnimatableBody3D
var lift_y := 0.
var lift_goal := 0.
var lift_wait := 0.
var switch_lamp: MeshInstance3D
var rated := 0.
var leg := 0
var signs := []

func bottom(n: int) -> Vector3:
	var channel := n%3
	var shift: float = [0.,0.,-1.61,1.61][n/3]
	var z: float = [27.,34.,19.,19.][n/3]
	return at((channel-1)*12.3+shift,z)

func top(n: int) -> Vector3:
	var at_x: float = [-9.4,0.,9.4][n%3]
	var x: float = [0.,0.,-2.81,2.81][n/3]
	var z: float = [0.,2.08,1.1,1.1][n/3]
	var upstairs := n%3==1
	return at(at_x+x,(-46.33 if upstairs else -23.92)+z,HEIGHT*(2 if upstairs else 1))

func setup():
	await foundation("ccae88","town")
	if discarded: return
	placard(at(-4.7,41.),"주말 음악회",OAK)
	for side in [-1,1]:
		for n in [1,7,29,36]:
			game.tree(at(side*21.3,n),land)
		for z in [5.6,12.9]:
			var wide := 13.33 if (side<0)==(z==5.6) else 20.95
			var x: float = side*(22.8-wide*.5)
			block(at(x,z,1.22),Vector3(wide,2.46,.517),"c18f6a",.065)
			box(land,at(x,z,1.84),Vector3(wide,.122,.55),"ffdeb2")
			for k in int(wide/1.9):
				box(land,at(x-wide*.5+.69+k*1.9,z,1.194),Vector3(.157,2.4,.629),OAK)
	# Wall openings and stair landings are wider than a piano with two hands
	# on opposite ends. The stage fronts stay open for an improvised hoist.
	deck(-22.1,13.8,HEIGHT)
	deck(-45.17,9.4,2.*HEIGHT)
	for x in [-16.35,-7.11,6.9,16.35]:
		for z in [-16.3,-27.89,-41.7,-48.8]:
			var h := HEIGHT*(2. if z< -39. else 1.)
			block(at(x,z,h*.5-.09),Vector3(.42,h-.18,.42),OAK)
			box(land,at(x,z,.23),Vector3(.77,.46,.77),STONE)
	for s in [-1,1]:
		for i in 5:
			var x: float = s*(3.64+2.98*i)
			var h := 2.*HEIGHT
			box(land,at(x,-49.11,h+2.),Vector3(3.03,4.13,.362),"8c3d49")
			for k in 6: post(land,at(x-1.22+.47*k,-48.911,h+2.04),.237,4.069,"b45555" if k%2 else "9f494a")
	box(land,at(0,-49.2,2.*HEIGHT+1.94),Vector3(6.74,4.6,.67),OAK)
	var sign0 := sign_at(land,at(0,-48.71,2.*HEIGHT+2.33),"다락방 연주회",INK,.014)
	sign0.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	for i in 7:
		var x: float = (i-3)*.64
		var h := 1.13+.27*cos(i*2.85)
		post(land,at(x,-48.63,2.*HEIGHT+.35+h*.5),.169,h,"d3ad55")
	flight(at(-11.5,-2.),at(-11.5,-15.21,HEIGHT),6.4,"ad7453",true)
	flight(at(1.2,-28.96,HEIGHT),at(1.2,-40.5,2.*HEIGHT),6.12,"ad7453",true)
	for s in [-1,1]:
		rail(at(-11.5+s*3.18,-2.),at(-11.5+s*3.18,-15.2,HEIGHT))
		rail(at(1.2+s*3.03,-29.,HEIGHT),at(1.2+s*3.03,-40.5,2.*HEIGHT))
	rail(at(-7.62,-15.18,HEIGHT),at(7.7,-15.18,HEIGHT))
	rail(at(-16.61,-40.53,2.*HEIGHT),at(-2.11,-40.53,2.*HEIGHT))
	rail(at(4.52,-40.53,2.*HEIGHT),at(16.61,-40.53,2.*HEIGHT))
	placard(at(-6.7,-3.),"연주대 ↑",SEA,2.85)
	lift_build()
	for j in COUNT:
		if slice_until and await build_pause(): return
		var i := j%3
		var title: String = GROUPS[i]+"  ·  "+["피아노","의자","보면대","악기함"][j/3]
		var dim: Vector3 = [Vector3(2.68,1.66,1.17),Vector3(1.36,.811,.71),Vector3(.85,1.58,.734),Vector3(1.51,.473,.654)][j/3]
		var kg: float = [57.,14.,8.,17.][j/3]
		item(bottom(j),dim,kg,"",title,RACK)
		var n = skin[j]
		match j/3:
			0: piano(n,i)
			1:
				box(n,Vector3.UP*.264,Vector3(1.36,.278,.711),FINISH[i],.121)
				for x in [-.526,.526]:
					for z in [-.233,.233]: box(n,Vector3(x,-.145,z),Vector3(.102,.52,.119),OAK)
			2:
				post(n,Vector3.DOWN*.7,.353,.1,FINISH[i])
				post(n,Vector3.DOWN*.11,.039,1.21,IRON)
				box(n,Vector3.UP*.476,Vector3(.845,.511,.068),OAK).rotation.x = -.315
				for x in [-.187,.187]:
					box(n,Vector3(x,.489,.047),Vector3(.349,.422,.025),OAT).rotation.x = -.312
			3:
				box(n,Vector3.ZERO,dim,FINISH[i],.203)
				for x in [-.441,.441]: box(n,Vector3(x,0,0),Vector3(.07,.496,.667),GOLD)
				box(n,Vector3.UP*.258,Vector3(.349,.064,.08),IRON)
		slot_tag(top(j),title,PALETTE[i],dim.x+.63,dim.z+.7,dim.y+.31)
		pad(bottom(j),dim.x+.6,dim.z+.8,"ecd4a7",PALETTE[i])
	progress(0,COUNT)

func deck(z: float,depth: float,h: float):
	var p := at(0,z,h-.172)
	var dim := Vector3(33.61,.344,depth)
	box(land,p,dim,"9b7452",.048)
	game.solid(ground,p,dim)
	for i in 46:
		box(land,at((i-22.5)*.73,z,h+.007),Vector3(.725,.022,depth-.13),"cb9663" if i%2 else "dba876",.008)
	for side in [-1,1]:
		box(land,p+at(0,side*depth*.5),Vector3(33.7,.26,.12),"874a38")

func piano(n: Node3D,i: int):
	var c: String = FINISH[i]
	box(n,at(0,-.249,.04),Vector3(2.63,1.53,.645),c,.093)
	box(n,at(0,-.228,.776),Vector3(2.66,.107,.745),c)
	box(n,at(0,.23,.069),Vector3(2.61,.169,.717),c)
	box(n,at(0,.19,.52),Vector3(.851,.439,.076),OAK,.047).rotation.x = -.257
	string_plate(n)
	for side in [-1,1]:
		box(n,at(side*1.245,.24,.14),Vector3(.176,.367,.644),c,.067)
		for z in [-.437,.391]:
			post(n,at(side*1.133,z,-.383),.088,.739,c)
			post(n,at(side*1.133,z,-.76),.107,.105,"cda758")
		box(n,at(side*1.31,0,-.073),Vector3(.068,.091,.479),"b69645")
	for k in 36:
		var x := -.5*2.18+k*.0624
		box(n,at(x,.352,.187),Vector3(.059,.098,.462),OAT,.012)
		if k%7 not in [2,6] and k!=35: box(n,at(x+.033,.253,.252),Vector3(.04,.061,.256),"282837",.009)
	for k in 3: box(n,at((k-1)*.186,.052,-.748),Vector3(.105,.074,.382),GOLD,.023)
	game.batch_props(n)

func string_plate(n: Node3D):
	box(n,at(0,.141,.329),Vector3(.633,.055,.041),GOLD,.018)
	for x in [-.711,.711]: post(n,at(x,.06,.493),.038,.504,"d0a552")

func lift_build():
	platform = AnimatableBody3D.new()
	platform.sync_to_physics = false
	platform.collision_layer = 1
	platform.collision_mask = 0
	add_child(platform)
	platform.position = LIFT
	var size := Vector3(4.76,.283,6.55)
	box(platform,Vector3.DOWN*.138,size,STONE)
	game.solid(platform,Vector3.DOWN*.138,size)
	for z in [-3.11,3.11]:
		box(platform,at(0,z,.035),Vector3(4.703,.065,.33),GOLD)
		for x in [-1.99,1.99]:
			post(land,LIFT+at(x,z,2.741),.138,5.482,IRON)
			post(platform,at(x,z,.52),.184,1.,GOLD)
	box(land,LIFT+Vector3.UP*5.54,Vector3(4.7,.267,6.7),IRON)
	switch_lamp = orb(platform,at(1.99,3.11,1.16),Vector3.ONE*.357,"83ce83")
	var txt := sign_at(platform,at(1.71,3.11,1.76),"화물 승강기",IRON,.0061)
	signs.append(txt)

func near_lift(pn: int) -> bool:
	var d := (here(pn)-LIFT).abs()
	return d.x<3.3 and d.z<4.97 and (d.y<1. or absf(d.y-HEIGHT)<1. or absf(d.y-lift_y)<1.3)

func custom(pn: int,key: String) -> bool:
	if key=="strap" and near_lift(pn):
		if lift_wait<=0. and is_equal_approx(lift_y,lift_goal):
			lift_goal = HEIGHT if lift_y<.3 else 0.
			lift_wait = .74
			latch(pn)
		return true
	return false

func step(dt: float):
	lift_wait = maxf(0.,lift_wait-dt)
	rated = 0.
	if not is_equal_approx(lift_y,lift_goal):
		for j in COUNT:
			var v := (goods[j].position-LIFT).abs()
			if v.x<2.62 and v.z<3.44 and absf(v.y-lift_y)<1.91 and state[j]==LOOSE: rated += goods[j].mass
		var safe := true
		if lift_goal<lift_y:
			for pn in 2:
				var p := here(pn)-LIFT
				if p.y<=lift_y-1.5 and absf(p.x)<2.81 and absf(p.z)<3.71: safe = false
			for j in COUNT:
				var v := goods[j].position-LIFT
				if absf(v.x)<2.93 and absf(v.z)<3.85 and v.y+dims[j].y*.5<lift_y-.26 and state[j] not in [STOWED,FIXED]:
					safe = false
		if not safe or rated>104.:
			lift_goal = HEIGHT if lift_goal<lift_y else 0.
		else:
			lift_y = move_toward(lift_y,lift_goal,dt*.967)
			platform.position.y = lift_y
	for j in COUNT:
		if state[j]!=LOOSE: continue
		if resting(j,dt,rest_zone(j,1.54 if j<3 else 1.17,.56),.34): fix(j)
	progress(count_fixed(),COUNT)

func refresh():
	super.refresh()
	if not is_instance_valid(platform): return
	if game.guest_view: platform.position.y = lift_y
	signs[0].text = "화물 승강기  ·  104 kg" if rated<=104. else "무게 초과"
	switch_lamp.material_override = game.lens("68d293" if is_equal_approx(lift_y,lift_goal) else "ff9e50",1.31)

func tally(pn: int) -> String:
	if near_lift(pn): return "Q  승강기   ·   104 kg    %d / %d"%[completed,total]
	return "연주대   %d / %d    ·    %s"%[completed,total,"두 층" if hand[pn]<0 else GROUPS[hand[pn]%3]]

func pack_extra(f: PackedFloat32Array):
	f.append_array([lift_y,lift_goal,rated])

func restore_extra(f: PackedFloat32Array,k: int):
	lift_y = clampf(f[k],0.,HEIGHT)
	lift_goal = HEIGHT if f[k+1]>.5*HEIGHT else 0.
	rated = clampf(f[k+2],0.,500.)
	platform.position.y = lift_y
	progress(count_fixed(),COUNT)
