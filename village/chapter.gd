extends RefCounted
## A feature only retains the root node, never the RefCounted that owns it.
## Street coordinates are absolute, even when two lots use different origins.
var game
var area: Node3D
var code: String
var title: String

func setup(g,id: String,label: String):
	game = g
	code = id
	title = label

func authority() -> bool:
	return is_instance_valid(game) and (game.solo!=null or game.my==0)

func here(p: int) -> Vector2:
	var small = game.current(p)
	var street = small.street()
	if not street or not small.on_road(p): return Vector2.INF
	var pos: Vector3 = small.players[p].position+street.datum
	return Vector2(pos.x,pos.z)

func can_walk(p: int) -> bool:
	return game.in_village(p) and not game.with_pet(p) and not game.current(p).playtime.passenger(p)

func near(p: int,target: Vector2,radius: float) -> bool:
	var at := here(p)
	return at.is_finite() and at.distance_squared_to(target)<=radius*radius

func say(p: int,note: String):
	game.life.notice(p,note)

func begin():
	pass

func peer_left(_p: int):
	pass

func stop():
	if is_instance_valid(area): area.queue_free()
	area = null

func mount(s):
	area = game.group(s.scenery)
	area.name = "Town_"+code

func advance(_dt: float):
	pass

func cards(_ui):
	pass

func act(_p: int,_parts: PackedStringArray):
	pass

func local_action(_p: int,_key: String) -> String:
	return ""

func cue(_p: int) -> String:
	return ""

func pack() -> Dictionary:
	return {}

func read(_value: Dictionary):
	pass

func send(extra: Dictionary={}):
	if authority() and game.online and not game.solo:
		game.life.send(code,extra if not extra.is_empty() else pack())

static func number(x,lo: int,hi: int) -> bool:
	return (x is int or x is float) and is_finite(x) and x>=lo and x<=hi and x==int(x)

static func ints(v,n: int,lo: int,hi: int) -> bool:
	if not v is Array or v.size()!=n: return false
	for k in v:
		if not number(k,lo,hi): return false
	return true

static func to_ints(a: Array) -> Array:
	return a.map(func(v): return int(v))

static func point(v: Vector2,y:=0.) -> Vector3:
	return Vector3(v.x,y,v.y)
