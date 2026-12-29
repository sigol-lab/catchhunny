extends RefCounted
const A = preload("res://valley/rail_yard.gd")
const S = preload("res://valley/shape.gd")
const Food = preload("res://valley/treat_art.gd")
const Salvage = preload("res://valley/river_yard.gd")
const DELIVERY := Vector3(1.17,.018,4.504)
const COUNTER := Vector3(.0,.0,-5.962)
const MAIL_SIZE := Vector3(.675,.518,.484)
const COOL := "28595b"
const CREAM := "fbe1b9"
const CRAN := "a04e43"
const HONEY := "dfad59"
var guest: Node3D
var galley: Node3D
var ceremony: Node3D
var frame := ""
var highlighted := -1
var plates := []
var menu_text: Label3D
var displays := [null,null,null]
var history := -1

static func mail(g,n,hurt: bool):
	g.box(n,Vector3.ZERO,MAIL_SIZE,"b17a58" if hurt else "c99968",.049)
	for i in [-1.,1.]:
		g.box(n,Vector3(.22*i,0,0),Vector3(.087,.531,.491),COOL,.018)
		g.box(n,Vector3(.0,0,i*.174),Vector3(.69,.548,.052),CREAM,.014)
		g.box(n,Vector3(0,.035,i*.247),Vector3(.288,.211,.018),CREAM,.009)
		g.box(n,Vector3(.346*i,.059,0),Vector3(.021,.168,.194),CRAN,.009)
		for j in [-1.,1.]:
			g.box(n,Vector3(.053*j,.051,i*.263),Vector3(.116,.017,.018),CRAN,.008).rotation.z = j*.53
	g.box(n,Vector3(.0,.267,0),Vector3(.556,.019,.147),CREAM,.009)
	g.cylinder(n,Vector3(.0,.284,.0),.061,.026,CRAN)
	if hurt:
		for j in [-1.,1.]: g.box(n,Vector3(.0,.287,0),Vector3(.205,.023,.042),CRAN,.011).rotation.y = j*.81

func clear():
	for node in [guest,galley,ceremony]+displays:
		if is_instance_valid(node): S.drop(node)
	guest = null
	galley = null
	plates.clear()
	menu_text = null
	highlighted = -1
	ceremony = null
	displays = [null,null,null]
	history = -1
	frame = ""

func update(j):
	if not j.active(): return
	var g = j.game
	var r = g.life.rail
	var c = g.life.carriage
	var d: Dictionary = j.sheet()
	var mask: int = j.marks() if not d.live else int(d.memory)
	if d.trips[0]: mask |= 64
	if mask!=history:
		clear()
		history = mask
	for i in 3:
		var m: float = [r.path.PAD,r.path.crossing,r.path.limit][i]
		var tr: Transform3D = r.path.frame_at(m)
		var site: Vector3 = tr*Vector3(-6.6,.0,-2.)
		var near_site: bool = j.near(g.my,Vector2(site.x,site.z),104.)
		if not near_site and is_instance_valid(displays[i]):
			S.drop(displays[i])
			displays[i] = null
		if not near_site or is_instance_valid(displays[i]): continue
		var n = g.group(j.area)
		n.transform = tr
		displays[i] = n
		if i==0:
			# The two people on the old print light up the next trip.
			if mask&2 or mask&32:
				var print0 = Sprite3D.new()
				print0.texture = g.life.film.prints.still(2)
				if print0.texture:
					print0.pixel_size = 2.13/print0.texture.get_width()
					print0.position = Vector3(-6.569,2.92,6.)
					print0.rotation.y = PI*.5
					n.add_child(print0)
			if mask&8:
				var cart = g.group(n,Vector3(-4.942,1.334,-7.266))
				cart.scale = Vector3.ONE*.73
				Food.cart(g,cart,0)
				j.visitor(n,Vector3(-3.664,.896,-7.543),"종달빵집","otter",1,false)
		if i==1 and mask&1:
			S.plaque(g.street(),n,Vector3(-8.9,2.6,17.),"토리의 시계 공방",3.991,.65,COOL,PI)
			for x in [-10.46,-7.29]: g.box(n,Vector3(x,1.163,17.),Vector3(.124,2.812,.12),A.TEA)
		if i==2 and mask&4:
			var sign0 = g.group(n,Vector3(-3.314,3.32,-6.272))
			sign0.rotation.y = PI*.5
			sign0.scale = Vector3.ONE*.813
			Salvage.object(g,sign0,0,0)
		if i!=1:
			for q in 2:
				var actor = j.visitor(n,Vector3(-3.61,.884,6.46-q*2.917),"",["bunny","otter"][q],1+q,false)
				actor.rotation.y = PI*.5
		if i!=1 and mask&80:
			for q in 9:
				var y: float = 4.282-sin(PI*q/8.)*.541
				A.lamp(g,n,Vector3(-2.82,y,q*1.72-6.688),.098,[A.WARM,A.ON,"f5ac82"][q%3])
	var need: bool = bool(d.live) and r.running and not r.trial and is_instance_valid(c.cabin.shell)
	var key := str([d.mode,d.served,d.orders]) if need else ""
	if key==frame and (not need or is_instance_valid(guest)):
		if need and j.menu!=highlighted: select_dish(g,j.menu)
		return
	frame = key
	if is_instance_valid(guest): S.drop(guest)
	if is_instance_valid(galley): S.drop(galley)
	guest = null
	galley = null
	plates.clear()
	highlighted = -1
	menu_text = null
	if not need: return
	var mode := int(d.mode)
	var client: String = j.patron()
	var kind: String = ["bear","duck","cat","bunny"][mode]
	if mode==2 and d.served<3: kind = ["otter","cat","bunny"][j.meal()]
	guest = j.visitor(c.deck,DELIVERY,client,kind,1+mode,false)
	guest.rotation.y = PI
	var caption := client
	if mode==2 and d.served<3: caption = client+" · "+g.life.snacks.NAMES[j.meal()]
	S.plaque(g.street(),guest,Vector3(0,2.321,.0),caption,2.381,.446,COOL)
	if mode==2 and d.served<3:
		galley = g.group(c.deck,COUNTER)
		g.box(galley,Vector3(.0,.392,0),Vector3(1.794,.786,.436),COOL,.072)
		g.box(galley,Vector3(.0,.825,0),Vector3(1.893,.108,.584),HONEY)
		for k in 3:
			var dish = g.group(galley,Vector3((k-1)*.598,[.992,1.068,1.005][k],.0))
			dish.scale = Vector3.ONE*.72
			Food.food(g,dish,k,1)
			plates.append(g.cylinder(galley,Vector3((k-1)*.598,.899,0),.264,.045,CREAM))
		var sign0 := S.plaque(g.street(),galley,Vector3(0,1.796,-.122),g.life.snacks.NAMES[j.menu],2.196,.482,COOL)
		menu_text = sign0.get_child(-1) as Label3D
		select_dish(g,j.menu)

func select_dish(g,k: int):
	if not is_instance_valid(menu_text) or k<0 or k>=plates.size(): return
	highlighted = k
	menu_text.text = g.life.snacks.NAMES[k]
	for i in plates.size(): plates[i].material_override = g.paint(HONEY if i==k else CREAM)

func ring(g,n: Node3D):
	# Short samples are baked by tools/rail_sounds.py once, off the game thread.
	if is_instance_valid(n): g.sound.spatial("station_bell",-14.,n.global_position)
