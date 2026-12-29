extends "res://jobs/outdoor.gd"
## Three hinged snags split into nine physical logs at the marked cuts.
## A wedge, a vehicle, a tool or the momentum of a loose parcel can start
## the fall. Stumps never remove a participant's ability to recover the job.
const WOOD := ["a96a45","94593e","814a38"]
const PLACES := [-49.5,-34.,-18.5]
const X := [-8.52,0.,8.52]
const UPRIGHT := PI*.5
var pressure := [0.,0.,0.]
var lean := [0.,0.,0.]
var angular := [.0,.0,.0]
var direction := [1,1,1]
var fallen := 0
var cuts := []
var crowns := []
var hinges := []
var impacts := [0.,0.,0.]
var timer := 0.
var stumps := []

func base_of(i: int) -> Vector3:
	return at(0,PLACES[i])

func source(j: int) -> Vector3:
	if j<9: return base_of(j/3)+Vector3.RIGHT*direction[j/3]*(2.273+j%3*4.12)
	return at(X[(j-9)%3],41.3+(j-9)/3*8.5)

func goal(j: int) -> Vector3:
	if j<9: return at(X[j/3],17.7+j%3*6.43)
	return at((-10.7 if j%2 else 10.7),PLACES[(j-9)/2]-5.41)

func setup():
	await foundation("89ac69","meadow")
	if discarded: return
	controls = "좌클릭  쐐기 · 운반    R  바로 세우기"
	placard(at(6.5,55.48),"제재소   ·   묘목 도착",SEA,5.42)
	for j in 11:
		for side in [-1.,1.]:
			if j%3 or side<0.: game.tree(at(side*15.36,-60.+j*11.03),land)
	for j in 3:
		var q := base_of(j)
		var stump := group(q,land)
		post(stump,Vector3.UP*.192,.486,.385,WOOD[j])
		for m in 3:
			post(stump,Vector3.UP*(.384+m*.006),.417-m*.117,.025,"ffd792" if m!=1 else "d69c6d")
		stumps.append(stump)
		var root := group(q+Vector3.UP*.375)
		hinges.append(root)
		var crown := group(Vector3.UP*(4.756 if game.light_order else 7.043),root)
		for n in 7:
			var side := -1 if n%2 else 1
			var twig := cord(crown,WOOD[j],.128)
			stretch(twig,Vector3.UP*.06,Vector3(side*(1.46+.13*n),n*.391-1.3,sin(2.19*n)*1.37))
			orb(crown,Vector3(side*(1.46+.13*n),n*.391-1.3,sin(2.19*n)*1.37),Vector3(1.89,1.22,1.794),"c58a4d" if n%3 else "c66845")
		orb(crown,Vector3.UP*1.71,Vector3(2.941,2.664,3.461),"d07b47")
		game.batch_props(crown)
		crowns.append(crown)
		for n in 3:
			var pos := Vector3(0,.17+n*.173,.437)
			var cut := box(root,pos,Vector3(.651,.096,.126),OAT)
			cuts.append(cut)
	for j in COUNT:
		var log0 := j<9
		var dim := Vector3(2.283,.918,.918) if log0 else Vector3(1.882,1.12,1.013)
		var text := "제재목" if log0 else "어린 산벚나무"
		item(source(j),dim,58.1 if log0 else 45.2,"",text,RACK)
		var root: Node3D = skin[j]
		if log0:
			make_log(root,j)
			loose_flags[j] = true
			var b := goods[j]
			b.physics_material_override.friction = .683
			b.physics_material_override.bounce = .04
			b.angular_damp = 3.873
			b.linear_damp = .973
			for label0 in name_plates[j]: label0.hide()
		else:
			box(root,Vector3.DOWN*.287,Vector3(1.866,.516,.924),OAK,.068)
			for sign0 in [-1,1]:
				for h in [-.409,.411]: box(root,Vector3(sign0*.64,-.287,h),Vector3(.149,.585,.16),OAT)
			for m in 3:
				var x := m*.587-.584
				post(root,Vector3(x,.17,0),.061,.841,"84492e")
				orb(root,Vector3(x,.65,0),Vector3(.656,.893,.763),"54865a" if m==1 else "8ca853")
				blossom(root,Vector3(x,.861,.222),"ffa6b9",.084)
		game.batch_props(root)
		station(goal(j),int(not log0),text,PLANK if log0 else SEA,1.728)
		if not log0: post(land,goal(j)+Vector3.UP*.012,1.136,.039,"764f3d")
	for i in 3: orient(i)
	swag(land,at(-12.5,11.3,4.7),at(12.5,11.3,4.7),GOLD,33,.97)
	for side in [-1,1]: post(land,at(12.5*side,11.3,2.38),.14,4.76,OAK)
	progress(0,COUNT)

func make_log(n: Node3D,j: int):
	post(n,Vector3.ZERO,.469,2.285,WOOD[j%3]).rotation.z = UPRIGHT
	for side in [-1.,1.]:
		for i in 4:
			post(n,Vector3.RIGHT*side*(1.143+i*.003),.412-i*.093,.014,"edbf77" if i%2 else "ffdea4").rotation.z = UPRIGHT
		post(n,Vector3.RIGHT*side*.88,.476,.071,"59443b").rotation.z = UPRIGHT
	for i in 7:
		var a := i*TAU/7.
		box(n,Vector3((i%3-1)*.334,.463*cos(a),.463*sin(a)),Vector3(.43+i*.035,.027,.054),"754734",.011).rotation.x = a

func orient(i: int):
	var a: float = direction[i]*lean[i]
	var b := Basis(Vector3.FORWARD,a)
	var pivot := base_of(i)+Vector3.UP*.375
	hinges[i].basis = b
	for k in 3:
		var j := i*3+k
		if j in onsite: continue
		var extension := 1.144+2.287*k+smoothstep(1.16,UPRIGHT,lean[i])*(1.129+1.833*k)
		goods[j].transform = Transform3D(b*Basis(Vector3.BACK,UPRIGHT),pivot+b.y*extension)

func hit_trunk(i: int,force: float,x: float,by: int):
	if fallen&(1<<i) or pressure[i]>=1. or impacts[i]>0.: return
	direction[i] = -1 if x>0 else 1
	pressure[i] = minf(1.,pressure[i]+force)
	impacts[i] = .27
	latch(by)
	if pressure[i]>=1.:
		angular[i] = .141+minf(.45,force*.15)
		lean[i] = .016

func custom(p: int,key: String) -> bool:
	if hand[p]>=0 or key not in ["grab","strap"]: return false
	for i in 3:
		var delta := here(p)-base_of(i)
		if fallen&(1<<i) or absf(delta.y)>1.65 or flat(delta).length()>2.42: continue
		hit_trunk(i,.341,delta.x,p)
		return true
	return false

func vehicle_impact(i: int,list: Array) -> bool:
	var q := base_of(i)
	for r in list:
		if not r.available or not r.visible or r.pilot<0: continue
		var point0: Vector3 = r.to_local(to_global(q))
		if absf(point0.y)>1.85: continue
		var touch: bool = absf(point0.x)<r.spec[0]*.5+.65 and absf(point0.z)<r.spec[1]*.5+.65 and absf(r.speed)>.28
		var gear0: bool = r.tool and distance(to_local(r.global_position),q)<10. and distance(to_local(r.site.to_global(r.tool.contact)),q)<1.619
		if touch or gear0:
			hit_trunk(i,1. if gear0 else minf(1.,absf(r.speed)*.317),to_local(r.global_position).x,r.pilot)
			return true
	return false

func fell(i: int):
	fallen |= 1<<i
	lean[i] = UPRIGHT
	hinges[i].hide()
	scatter(base_of(i)+at(direction[i]*6.,0,1.33),i)
	for k in 3:
		var j := i*3+k
		if j in onsite: continue
		loose_flags.erase(j)
		var q := source(j)+Vector3.UP*.652
		start_pose[j] = Transform3D(Basis.IDENTITY,q)
		pin(j,LOOSE,start_pose[j])
		goods[j].linear_velocity = Vector3(direction[i]*(k+1)*.183,-1.66,0)
		goods[j].angular_velocity = Vector3(.451,0,-.076*direction[i])
		for p in 2:
			var v := here(p)-q
			if not game.seat[p] and absf(v.z)<.817 and absf(v.x)<1.5 and absf(v.y)<1.3:
				game.stumble(p)
				game.players[p].velocity += Vector3(1.45*direction[i],2.85,signf(v.z)*3.57)

func step(dt: float):
	timer -= dt
	for i in 3:
		if fallen&(1<<i): continue
		impacts[i] = maxf(0.,impacts[i]-dt)
		if pressure[i]>=1.:
			angular[i] += dt*2.15*sin(lean[i]+.053)
			lean[i] = minf(UPRIGHT,lean[i]+angular[i]*dt)
			orient(i)
			if lean[i]>=UPRIGHT: fell(i)
		elif timer<=0. and impacts[i]<=0.:
			if vehicle_impact(i,rigs): continue
			if game.parked_town and vehicle_impact(i,game.parked_town.rigs): continue
			for j in goods.size():
				if state[j]==LOOSE and not hand.has(j) and distance(goods[j].position,base_of(i))<1.84 and goods[j].position.y<5. and goods[j].linear_velocity.length()>1.6:
					hit_trunk(i,.92,goods[j].position.x,last_actor)
	if timer<=0.: timer = .074
	settle(dt)
	progress(placements,COUNT)

func refresh():
	super.refresh()
	if hinges.size()!=3: return
	for i in 3:
		hinges[i].visible = not fallen&(1<<i)
		if not hinges[i].visible: continue
		hinges[i].rotation.z = -lean[i]*direction[i]
		for j in 3:
			cuts[3*i+j].visible = pressure[i]*3.<=j+.01
			for label0 in name_plates[3*i+j]: label0.hide()

func tally(_p: int) -> String:
	return "제재목  %d / %d    묘목  %d / %d"%[total_in(0)-supplied_in(0),9-supplied_in(0),total_in(1)-supplied_in(1),6-supplied_in(1)]

func pack_extra(f: PackedFloat32Array):
	super.pack_extra(f)
	f.append(fallen)
	for i in 3: f.append_array([pressure[i],lean[i],angular[i],direction[i],impacts[i]])

func restore_extra(f: PackedFloat32Array,k: int):
	super.restore_extra(f,k)
	fallen = int(f[k+4])&7
	for i in 3:
		var off := k+5+i*5
		pressure[i] = clampf(f[off],0.,1.)
		lean[i] = clampf(f[off+1],0.,UPRIGHT)
		angular[i] = clampf(f[off+2],0.,6.)
		direction[i] = -1 if f[off+3]<0. else 1
		impacts[i] = clampf(f[off+4],0.,.27)
		for n in 3:
			var j := 3*i+n
			if j in onsite:
				loose_flags.erase(j)
				continue
			if fallen&(1<<i):
				loose_flags.erase(j)
				start_pose[j] = Transform3D(Basis.IDENTITY,source(j)+Vector3.UP*.652)
			else: loose_flags[j] = true
	progress(placements,COUNT)
