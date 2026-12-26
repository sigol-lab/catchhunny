extends RefCounted
## Both operators hold the spray button. Replay the guest's previous
## Q after its normal cooldown. Confirm one cycle from rinse to rinse.
var phase := 0
var changes := 0
var last := 2
var age := 0.
var old := ""
var duplicate := false
var visible_modes := 0
var since_start := 0.

func step(g,p: int,dt: float,send: Callable) -> bool:
	if phase==16:
		age += dt
		return age>1.25-.51*p
	if g.job!=g.Job.BIG_WASH: return false
	g.motion[p] = Vector2.ZERO
	since_start += dt
	age += dt
	var mode: int = g.nozzle[1]
	if mode!=last:
		if mode!=(last+1)%3 or changes>=3:
			print("FAIL wrong change ",[p,mode,last,changes])
			g.get_tree().quit(1)
			return false
		changes += 1
		last = mode
		age = 0.
		if p: duplicate = false
	if since_start>16:
		print("FAIL sprayer timeout ",[p,phase,last,changes,visible_modes,g.acting,g.jets[0].visible,g.jets[1].visible])
		g.get_tree().quit(1)
		return false
	if phase==0:
		g.acting[p] = true
		if age>.14 and g.acting[0] and g.acting[1] and g.jets[0].visible and g.jets[1].visible==(mode!=1):
			if mode==1 or g.jets[1].flow.get_shader_parameter("foam")==float(mode==0):
				visible_modes |= 1<<mode
		if p:
			if changes>0 and age>.32 and not duplicate:
				g.link.send("A",old.to_ascii_buffer())
				duplicate = true
			if age>1.34 and (visible_modes&(1<<mode)):
				if changes==3:
					phase = 1
					g.acting[p] = false
				else:
					old = g.intent("strap")
					send.call("strap")
					age = 0.
		elif changes==3 and age>.5 and not g.acting[1] and visible_modes==7:
			g.acting[p] = false
			phase = 1
	if phase==1 and not g.acting[0] and not g.acting[1] and not g.jets[0].visible and not g.jets[1].visible:
		if changes!=3 or visible_modes!=7 or not g.book.data.rows.is_empty():
			print("FAIL rinse sequence ",[p,last,changes,visible_modes])
			g.get_tree().quit(1)
			return false
		phase = 16
		age = 0.
	return false
