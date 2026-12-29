extends "res://valley/star.gd"
## Reusable projection settings persist, everything about this evening
## (including titles, images, and consent) is local to one screening.
const SetArt = preload("res://valley/drive_in.gd")
const Courier = preload("res://valley/slide_mail.gd")
const INIT := {"v":0,"cloth":0,"focus":0}
const INTERVAL := 6.
const FOLK := ["첫 영화가 걸리던 밤","막배가 뜨기 전에","맨 끝 칸의 두 친구"]
var art
var mail := Courier.new()
var mode := 0
var generation := 1
var elapsed := .0
var seats := [-1,-1]
var captions := ["",""]
var images := [null,null]
var selected := 0
var approved := 0
var start_side := 0
var present := 0
var vote := 0
var tickets := 0
var arm: Button
var intent := ""
var intent_until := 0
var proof_id := -1
var warning := .0

static func valid(d) -> bool:
	return d is Dictionary and d.size()==3 and number(d.get("v"),1,2147483647) and number(d.get("cloth"),0,2) and number(d.get("focus"),0,3)

func sheet() -> Dictionary:
	var d := record()
	return d if d else INIT

func restored() -> bool: return sheet().cloth==2 and sheet().focus==2
func spot() -> Vector2: return game.life.film.cinema()
func at(v: Vector3) -> Vector2: return spot()+flat(v)
func watching(p: int) -> bool: return roads() and near(p,spot(),21.)
func sitting(p: int) -> bool: return seats[p]>=0 and roads()
func entry() -> Vector2: return at(SetArt.LENS)

func begin():
	super.begin()
	generation = 1
	proof_id = -1
	reset_show(false)

func reset_show(bump:=true):
	if bump: generation = (generation+1)&0x7fffffff
	mail.clean()
	images.fill(null)
	captions.fill("")
	seats.fill(-1)
	mode = 0
	elapsed = 0.
	start_side = 0
	selected = 0
	approved = 0
	present = 0
	vote = 0
	tickets = 0
	intent = ""
	intent_until = 0
	warning = 0.
	if is_instance_valid(arm): arm.hide()
	if art and is_instance_valid(art.root): art.display(null,"",-1)

func stop():
	reset_show()
	art = null
	super.stop()

func checkpoint_now():
	if seats!=[-1,-1] or mode or approved or selected:
		reset_show()
		send()

func peer_left(_p: int):
	reset_show()
	send()

func mount(s):
	super.mount(s)
	art = null
	refresh()

func refresh():
	if not roads() or not spot().is_finite(): return
	if art and not is_instance_valid(art.root): art = null
	if not art and closest(spot(),132.):
		art = SetArt.new()
		art.build(game,area,world(spot()))
		observed = -1
	elif art and not closest(spot(),153.):
		remove(art.root)
		art = null
	if art and observed!=rev():
		art.adjust(int(sheet().cloth),int(sheet().focus))
		observed = rev()
		art.display(null,"",-1)

func album_button():
	var a = game.album
	if not a or not is_instance_valid(a.screen) or not a.screen.visible or mode!=0 or not watching(game.my) or not restored():
		if is_instance_valid(arm) and arm.visible: arm.hide()
		if intent: intent = ""
		return
	if game.life.journey.prints.choosing:
		if is_instance_valid(arm): arm.hide()
		return
	if not arm:
		arm = game.btn(a.screen,"극장에 보내기",303,583,175,offer)
		arm.tooltip_text = "한 번 더 눌러 이 사진 한 장만 이번 상영에 보내요. 메모와 원본 파일은 전송하지 않아요."
	arm.visible = true
	var id: String = photo_id()
	if id!=intent or Time.get_ticks_msec()>intent_until: intent = ""
	arm.text = "보내기 확인" if intent else "극장에 보내기"
	arm.disabled = a.busy or a.loading_local or id.is_empty() or not mail.outgoing.is_empty() or bool(selected&(1<<game.my))

func photo_id() -> String:
	var a = game.album
	if a.moment_index<0 or a.moment_index>=a.file_list.size(): return ""
	var id: String = a.file_list[a.moment_index]
	if a.remote and a.remote.current!=id: return ""
	return id

func offer():
	var a = game.album
	var id := photo_id()
	if not id or a.busy or a.loading_local or a.editing() or not watching(game.my) or mode: return
	if intent!=id or Time.get_ticks_msec()>intent_until:
		intent = id
		intent_until = Time.get_ticks_msec()+6500
		a.caption.text = "이 사진 한 장을 이번 상영에만 공유할까요?   ·   메모 제외"
		album_button()
		return
	intent = ""
	var raw: Image = a.remote.original if a.remote else a.read_local(id.trim_suffix("_frame.png")+"_original.png")
	if not submit(raw):
		a.caption.text = "이 사진을 보낼 수 없어요. 다른 사진을 골라 주세요."
		return
	a.caption.text = "이번 상영에 보냈어요. 자막은 수첩에서 바꿀 수 있어요."

func submit(source: Image) -> bool:
	var p: int = game.my
	if mode or not restored() or not watching(p) or selected&(1<<p): return false
	var pixels := Courier.prepare(source)
	var thumb := Courier.picture(pixels)
	if not thumb: return false
	images[p] = ImageTexture.create_from_image(thumb)
	selected |= 1<<p
	if game.solo:
		approved |= 1<<p
		send()
	else:
		mail.start(pixels)
	return true

func slide_received(raw: PackedByteArray):
	var peer: int = 1-game.my
	if mode or not restored() or not watching(peer) or selected&(1<<peer): return
	var img := mail.accept(raw,generation)
	if not img: return
	images[peer] = ImageTexture.create_from_image(img)
	selected |= 1<<peer
	if authority():
		approved |= 1<<peer
		send()
	else: request("seen/%d"%generation)

func sorted_slides() -> Array:
	var result := []
	for i in 2:
		var j := (i+start_side)%2
		if approved&(1<<j): result.append(j)
	if not result: result = [2,3,4]
	return result

func advance(dt: float):
	if not roads(): return
	if not game.solo and (not mail.outgoing.is_empty() or mail.cooldown>0.): mail.advance(dt,game.link,generation)
	wake -= dt
	if wake<=0. or (art and observed!=rev()):
		wake = .317
		refresh()
	if not art and not mode and not selected and not approved and seats==[-1,-1]: return
	for p in 2:
		if not sitting(p): continue
		if not game.in_village(p):
			if authority():
				seats[p] = -1
				send()
			continue
		var u = game.current(p)
		var a: CharacterBody3D = u.players[p]
		a.global_position = area.to_global(world(at(SetArt.CHAIRS[seats[p]]),.036))
		a.rotation.y = PI
		a.velocity = Vector3.ZERO
		u.impulses[p] = Vector3.ZERO
	if authority():
		var lost := false
		for p in 2:
			if ((present|selected|approved)&(1<<p)) and not watching(p): lost = true
		if lost or (mode and not watching(0) and not watching(1)):
			warning += dt
			if warning>=.61:
				reset_show()
				send()
				return
		else: warning = 0.
	if not mode: return
	elapsed += dt
	if mode==2:
		# F12 can still own the album when the second vote arrives.
		# The live generation is the queue. Closing the show cancels it.
		if tickets==3 and proof_id!=generation: stamp_ticket()
		if elapsed>110. and authority():
			reset_show()
			send()
		return
	var roll := sorted_slides()
	var j := int(elapsed/INTERVAL)
	if j>=roll.size():
		if authority():
			mode = 2
			elapsed = .0
			if art: art.display(null,"",-1)
			send()
		return
	if not art: return
	var slide: int = roll[j]
	var tex = game.life.film.prints.still(slide-2) if slide>=2 else images[slide]
	var sub: String = FOLK[slide-2] if slide>=2 else captions[slide]
	art.display(tex,sub,slide)
	art.animate(game,elapsed,true)

func pack() -> Dictionary:
	return {"v":generation,"m":mode,"a":approved,"c":captions.duplicate(),"t":roundi(elapsed*10.),"s":seats.duplicate(),"first":start_side,"h":present,"vote":vote,"ticket":tickets}

func read(d: Dictionary):
	if authority() or not number(d.get("v"),generation,2147483647) or not number(d.get("m"),0,2) or not number(d.get("a"),0,3) or not number(d.get("t"),0,1200) or not ints(d.get("s"),2,-1,3) or not number(d.get("first"),0,1): return
	for k in ["vote","h","ticket"]:
		if not number(d.get(k),0,3): return
	if not d.get("c") is Array or d.c.size()!=2 or d.s[0]>=0 and d.s[0]==d.s[1]: return
	for caption in d.c:
		if caption!="" and not safe_name(caption,12): return
	if d.v!=generation: reset_show(false)
	var old := mode
	mode = int(d.m)
	generation = int(d.v)
	present = int(d.h)
	approved = int(d.a)
	seats = to_ints(d.s)
	start_side = int(d.first)
	captions = d.c.duplicate()
	elapsed = int(d.t)*.1
	vote = int(d.vote)
	tickets = int(d.ticket)
	if old!=mode and mode!=1 and art and is_instance_valid(art.root): art.display(null,"",-1)
	stamp_ticket()

func stamp_ticket():
	var p: int = game.my
	if tickets!=3 or vote!=3 or proof_id==generation or mode!=2: return
	if not watching(p) or game.album.busy: return
	proof_id = generation
	var texture = game.life.film.prints.still(0)
	if not texture: return
	var photo: Image = texture.get_image()
	if not photo: return
	photo.clear_mipmaps()
	photo.convert(Image.FORMAT_RGBA8)
	var print0 := Image.create(960,595,false,Image.FORMAT_RGBA8)
	print0.fill(Color("fbdda3"))
	print0.blit_rect(photo,Rect2i(0,0,880,495),Vector2i(40,34))
	for i in 24: print0.fill_rect(Rect2i(32+i*38,551,22,4),Color("965837"))
	for j in 10:
		for x in [0,939]: print0.fill_rect(Rect2i(x,14+57*j,21,28),Color("473530"))
	game.album.capture("달빛극장 두 자리  ·  "+game.calendar.date_text(),print0)

func toggle(p: int) -> int:
	if not vacant(p) or not roads(): return -1
	if seats[p]>=0: return seats[p]
	for i in 4:
		if seats[1-p]!=i and near(p,at(SetArt.CHAIRS[i]),1.27): return i
	return -1

func local_action(p: int,key: String) -> String:
	if not watching(p): return ""
	if key=="ride":
		var i := toggle(p)
		if i>=0: return "sit/%d/%d/%d"%[generation,i,seats[p]]
	if key!="grab" or not vacant(p): return ""
	if not restored() and near(p,at(SetArt.HANDLE),2.35): return "cloth/%d/%d"%[generation,sheet().cloth]
	if near(p,entry(),2.28):
		if not restored() and sheet().focus!=2: return "focus/%d/%d"%[generation,sheet().focus]
		local_dialog(p,show_tab)
		return "menu/%d"%generation
	return ""

func act(p: int,a: PackedStringArray):
	if a.size()<2 or not roads() or a[1]!=str(generation) or not watching(p): return
	match a[0]:
		"cloth","focus":
			if not vacant(p) or restored() or mode or a.size()!=3: return
			var k := a[0]
			if a[2]!=str(sheet()[k]) or not near(p,entry() if k=="focus" else at(SetArt.HANDLE),2.57): return
			var d := sheet().duplicate(true)
			d[k] = (int(d[k])+1)%(4 if k=="focus" else 3)
			if save(p,d):
				refresh()
				if restored(): game.life.broadcast("달빛 자동차극장   ·   첫 상영 준비가 끝났어요.")
			return
		"sit":
			if a.size()!=4 or not whole(a[2],0,3) or a[3]!=str(seats[p]) or toggle(p)!=int(a[2]): return
			seats[p] = -1 if seats[p]>=0 else int(a[2])
		"seen":
			if p!=1 or not selected&1 or mode or not mail.outgoing.is_empty(): return
			approved |= 1
		"caption":
			if a.size()!=3 or mode or not approved&(1<<p): return
			var text := decoded(a[2],12)
			if not text: return
			captions[p] = text
		"first":
			if mode or approved!=3 or a.size()!=3 or a[2]!=str(start_side): return
			start_side = 1-start_side
		"show":
			if mode or not restored() or approved!=selected or not mail.outgoing.is_empty() or not mail.incoming.is_empty(): return
			mode = 1
			present = int(watching(0))+2*int(watching(1))
			elapsed = 0.
			wake = 0.
		"ticket":
			if mode!=2 or vote&(1<<p): return
			vote |= 1<<p
			if vote==3:
				tickets = 3
				stamp_ticket()
		"clear":
			reset_show()
		_: return
	send()

func cue(p: int) -> String:
	if not watching(p) or not vacant(p): return ""
	if toggle(p)>=0: return "F    "+("일어나기" if seats[p]>=0 else "영화 관람석")
	if not restored() and near(p,at(SetArt.HANDLE),2.35): return "좌클릭   ·   스크린 당기기"
	if near(p,entry(),2.28): return "좌클릭   ·   "+("영사기 각도" if not restored() and sheet().focus!=2 else "오늘 밤 상영")
	return ""

func edit_caption():
	game.life.journal.begin_text("한 줄 자막","메모는 상영되지 않아요. 열두 글자만 보내요.",captions[game.my],12,apply_caption.bind(generation))

func apply_caption(t: String,v: int) -> String:
	if not safe_name(t,12): return "한 글자 이상 적어 주세요."
	if generation!=v or mode: return "상영 상태가 바뀌었어요."
	request("caption/%d/"%v+encoding(t))
	return ""

func open_album():
	game.life.journal.close()
	game.album.toggle()

func cards(ui):
	if hint_off(ui): return
	ui.describe(title,"밤낮 언제든 볼 수 있어요. 앨범에서 고른 사진만 이번 상영에 보내요.","비가 오면 오른쪽 상영실이나 캠핑카 어닝 아래에서 쉬어 가세요.")
	if not roads() or not spot().is_finite():
		ui.card("외출","달빛 자동차극장","마을에서 상영 장소를 찾아보세요.","닫기",ui.close)
		return
	if not watching(game.my):
		if game.life.film.found(0):
			route_card(ui,"극장","달빛 자동차극장","우천 시 실내 상영실도 열려요.",entry())
		else: route_card(ui,"단서","솔이 맡아 둔 필름","사진 속 지붕을 찾아가 보세요.",game.life.film.at(0,0))
		return
	if not restored():
		route_card(ui,"조정","스크린 장력",["천이 늘어져 있어요.","주름이 한 줄 남았어요.","팽팽하게 잘 펴졌어요."][int(sheet().cloth)],at(SetArt.HANDLE))
		route_card(ui,"조정","영사기 방향",["왼쪽 처마로 새고 있어요.","왼쪽 끝이 살짝 잘려요.","가운데에 맞았어요.","오른편 기둥에 걸쳤어요."][int(sheet().focus)],entry())
		return
	var v := str(generation)
	if mode==0:
		var wait0 := not mail.outgoing.is_empty() or approved!=selected
		ui.card("상영","주민의 옛날 사진" if not approved else "둘이 고른 사진","사진을 따로 고르지 않아도 바로 시작할 수 있어요.","전송 중" if wait0 else "불 끄기",Callable() if wait0 else perform.bind("show/"+v))
		if approved&(1<<game.my):
			ui.card("자막","내 사진에 한마디",captions[game.my],"한 줄 쓰기",edit_caption)
		else: ui.card("선택","앨범에서 사진 한 장","사진을 고르고 ‘극장에 보내기’를 두 번 눌러요. 원본과 메모는 제외해요.","내 앨범",open_album)
		if approved==3: ui.card("순서",game.CREW[start_side]+"부터","한 사람당 한 장씩 상영해요.","순서 바꾸기",request.bind("first/%s/%d"%[v,start_side]))
	elif mode==1:
		ui.card("재생","상영 중","화면을 향해 차를 세우거나 F로 의자에 앉으세요.","돌아가기",ui.close)
	else:
		var ready: bool = not (vote&(1<<game.my))
		ui.card("기념","두 자리 관람권","둘 다 선택해야 각자 앨범에 간직해요. 주민 그림으로 만든 표예요.","표 남기기" if ready else ("표 신청됨" if proof_id==generation else "저장 대기") if tickets else "동의함",perform.bind("ticket/"+v,false) if ready else Callable())
	ui.card("종료","이번 상영 정리","보낸 사진과 자막을 두 화면에서 모두 지워요.","종료",perform.bind("clear/"+v))
