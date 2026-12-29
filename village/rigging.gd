extends "res://village/chapter.gd"
## Tools are borrowed for the current visit. Only a change to a joint or
## installation crosses W. The existing actor, vehicle and load streams
## remain the one source of position and orientation.
const G = preload("res://village/gear_target.gd")
const Art = preload("res://village/gear_art.gd")
const LABEL := ["맨손","밧줄","견인 체인","이동식 도르래","경사판","접이식 사다리","부력 풍선","덕트 테이프","인양 자석","분해 렌치","고리 풀기"]
const DETAILS := [
	"작업 도구를 넣고 맨손으로 돌아갑니다.",
	"짐이나 차를 두 번 선택해 연결합니다. 빈 곳을 누르면 내 손에 걸려요.",
	"차량과 차량을 잇거나 여러 대를 엮어 끌 수 있어요.",
	"먼저 설치한 뒤 밧줄로 짐 → 도르래 → 손이나 차량을 이어요.",
	"바라보는 방향으로 펼칩니다. 차량, 짐, 사람 모두 올라갑니다.",
	"높은 창이나 트럭 옆, 좁은 통로에서 펼쳐 보세요.",
	"짐에 붙이면 무게를 덜어 줍니다. 짐마다 하나씩 붙일 수 있어요.",
	"가까운 짐 두 개를 55초 동안 고정합니다. 큰 충격에는 떨어집니다.",
	"철제 물건을 손쪽으로 당깁니다. 나무와 유리는 붙지 않아요.",
	"이삿짐, 창, 미닫이문을 분해합니다. 같은 곳에서 다시 조립해요.",
	"가까운 고리 하나를 풀거나 설치물을 접어 회수합니다."]
const MAX_TOOLS := 12
const MAX_LINKS := 18
var mode := [0,0]
var picked := [[],[]] # scope, first anchor, optional guide
var devices := [] # serial, scope, kind, xyz centimetres, heading
var joints := [] # serial, scope, A, B, kind, guide, rest cm, tape offset mm
var supports := {}
var ropes := {}
var preview := [null,null]
var palms := [Vector3.INF,Vector3.INF]
var age := 0.
var sequence := 500
var active_rooms := {}
var expires := {}
var dirty := false
var last_key := [-1,-1]
var scanning := 0.

func begin():
	clear()
	mode.fill(0)
	picked = [[],[]]
	age = 0.
	sequence = 500

func clear():
	for container in [supports,ropes]:
		for n in container.values(): discard(n)
		container.clear()
	for n in preview: discard(n)
	preview.fill(null)
	palms.fill(Vector3.INF)
	devices.clear()
	joints.clear()
	expires.clear()
	active_rooms.clear()
	dirty = false

func discard(o):
	if is_instance_valid(o):
		if o is CollisionObject3D: o.collision_layer = 0
		o.hide()
		o.queue_free()

func stop():
	clear()
	mode.fill(0)
	picked = [[],[]]
	super.stop()

func peer_left(p: int):
	picked[p] = []
	for j in joints.duplicate():
		if j[2]==G.PEOPLE+p or j[3]==G.PEOPLE+p: detach(j)
	dirty = true

func cards(ui):
	ui.describe("두 사람의 공구함","필요할 때 꺼내 쓰세요. 설치한 도구는 이 현장을 닫을 때까지 남아요.","좌클릭  사용    ·    Q  줄 감기    ·    Esc  맨손    ·    해제는 고리 풀기")
	var p: int = game.my
	for kind in LABEL.size():
		var chosen: bool = mode[p]==kind
		var note: String = DETAILS[kind]
		var label: String = "넣기" if chosen or kind==0 else "꺼내기"
		ui.card("사용" if chosen else str(kind),LABEL[kind],note,label,choose.bind(kind if not chosen else 0))
	ui.card("정리","현장 도구 회수","이 현장에 둔 내 도구와 연결한 줄을 정리합니다.","내 것 회수",collect_mine)

func choose(kind: int):
	var p: int = game.my
	if game.life.journal: game.life.journal.close()
	if kind<0 or kind>=LABEL.size() or game.life.outings.active(p): return
	if not picked[p].is_empty(): game.life.ask(code+"/cancel")
	last_key[p] = G.scope(game,p)
	mode[p] = kind
	game.life.update_ui = 0.
	say(p,LABEL[kind]+("  ·  좌클릭 사용   Esc 맨손" if kind else ""))

func collect_mine():
	var p: int = game.my
	var where := G.scope(game,p)
	if where>=0: game.life.ask(code+"/clear/"+str(where))
	choose(0)

func armed(p: int) -> bool:
	return mode[p]!=0 and not game.life.outings.active(p) and not game.current(p).seat[p] and G.scope(game,p)>=0

func select_target(p: int,k: int,key: int) -> int:
	var actor: CharacterBody3D = game.current(p).players[p]
	var palm := actor.global_position+Vector3.UP
	var aim := actor.global_basis.z
	var found := -1
	var best := 1e6
	if k in [Art.RAMP,Art.LADDER,Art.HOIST]: return found
	for index in G.ids(game,key,k==Art.SPANNER):
		var b = G.target(game,key,index)
		if not b: continue
		if k==Art.CUT and index<G.STAND and not tied(key,index): continue
		if index>=G.STAND:
			if k==Art.CUT: pass
			elif k!=Art.CORD or picked[p].is_empty() or b.get_meta("tool_kind",-1)!=Art.HOIST: continue
		elif k==Art.BALLOON and not b is RigidBody3D: continue
		var gap := G.gap(b,index,palm)
		if gap>(5.1 if k==Art.MAGNET else 3.02): continue
		var ray: Vector3 = G.aim(b,index)-palm
		if ray.length_squared()>.14:
			gap -= ray.normalized().dot(aim)*.49
		if not picked[p].is_empty() and index==picked[p][1]: gap += .45
		if gap<best:
			best = gap
			found = index
	return found

func cue(p: int) -> String:
	if not armed(p): return ""
	var key := G.scope(game,p)
	var k: int = mode[p]
	var index := select_target(p,k,key)
	var desc := G.name_of(game,key,index) if index>=0 else "가까이 다가가기"
	if k in [Art.HOIST,Art.RAMP,Art.LADDER]:
		desc = "바라보는 쪽에 설치"
	elif not picked[p].is_empty():
		desc = G.name_of(game,key,picked[p][1])+" → "+(desc if index>=0 else "내 손")
	elif k==Art.SPANNER and index>=0:
		var u = G.room(game,key)
		var folded: bool = u.joinery.compact(index-G.LOAD) if index<G.PANE else (not G.target(game,key,index).visible)
		desc += " 조립" if folded else " 분해"
	elif k==Art.MAGNET and index>=0 and G.material_of(game,key,index)!=G.METAL:
		desc += "  ·  자석이 안 붙어요"
	var winding := "   Q  감기" if k in [Art.CORD,Art.CHAIN] and not joints.is_empty() else ""
	return LABEL[k]+"   ·   좌클릭  "+desc+winding+"   ·   Esc  넣기"

# A reliable repeat observed before a state transition must not turn the
# balloon off again or instantly reassemble the furniture on delayed peers.
func observation(key: int,k: int,index: int) -> int:
	if k==Art.SPANNER and index>=G.LOAD and index<G.STAND:
		var u = G.room(game,key)
		if u and key and u.moving_job():
			if index<G.SOFA: return int(u.joinery.compact(index-G.LOAD))
			if index>=G.PANE:
				var b = G.target(game,key,index)
				return int(b and not b.visible)
	if k in [Art.BALLOON,Art.MAGNET,Art.CUT]:
		for i in range(joints.size()-1,-1,-1):
			var j: Array = joints[i]
			if j[1]!=key: continue
			if (k==Art.CUT and index>=0 and index in [j[2],j[3],j[5]]) or (k==j[4] and j[2]==index): return j[0]
	return 0

func local_action(p: int,verb: String) -> String:
	if not armed(p) or verb not in ["grab","strap"]: return ""
	var key := G.scope(game,p)
	var k: int = mode[p]
	if verb=="strap":
		if k not in [Art.CORD,Art.CHAIN,Art.CUT]: return ""
		return "reel/%d/%d"%[key,int(Input.is_key_pressed(KEY_SHIFT))]
	var index := select_target(p,k,key)
	var observed: int = -1 if picked[p].is_empty() else picked[p][1]
	var guide: int = -1 if picked[p].is_empty() else picked[p][2]
	var actor: CharacterBody3D = game.current(p).players[p]
	var yaw := roundi(wrapf(actor.rotation.y,-PI,PI)*1000.)
	var round0: int = G.room(game,key).round_id
	return "tap/%d/%d/%d/%d/%d/%d/%d/%d"%[k,key,index,observed,guide,yaw,round0,observation(key,k,index)]

func act(p: int,args: PackedStringArray):
	if not authority() or args.is_empty(): return
	if args[0]=="cancel":
		picked[p] = []
		publish()
		return
	for i in range(1,args.size()):
		if args[i].length()>10 or not args[i].is_valid_int(): return
	var key := G.scope(game,p)
	if key<0 or game.current(p).seat[p]: return
	if game.current(p).hit[p]>.29:
		say(p,"먼저 몸을 일으켜 주세요.")
		return
	if args[0]=="clear" and args.size()==2 and args[1]==str(key):
		for item in devices.duplicate():
			if item[1]==key and item[7]==p: remove_station(item[0])
		for j in joints.duplicate():
			if j[1]==key and j[10]==p: detach(j)
		picked[p] = []
		publish()
		return
	if args[0]=="reel" and args.size()==3 and args[1]==str(key):
		for i in range(joints.size()-1,-1,-1):
			var j: Array = joints[i]
			if j[1]!=key or j[4] not in [Art.CORD,Art.CHAIN] or not touching(p,j): continue
			j[6] = clampi(int(j[6])+(83 if args[2]=="1" else -83),54,2900)
			say(p,"줄 길이  %.1f m"%[j[6]*.01])
			publish()
			return
		return
	if args.size()!=9 or args[0]!="tap" or args[2]!=str(key) or args[7]!=str(G.room(game,key).round_id): return
	var k := int(args[1])
	var index := int(args[3])
	if k<1 or k>=LABEL.size() or index< -1 or index>G.MAX_ANCHOR: return
	var first: int = -1 if picked[p].is_empty() else picked[p][1]
	var guide: int = -1 if picked[p].is_empty() else picked[p][2]
	if args[4]!=str(first) or args[5]!=str(guide) or args[8]!=str(observation(key,k,index)): return
	var actor: CharacterBody3D = game.current(p).players[p]
	if k in [Art.RAMP,Art.LADDER,Art.HOIST]:
		install(p,key,k,clampi(int(args[6]),-3142,3142))
		return
	var b = G.target(game,key,index)
	var palm := actor.global_position+Vector3.UP
	if index>=0 and (not b or G.gap(b,index,palm)>(5.74 if k==Art.MAGNET else 3.72)): return
	if index>=G.PEOPLE and index<G.STAND and not (k==Art.SPANNER and index>=G.PANE): return
	if k==Art.SPANNER:
		if index>=G.STAND: return
		var u = G.room(game,key)
		if not key or not u.moving_job() or not b or index<G.LOAD: return
		var ok := false
		if index>=G.PANE:
			ok = u.joinery.panel(u,index-(G.DOOR if index>=G.DOOR else G.PANE),index>=G.DOOR)
		elif index<G.SOFA and not tied(key,index): ok = u.joinery.fold(u,index-G.LOAD)
		say(p,"부품을 정리했어요." if ok else "먼저 내려놓고 주변에 자리를 만들어 주세요.")
		return
	if k==Art.CUT:
		cut(p,key,index)
		return
	if k in [Art.BALLOON,Art.MAGNET]:
		if not b or index>=G.STAND or not first_is_load(k,b): return
		if k==Art.MAGNET and G.material_of(game,key,index)!=G.METAL:
			say(p,"금속 물건에만 자석이 붙어요.")
			return
		for j in joints:
			if j[1]==key and j[2]==index and j[4]==k:
				detach(j)
				publish()
				return
		connect_line(p,key,k,index,-1 if k==Art.BALLOON else G.PEOPLE+p,-1)
		return
	if k not in [Art.CORD,Art.CHAIN,Art.TAPE] or (guide>=0 and k!=Art.CORD): return
	if first<0:
		if not b or index>=G.STAND: return
		picked[p] = [key,index,-1]
		publish()
		return
	if index==first or key!=picked[p][0]:
		picked[p] = []
		publish()
		return
	if k==Art.CORD and index>=G.STAND and b and b.get_meta("tool_kind",-1)==Art.HOIST and guide<0:
		picked[p][2] = index
		publish()
		return
	if index>=G.STAND or (k==Art.TAPE and index<0): return
	connect_line(p,key,k,first,index if index>=0 else G.PEOPLE+p,guide)

func first_is_load(k: int,b) -> bool:
	return b is RigidBody3D or (k==Art.MAGNET and b is G.Rig)

func install(p: int,key: int,k: int,yaw: int):
	var root0 = G.origin(game,key)
	if not root0 or devices.size()>=MAX_TOOLS:
		say(p,"설치물을 먼저 회수해 주세요.")
		return
	var player: CharacterBody3D = game.current(p).players[p]
	var axis := Vector3.BACK.rotated(Vector3.UP,yaw*.001)
	var here0 := player.global_position
	var foot := here0+axis*(1.66 if k==Art.HOIST else 1.06)
	# Devices have stationary feet. Prevent the ferry leaving a ladder
	# behind in midair or a ramp projecting over the moving boarding gate.
	var street0 = game.street()
	if street0:
		var channel := preload("res://village/islet.gd").CHANNEL.grow(1.92)
		var tip := foot+axis*(0. if k==Art.HOIST else 6.16)
		if channel.has_point(street0.flat(street0.scenery.to_local(foot))) or channel.has_point(street0.flat(street0.scenery.to_local(tip))):
			say(p,"고정 장치는 선착장에서 조금 떨어진 땅에 설치해 주세요.")
			return
	var space := player.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(foot+Vector3.UP*.85,foot-Vector3.UP*1.79,1)
	var floor0 := space.intersect_ray(ray)
	if floor0.is_empty() or floor0.normal.y<.71:
		say(p,"바닥이 평평한 곳이 필요해요.")
		return
	foot.y = floor0.position.y+.017
	for d in devices:
		if is_instance_valid(supports.get(d[0])) and supports[d[0]].global_position.distance_to(foot)<.71:
			say(p,"이미 설치물이 있어요.")
			return
	if k!=Art.HOIST:
		var rise := 1.57 if k==Art.RAMP else 3.51
		var run := 6.16 if k==Art.RAMP else 5.4
		var q := PhysicsShapeQueryParameters3D.new()
		var hull := BoxShape3D.new()
		hull.size = Vector3(3.64 if k==Art.RAMP else 1.58,.236,sqrt(run*run+rise*rise))
		q.shape = hull
		q.transform = Transform3D(Basis(Vector3.UP,yaw*.001)*Basis(Vector3.RIGHT,-atan2(rise,run)),foot+axis*run*.5+Vector3.UP*(rise*.5-.067))
		q.collision_mask = 2|8|32
		if not space.intersect_shape(q,1).is_empty():
			say(p,"사람이나 짐과 겹쳐요. 조금만 옮겨 주세요.")
			return
	var loc: Vector3 = root0.to_local(foot)
	sequence += 1
	var row := [sequence,key,k,roundi(loc.x*100),roundi(loc.y*100),roundi(loc.z*100),yaw,p]
	devices.append(row)
	spawn_station(row)
	publish()

func spawn_station(row: Array):
	var parent = G.origin(game,row[1])
	if not is_instance_valid(parent) or is_instance_valid(supports.get(row[0])): return
	var station := Art.create(game,row,parent)
	station.set_meta("tool_kind",row[2])
	supports[row[0]] = station

func remove_station(id: int):
	for row in devices:
		if row[0]==id:
			devices.erase(row)
			break
	for line in joints.duplicate():
		if line[5]==id: detach(line)
	for p in 2:
		if not picked[p].is_empty() and picked[p][2]==id: picked[p] = []
	discard(supports.get(id))
	supports.erase(id)

func connect_line(p: int,key: int,k: int,a: int,b: int,guide: int):
	if joints.size()>=MAX_LINKS:
		say(p,"다른 고리를 먼저 풀어 주세요.")
		return
	var obj = G.target(game,key,a)
	var other = G.target(game,key,b)
	var wheel = G.target(game,key,guide)
	if not obj or (b>=0 and not other) or (guide>=0 and not wheel): return
	if a==b: return
	var pos := G.aim(obj,a)
	var end0 := G.aim(other,b) if other else pos
	var len0 := pos.distance_to(end0)
	if wheel:
		var mid := G.aim(wheel,guide)
		len0 = pos.distance_to(mid)+mid.distance_to(end0)
	if len0>(3.48 if k==Art.TAPE else 29.):
		say(p,"서로 조금 가까이 놓아 주세요.")
		return
	for j in joints:
		if j[1]==key and j[4]==k and a in [j[2],j[3]] and b in [j[2],j[3]]:
			picked[p] = []
			publish()
			return
	if (a<G.RIG or (b>=0 and b<G.RIG)) and G.field(game,key).hand[p]!=-1: return
	if not G.wake(game,key,a,p) or b>=0 and b<G.PEOPLE and not G.wake(game,key,b,p): return
	var offset: Vector3 = obj.global_basis.transposed()*(end0-pos)
	var rest := maxf(.62,len0-(.13 if k==Art.CHAIN else .0))
	if k==Art.MAGNET: rest = 1.18
	sequence += 1
	var line := [sequence,key,a,b,k,guide,roundi(rest*100),roundi(offset.x*1000),roundi(offset.y*1000),roundi(offset.z*1000),p]
	joints.append(line)
	if k==Art.TAPE: expires[sequence] = age+55.
	picked[p] = []
	publish()
	say(p,LABEL[k]+" 연결  ·  "+("55초 유지" if k==Art.TAPE else "고리 풀기로 해제"))

func tied(key: int,index: int) -> bool:
	for j in joints:
		if j[1]==key and (index in [j[2],j[3],j[5]]): return true
	return false

func touching(p: int,j: Array) -> bool:
	var hand: Vector3 = game.current(p).players[p].global_position+Vector3.UP
	for idx in [j[2],j[3],j[5]]:
		if idx<0: continue
		var obj = G.target(game,j[1],idx)
		if obj and G.gap(obj,idx,hand)<3.62: return true
	return false

func cut(p: int,key: int,id: int):
	for n in range(joints.size()-1,-1,-1):
		var j: Array = joints[n]
		if j[1]==key and ((id>=0 and id in [j[2],j[3],j[5]]) or (id<0 and j[3]==G.PEOPLE+p)):
			detach(j)
			publish()
			return
	if id>=G.STAND and supports.has(id):
		remove_station(id)
		publish()

func detach(j: Array):
	erase_visual(j[0])
	joints.erase(j)
	expires.erase(j[0])
	dirty = true

func erase_visual(id: int):
	discard(ropes.get(id))
	ropes.erase(id)

func publish():
	dirty = false
	send()

func pack() -> Dictionary:
	return {"d":devices,"j":joints,"p":picked}.duplicate(true)

static func cargo_id(i: int,scope0:=1) -> bool:
	# Street freight 200..257 has its own namespace. In a job 250/251
	# still mean the practice sofa and truck. Never translate between them.
	if scope0==0: return i>=0 and i<=G.LOAD+57
	return (i>=0 and i<=G.TRUCK) or (i>=G.BOX and i<G.PEOPLE)

func read(d: Dictionary):
	if not d.get("d") is Array or not d.get("j") is Array or not d.get("p") is Array: return
	if d.d.size()>MAX_TOOLS or d.j.size()>MAX_LINKS or d.p.size()!=2: return
	var installs := []
	var cords := []
	var hands := []
	var ids := {}
	var posts := {}
	for v in d.d:
		if not ints(v,8,-250000,G.MAX_ANCHOR): return
		var row := to_ints(v)
		if ids.has(row[0]) or row[0]<=G.STAND or row[1]<0 or row[1]>99 or row[2] not in [Art.HOIST,Art.RAMP,Art.LADDER]: return
		if absi(row[3])>250000 or absi(row[4])>30000 or absi(row[5])>250000 or absi(row[6])>3142 or row[7] not in [0,1]: return
		if row[2]==Art.HOIST: posts[row[0]] = row[1]
		ids[row[0]] = row
		installs.append(row)
	for v in d.j:
		if not ints(v,11,-32000,G.MAX_ANCHOR): return
		var row := to_ints(v)
		if ids.has(row[0]) or row[0]<=G.STAND or row[1]<0 or row[1]>99 or not cargo_id(row[2],row[1]): return
		if row[4] not in [Art.CORD,Art.CHAIN,Art.TAPE,Art.BALLOON,Art.MAGNET] or row[2]==row[3] or row[10] not in [0,1]: return
		if row[4]==Art.BALLOON:
			if row[3]!=-1: return
		elif not cargo_id(row[3],row[1]) and row[3]!=G.PEOPLE+row[10]: return
		if row[5]!=-1 and (row[4]!=Art.CORD or posts.get(row[5])!=row[1]): return
		if row[6]<54 or row[6]>2901 or not ints(row.slice(7,10),3,-30000,30000): return
		ids[row[0]] = row
		cords.append(row)
	for v in d.p:
		if not v is Array: return
		if v.is_empty():
			hands.append([])
			continue
		if not ints(v,3,-1,G.MAX_ANCHOR) or v[0]>99 or v[0]<0 or not cargo_id(int(v[1]),int(v[0])): return
		if v[2]!=-1 and posts.get(int(v[2]))!=v[0]: return
		hands.append(to_ints(v))
	for row in devices:
		if ids.get(row[0])!=row:
			discard(supports.get(row[0]))
			supports.erase(row[0])
	for j in joints:
		if not ids.has(j[0]) or ids[j[0]][4]!=j[4] or ids[j[0]][1]!=j[1]: erase_visual(j[0])
	devices = installs
	joints = cords
	picked = hands
	for row in devices: spawn_station(row)
	scanning = 0.

func scope_sync():
	var seen := {}
	for row in devices: seen[row[1]] = true
	for j in joints: seen[j[1]] = true
	for h in picked:
		if not h.is_empty(): seen[h[0]] = true
	for key in seen:
		var place = G.origin(game,key)
		var mark: int = 0 if not is_instance_valid(place) else place.get_instance_id()
		var room0 = G.room(game,key)
		var round0: int = room0.round_id if key and room0 else 0
		var stamp := [mark,round0]
		if not mark or active_rooms.get(key,stamp)!=stamp:
			# Street installations are relative to the village, not the lot's offset.
			for row in devices.duplicate():
				if row[1]!=key: continue
				if authority() and key:
					remove_station(row[0])
					dirty = true
				else:
					discard(supports.get(row[0]))
					supports.erase(row[0])
			for j in joints.duplicate():
				if j[1]!=key: continue
				if authority(): detach(j)
				else: erase_visual(j[0])
			if authority():
				for p in 2:
					if not picked[p].is_empty() and picked[p][0]==key:
						picked[p] = []
						dirty = true
		if mark: active_rooms[key] = stamp
		else: active_rooms.erase(key)
	for k in active_rooms.keys():
		if not seen.has(k): active_rooms.erase(k)
	for row in devices: spawn_station(row)

func grasp(p: int,goal: Vector3) -> Vector3:
	var body: CharacterBody3D = game.current(p).players[p]
	var arm := body.global_position+Vector3.UP*.96+body.global_basis.x*.32
	var out := goal-arm
	var reach := out.limit_length(.53)
	reach.y = clampf(reach.y,-.35,.36)
	palms[p] = arm+reach
	return palms[p]

func advance(dt: float):
	palms.fill(Vector3.INF)
	age += dt
	for p in 2:
		if not mode[p] and picked[p].is_empty(): continue
		var k := G.scope(game,p)
		if last_key[p]!=k:
			if last_key[p]!=-1: mode[p] = 0
			last_key[p] = k
		if authority() and not picked[p].is_empty():
			var pending: Array = picked[p]
			if pending[0]!=k or not G.target(game,k,pending[1]):
				picked[p] = []
				dirty = true
	if devices.is_empty() and joints.is_empty() and picked[0].is_empty() and picked[1].is_empty():
		if dirty: publish()
		if not active_rooms.is_empty(): active_rooms.clear()
		for p in 2:
			if is_instance_valid(preview[p]):
				discard(preview[p])
				preview[p] = null
		return
	scanning -= dt
	if scanning<=0 or active_rooms.is_empty():
		scanning = .18
		scope_sync()
	var eye: Vector3 = game.current(game.my).players[game.my].global_position
	for n in range(joints.size()-1,-1,-1):
		var j: Array = joints[n]
		if not solve(j,dt,eye) and authority(): detach(j)
	for p in 2:
		var h: Array = picked[p]
		var first = null if h.is_empty() else G.target(game,h[0],h[1])
		var who = game.current(p).players[p]
		if not first or G.scope(game,p)!=h[0] or eye.distance_squared_to(who.global_position)>5500.:
			if is_instance_valid(preview[p]): preview[p].hide()
			continue
		var root = G.origin(game,h[0])
		if not is_instance_valid(root): continue
		if not is_instance_valid(preview[p]) or preview[p].get_parent()!=root:
			discard(preview[p])
			preview[p] = Art.line(game,root,Art.CORD)
		preview[p].show()
		var mid = G.target(game,h[0],h[2])
		var grip := grasp(p,G.aim(mid,h[2]) if mid else G.aim(first,h[1]))
		Art.draw(preview[p],Art.CORD,G.aim(first,h[1]),grip,G.aim(mid,h[2]) if mid else Vector3.INF,0.,age)
	if dirty and authority(): publish()

func solve(j: Array,dt: float,eye: Vector3) -> bool:
	var key: int = j[1]
	var kind: int = j[4]
	var a = G.target(game,key,j[2])
	var b = G.target(game,key,j[3])
	var wheel = G.target(game,key,j[5])
	var cord = ropes.get(j[0])
	if not a or (j[3]>=0 and not b) or (j[5]>=0 and not wheel):
		if is_instance_valid(cord): cord.hide()
		return false
	var begin0 := G.aim(a,j[2])
	var end0 := G.aim(b,j[3]) if b else begin0
	var mid := G.aim(wheel,j[5]) if wheel else Vector3.INF
	var rest: float = j[6]*.01
	if minf(eye.distance_squared_to(begin0),eye.distance_squared_to(end0))<5800.:
		if not is_instance_valid(cord):
			cord = Art.line(game,G.origin(game,key),kind)
			ropes[j[0]] = cord
		cord.show()
		var end1 := grasp(j[3]-G.PEOPLE,mid if wheel else begin0) if j[3]>=G.PEOPLE else end0
		Art.draw(cord,kind,begin0,end1,mid,rest,age)
	elif is_instance_valid(cord): cord.hide()
	if not authority(): return true
	if kind==Art.BALLOON:
		var lift := minf(7.82,425./G.weight(a,j[2]))
		G.impulse(game,key,j[2],a,Vector3.UP*lift,dt)
		return true
	var av := G.speed(a,j[2])
	var bv := G.speed(b,j[3])
	var ma := 1./G.weight(a,j[2])
	var mb := 1./G.weight(b,j[3])
	if ma+mb<.00001: return false
	var delta := end0-begin0
	var pull := Vector3.ZERO
	var back := Vector3.ZERO
	if kind==Art.TAPE:
		var err: Vector3 = delta-a.global_basis*Vector3(j[7],j[8],j[9])*.001
		if age>=expires.get(j[0],0.) or err.length_squared()>6.25: return false
		pull = (err*166.+(bv-av)*18.).limit_length(64.)
		back = -pull
	else:
		var len0 := delta.length()
		var da := delta.normalized()
		var db := -da
		if wheel:
			da = begin0.direction_to(mid)
			db = end0.direction_to(mid)
			len0 = begin0.distance_to(mid)+end0.distance_to(mid)
		if len0>(6.91 if kind==Art.MAGNET else 39.) or len0-rest>13.5: return false
		if len0<=rest: return true
		var rate := -da.dot(av)-db.dot(bv)
		var force := clampf((len0-rest)*(14. if kind==Art.MAGNET else 66.)+rate*9.8,0.,44.)
		pull = da*force
		back = db*force
	G.impulse(game,key,j[2],a,pull*ma/(ma+mb),dt)
	G.impulse(game,key,j[3],b,back*mb/(ma+mb),dt)
	return true

# Wheels ride the same inclined surface used by rigid cargo. Include axle
# overhang on approach and align the body normal to the slope, irrespective
# of which way the engine faces. The downward step at the lip goes through
# the existing swept road-flight solver rather than snapping to a lower road.
func grade(u,pose: Transform3D,span: float) -> Transform3D:
	var world: Vector3 = u.to_global(pose.origin)
	var yaw := atan2(pose.basis.z.x,pose.basis.z.z)
	var axis := Basis(Vector3.UP,yaw)
	var best := pose
	for row in devices:
		if row[2]!=Art.RAMP: continue
		if row[1]!=0 and row[1]!=u.job+1: continue
		var body = supports.get(row[0])
		if not is_instance_valid(body) or not body.is_inside_tree(): continue
		var v: Vector3 = body.to_local(world)
		if absf(v.x)>1.77 or v.z< -span-.33 or v.z>6.23: continue
		var axis_in: Vector3 = body.global_basis.z
		var run: float = absf(axis.z.dot(axis_in))*(span+.19)+absf(axis.x.dot(axis_in))*.74
		run = maxf(.55,run)
		var base: float = u.to_local(body.global_position).y
		var front := maxf(0.,v.z+run)
		var rear := maxf(0.,v.z-run)
		var level := base+(front+rear)*(.5*1.57/6.16)
		if level<=best.origin.y: continue
		best.origin.y = level
		var grade0 := atan2((front-rear)*1.57/6.16,2.*run)
		best.basis = Basis(body.global_basis.x,-grade0)*axis
	return best

func floor_level(u,pos: Vector3,level: float) -> float:
	var world: Vector3 = u.to_global(pos)
	for row in devices:
		if row[2]!=Art.RAMP: continue
		if row[1]!=0 and row[1]!=u.job+1: continue
		var body = supports.get(row[0])
		if not is_instance_valid(body) or not body.is_inside_tree(): continue
		var v: Vector3 = body.to_local(world)
		if absf(v.x)<=1.77 and v.z>=0. and v.z<=6.23:
			level = maxf(level,u.to_local(body.global_position).y+v.z*1.57/6.16)
	return level
