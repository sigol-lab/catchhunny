extends "res://tests/trade_assist.gd"
## Flood: the player who arrives late should still be able to grasp the
## high end of a foam rescue float. Approach the two ends in both orders.
const Load = preload("res://jobs/cargo.gd")
var joined := 0
var heights: Array[float] = []

func waterline():
	var size0 := Vector3(2.681,1.58,1.81)
	for turn in [0.,.7,1.586,-1.01]:
		for axis in [Vector3.RIGHT,Vector3.BACK]:
			for angle in [.08,-.26,.47,-.61]:
				var pose := Basis(Vector3.UP,turn)*Basis(axis,angle)
				var span := size0.dot(Vector3(pose.x.y,pose.y.y,pose.z.y).abs())
				for f in [0.,.03,.23,.62,.97,1.]:
					var lever := Load.pressure_offset(pose,size0,span,f)
					check(lever.is_finite() and lever.length()<size0.length()*.5,"pressure within hull")
					if f==0. or f==1.:
						check(lever.is_zero_approx(),"constant immersion")
					else:
						var local_axis: Vector3 = Basis(Vector3.UP,turn)*axis
						check(lever.cross(Vector3.UP).dot(local_axis)*angle<0.,"moment opposes tilt")
	check(Load.pressure_offset(Basis.IDENTITY,size0,size0.y,.32).is_zero_approx(),"level hull")

func together(j: int,p: int,wait: int):
	var q := 1-p
	var obj: RigidBody3D = s.goods[j]
	s.return_item(j)
	for n in 2:
		var side := -1 if n==0 else 1
		var where: Vector3 = s.grab_point(j,side)+Vector3.RIGHT*(side*.76)
		where.y = .06
		if n==q: where.z += 3.5
		here(n,where)
	switch(p)
	await run_for(10)
	click()
	await run_for(wait)
	var elevated: Vector3 = s.grab_point(j,-s.grip_side[p])
	var h: float = elevated.y-g.players[q].position.y
	heights.append(h)
	check(s.hand[p]==j and s.hand[q]==-1 and h<=2.5 and h>1.1,"solo lift "+str([j,p,h,s.hand]))
	if errors: return
	switch(q)
	if g.solo.assist: key(KEY_F4)
	# Both F2 and F4 remain optional. This check uses a late manual click.
	for i in 240:
		var handle: Vector3 = s.grab_point(j,-s.grip_side[p])
		var goal := handle+Vector3.RIGHT*(.755 if q else -.755)
		var move: Vector2 = s.flat(goal-g.players[q].position)
		if move.length()<.107: break
		await step(move if not q else Vector2.ZERO,move if q else Vector2.ZERO)
	await run_for(9)
	click()
	await run_for(48)
	print("Late grip ",j," first ",p," wait ",wait," high ",h," held ",s.hand," position ",obj.position)
	check(s.hand==[j,j] and s.grip_side[0]!=s.grip_side[1],"two different handles")
	if errors: return
	joined += 1
	click()
	switch(p)
	click()
	await run_for(16)
	check(s.hand==[-1,-1],"both released")
	s.return_item(j)

func start():
	waterline()
	await town(56)
	s = g.site
	if g.solo.assist: key(KEY_F4)
	for p in 2:
		for j in range(3,6):
			await together(j,p,[53,160,400][j-3])
			if errors: break
		if errors: break
	print("Late join ",joined," heights ",heights)
	check(joined==6 and g.book.data.rows.is_empty(),"isolated pairs")
	await end("waterline and six delayed approaches to tilted rescue boats")
