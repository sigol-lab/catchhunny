extends RefCounted
## Live pair, including UI input routing and reliable and unreliable packets.
## The host starts with one completed removal credited to its isolated save.
const Ctrl = preload("res://village/controller.gd")
const Fair = preload("res://village/fair.gd")
var phase := 0
var age := 0.0
var sent := false
var seen_pose := false
var index := 0
var turn := 0
var ready_at := 0.0
var visit := 0
var rejoin := "--rejoin" in OS.get_cmdline_user_args()
var returning := "--returning" in OS.get_cmdline_user_args()

func advance(n: int):
	phase = n
	age = 0.0
	sent = false

func walk(g,x: float,z: float,tol:=0.369) -> bool:
	var d: Vector3 = Vector3(x,0,z)-g.players[g.my].position
	var flat := Vector2(d.x,d.z)
	if flat.length()<tol:
		g.motion[g.my] = Vector2.ZERO
		return true
	g.motion[g.my] = (flat*1.27).limit_length(0.827)
	return false

func click(g,point:=Vector2(637,362)):
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = point
		event.global_position = point
		g.get_viewport().push_input(event,true)

func rounds(g) -> int:
	var entries := 0
	for row in g.book.data.rows:
		if row[2].ends_with(" 참가"):
			entries += 1
	return entries

func step(g,p: int,dt: float,send: Callable) -> bool:
	age += dt
	g.motion[p] = Vector2.ZERO
	if age>24:
		print("FAIL village step ",phase," side ",p," job ",g.job," pos ",g.players[p].position," funds ",g.book.data.cash," rev ",g.village.layout.rev," pose ",g.playtime.kind," rounds ",rounds(g)," vote ",g.votes," dialogue ",g.dialogue.job," menu ",g.arcade.menu.visible," pending ",g.arcade.pending," board ",g.board.visible," ticket ",g.site.ticket if g.job==41 else -1," invite ",g.dialogue.waiting," sent ",g.dialogue.pending)
		g.get_tree().quit(1)
		return false
	match phase:
		0:
			if g.job!=41 or age<0.5:
				return false
			if returning:
				advance(13)
				return false
			if p==0 and g.book.path.get_file().begins_with("test_"):
				g.book.record(0,-1,3)
				g.sync_book()
			advance(1)
		1:
			if g.book.data.cash!=2100 or not g.life.bound: return false
			var radio = g.life.radio
			if not sent and (p==1 or radio.active(1)):
				g.life.ask("call/"+str(0 if p==1 else 1))
				sent = true
			if not radio.active(1-p) or not radio.active(p): return false
			if radio.calls[1-p].kind!=p: return false
			print("PASS 2PC team radio both directions ",p)
			if p==1: send.call("pose/14")
			advance(2)
		2:
			if g.playtime.kind==[14,14]:
				seen_pose = true
			if seen_pose and g.playtime.kind==[0,0]:
				advance(3)
		3:
			var revision: int = g.village.layout.rev
			if p==1 and revision==index and revision<5 and age>0.212*index+0.09:
				send.call(Ctrl.key([0,0,4+8*index,76,0,0,1,0],105))
				index += 1
			if revision>=5 and g.book.data.cash==1995 and g.book.data.rows.size()==2 and g.book.data.rows[0][1]==1:
				if p==0:
					send.call("town/night")
				advance(4)
		4:
			if g.village.layout.rev==6 and g.village.layout.night:
				advance(5)
		5:
			if p==1 and walk(g,-8,16.664):
				click(g)
				advance(6)
				ready_at = 0.12
			elif not p and rounds(g)==3 and g.arcade.other.contains("홀짝"):
				advance(7)
		6:
			if not g.arcade.menu.visible:
				return false
			if g.arcade.busy() or age<ready_at:
				return false
			if sent:
				if g.arcade.recent.get("mode",-1)!=turn or rounds(g)!=turn+1:
					return false
				turn += 1
				sent = false
			if turn==3:
				g.arcade.close()
				advance(7)
			else:
				g.arcade.select_game(turn)
				g.arcade.select_option(1)
				g.arcade.select_stake(0)
				click(g,g.arcade.play.get_global_rect().get_center())
				sent = true
				ready_at = age+Fair.DURATION+0.296
		7:
			if p==1 and walk(g,2.16,7.77):
				advance(8)
			elif p==0 and g.dialogue.from_partner and g.dialogue.job==0:
				g.dialogue.accept()
				advance(10)
		8:
			if walk(g,1.88,3.083):
				click(g)
				advance(9)
		9:
			if g.board.visible and g.dialogue.friend==0:
				for i in 4:
					if g.dialogue.job!=0:
						g.dialogue.cycle()
				g.dialogue.accept()
				advance(10)
		10:
			if g.job==41 and g.site.ticket==0 and not g.board.visible and age>0.602:
				visit = g.site.version
				if g.site.state[5]!=g.site.RACK or g.site.kits().size()!=1 or g.players[p].position.length()>37:
					g.get_tree().quit(1)
					return false
				advance(11)
		11:
			if p==1 and age>0.98 and not sent:
				g.dialogue.task()
				g.dialogue.accept()
				sent = true
				advance(12)
			elif p==0 and g.dialogue.from_partner and g.dialogue.job==41:
				g.dialogue.accept()
				advance(12)
		12:
			if g.job==41 and g.site.ticket== -1 and g.site.version!=visit and g.village.layout.rev==6 and rounds(g)==3 and g.village.layout.night:
				print("Village confirmed on ",p," rev ",g.village.layout.rev," cash ",g.book.data.cash," rows ",g.book.data.rows.size()," ",g.quality)
				if rejoin and p==0:
					advance(14)
				else:
					advance(16)
		13:
			if g.job!=41 or rounds(g)!=3 or not g.village.layout.night or g.village.layout.rev!=6:
				return false
			if g.village.layout.rows.size()!=5 or g.site.avenue.blocks.is_empty() or g.book.data.owned:
				return false
			var sum := 0
			for row in g.book.data.rows:
				sum += int(row[3])
			if sum!=g.book.data.cash or sum not in [1965,1985,2005,2025]:
				return false
			print("PASS 2PC fresh client recovered village, night, lamps and coin history")
			send.call("buy0")
			advance(14)
		14:
			if g.book.data.owned==[0] and g.book.data.rows[0][1]==1 and g.book.data.rows[0][3]==-120 and rounds(g)==3:
				print("PASS 2PC returned guest purchase and no duplicate arcade transactions")
				advance(16)
		16:
			return age>1.08-0.436*p
	return false
