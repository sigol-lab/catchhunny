extends Control
## Three little attractions in the market booth. The draw is sent once by
## the host. Each client animates the same path without a stream of frames.
const Fair = preload("res://village/fair.gd")
const NAMES := [["1번","2번","3번","4번"],["산호","민트"],["짝수","홀수"]]
const RED := Color("dd7057")
const GREEN := Color("3b9b83")
const GOLD := Color("ffce6b")
const INK := Color("402d3b")
const PAPER := Color("ffefd2")
var g
var menu: Panel
var heading: Label
var balance: Label
var odds: Label
var note: Label
var watch: Label
var stake_buttons := []
var game_buttons := []
var choices := []
var play: Button
var mode := 0
var stake := 10
var choice := 0
var ticket := 0
var recent := {}
var elapsed := 0.0
var pending := 0
var stop := 0
var clicks := 0
var previous := 0
var other := ""
var delayed := ""
var remaining := 0.0

func setup(game):
	g = game
	menu = g.panel(153,117,974,553)
	menu.hide()
	g.label_at(menu,"별밤 오락실",27,17,25)
	heading = g.label_at(menu,"",216,22,17,"865842")
	g.btn(menu,"나가기",830,14,115,close)
	menu.add_child(self)
	position = Vector2(28,82)
	size = Vector2(509,392)
	for i in 3:
		game_buttons.append(g.btn(menu,Fair.MODES[i],561+130*i,83,118,select_game.bind(i)))
	balance = g.label_at(menu,"",563,153,18,"246963")
	for i in 4:
		stake_buttons.append(g.btn(menu,str(Fair.STAKES[i]),561+i*97,193,89,select_stake.bind(i)))
		choices.append(g.btn(menu,"",561+i*97,261,89,select_option.bind(i)))
	odds = g.label_at(menu,"",563,328,16,"72544c")
	odds.size = Vector2(388,64)
	play = g.btn(menu,"한 판",562,414,380,start_round)
	note = g.label_at(menu,"",29,495,17,"215d56")
	watch = g.label_at(menu,"",563,495,15,"78554d")
	g.fair.result.connect(reveal)

func open() -> bool:
	if g.job!=g.Job.VILLAGE or not g.site.near_arcade(g.my):
		return false
	g.cam.release_cursor()
	g.mouse_hand = false
	g.motion[g.my] = Vector2.ZERO
	g.minimap.enlarged = false
	menu.show()
	refresh()
	return true

func close():
	menu.hide()

func reset():
	recent = {}
	other = ""
	delayed = ""
	remaining = 0.0
	pending = 0
	stop = 0
	if menu:
		close()

func busy() -> bool:
	return pending>0 or (recent and elapsed<Fair.DURATION)

func select_game(id: int):
	if busy():
		return
	recent = {}
	mode = id
	choice = 0
	refresh()

func select_stake(i: int):
	if not busy():
		stake = Fair.STAKES[i]
		refresh()

func select_option(i: int):
	if not busy():
		if choice!=i:
			recent = {}
		choice = i
		refresh()

func color_button(b: Button,active: bool):
	b.get_theme_stylebox("normal").bg_color = Color("bc5237" if active else "27655f")

func refresh():
	if not menu.visible:
		return
	var blocked := busy()
	for i in 3:
		color_button(game_buttons[i],i==mode)
	for i in 4:
		color_button(stake_buttons[i],stake==Fair.STAKES[i])
		var b: Button = choices[i]
		b.visible = i<NAMES[mode].size()
		if b.visible:
			b.text = NAMES[mode][i]
			b.position.x = 561+i*(97 if mode==0 else 194)
			b.size.x = 89 if mode==0 else 186
			color_button(b,i==choice)
	var enough: bool = g.book.data.cash>=stake
	heading.text = ["금색 별 아래로 내려가면 당첨","위쪽 화살표가 멈추는 색을 맞혀요","두 주사위 합계의 홀짝을 맞혀요"][mode]
	balance.text = "공용 지갑     %d 코인"%g.book.data.cash
	if recent and elapsed<Fair.DURATION:
		balance.text = "이번 판     %d 코인"%recent.stake
	odds.text = "당첨 확률 50%%   ·   지급 2배  (원금 포함)\n당첨 시 %d 코인 지급    ·    미당첨 시 −%d"%[2*stake,stake]
	if remaining>0 and not blocked:
		balance.text = "상대가 한 판을 진행하고 있어요"
	play.text = "결과를 보는 중" if blocked else ("공용 %d 코인으로 한 판"%stake if enough else "공용 코인이 부족해요")
	play.disabled = blocked or not enough
	watch.text = other
	if Time.get_ticks_msec()>stop:
		note.text = "게임에서 번 코인만 사용할 수 있어요."
		if recent:
			var success := Fair.won(mode,recent.choice,recent.roll)
			if elapsed<Fair.DURATION:
				note.text = "선택    "+NAMES[mode][recent.choice]
			elif success:
				note.text = "당첨!     %d 코인 지급    ·    순수익 +%d 코인"%[2*recent.stake,recent.stake]
			else:
				note.text = "이번 판은 미당첨    ·    −%d 코인"%recent.stake
	queue_redraw()

func start_round():
	if not menu.visible or busy() or g.book.data.cash<stake:
		return
	ticket += 1
	stop = 0
	pending = Time.get_ticks_msec()+4800
	g.request("play/%d/%d/%d/%d/%d"%[g.round_id,ticket,mode,stake,choice])
	refresh()

func reveal(d: Dictionary):
	if d.has("error"):
		if d.by==g.my:
			pending = 0
			note.text = d.error
			stop = Time.get_ticks_msec()+3200
			refresh()
		return
	if d.room!=g.round_id:
		return
	if d.by!=g.my:
		other = "상대의 "+Fair.MODES[d.mode]+" 진행 중"
		delayed = "상대의 "+Fair.MODES[d.mode]+("  +%d 코인" if Fair.won(d.mode,d.choice,d.roll) else "  −%d 코인")%d.stake
		remaining = Fair.DURATION
		watch.text = other
		return
	pending = 0
	mode = d.mode
	choice = d.choice
	stake = d.stake
	stop = 0
	previous = 0
	recent = d
	elapsed = 0
	refresh()

func _process(dt: float):
	if remaining>0.0:
		remaining -= dt
		if remaining<=0.0:
			other = delayed
			if not menu.visible:
				g.album.announce(other)
	if not menu or not menu.visible:
		return
	if g.job!=g.Job.VILLAGE or not g.online or not g.site.near_arcade(g.my) or g.votes[1-g.my]>=0:
		close()
		return
	if pending and Time.get_ticks_msec()>pending:
		pending = 0
		note.text = "가계부에서 결과를 확인해 주세요"
		stop = Time.get_ticks_msec()+2300
	if recent and elapsed<Fair.DURATION:
		elapsed = minf(elapsed+dt,Fair.DURATION)
		if elapsed>=Fair.DURATION:
			g.sound.cue("cash" if Fair.won(mode,choice,recent.roll) else "click",-21)
		elif int(elapsed*6)>previous:
			previous = int(elapsed*6)
			g.sound.cue("click",-33)
	refresh()

func text_at(p: Vector2,txt: String,font_size: int,tint: Color):
	var w: float = g.font.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	draw_string(g.font,p+Vector2(-w*0.5,font_size*0.35),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,tint)

func _draw():
	if not g:
		return
	var paper := StyleBoxFlat.new()
	paper.set_corner_radius_all(21)
	paper.bg_color = Color("343b55")
	draw_style_box(paper,Rect2(Vector2.ZERO,size))
	for i in 22:
		draw_circle(Vector2(15+22.8*i,13+3*sin(i)),3.1,GOLD if i%2 else PAPER)
	var t := clampf(elapsed/Fair.DURATION,0,1) if recent else 0.0
	match mode:
		0: ladder(t)
		1: wheel(t)
		2: dice(t)

func ladder(t: float):
	var rungs: Array = recent.roll if recent else [0,2,1,2,0,1,0]
	var u := 256.0/(rungs.size()+1)
	for i in 4:
		var x := 83.0+i*114.0
		draw_line(Vector2(x,75),Vector2(x,333),Color("98a9bf"),6,true)
		draw_circle(Vector2(x,54),18,GOLD if i==choice else Color("647490"),true,-1,true)
		text_at(Vector2(x,54),str(i+1),17,INK if i==choice else PAPER)
		text_at(Vector2(x,351),"★" if not i%2 else "×",28,GOLD if not i%2 else Color("b5b5ca"))
	var path := PackedVector2Array([Vector2(83+choice*114,75)])
	var track := choice
	for i in rungs.size():
		var y := 75+(i+1)*u
		var a := Vector2(83+114*rungs[i],y)
		draw_line(a,a+Vector2.RIGHT*114,Color("98a9bf"),6,true)
		if not recent:
			continue
		path.append(Vector2(83+track*114,y))
		var next := Fair.route([rungs[i]],track)
		if track!=next:
			track = next
			path.append(Vector2(83+track*114,y))
	path.append(Vector2(83+track*114,333))
	var dist := 0.0
	for j in path.size()-1:
		dist += path[j].distance_to(path[j+1])
	dist *= t
	var p := path[0]
	for j in path.size()-1:
		var length := path[j].distance_to(path[j+1])
		var end := path[j].lerp(path[j+1],minf(1,dist/length))
		draw_line(path[j],end,GOLD,7,true)
		p = end
		dist -= length
		if dist<=0: break
	draw_circle(p,11,GOLD,true,-1,true)
	draw_circle(p,6,RED,true,-1,true)

func wheel(t: float):
	var p := Vector2(254,204)
	draw_circle(p,160,GOLD,true,-1,true)
	var slot := int(recent.roll[0]) if recent else 0
	var angle := TAU/12.0
	var theta := -PI/2+(TAU*5.0-slot*angle)*(1.0-pow(1.0-t,3.46))
	for i in 12:
		var wedge := PackedVector2Array([p])
		for j in 10:
			wedge.append(p+Vector2.from_angle(theta+(i-0.5+j/9.0)*angle)*151)
		draw_colored_polygon(wedge,RED if not i%2 else GREEN)
		text_at(p+Vector2.from_angle(theta+i*angle)*123,str(i+1),18,PAPER)
	draw_circle(p,55,GOLD,true,-1,true)
	draw_circle(p,46,INK,true,-1,true)
	text_at(p,"×2",27,PAPER)
	draw_colored_polygon(PackedVector2Array([p+Vector2(-17,-177),p+Vector2(17,-177),p+Vector2(0,-134)]),PAPER)

func dice(t: float):
	var sum := 0
	for i in 2:
		var roll := 2+i
		if recent:
			roll = recent.roll[i] if t>=0.967 else 1+int(t*39+1.5*i)%6
		sum += roll
		var p := Vector2(155+i*200,183)
		var spin := sin(PI*t)*float(int(not recent.is_empty()))
		var a := t*TAU*(4+i)
		draw_set_transform(p+Vector2(19*sin(a),32*cos(a))*spin,a if t>0 else 0.17*(1-2*i))
		var die := StyleBoxFlat.new()
		die.set_corner_radius_all(21)
		die.bg_color = PAPER
		draw_style_box(die,Rect2(-75,-75,150,150))
		for j in [[4],[0,8],[0,4,8],[0,2,6,8],[0,2,4,6,8],[0,2,3,5,6,8]][roll-1]:
			draw_circle(Vector2((j%3-1)*41,(j/3-1)*41),12,RED if roll==1 else INK,true,-1,true)
	draw_set_transform(Vector2.ZERO)
	text_at(Vector2(254,331),("합계   %d    ·    %s"%[sum,NAMES[2][sum%2]]) if t>=1 else "홀수일까, 짝수일까?",22,GOLD)
