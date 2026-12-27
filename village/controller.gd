extends RefCounted
## Host owns both the village and its money. Revisions are per item, so both
## people can landscape different streets at once. The quote prevents spending
## money if the partner claims the last complimentary item in flight.
const L = preload("res://village/layout.gd")
const C = L.C
const Fleet = preload("res://village/fleet.gd")
signal reply(note: String,success: bool)
signal changed
var game
var layout := L.empty()
var parking := {}
var vehicle_colors := {}
var history := [[],[]]
var index := L.new()

func reset():
	layout = L.empty()
	index = L.new()
	history = [[],[]]
	parking.clear()
	vehicle_colors = {}

func prepare(g):
	game = g
	if g.my==0:
		layout = g.book.data.get("village",L.empty())
		vehicle_colors = g.book.data.get("vehicle_colors",{})
	index = L.new()
	index.index(layout.rows)

func active() -> bool:
	return game and game.street()!=null

func offer(p: int,note: String,ok:=false):
	if p==game.my:
		reply.emit(note,ok)
	elif game.online:
		game.link.send("W",JSON.stringify({"type":"v_note","note":note,"ok":ok}).to_utf8_buffer())

func color_for(model: int) -> int:
	return int(vehicle_colors.get(str(model),0))

func send_colors():
	# One reliable message also covers the 22 models not present on the pads.
	if game and game.my==0 and game.online:
		game.link.send("W",JSON.stringify({"type":"vehicle_colors","colors":vehicle_colors}).to_utf8_buffer())

func transmit():
	if game and game.my==0 and game.online:
		game.link.send("W",JSON.stringify({"type":"town","town":layout}).to_utf8_buffer())
		send_colors()

func publish(before: Array,after: Array):
	index.index(layout.rows)
	if active():
		game.street().redraw_area(before,after)
	changed.emit()

func receive(g,d: Dictionary):
	game = g
	if d.get("type")=="vehicle_colors":
		if g.my==1 and Fleet.valid_colors(d.get("colors")):
			vehicle_colors = d.colors
			if active():
				game.street().paint_bays()
		return
	if d.get("type")=="v_note":
		if d.get("ok") is bool and d.get("note") is String and d.note.length()<115:
			reply.emit(d.note,d.ok)
		return
	if d.get("type")=="town":
		var incoming := L.clean(d.get("town"))
		if incoming.is_empty() or incoming.rev<layout.rev:
			return
		layout = incoming
		publish([],[])
		if g.life.bound: g.life.stories.check_layout()
		return
	if not d.has_all(["rev","night","last","row"]) or not d.row is Array or not d.night is bool:
		return
	if d.rev!=layout.rev+1:
		if g.online:
			g.request("town/sync")
		return
	var change := L.clean({"rev":d.rev,"night":d.night,"last":d.last,"rows":[d.row] if d.row else []})
	if change.is_empty():
		return
	var prev := []
	var row := []
	if change.rows:
		row = change.rows[0]
		if row[L.REV]!=change.rev:
			return
		prev = L.find(layout.rows,row[L.ID])
		if prev:
			layout.rows[layout.rows.find(prev)] = row
		elif layout.rows.size()<L.LIMIT:
			layout.rows.append(row)
		else:
			return
	layout.rev = change.rev
	layout.last = change.last
	layout.night = change.night
	publish(prev,row)

func commit(p: int,old: Array,row: Array,cost: int,note: String,undo:=false):
	var b = game.book
	var next: Dictionary = b.data.duplicate(true)
	var town: Dictionary = next.get("village",layout.duplicate(true))
	if town.rev>=L.MAX_REV:
		offer(p,"저장 한도에 도달했어요")
		return
	town.rev += 1
	if row:
		row[L.REV] = town.rev
		if old:
			town.rows[layout.rows.find(old)] = row
		else:
			town.rows.append(row)
			town.last = row[L.ID]
	else:
		town.night = not town.night
	if cost:
		next.cash -= cost
		next.rows.push_front([Time.get_datetime_string_from_system(false,true),p,"마을 · "+C.DATA[row[L.KIND]][0],-cost,next.cash])
	next.village = town
	if game.parked_town and not game.finished:
		game.shifts.store_visit(game,next,game.encode_state().hex_encode(),town.rev)
	if not b.save(next,{"kind":"town","id":row[L.KIND],"by":p} if cost else {}):
		game.save_error = true
		offer(p,"저장에 실패해 변경과 결제를 취소했어요")
		return
	layout = town
	if row:
		if not undo:
			var origin := old.duplicate() if old else row.duplicate()
			if not old:
				origin[L.OUT] = 0
			history[p].push_back([row[L.ID],town.rev,origin])
			if history[p].size()>32:
				history[p].pop_front()
		else:
			history[p].pop_back()
			for j in range(history[p].size()-1,-1,-1):
				var h: Array = history[p][j]
				if h[0]==row[L.ID]:
					h[1] = town.rev
					break
	if cost:
		game.sync_book(1)
	publish(old,row)
	if game.online:
		var msg := {"type":"tile","rev":layout.rev,"last":layout.last,"night":layout.night,"row":row}
		game.link.send("W",JSON.stringify(msg).to_utf8_buffer())
	offer(p,note,true)

func undo_one(p: int):
	if history[p].is_empty():
		offer(p,"되돌릴 변경이 없어요")
		return
	var h: Array = history[p].back()
	var prev := L.find(layout.rows,h[0])
	if not prev or prev[L.REV]!=h[1]:
		history[p].pop_back()
		offer(p,"상대가 손댄 시설이라 이 변경은 건너뛰었어요")
		return
	if game.street().occupied(prev[L.ID]):
		offer(p,"잠깐 앉아 있는 사람이 있어요")
		return
	var row: Array = h[2].duplicate()
	if row[L.OUT]:
		var problem := index.problem(row,game.street())
		if problem!="":
			offer(p,problem)
			return
	commit(p,prev,row,0,"자리 복원" if row[L.OUT] else "보관함으로 옮겼어요",true)

func command(p: int,key: String):
	if key=="town/sync":
		transmit()
		return
	if not active() or not game.on_road(p) or key.length()>108 or game.seat[p]:
		offer(p,"마을에서 차를 내린 뒤 꾸밀 수 있어요")
		return
	if key=="town/night":
		commit(p,[],[],0,"자동 조명" if layout.night else "노을 조명")
		return
	if key=="town/undo":
		undo_one(p)
		return
	var fields := key.split("/")
	if fields.size()!=10 or fields[1] not in ["put","store"]:
		return
	var n := []
	for j in range(2,10):
		if fields[j].length()>9 or not fields[j].is_valid_int():
			return
		n.append(int(fields[j]))
	var id: int = n[0]
	var kind: int = n[1]
	if kind<0 or kind>=C.DATA.size() or id<0 or id>L.MAX_ID or absi(n[2])>L.Town.LIMIT.x*4 or absi(n[3])>L.Town.LIMIT.y*4 or n[4]<0 or n[4]>23 or n[5]<0 or n[5]>=C.COLORS.size():
		return
	var prev := L.find(layout.rows,id)
	var title: String = C.DATA[kind][0]
	var cost := 0
	var note := title+" 위치 변경"
	if id:
		if not prev or prev[L.KIND]!=kind or prev[L.REV]!=n[6] or not prev[L.OUT]:
			offer(p,"먼저 바뀐 시설이에요. 다시 골라 주세요")
			return
		if game.street().occupied(id):
			offer(p,"앉아 있는 사람이 있어요")
			return
		if fields[1]=="store":
			var stored := prev.duplicate()
			stored[L.OUT] = 0
			commit(p,prev,stored,0,title+" 보관 · 다시 꺼낼 때 무료")
			return
	elif fields[1]=="store":
		return
	else:
		for other in layout.rows:
			if not other[L.OUT] and other[L.KIND]==kind:
				prev = other
				break
		if not prev and (layout.rows.size()>=L.LIMIT or layout.last>=L.MAX_ID):
			offer(p,"배치 한도에 도달했어요. 보관한 시설을 이용해 주세요")
			return
		id = prev[L.ID] if prev else layout.last+1
		cost = L.price(layout.rows,kind)
		if cost>n[7]:
			offer(p,"무료 수량이 바뀌었어요. 가격을 다시 확인해 주세요")
			return
		if game.book.data.cash<cost:
			offer(p,"%d 코인이 더 필요해요"%(cost-game.book.data.cash))
			return
		note = title+(" 설치  −%d 코인"%cost if cost else " 설치")
	var row := [id,kind,n[2],n[3],n[4],n[5],1,layout.rev+1]
	if prev and row.slice(0,7)==prev.slice(0,7):
		offer(p,"같은 자리에 있어요")
		return
	var msg := index.problem(row,game.street())
	if msg!="":
		offer(p,msg)
		return
	commit(p,prev,row,cost,note)

static func key(row: Array,price: int,store:=false) -> String:
	return "town/%s/%d/%d/%d/%d/%d/%d/%d/%d"%["store" if store else "put",row[L.ID],row[L.KIND],row[L.X],row[L.Z],row[L.ANGLE],row[L.DYE],row[L.REV],price]
