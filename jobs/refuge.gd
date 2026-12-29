extends "res://jobs/events.gd"
## Five frightened rescues. Calm contact, a quiet companion or a basket of
## food all work. Any animal can use any empty pen. No gear requirement.
const Pet = preload("res://village/pet.gd")
const Names = preload("res://village/critters.gd")
const COUNT := 15
const SHADES := ["cc7258","6599af","69ac8e","c885a8","e9aa47"]
const PEN := [-12.,-6.,0.,6.,12.]
const QUIET := ["코코","마리","초롱","토리","삐약"]
const COLOR := "418781"
var pets := []
var last_pose := []
var ribbons := []
var trust := [0.,0.,0.,0.,0.]
var touch := [0.,0.,0.,0.,0.]
var nerves := [0.,0.,0.,0.,0.]
var allocated := PackedInt32Array()
var previous := -1
var homecoming := false

func source(j: int) -> Vector3:
	return at(PEN[j%5],14.+10.6*(j/5))

func stock_material(j: int) -> int:
	return Flotation.FABRIC if j<10 else Flotation.TIMBER

func install_resident(j: int):
	allocated[j] = j
	super.install_resident(j)

func setup():
	await foundation("91bc81","meadow")
	if discarded: return
	allocated.resize(COUNT)
	allocated.fill(-1)
	controls = "좌클릭  달래기 · 운반    Q  돌보기"
	placard(at(6.,43.),"바람뜰  ·  다섯 식구",COLOR,5.14)
	for side in [-1,1]:
		for j in 7:
			var spot := at(side*16.94,-45.+j*12.11)
			if j%3==0: game.tree(spot,land)
			else: bush(spot)
		var z: float = -1.9+side*5.6
		var x: float = -side*12.1
		block(at(x,z,.903),Vector3(12.,1.81,1.19),PLANK,.124)
		for k in 7: bush(at(x-5.02+k*1.691,z,1.453))
	for i in 5:
		var x: float = PEN[i]
		placard(at(x,-45.2),"햇살방  %d"%(i+1),SHADES[i],3.17)
		rail(at(x-2.67,-45.),at(x-2.67,-39.61))
		rail(at(x-2.67,-45.1),at(x+2.67,-45.1))
		if i==4: rail(at(x+2.67,-45.),at(x+2.67,-39.61))
		for side in [-1,1]:
			post(land,at(x+side*2.617,-41.11,1.68),.079,3.36,PLANK)
		swag(land,at(x-2.61,-41.11,3.27),at(x+2.61,-41.11,3.27),SHADES[i],10,.49)
	for j in COUNT:
		if slice_until and await build_pause(): return
		var i := j%5
		var color: String = SHADES[i]
		var loc := source(j)
		var size: Vector3 = [Vector3(1.58,1.227,1.386),Vector3(2.761,1.15,1.82),Vector3(2.018,.982,1.231)][j/5]
		var label: String = Names.NAMES[i] if j<5 else "포근한 침대" if j<10 else "사료와 물"
		var goal := at(PEN[i],-41.4+(j/5)*8.23)
		item(loc,size,34.+i if j<5 else 49. if j<10 else 37.,"",label,RACK)
		goods[j].center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
		goods[j].center_of_mass = Vector3.DOWN*size.y*.227
		var basket = skin[j]
		if j<5:
			box(basket,Vector3.DOWN*.489,Vector3(1.519,.209,1.382),PLANK,.09)
			box(basket,Vector3.DOWN*.337,Vector3(1.416,.158,1.25),color,.061)
			for k in [-1,1]:
				box(basket,Vector3(k*.692,-.139,0),Vector3(.132,.568,1.34),PLANK,.049)
				box(basket,Vector3(0,-.246,.611*k),Vector3(1.464,.152,.14),PLANK)
				box(basket,Vector3(k*.757,.051,0),Vector3(.068,.116,.474),color)
			var pet = Pet.new()
			basket.add_child(pet)
			pet.build(game,i)
			pet.position = Vector3(0,-.316,.007)
			pet.scale *= .814
			pets.append(pet)
			last_pose.append(0.)
			var icon := sign_at(basket,at(0,0,1.139),QUIET[i],color,.0058)
			ribbons.append(icon)
		elif j<10:
			box(basket,Vector3.DOWN*.324,Vector3(2.75,.512,1.78),PLANK,.161)
			box(basket,Vector3.DOWN*.077,Vector3(2.67,.259,1.682),color,.117)
			box(basket,Vector3(0,.169,-.653),Vector3(2.72,.791,.385),color,.151)
			for side in [-1,1]:
				orb(basket,Vector3(side*.999,.195,.124),Vector3(.682,.718,.991),OAT)
				blossom(basket,Vector3(side*1.124,.196,.576),color)
		else:
			box(basket,Vector3.DOWN*.326,Vector3(2.01,.281,1.22),PLANK,.086)
			for k in [-1,1]:
				post(basket,Vector3(.482*k,.01,.018),.446,.433,color)
				post(basket,Vector3(.482*k,.241,.018),.349,.051,SKY if k<0 else OAK)
				if k>0:
					for m in 8: orb(basket,Vector3(.48+sin(m*TAU/8.)*.194,.276,.019+cos(m*TAU/8.)*.194),Vector3.ONE*.164,OAK if m%2 else GOLD)
		game.batch_props(basket)
		var marker := "안전 바구니" if j<5 else label
		slot_tag(goal,marker,color,3.61,3.28)
		pad(loc,3.22,2.59,"b2cb8b",color)
	progress(0,COUNT+5)

func bush(where: Vector3):
	orb(land,where+Vector3.UP*.39,Vector3(1.81,1.19,1.27),"558c58")
	for j in 3: blossom(land,where+at(.462*(j-1),.541,.59+.39*sin(j)),SHADES[(j+1)%5],.099)

func can_carry(pn: int,j: int) -> bool:
	return super.can_carry(pn,j) and (j>=5 or trust[j]>=1.)

func approach(pn: int) -> int:
	if hand[pn]>=0 or vehicle(pn): return -1
	for j in 5:
		if state[j]!=FIXED and distance(here(pn),goods[j].position)<2.616 and absf(here(pn).y-goods[j].position.y)<2.1: return j
	return -1

func custom(pn: int,key: String) -> bool:
	if key not in ["grab","strap"]: return false
	var i := approach(pn)
	if i<0 or (trust[i]>=1. and key!="strap"): return false
	if nerves[i]<.91: touch[i] = 3.4
	pets[i].love(1.114)
	last_actor = pn
	return true

func reassure(i: int,dt: float):
	var count := 0
	var noisy := false
	var safe := false
	for p in 2:
		if distance(here(p),goods[i].position)>2.961: continue
		if game.seat[p]: continue
		var v: Vector3 = actor(p).velocity
		if flat(v).length()<1.87: count += 1
		if flat(v).length()>5.04 or game.punch[p]>.25: noisy = true
	for j in range(10,COUNT):
		if distance(goods[j].position,goods[i].position)<2.86: safe = true
	if noisy: nerves[i] = 1.65
	nerves[i] = maxf(0.,nerves[i]-dt)
	touch[i] = maxf(0.,touch[i]-dt)
	var pace := 0.
	if safe: pace += .59
	if count: pace += .155*count+(.335 if touch[i]>0. else 0.)
	if nerves[i]>.87 and not safe: pace = -.069
	trust[i] = clampf(trust[i]+pace*dt,0.,1.)
	if trust[i]>=1.: latch(last_actor)

func pen(j: int) -> int:
	var start := (j/5)*5
	for z in range(start,start+5):
		if allocated.has(z): continue
		var gap: Vector3 = goods[j].position-goals[z]
		if flat(gap).length()<1.814 and absf(gap.y-dims[j].y*.5)<.73: return z
	return -1

func step(dt: float):
	for i in 5:
		if trust[i]<1. and state[i]!=FIXED: reassure(i,dt)
	for j in COUNT:
		if state[j]!=LOOSE: continue
		var dest := pen(j)
		if not resting(j,dt,dest>=0,.237): continue
		if j<5: trust[j] = 1.
		allocated[j] = dest
		pin(j,FIXED,Transform3D(Basis.IDENTITY,goals[dest]+Vector3.UP*(dims[j].y*.5+.043)))
		latch(last_owner.get(j,last_actor))
	progress(count_fixed()+trust.count(1.),COUNT+5)

func tally(pn: int) -> String:
	var i := approach(pn)
	if i>=0 and trust[i]<1.: return QUIET[i]+"    ·    "+("놀랐어요" if nerves[i]>0. else "안심 %d%%"%roundi(trust[i]*100.))
	return "안심 %d / 5    ·    대피 %d / 5    ·    침구·먹이 %d / %d"%[trust.count(1.),state.slice(0,5).count(FIXED),state.slice(5).count(FIXED)-onsite.size(),10-onsite.size()]

func refresh():
	if pets.size()!=5: return
	var n := count_fixed()
	if previous!=n:
		previous = n
		for j in COUNT: tags[j].visible = not allocated.has(j)
	for j in 5:
		var pet = pets[j]
		var trusted: bool = trust[j]>=1.
		if is_instance_valid(pet):
			if last_pose[j]>time_here: last_pose[j] = 0.
			var dt := minf(.117,time_here-last_pose[j])
			last_pose[j] = time_here
			pet.pose(dt,time_here+j,0. if not trusted else .24,.23*sin(time_here*1.84+j))
			if not trusted: pet.head.rotation.x = .397+.099*sin(time_here*14.)
			pet.love(minf(1.18,touch[j]))
			ribbons[j].visible = not trusted
			if not trusted:
				var caption: String = QUIET[j]+"  ·  %d%%"%roundi(trust[j]*100.)
				if ribbons[j].text!=caption: ribbons[j].text = caption
	if completed==total and not homecoming:
		homecoming = true
		scatter(at(0,-40.,1.6),55)

func pack_extra(f: PackedFloat32Array):
	for j in 5:
		f.append(trust[j])
		f.append(roundi(nerves[j]*100.)+roundi(touch[j]*100.)*256)
	for row in 3:
		var bits := 0
		# Each basket may visit five bays in its own row. A 20-bit global
		# index could exceed the session limit when bay 15 was filled last.
		for i in 5:
			var bay := allocated[row*5+i]
			if bay>=0: bits |= (bay%5+1)<<(3*i)
		f.append(bits)

func restore_extra(f: PackedFloat32Array,k: int):
	for j in 5:
		trust[j] = 1. if state[j]==FIXED else clampf(f[k+2*j],0.,1.)
		var packed := int(f[k+2*j+1])
		nerves[j] = minf((packed&255)*.01,1.65)
		touch[j] = clampf((packed>>8)*.01,0.,3.4)
	for i in COUNT:
		var local := ((int(f[k+10+i/5])>>(3*(i%5)))&7)-1
		allocated[i] = i/5*5+local if local>=0 and local<5 and state[i]==FIXED else -1
	previous = -1
	progress(count_fixed()+trust.count(1.),COUNT+5)
