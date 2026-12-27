extends "res://village/chapter.gd"
## No RPC from this chapter goes to the host. Only wearing a confirmed look
## publishes eleven appearance indices, using the existing wardrobe.
const O = preload("res://home/outfit.gd")
const U = preload("res://home/uniforms.gd")
const Jobs = preload("res://jobs/manifest.gd")
const D = preload("res://village/directory.gd")
enum { WEAR, STORE, ERASE }
const MODE := ["미리 입기","지금 옷 저장","비우기"]
var mode := WEAR
var confirm := -1
var showing := -1
var until := 0
var note := ""
var generation := 0

func begin():
	generation += 1
	reset()

func stop():
	generation += 1
	reset()
	super.stop()

func reset():
	showing = -1
	mode = WEAR
	confirm = -1
	note = ""

func advance(_dt: float):
	if showing>=0 and (not game.life.journal.visible or game.my!=showing or game.life.modules[game.life.journal.section]!=self):
		reset()

func cycle():
	mode = (mode+1)%3
	confirm = -1
	note = ""

func cards(ui):
	showing = game.my
	var looks: Array = game.outfits.looks(game)
	var msg := "보관함은 내 계정에만 보여요. 직업 코디는 의뢰를 마치면 열려요."
	if game.solo: msg = "연습에서는 두 캐릭터의 보관함을 따로 써요. 게임을 끄면 사라져요."
	elif not game.album.remote or game.outfits.closet_revision==game.outfits.SESSION: msg = "이 서버에서는 이번 접속 동안만 코디를 보관해요."
	elif game.outfits.closet_revision<0: msg = "계정의 보관함을 불러오는 중이에요."
	if Time.get_ticks_msec()>until: confirm = -1
	var ready := "저장 중…" if game.outfits.putting else note
	ui.describe("나의 코디 보관함",msg,ready if ready else "세 번째 쪽은 커플 코디, 네 번째 쪽부터는 직업 코디예요.")
	ui.card("관리","지금은  ‘%s’"%MODE[mode],"입기, 저장, 비우기 순서로 바꿔요.","→ "+MODE[(mode+1)%3],cycle)
	ui.card("둘이",game.CREW[1-game.my]+"와 맞춰 입기","캐릭터 색은 유지하고 옷과 장신구만 맞춰 봐요.","맞춰 보기",match_one)
	for i in 6:
		var row: Array = looks[i]
		var text := "빈 옷걸이"
		if not row.is_empty():
			var j := U.pattern(row)
			text = U.NAMES[j] if j>=0 else O.title(O.COAT,row[0])+"  ·  "+O.title(O.HAT,row[2])
		var active := not row.is_empty() or mode!=ERASE
		var verb: String = MODE[mode] if not row.is_empty() else ("지금 옷 저장" if active else "빈 칸")
		if confirm==i: verb = "한 번 더 눌러요"
		ui.card("%02d"%(i+1),text,"신발, 액세서리와 모든 색을 함께 보관해요." if row.is_empty() else "신발  ·  "+O.title(O.BOOT,row[1])+"     가방  ·  "+O.title(O.BAG,row[4]),verb,slot.bind(i) if active and not game.outfits.putting else Callable())
	for k in U.PAIRS.size():
		ui.card("커플",U.COUPLES[k],"따치와 뭉치가 같은 세트를 고르면 색이 서로 어울려요.","미리 입기",pair_pattern.bind(k))
	var history: Dictionary = game.book.standings().history
	for k in U.SETS.size():
		var ready0 := history.has(50+k)
		var person: Array = D.FOLK[D.resident(50+k)]
		var hint: String = Jobs.TITLE[50+k]+("  ·  기념 배지" if ready0 else "  ·  "+person[0]+"의 의뢰를 마치면 열려요.")
		ui.card("작업",U.NAMES[k],hint,"미리 입기" if ready0 else "이웃 찾기",trade.bind(k) if ready0 else ui.route.bind(person[2],person[0]))

func show_look(value: Array,label: String):
	var clean := O.read(value)
	if clean.is_empty(): return
	game.life.journal.close()
	var w = game.wardrobe
	w.open()
	if not w.visible(): return
	w.remember()
	w.draft = clean
	w.front()
	w.refresh(label+"  ·  입기를 누르면 적용돼요.")

func pair_pattern(k: int):
	var p: int = game.my
	show_look(U.PAIRS[k][p]+[game.outfits.worn[p][O.BASE]],U.COUPLES[k])

func trade(k: int):
	if k<0 or k>=U.SETS.size() or not game.book.standings().history.has(50+k): return
	show_look(U.SETS[k]+[game.outfits.worn[game.my][O.BASE]],U.NAMES[k])

func match_one():
	game.life.journal.close()
	game.wardrobe.open()
	game.wardrobe.match_partner()

func slot(i: int):
	if i<0 or i>=6 or game.outfits.putting: return
	var a: Array = game.outfits.looks(game)[i]
	if not a.is_empty():
		if mode==WEAR:
			show_look(a,"보관함 %d"%(i+1))
			return
		if confirm!=i or until<Time.get_ticks_msec():
			confirm = i
			until = Time.get_ticks_msec()+4200
			note = "이 칸을 비우려면 한 번 더 누르세요." if mode==ERASE else "지금 입은 옷으로 덮어쓰려면 한 번 더 누르세요."
			return
	elif mode==ERASE: return
	var session := generation
	var p: int = game.my
	var clear0 := mode==ERASE
	var response: String = await game.outfits.store(game,i,[] if clear0 else game.outfits.worn[p].duplicate())
	if generation!=session or game.my!=p: return
	confirm = -1
	mode = WEAR
	match response:
		"ok","session","practice":
			note = "%d번 옷걸이를 비웠어요."%(i+1) if clear0 else "%d번 옷걸이에 보관했어요."%(i+1)
		"conflict": note = "다른 곳에서 바뀐 코디를 불러왔어요. 확인하고 다시 저장하세요."
		_: note = "이 칸을 바꾸지 못했어요. 계정 연결을 확인하세요."
