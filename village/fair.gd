extends RefCounted
## Virtual coins earned inside this save. The two ledger rows in a winning
## round are committed in one replacement; a reconnect cannot repeat a spin.
const MODES := ["사다리","룰렛","홀짝"]
const STAKES := [10,25,50,100]
const DURATION := 3.15
const VILLAGE := 41
signal result(message: Dictionary)
var random := RandomNumberGenerator.new()
var ready_at := [0.0,0.0]
var last_ticket := [-1,-1]

func _init():
	random.randomize()

func reset():
	ready_at = [0.0,0.0]
	last_ticket = [-1,-1]

static func route(links: Array,which: int) -> int:
	for link in links:
		if which==link:
			which += 1
		elif which==link+1:
			which -= 1
	return which

static func won(mode: int,choice: int,roll: Array) -> bool:
	match mode:
		0: return route(roll,choice) in [0,2]
		1: return roll[0]%2==choice
		_: return (roll[0]+roll[1])%2==choice

func draw(mode: int) -> Array:
	if mode==1:
		return [random.randi_range(0,11)]
	if mode==2:
		return [random.randi_range(1,6),random.randi_range(1,6)]
	var links := []
	# Three harmless double rungs, then insert each new lane at a uniformly
	# sampled position. Each final permutation has probability 1/24.
	for i in 3:
		var k := random.randi_range(0,2)
		links.append(k)
		links.append(k)
	for size in range(1,4):
		var pos := random.randi_range(0,size)
		for i in range(size-1,pos-1,-1):
			links.append(i)
	return links

func send(g,d: Dictionary):
	result.emit(d)
	if g.online and g.my==0:
		g.link.send("W",JSON.stringify(d).to_utf8_buffer())

func fail(g,pn: int,note: String):
	send(g,{"type":"fair","by":pn,"error":note})

func command(g,pn: int,key: String):
	if g.my!=0 or not g.street() or key.length()>81:
		return
	var parts := key.split("/")
	if parts.size()!=6:
		return
	for j in range(1,6):
		if parts[j].length()>10 or not parts[j].is_valid_int():
			return
	var room := int(parts[1])
	var ticket := int(parts[2])
	var mode := int(parts[3])
	var stake := int(parts[4])
	var choice := int(parts[5])
	if room!=g.round_id or ticket<0 or ticket<=last_ticket[pn] or mode<0 or mode>=3 or stake not in STAKES or choice<0 or choice>=(4 if mode==0 else 2):
		return
	last_ticket[pn] = ticket
	if not g.street().near_arcade(pn):
		fail(g,pn,"오락실 매대 가까이 와 주세요")
		return
	if g.street().town_time()<ready_at[pn]:
		fail(g,pn,"한 판이 끝나면 다시 누를 수 있어요")
		return
	var book = g.book
	if stake>book.data.cash:
		fail(g,pn,"공용 코인이 부족해요")
		return
	var roll := [] if book.cloud else draw(mode)
	var payout := 2*stake if not book.cloud and won(mode,choice,roll) else 0
	var next: Dictionary = book.data.duplicate(true)
	var time := Time.get_datetime_string_from_system(false,true)
	next.cash -= stake
	next.rows.push_front([time,pn,MODES[mode]+" 참가",-stake,next.cash])
	if payout:
		next.cash += payout
		next.rows.push_front([time,pn,MODES[mode]+" 당첨",payout,next.cash])
	if not book.save(next,{"kind":"fair","id":mode,"by":pn,"choice":choice,"stake":stake,"room":room}):
		g.save_error = true
		fail(g,pn,"저장할 수 없어 이번 판은 취소됐어요")
		return
	ready_at[pn] = g.street().town_time()+DURATION
	g.sync_book(2 if payout else 1)
	if book.cloud:
		return # Supabase draws this round and returns the two ledger rows together.
	send(g,{"type":"fair","by":pn,"mode":mode,"choice":choice,"stake":stake,"roll":roll,"room":room})

func valid(v: Variant,low: int,high: int) -> bool:
	return (v is float or v is int) and is_finite(v) and v>=low and v<=high and v==int(v)

func valid_draw(m: int,choice: int,roll: Array) -> bool:
	if m<0 or m>2 or choice<0 or choice>(1 if m else 3): return false
	if (m==1 and roll.size()!=1) or (m==2 and roll.size()!=2) or (m==0 and (roll.size()<6 or roll.size()>12)): return false
	for v in roll:
		if not valid(v,int(m==2),[2,11,6][m]): return false
	return true

func receive(d: Dictionary):
	if not valid(d.get("by"),0,1):
		return
	d.by = int(d.by)
	if d.has("error"):
		if d.error is String and d.error.length()<72:
			result.emit(d)
		return
	if not d.has_all(["mode","choice","stake","roll","room"]) or not valid(d.mode,0,2) or not valid(d.stake,1,100) or int(d.stake) not in STAKES or not d.roll is Array or not valid(d.choice,0,3) or not valid(d.room,0,1000000):
		return
	if not valid_draw(int(d.mode),int(d.choice),d.roll): return
	for j in d.roll.size():
		d.roll[j] = int(d.roll[j])
	for key in ["by","mode","choice","stake"]:
		d[key] = int(d[key])
	result.emit(d)
