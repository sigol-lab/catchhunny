extends "res://tests/showcase.gd"

var peer = preload("res://village/critters.gd").new()
var starts := []
var peak := 0.0
var drift := 0.0

func start():
	super.start()
	g.started = true
	scene(41)
	place(0,5.8)
	for a in g.site.pets.animals:
		starts.append(a.pos)
		peer.animals.append({})
	peer.receive(PackedByteArray([1]))
	check(not peer.ready,"ignore incomplete packet")

func step():
	if out:
		return
	var pets = g.site.pets
	var dt := 1.0/60
	g.motion[0] = Vector2(0,0.7) if frame<65 else Vector2.ZERO
	if frame==23:
		g.act(0,"jump")
	g.tick(dt)
	g.animate(dt)
	var rig = g.dolls[0].rig
	peak = maxf(peak,rig.flex.y)
	drift = maxf(drift,absf(rig.local[0].origin.x))
	if frame%6==0:
		peer.receive(pets.packet())
		for i in starts.size():
			var a: Dictionary = pets.animals[i]
			check(peer.animals[i].pos.distance_to(a.pos)<0.008,"map packet")
			check(pets.clear_at(g.site,a.pos),"clear path")
			check(a.node.species==(i%3 if i<15 else i-12),"species")
	frame += 1
	if frame==360:
		out = true
		print("Animal AI advances ",pets.ticks_done," saved ",pets.ticks_saved)
		check(pets.ticks_saved>720 and pets.ticks_done+pets.ticks_saved>=360*17,"two player activity budget")
		check(peak>0.045 and drift>0.015,"landing and weight shift")
		check(rig.flex.length()<0.01,"spring settled")
		for i in starts.size():
			check(starts[i].distance_to(pets.animals[i].pos)>0.2,"roaming %s"%i)
		g.sound.stop_all()
		if not errors:
			print("PASS landing, hip shift, settling and 17 roaming animals with position sync")
		quit(mini(errors,1))
