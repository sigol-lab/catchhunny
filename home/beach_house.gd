extends RefCounted
## The cottage is separate from the primary home. Furniture updates replace
## only the changed cells and release their collision shapes immediately.
const P = preload("res://home/beach_plan.gd")
const D = preload("res://home/decor.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const OAT := "fff1d5"
const OAK := "9c623e"
const INK := "344759"
var game
var root: Node3D
var shell: Node3D
var roof: Node3D
var facade: Node3D
var bodies := {}
var placed := {}
var theme := []
var rev := -1
var built := false
var signboard: Label3D
var dais: Node3D

func clear():
	if is_instance_valid(root):
		for body in root.find_children("*","StaticBody3D",true,false):
			body.collision_layer = 0
		root.hide()
		root.queue_free()
	root = null
	rev = -1
	built = false
	bodies.clear()
	placed.clear()
	theme.clear()

func mount(g,s,area: Node3D):
	clear()
	game = g
	root = g.group(area,P.GROUND)
	root.name = "ShellCottage"
	dais = game.group(root)
	for side in [-1,1]:
		s.post(dais,Vector3(side*8.87,.7,-8.74),.124,1.43,OAK)
		s.post(dais,Vector3(side*8.87,.7,8.74),.124,1.43,OAK)
		game.box(dais,Vector3(side*8.87,.81,0),Vector3(.068,.127,17.483),OAT)
	for j in 4:
		game.box(dais,Vector3(-7.48,.126+j*.289,-5.9),Vector3(1.467,.264,5.26),OAK if j%2 else "e0b77c")
		game.box(dais,Vector3(6.94,.172+j*.346,-5.16),Vector3(2.52,.318,3.89),"d9a779" if j%2 else OAT)
	game.box(dais,-Y*.078,Vector3(18.055,.121,18.089),"d7bb8a")
	game.batch_props(dais)
	var post := Vector3(3.413,0.,10.269)
	signboard = s.sign_at(root,post+Y*1.737+Z*.192,"조개 지붕 별장",INK,.0076)
	signboard.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	for side in [-1,1]: s.post(root,post+Vector3(side*1.638,.94,0),.104,1.891,OAK)
	s.box(root,post+Y*1.727,Vector3(4.81,1.001,.269),INK,.125)
	s.box(root,post+Y*2.221,Vector3(4.972,.135,.351),OAT)

func remove_shell():
	if is_instance_valid(shell):
		for node in shell.find_children("*","StaticBody3D",true,false): node.collision_layer = 0
		shell.hide()
		shell.queue_free()
	theme.clear()

func construct(s,skin: Array):
	remove_shell()
	theme = skin.duplicate()
	shell = game.group(root)
	roof = game.group(shell)
	facade = game.group(shell)
	var inside := StaticBody3D.new()
	shell.add_child(inside)
	inside.collision_mask = 0
	inside.collision_layer = 4
	var glaze: String = P.COLORS[skin[0]]
	var siding: String = P.COLORS[skin[1]]
	var timber: String = P.COLORS[skin[2]]
	var shutter: String = P.COLORS[skin[3]]
	var canopy: String = P.COLORS[skin[4]]
	var finish = game.group(inside)
	for j in 40:
		var plank = s.box(finish,Vector3(0,-.078,(-19.5+j)*.455),Vector3(18.287,.153,.45),timber,.012)
		if game.field_art.enabled: game.field_art.pave(plank,game.field_art.BOARDS,timber)
	# The floor is flush with the island base. The house has no invisible
	# threshold that a low vehicle or fallen character can get stuck behind.
	for axis in 3:
		var yaw := [0.,PI*.5,-PI*.5][axis] as float
		var axis_q := [Vector3(0,0,-9.191),Vector3(-9.19,0,-3.),Vector3(9.19,0,-3.)][axis] as Vector3
		var w := 18.544 if axis==0 else 12.387
		var wall = game.group(finish,axis_q)
		wall.rotation.y = yaw
		s.box(wall,Y*1.989,Vector3(w,4.02,.241),siding)
		game.solid(inside,axis_q+Y*1.972,Vector3(w,4.126,.269)).rotation.y = yaw
		for j in 11:
			s.box(wall,Y*(.141+j*.364)-Z*.139,Vector3(w,.064,.047),OAT,.017)
		for k in (3 if axis==0 else 2):
			var at := X*6.1*(k-(1. if axis==0 else .5))
			for sign0 in [-1,1]:
				var q: Vector3 = at+Y*2.121+Z*.18*sign0
				s.box(wall,q,Vector3(3.738,2.166,.147),OAT,.066)
				s.box(wall,q+Z*.097*sign0,Vector3(3.461,1.917,.061),"8cc5d1")
				s.box(wall,q+Z*.138*sign0,Vector3(.087,1.968,.062),OAT)
				s.box(wall,q+Z*.138*sign0,Vector3(3.47,.094,.05),OAT)
				s.box(wall,q+X*2.05*sign0,Vector3(.526,2.17,.184),shutter)
			s.box(wall,at+Y*1.062,Vector3(3.91,.132,.902),OAK)
	for sign0 in [-1,1]:
		var corner := Vector3(sign0*8.98,2.,3.387)
		s.box(facade,corner,Vector3(.32,4.039,.297),OAK,.035)
		s.box(facade,Vector3(6.12*sign0,2.,3.191),Vector3(6.13,4.028,.259),siding)
		game.solid(inside,Vector3(6.12*sign0,2.,3.191),Vector3(6.22,4.14,.266))
		s.box(facade,Vector3(5.91*sign0,2.13,3.34),Vector3(4.256,2.297,.168),shutter)
		for k in 3: s.box(facade,Vector3(5.91*sign0+1.294*(k-1),2.13,3.47),Vector3(1.182,1.948,.083),"f3d999")
		s.box(facade,Vector3(2.93*sign0,1.9,3.19),Vector3(.268,3.81,.438),OAK)
		s.box(facade,Vector3(5.916*sign0,.984,3.415),Vector3(4.815,.183,.65),OAT)
		for k in 8:
			s.orb(facade,Vector3(5.93*sign0+(k-3.5)*.547,1.188,3.544),Vector3(.72,.55,.416),"71944c")
			s.orb(facade,Vector3(5.93*sign0+(k-3.5)*.547,1.32,3.723),Vector3(.162,.233,.189),"ff9469" if k%2 else OAT)
		s.box(roof,Vector3(0,5.324,-3.+3.47*sign0),Vector3(20.15,.478,7.893),glaze,.13).rotation.x = sign0*.359
		for k in 20:
			s.box(roof,Vector3((k-9.5)*1.02,5.54,-3.+3.47*sign0),Vector3(.067,.103,7.991),OAT).rotation.x = sign0*.359
		for k in 9:
			s.box(roof,Vector3(9.165*sign0,4.+.269*k,-3.),Vector3(.28,.29,12.69-1.329*k),siding)
		s.post(facade,Vector3(2.8*sign0,3.157,3.566),.177,.442,"ffe38d")
	s.box(roof,Vector3(0,6.81,-3.),Vector3(20.41,.418,.513),glaze,.179)
	s.box(roof,Vector3(7.07,6.26,-4.58),Vector3(1.01,3.17,.921),"b6604d")
	s.box(roof,Vector3(7.07,7.916,-4.58),Vector3(1.29,.261,1.16),OAT)
	s.box(roof,Vector3(0,3.994,3.12),Vector3(18.627,.33,.453),OAT)
	for j in 17:
		var tone: String = canopy if j%2==0 else OAT
		s.box(roof,Vector3((j-8)*.457,3.615,4.54),Vector3(.455,.132,3.064),tone,.038).rotation.x = .219
		s.box(roof,Vector3((j-8)*.457,3.134,6.),Vector3(.449,.379,.096),tone,.039)
	for p in [finish,roof,facade]: game.batch_props(p)

func sync(s,a: Dictionary):
	if not is_instance_valid(root) or rev==a.v: return
	rev = a.v
	built = bool(a.flags&(1<<P.HOUSE))
	dais.visible = not built
	signboard.text = "둘만의 달조개 별장" if built else "별장 터   ·   첫 입주 후"
	if built and a.skin!=theme: construct(s,a.skin)
	elif not built: remove_shell()
	if not built and bodies.is_empty(): return
	var seen := {}
	for row in a.r:
		seen[row[0]] = true
		if placed.get(row[0])==row: continue
		erase(row[0])
		var n := StaticBody3D.new()
		root.add_child(n)
		n.position = P.pos(row[0])
		n.rotation.y = row[2]*PI*.5
		n.collision_mask = 0
		n.collision_layer = 1
		var k: int = P.PIECES[row[1]]
		var span := P.L.extent(k)
		var display = game.group(n)
		D.decorate(game,display,k,row[3])
		if k<41: game.batch_props(display)
		if P.L.layer(k)==2: game.solid(n,Y*(span.y*.5-.038),span)
		bodies[row[0]] = n
		placed[row[0]] = row
	for id in bodies.keys():
		if not seen.has(id): erase(id)

func erase(id: int):
	if not bodies.has(id): return
	var n: StaticBody3D = bodies[id]
	n.hide()
	n.collision_layer = 0
	n.queue_free()
	bodies.erase(id)
	placed.erase(id)

func cutaway(foot: Vector2,editing: bool):
	if not is_instance_valid(root): return
	var d := foot-P.I.COTTAGE
	root.visible = editing or d.length_squared()<270.*270.
	if not root.visible or not built or not is_instance_valid(roof): return
	var inside := editing or absf(d.x)<9.59 and d.y> -9.82 and d.y<6.61
	roof.visible = not inside
	facade.visible = not inside
