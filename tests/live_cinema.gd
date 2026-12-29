extends RefCounted
var id := -1
var filled := false

func step(g,_dt: float) -> bool:
	var c = g.life.cinema
	var p: int = g.my
	if g.marker>39.: g.fail("projector "+str([c.pack(),c.sheet(),c.selected,c.mail.head,c.mail.incoming.size()]))
	match g.step_id:
		0:
			if not p:
				g.set_actor(0,c.entry()+Vector2(1.35,0))
				g.set_actor(1,c.at(c.SetArt.HANDLE)+Vector2(-1.05,0))
			g.step_id = 1
		1:
			if not c.watching(p) or not c.art: return false
			id = c.generation
			c.request(("cloth" if p else "focus")+"/%d/0"%id)
			c.request(("cloth" if p else "focus")+"/%d/0"%id)
			g.step_id = 2
		2:
			if (c.sheet().cloth if p else c.sheet().focus)!=1: return false
			c.request(("cloth" if p else "focus")+"/%d/1"%id)
			g.step_id = 3
		3:
			if not c.restored(): return false
			var slide := Image.create(640,360,false,Image.FORMAT_RGB8)
			slide.fill(Color("ff2816") if p else Color("1256f2"))
			if not c.submit(slide): g.fail("opt-in")
			g.step_id = 4
		4:
			if c.approved!=3 or c.selected!=3: return false
			var img = c.images[1-p]
			if not img or img.get_width()!=320: g.fail("no remote projection")
			if p: c.request("caption/%d/"%id+c.encoding("첫 상영"))
			g.step_id = 5
		5:
			if c.captions[1]!="첫 상영": return false
			if not p:
				c.request("first/%d/0"%id)
				c.request("show/"+str(id))
			g.step_id = 6
		6:
			if c.mode!=1 or c.art.displayed!=1: return false
			if c.art.captions[0].text!="첫 상영": g.fail("caption")
			if p:
				c.request("clear/"+str(id))
				c.request("show/"+str(id))
			g.step_id = 7
		7:
			if c.generation<=id: return false
			if c.mode or c.images!=[null,null] or c.approved or c.mail.total!=8*c.Courier.SIZE: g.fail("leaked frame")
			print("Receipt 45 role ",p," private bytes ",c.mail.total," stopped, images cleared")
			return true
	return false
