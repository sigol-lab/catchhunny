extends RefCounted
## Both ferries' entries are cut out of the shoreline in islet.gd. A real
## collision barrier on each dock/door closes the passage when unmoored.
const I = preload("res://village/islet.gd")
const RED := "ce5644"
const INK := "244658"
const BLUE := "407f8e"
const PALE := "ffedc6"
const STEEL := "87a2a6"
const GOLD := "fabb4e"
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
var ship: Node3D
var rails: StaticBody3D
var docks := []
var doors := []
var spray: Node3D
var signboard: Label3D
var status := -2

func fence(s,parent: Node3D,pos: Vector3,boat: bool) -> StaticBody3D:
	var n := StaticBody3D.new()
	parent.add_child(n)
	n.position = pos
	n.collision_mask = 0
	s.game.solid(n,Y*2.343,Vector3(.267,5.44,14.421))
	var bar  = s.group(Vector3.ZERO,n)
	s.box(bar,Y*.589,Vector3(.183,1.209,13.997),INK)
	for k in 20:
		s.box(bar,Y*.592+Z*(k-9.5)*.694,Vector3(.214,.632,.687),PALE if k%2 else RED).rotation.x = .11
	s.box(bar,Y*1.181,Vector3(.241,.173,14.088),BLUE if boat else GOLD)
	s.game.batch_props(bar)
	return n

func build(s,area: Node3D):
	status = -2
	docks.clear()
	doors.clear()
	ship = s.group(Vector3(770.,0,I.SEA),area)
	ship.name = "MoonShellFerry"
	rails = StaticBody3D.new()
	ship.add_child(rails)
	rails.collision_mask = 0
	var n  = s.group(Vector3.ZERO,ship)
	s.box(n,-Y*.265,Vector3(19.929,.565,14.331),INK,.212)
	s.box(n,-Y*.208,Vector3(19.921,.455,13.979),STEEL,.128)
	for k in 23:
		s.box(n,X*(k-11.)*.856+Y*.022,Vector3(.838,.047,13.682),"c69066" if k%2 else "dea877",.014)
	for z in [-4.873,-.24,4.29]:
		for j in 5:
			s.box(n,X*(j-2.)*3.71+Z*z+Y*.052,Vector3(2.671,.019,.119),PALE,.006)
	for k in 2:
		var dir := 2*k-1
		docks.append(fence(s,area,Vector3(I.WHARF[k],0,I.SEA),false))
		doors.append(fence(s,ship,X*9.952*dir,true))
		var side := Z*dir*6.817
		s.game.solid(rails,side+Y*2.355,Vector3(19.874,5.618,.326))
		s.box(n,side-Y*.147,Vector3(19.98,.479,.76),RED,.129)
		for h in [.45,.919,1.206]: s.box(n,side+Y*h,Vector3(19.82,.083,.099),PALE)
		for j in 15:
			var foot := side+X*(j-7.)*1.39
			s.post(n,foot+Y*.611,.073,1.261,BLUE)
			if j%2==0:
				s.post(n,foot+Y*1.245,.114,.056,GOLD)
				s.post(n,foot-Y*.056+Z*dir*.413,.332,.276,INK).rotation.x = PI*.5
			if j in [2,12]:
				for m in 12:
					var ang := TAU*m/12.
					var loop := foot+Y*.706+Z*.175*dir+Vector3(sin(ang),cos(ang),0)*.411
					s.orb(n,loop,Vector3(.274,.289,.166),RED if m%3 else PALE)
		for x in [-9.,9.]:
			s.post(n,side+X*x+Y*1.298,.071,2.573,BLUE)
			s.post(n,side+X*x+Y*2.683,.133,.304,GOLD)
			s.orb(n,side+X*x+Y*2.902,Vector3.ONE*.297,PALE)
		var cord  = s.cord(n,INK,.036)
		s.stretch(cord,side+X*9.+Y*2.546,side-X*9.+Y*2.546)
		for j in 22:
			s.box(n,side+X*(j-10.5)*.81+Y*2.376,Vector3(.292,.351,.058),[PALE,GOLD,BLUE,RED][j%4])
	var cabin := -Z*5.803
	s.game.solid(rails,cabin+Y*1.604,Vector3(4.051,3.259,1.867))
	s.box(n,cabin+Y*.79,Vector3(4.032,1.553,1.849),PALE,.14)
	s.box(n,cabin+Y*2.102,Vector3(3.807,1.166,1.783),INK,.18)
	s.box(n,cabin+Y*2.748,Vector3(4.412,.369,2.167),PALE,.153)
	s.box(n,cabin+Y*2.953,Vector3(4.15,.124,2.139),RED)
	for k in 4:
		s.box(n,cabin+X*(k-1.5)*.902+Z*.912+Y*2.1,Vector3(.804,.895,.072),"669ca3",.029)
	s.post(n,cabin+Y*3.618,.28,1.332,BLUE)
	s.post(n,cabin+Y*4.182,.292,.49,RED)
	for j in 4:
		s.post(n,cabin+Y*(3.328+j*.327)+X*1.273,.059,.777,INK).rotation.z = PI*.5
	s.post(n,cabin+Y*3.903+X*1.273,.081,1.99,INK)
	s.game.batch_props(n)
	signboard = s.sign_at(ship,cabin+Y*.891+Z*.954,"달조개호",INK,.0084)
	signboard.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	spray = s.group(Vector3.ZERO,ship)
	for i in 27:
		var side := (i%2)*2.-1.
		var dot  = s.orb(spray,Vector3((i%5)*3.1-6.2,-.077,side*7.438),Vector3(1.389+.46*sin(i),.091,.574),"e7fffc")
		dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func close_at(n: StaticBody3D,on: bool):
	n.visible = on
	n.collision_layer = 1 if on else 0

func update(x: float,side: int,remaining: float,visible: bool):
	if not is_instance_valid(ship): return
	if not is_equal_approx(ship.position.x,x):
		ship.position.x = x
		rails.force_update_transform()
		doors[0].force_update_transform()
		doors[1].force_update_transform()
	var state := -1 if remaining>0. else side
	if status!=state:
		status = state
		for k in 2:
			close_at(docks[k],state!=k)
			close_at(doors[k],state!=k)
		spray.visible = state<0
	if not visible: return
	var msg := "달조개호   ·   "+("달조개섬" if side==0 else "본섬")
	if state<0:
		msg += "   %d초"%ceili(remaining)
		for j in spray.get_child_count():
			var n: Node3D = spray.get_child(j)
			var f := fposmod(remaining*.543+j*.115,1.)
			n.position.x = (1 if side==0 else -1)*(f*22.-13.)
			n.position.z = (1 if j%2 else -1)*(8.12-f*.94+sin(j*.89+f)*.289)
			n.position.y = -.087+sin(f*PI)*.057
			n.scale.x = .081+sin(f*PI)*1.79
	if signboard.text!=msg: signboard.text = msg
