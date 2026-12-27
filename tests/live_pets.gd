extends RefCounted
const PET := 16
const DIVE := Vector2(-11.,32.)
const LOOP := Vector2(-11.,38.)
const DONE := Vector2(-11.,43.)
var by := Vector2.ZERO

func step(g,_dt: float) -> bool:
	var f = g.life.companions
	var s = g.street()
	var pets = s.pets
	if g.marker>29.:
		print("family ",f.pack()," ",f.rows()," ",pets.carried," ",f.here(1)," ",pets.animals[PET].pos)
		g.fail("duck family")
		return false
	if g.my==0:
		match g.step_id:
			0:
				if g.marker<.83: return false
				for z in range(17,133):
					var clear := true
					for j in range(-3,64):
						if not pets.clear_at(s,Vector2(-11.,z+j*.2)):
							clear = false
							break
					if clear:
						by = Vector2(-11,z)
						break
				if by==Vector2.ZERO: g.fail("park unavailable")
				g.set_actor(1,by)
				g.set_actor(0,by+Vector2.RIGHT*4.9)
				var a: Dictionary = pets.animals[PET]
				a.pos = by+Vector2.DOWN*1.22
				a.pace = 0.
				a.dir = Vector2.ZERO
				a.left = 8.
				s.contacts.users[s.traffic.N+PET].retire()
				g.mark(DIVE)
				g.step_id = 1
			1:
				if f.rev()<1: return false
				if f.rev()!=1 or f.owners!=[-1,PET] or pets.carried[1]!=PET: g.fail("duplicate adoption")
				g.life.ask("pets/call/16/1")
				if f.owners!=[-1,PET]: g.fail("stole leash")
				g.step_id = 2
			2:
				if f.rev()<2 or pets.carried[1]!=-1: return false
				if f.rev()!=2 or f.rows()[4][1]!="오동이" or f.rows()[4][2]!=0: g.fail("stale wear")
				g.players[1].rotation.y = 0.
				g.mark(LOOP)
				g.step_id = 3
			3:
				if f.returned[1]!=1 or g.life.cursor[1]!=DONE: return false
				if f.owners!=[-1,PET]: g.fail("fetch lost lead")
				g.mark(DONE)
				g.step_id = 4
			4:
				if f.owners[1]<0: return true
	else:
		match g.step_id:
			0:
				if g.life.cursor[0]!=DIVE or f.near_pet(1)!=PET: return false
				g.request("liftpet")
				g.life.ask("pets/adopt/16/0")
				g.life.ask("pets/adopt/16/0")
				g.step_id = 1
			1:
				if f.rev()!=1 or pets.carried[1]!=PET or f.owners[1]!=PET: return false
				g.life.ask("pets/name/16/1/"+"오동이".to_utf8_buffer().hex_encode())
				g.life.ask("pets/wear/16/1")
				g.request("liftpet")
				g.step_id = 2
			2:
				if f.rev()!=2 or g.life.cursor[0]!=LOOP or pets.carried[1]!=-1: return false
				if f.rows()[4][1]!="오동이" or f.rows()[4][2]!=0: g.fail("name lost")
				g.life.ask("pets/leash/16/2")
				g.step_id = 3
			3:
				if not f.leash[1]: return false
				g.life.ask("pets/throw/16/2")
				g.life.ask("pets/throw/16/2")
				g.step_id = 4
			4:
				if f.returned[1]!=1: return false
				if f.leash[1]: g.fail("leash not detached on throw")
				g.mark(DONE)
				g.step_id = 5
			5:
				if g.life.cursor[0]!=DONE: return false
				g.life.ask("pets/rest/16/2")
				g.step_id = 6
			6:
				if f.owners[1]<0: return true
	return false
