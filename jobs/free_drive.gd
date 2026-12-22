extends "res://jobs/field.gd"
## Free driving in the village and the test lot uses the same crane and winch.
func vehicle_action(r: Rig,_pn: int,key: String) -> bool:
	if r.snare<0 or r.kind not in [Rig.TOW,Rig.CRANE]:
		return false
	# Holding the mouse again is a height / winch control, never a drop.
	if key=="grab":
		return true
	if key=="punch" and r.operating:
		var j := r.snare
		if r.kind==Rig.TOW:
			if state[j]==CARGO:
				mount_item(r,j,0,true)
				r.reach = 0.14
			elif r.reach>=2.22:
				spill(r)
			return true
		spill(r)
		return true
	return key=="strap" and r.kind==Rig.TOW and state[r.snare]==HOOK and r.reach>0.59

func vehicle_tick(r: Rig,_dt: float):
	if r.snare<0:
		return
	var j := r.snare
	if r.kind==Rig.CRANE:
		# The steel block must stay above the floor as the hook descends.
		r.height = maxf(r.height,dims[j].y+0.29)
		r.bucket.position.y = r.height
	elif r.kind==Rig.TOW:
		if state[j]==HOOK:
			if not r.operating:
				if r.reach<0.6:
					mount_item(r,j,0)
				else:
					spill(r)
					return
			else:
				var floor_h: float = dims[j].y*0.5+0.033
				var angle := r.tilt*smoothstep(0.5,2.75,r.reach)
				var z := 1.10+minf(r.reach,3.3)*0.97+maxf(0,r.reach-3.3)
				var h := floor_h+0.8*(1.0-smoothstep(1.49,4.34,z))
				goods[j].transform = r.transform.translated_local(at(sin(angle)*r.reach,z,h))
		r.tow_pos = goods[j].position-r.basis.z*dims[j].z*0.415

func keys(pn: int) -> String:
	var r := vehicle(pn)
	if r and r.operating:
		if r.kind==Rig.CRANE:
			return "A·D 회전    W·S 길이    좌클릭+W·S 높이    "+("좌클릭 걸기    G 자석" if r.snare<0 else "G 놓기")+"    Q 주행    E 하차"
		if r.kind==Rig.TOW:
			if r.snare<0:
				return "W·S 길이    A·D 방향    좌클릭 고리    G 풀기    Q 주행    E 하차"
			if state[r.snare]==CARGO:
				return "G 데크 풀기    Q 주행    E 하차"
			return "좌클릭 꾹 감기    S 늘리기    G 해제    Q 데크 고정    E 하차"
	return super.keys(pn)
