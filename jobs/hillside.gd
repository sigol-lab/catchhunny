extends Node3D
# The old mill and the new house have different slopes. There is no
# kinematic lift or waypoint. Both boots and loose furniture touch the wood.
const TOP := 6.34
const TOE := 2.64
const RUN := TOP-TOE
const HEIGHTS := [[1.42,0.78],[0.94,1.56]]
const OAK := ["d99a60","e4b880","daaa73","e4b176","f2c183"]
const BARK := "995b40"
const CREAM := "ffefc6"
const ACCENT := "457c79"
var ramps := []
var wheels := []
var pools: Node3D
var ripples := []

static func rise(left: bool, destination: bool) -> float:
	return HEIGHTS[int(destination)][0 if left else 1]

func surface(point: Vector3) -> float:
	var x := absf(point.x)
	if x<TOE:
		return 0.0
	for row in ramps:
		var at: Vector3 = row[0]
		if at.x*point.x<=0:
			continue
		if x>=TOP and absf(point.z-at.z)<4.99:
			return at.y
		if x<TOP and absf(point.z-row[1])<1.27:
			return (x-TOE)*at.y/RUN
	return 0.0

func add_wing(r, room: int, destination: bool) -> void:
	var g = r.g
	var left := room%2==0
	var side := -1 if left else 1
	var high := rise(left,destination)
	var at := Vector3(TOP*side,high,r.room_z(room,destination))
	var gate: Vector3 = r.gates.back()
	ramps.append([at,gate.z])
	var deck := Vector3(side*(TOP+4.83),high*0.5,at.z)
	var floor_shape: CollisionShape3D = g.solid(r.ground,deck,Vector3(9.66,high,10.0))
	floor_shape.set_meta("walkable",true)
	g.box(self,deck-Vector3.UP*0.035,Vector3(9.64,high,9.99),"916251",0.05)
	for k in 12:
		var z := at.z+(k-5.5)*0.82
		var inset := 0.043*cos(k*6.92)
		g.box(self,Vector3(side*(TOP+0.095+inset),high*0.44,z),Vector3(0.26,high*0.85,0.815),"be997e" if k%2 else "d7b597",0.076)
	g.box(self,Vector3(side*TOP,high-0.14,at.z),Vector3(0.27,0.21,9.98),BARK,0.04)
	for k in 5:
		var z := at.z+(k-2)*2.12
		if absf(z-gate.z)<1.59:
			continue
		var post := Vector3((TOP-0.12)*side,0,z)
		g.box(self,post+Vector3.UP*high*0.5,Vector3(0.25,high,0.31),BARK,0.05)
		for j in 5:
			var offset := post+Vector3(-side*(0.28+0.048*sin(j*4)),0,(j-2)*0.24)
			g.ball(self,offset+Vector3.UP*0.23,Vector3(0.67,0.48+sin(j*5)*0.12,0.61),"559f61" if j%2 else "89c354")
			g.ball(self,offset+Vector3.UP*(0.42+0.06*sin(j*5)),Vector3(0.26,0.23,0.27),"ffba65" if (room+j)%3==0 else "fff5d2")
	add_ramp(r,gate,side,high,room)

func add_ramp(r,gate: Vector3,side: int,high: float,index: int) -> void:
	var g = r.g
	var length := Vector2(RUN,high).length()
	var angle := atan2(high,RUN)*side
	var origin := Vector3((TOP+TOE)*0.5*side,high*0.5,gate.z)
	var frame := Transform3D(Basis(Vector3.BACK,angle),origin)
	var middle := frame*(Vector3.DOWN*0.11)
	var floor_shape: CollisionShape3D = g.solid(r.ground,middle,Vector3(length+0.014,0.22,2.5))
	floor_shape.rotation.z = angle
	floor_shape.set_meta("walkable",true)
	var ramp := Node3D.new()
	add_child(ramp)
	ramp.transform = frame
	g.box(ramp,Vector3(0,-0.122,0),Vector3(length,0.19,2.49),BARK,0.047)
	for k in 14:
		var along := length*(float(k)+0.5)/14.0-length*0.5
		g.box(ramp,Vector3(along,-0.023,0),Vector3(length/14.0-0.006,0.056,2.46),OAK[(k+index)%OAK.size()],0.016)
		for edge in [-1,1]:
			g.ball(ramp,Vector3(along,0.005,edge*0.965),Vector3(0.06,0.027,0.06),"83523b")
	for edge in [-1,1]:
		var rail := Vector3(0,0.07,edge*1.226)
		# The low kerb is solid. A tall balustrade would prevent tipping
		# a load over the side into a partner's hands.
		g.solid(r.ground,frame*rail,Vector3(length,0.22,0.125)).rotation.z = angle
		g.box(ramp,rail,Vector3(length,0.21,0.125),ACCENT,0.035)
		for i in range(1,5):
			var along := (float(i)/5-0.5)*RUN
			var height := high*(0.5+along*side/RUN)
			var pos := Vector3(origin.x+along,height*0.5,gate.z+edge*1.226)
			g.box(self,pos,Vector3(0.185,height+0.24,0.184),BARK,0.03)
			g.box(self,pos+Vector3.UP*(height*0.5+0.112),Vector3(0.206,0.121,0.21),CREAM,0.042)
	g.batch_props(ramp)
	# Solid infill at the steep end prevents getting stranded under a ramp.
	for n in 7:
		var span := RUN/7.0
		var y := high*n/7.0-0.07
		if y<0.03:
			continue
		var pos := Vector3(side*(TOE+span*(n+0.5)),y*0.5,gate.z)
		g.box(self,pos,Vector3(span+0.012,y,2.3),OAK[n%3],0.027)
		g.solid(r.ground,pos,Vector3(span+0.01,y,2.31)).set_meta("walkable",true)

func mill_house(g, origin: Vector3, side: int) -> void:
	var timber := "854730"
	var red := "db694b"
	var cabin: Node3D = g.group(self,origin+Vector3(3.48*side,0,0))
	g.box(cabin,Vector3(0,1.97,0),Vector3(3.59,3.92,4.86),"fde1a4",0.15)
	g.box(cabin,Vector3(0,0.31,0),Vector3(3.8,0.62,5.01),"a98564",0.077)
	for k in range(7):
		var width := 4.86-k*0.68
		g.box(cabin,Vector3(0,3.91+k*0.24,0),Vector3(3.64,0.32,width),OAK[k%5],0.046)
	for level in [0.68,3.64]:
		g.box(cabin,Vector3(0,level,0),Vector3(3.78,0.16,5.02),timber,0.06)
	for x in [-1.76,1.76]:
		for z in [-2.36,2.36]:
			g.box(cabin,Vector3(x,2.02,z),Vector3(0.23,3.83,0.24),timber,0.057)
	for k in [-1,1]:
		g.box(cabin,Vector3(0,4.54,k*1.39),Vector3(4.44,0.26,3.59),timber,0.09).rotation.x = k*0.62
		for tile in 12:
			g.box(cabin,Vector3(0.366*(tile-5.5),4.73,k*1.42),Vector3(0.401,0.26,3.57),red if tile%3 else "ef8257",0.108).rotation.x = k*0.62
		g.box(cabin,Vector3(0,2.14,2.46*k),Vector3(1.94,1.91,0.19),timber,0.134)
		g.box(cabin,Vector3(0,2.14,2.58*k),Vector3(1.71,1.63,0.12),"618a98",0.06)
		for a in [-1,1]:
			g.box(cabin,Vector3(a*1.21,2.15,2.53*k),Vector3(0.45,1.85,0.16),ACCENT,0.05)
			g.box(cabin,Vector3(a*0.42,2.16,2.64*k),Vector3(0.076,1.61,0.094),CREAM)
		g.box(cabin,Vector3(0,2.15,2.64*k),Vector3(1.71,0.071,0.091),CREAM)
		g.box(cabin,Vector3(0,1.05,2.61*k),Vector3(2.39,0.43,0.43),BARK,0.07)
		for j in 6:
			var stem := Vector3((j-2.5)*0.35,1.34,2.65*k)
			g.ball(cabin,stem,Vector3(0.47,0.34,0.49),"6f9f49")
			g.ball(cabin,stem+Vector3(0,0.17,k*0.08),Vector3(0.24,0.24,0.24),"ffe166" if j%2 else "ff8074")
	g.box(cabin,Vector3(0,5.79,0),Vector3(4.68,0.4,0.51),red,0.19)
	g.box(cabin,Vector3(side*0.91,5.56,-0.83),Vector3(0.69,1.94,0.64),BARK,0.072)
	g.box(cabin,Vector3(side*0.91,6.5,-0.83),Vector3(0.83,0.26,0.82),timber,0.067)
	for k in [-1,1]:
		g.box(cabin,Vector3(-side*1.83,2.03,k*1.15),Vector3(0.16,3.36,0.21),timber,0.074)
	g.box(cabin,Vector3(-side*2.63,2.24,0),Vector3(2.03,0.32,0.32),timber,0.121)
	g.batch_props(cabin)

func village(r) -> void:
	var g = r.g
	pools = Node3D.new()
	add_child(pools)
	for side in [-1,1]:
		var mill := Vector3(side*10.6,0,-12.65 if side<0 else -43.4)
		mill_house(g,mill,side)
		r.barrier(mill+Vector3.UP*0.25,Vector3(9.9,0.6,4.2),"88a668",false)
		g.box(self,mill+Vector3.UP*0.05,Vector3(10.16,0.24,4.89),"58bcb9",0.115)
		for k in range(-3,4):
			var near := mill+Vector3(-side*(4.94+sin(k*2.38)*0.06),0.24,k*0.655)
			g.ball(self,near,Vector3(0.69,0.59,0.83),"b7b394" if k%3 else "a39e8c")
			if k%2:
				g.ball(self,near+Vector3(-side*0.31,0.09,0),Vector3(0.52,0.6,0.61),"7eb745")
				g.ball(self,near+Vector3(-side*0.29,0.39,0),Vector3(0.22,0.24,0.21),"fff5cd")
		for j in 13:
			var centre := mill+Vector3((j-6)*0.73,0.187,cos(j*3.5)*1.59)
			var wave: Node3D = g.box(pools,centre,Vector3(0.64+cos(j*4)*0.22,0.06,0.103),"c0fdea",0.03)
			ripples.append([wave,centre.x,float(j)*3.0])
		for z in [-2.34,2.34]:
			for i in range(-5,6):
				g.ball(self,mill+Vector3(i*0.88,0.16,z+0.07*cos(i*11.8)),Vector3(1.0,0.61+0.21*sin(i*5.1),0.68),"a3a18e" if i%2==0 else "b3aca0")
		var centre := mill+Vector3.UP*2.24
		var wheel: Node3D = g.group(self,centre)
		wheels.append(wheel)
		for rim in [-1,1]:
			var pin := centre+Vector3(rim*0.89,0,0)
			for k in [-1,1]:
				g.box(self,pin+Vector3(0,-1.01,k*0.45),Vector3(0.26,2.67,0.32),BARK,0.043).rotation.x = -k*0.37
			g.ball(self,pin,Vector3(0.67,0.74,0.74),CREAM)
			g.ball(self,pin+Vector3(rim*0.17,0,0),Vector3(0.48,0.54,0.54),ACCENT)
			for j in 16:
				var a := j*TAU/16
				var out := Vector3(0,cos(a),sin(a))
				g.box(wheel,out*1.72+Vector3.RIGHT*rim*0.55,Vector3(0.16,0.26,0.79),BARK,0.036).rotation.x = a
				if j%2==0:
					g.box(wheel,out*0.83+Vector3.RIGHT*rim*0.55,Vector3(0.16,1.77,0.15),OAK[0],0.033).rotation.x = a
				if rim>0:
					g.box(wheel,out*1.85,Vector3(1.23,0.35,0.13),OAK[2],0.047).rotation.x = a
		g.batch_props(wheel)
	g.batch_props(self)

func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	for wheel in wheels:
		wheel.rotate_x(dt*0.34)
	for row in ripples:
		row[2] += dt*1.5
		row[0].position.x = row[1]+sin(row[2])*0.29
