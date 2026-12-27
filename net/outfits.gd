extends RefCounted
## Personal clothes live outside the shared world, wallet and contract saves.
## A network seat is assigned on joining. Only the current wearer can send
## their own items. The peer never receives a player handle or save version.
const Outfit = preload("res://home/outfit.gd")
const PRACTICE := "practice_outfits"
const LOADING := -1
const SESSION := -2
const BAD_DATA := -3
const PREFIX := [79,1] # 'O', schema 1 on the ordered private channel
var version := LOADING
var mine := Outfit.PLAIN.duplicate()
var worn := [Outfit.PLAIN.duplicate(),Outfit.PLAIN.duplicate()]
var pending := []
var saving := false
const BLANK := [[],[],[],[],[],[]]
const PRACTICE_SLOTS := "practice_closet"
var slots := BLANK.duplicate(true)
var closet_revision := LOADING
var putting := false

func show(g,p: int,value: Array):
	worn[p] = value.duplicate()
	for unit in [g,g.roster.second]:
		if unit and unit.dolls.size()>p:
			Outfit.fit(unit,unit.dolls[p],p,value)

func practice(g):
	var saved = g.get_tree().get_meta(PRACTICE,[])
	if saved is Array and saved.size()==2:
		for p in 2:
			var value := Outfit.read(saved[p])
			if not value.is_empty(): show(g,p,value)

func reset(g):
	putting = false
	closet_revision = LOADING
	slots = BLANK.duplicate(true)
	saving = false
	version = LOADING
	mine = Outfit.PLAIN.duplicate()
	stop(g)

func stop(g):
	pending.clear()
	for p in 2: show(g,p,Outfit.PLAIN)

func start(g):
	pending.clear()
	show(g,1-g.my,Outfit.PLAIN)
	show(g,g.my,mine)
	transmit(g)

func publish(g,value: Array):
	mine = value.duplicate()
	if g.online and not g.solo:
		show(g,g.my,mine)
		transmit(g)

func transmit(g):
	if g.online and not g.solo and g.link.authenticated:
		g.link.send("U",PackedByteArray(PREFIX+mine))

func receive(g,body: PackedByteArray):
	if not g.online or g.solo or body.size()!=Outfit.PLAIN.size()+2: return
	if body[0]!=PREFIX[0] or body[1]!=PREFIX[1]: return
	var clean := Outfit.read(Array(body.slice(2)))
	if not clean.is_empty(): pending = clean

func flush(g):
	# Coalesce reliable changes within a tick without rebuilding any meshes.
	if not pending.is_empty() and g.online and not g.solo:
		if worn[1-g.my]!=pending: show(g,1-g.my,pending)
		pending = []

func load_index(g,data: Dictionary):
	if not data.has("closet") and closet_revision<0:
		closet_revision = SESSION
	elif not putting and data.has("closet"):
		restore_slots(data)
	if version!=LOADING: return
	if not data.has("outfit") and not data.has("outfit_revision"):
		# A 1.1 server still allows trying on and sharing outfits.
		version = SESSION
	elif not accept(g,data):
		version = BAD_DATA

func accept(g,data: Dictionary) -> bool:
	var clean := Outfit.read(data.get("outfit"))
	var rev = data.get("outfit_revision")
	if clean.is_empty() or not (rev is int or rev is float) or not is_finite(rev) or rev<0 or rev>2147483647 or rev!=int(rev) or rev<version:
		return false
	version = int(rev)
	publish(g,clean)
	return true

func equip(g,p: int,value: Array) -> String:
	var clean := Outfit.read(value)
	if clean.is_empty() or p!=g.my or not g.online or saving: return "invalid"
	if g.solo:
		show(g,p,clean)
		g.get_tree().set_meta(PRACTICE,worn.duplicate(true))
		return "practice"
	var remote = g.album.remote
	if not remote or version==SESSION:
		publish(g,clean)
		return "session"
	if version<0: return "unavailable"
	if clean==mine: return "ok"
	var epoch: int = remote.epoch
	var expected := version
	saving = true
	var response: Dictionary = await remote.query({"p_action":"outfit","p_info":clean,"p_version":expected})
	if remote.epoch!=epoch: return "cancelled"
	saving = false
	if response.get("error")=="conflict":
		if accept(g,response):
			return "ok" if mine==clean else "conflict"
		return "unavailable"
	if response.get("ok")!=true or response.get("outfit_revision")!=expected+1 or Outfit.read(response.get("outfit"))!=clean:
		return "network"
	return "ok" if accept(g,response) else "network"

func restore_slots(data: Dictionary) -> bool:
	var received = data.get("closet")
	var rev = data.get("closet_revision")
	if not received is Array or received.size()!=6: return false
	if not (rev is int or rev is float) or not is_finite(rev) or rev<0 or rev>2147483647 or rev!=int(rev) or int(rev)<closet_revision: return false
	var clean := []
	for row in received:
		if not row is Array: return false
		var value := Outfit.read(row)
		if not row.is_empty() and value.is_empty(): return false
		clean.append(value)
	closet_revision = int(rev)
	slots = clean
	return true

func looks(g) -> Array:
	if not g.solo: return slots
	var tree: SceneTree = g.get_tree()
	if not tree.has_meta(PRACTICE_SLOTS):
		tree.set_meta(PRACTICE_SLOTS,[BLANK.duplicate(true),BLANK.duplicate(true)])
	return tree.get_meta(PRACTICE_SLOTS)[g.my]

func store(g,pos: int,value: Array) -> String:
	if not g.online or pos<0 or pos>=6 or putting or saving: return "invalid"
	var row := Outfit.read(value)
	if row.is_empty() and not value.is_empty(): return "invalid"
	if g.solo:
		looks(g)[pos] = row
		return "practice"
	var remote = g.album.remote
	if not remote or closet_revision==SESSION:
		slots[pos] = row
		return "session"
	if closet_revision<0: return "unavailable"
	if row==slots[pos]: return "ok"
	var epoch: int = remote.epoch
	var expected := closet_revision
	putting = true
	var response: Dictionary = await remote.query({"p_action":"closet","p_version":expected,"p_info":{"slot":pos,"look":row}})
	if remote.epoch!=epoch: return "cancelled"
	putting = false
	if response.get("error")=="conflict" and restore_slots(response):
		return "ok" if slots[pos]==row else "conflict"
	if response.get("ok")!=true or response.get("closet_revision")!=expected+1 or not restore_slots(response) or slots[pos]!=row: return "network"
	return "ok"
