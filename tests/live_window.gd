extends RefCounted
## After reconnecting, the guest removes the new courtyard window, replaces
## it and tries to replace it again after the host has broken the glass.
const D = preload("res://village/directory.gd")
const Gear = preload("res://village/gear_target.gd")
const Art = preload("res://village/gear_art.gd")
var clock := .0
var prior := ""
var pane_id := -1

func stage(g,p: int,v: Vector3):
	g.players[p].position = v+Vector3.UP*.09
	g.players[p].velocity = Vector3.ZERO
	g.players[p].reset_physics_interpolation()

func step(g,dt: float) -> bool:
	clock += dt
	var h = g.life.heirloom
	var kit = g.life.rigging
	var r = g.route
	if g.marker>36.:
		g.fail("courtyard "+str([g.job,g.step_id,g.street_plot,h.sheet(),g.current(1).job,pane_id,g.life.cursor,r.shattered if r else 0,g.joinery.panes]))
	match g.step_id:
		0:
			if g.my==0:
				g.set_actor(0,g.street().flat(g.street().residents[D.resident(3)].position)+Vector2(0.,1.52))
			g.step_id = 1
		1:
			if not g.my and clock>.22 and g.street().ticket<0:
				h.request("change/3/"+str(h.rev()))
				if g.street().ticket!=3: g.fail("no order")
				for p in 2: g.set_actor(p,g.street().flat(g.street().check_in())+Vector2(-.86+1.72*p,-.55))
			if g.job!=3 or not g.street_plot or not r or not r.courtyard_open: return false
			pane_id = r.courtyard_index
			if pane_id!=5 or not r.panel_active(pane_id): g.fail("no glass")
			if g.my==0:
				var center: Vector3 = r.panels[pane_id].position
				stage(g,1,center+Vector3(1.19,0.,0.))
				stage(g,0,center+Vector3(-1.24,0.,0.))
			g.step_id = 2
		2:
			if g.my:
				if Gear.scope(g,1)!=4: return false
				var pane: StaticBody3D = r.panels[pane_id]
				if pane.global_position.distance_to(g.players[1].global_position)>1.49: return false
				if not pane.visible or not pane.collision_layer: g.fail("premature removal")
				kit.choose(Art.SPANNER)
				g.players[1].rotation.y = -PI*.5
				if kit.select_target(1,Art.SPANNER,4)!=Gear.PANE+pane_id: return false
				prior = kit.local_action(1,"grab")
				g.life.ask("tools/"+prior)
				g.life.ask("tools/"+prior)
			g.step_id = 3
		3:
			if r.removed!=(1<<pane_id): return false
			if r.shattered or r.panels[pane_id].collision_layer or r.panels[pane_id].visible: g.fail("detached glass still present")
			if g.my:
				prior = kit.local_action(1,"grab")
				g.life.ask("tools/"+prior)
				g.life.ask("tools/"+prior)
			g.step_id = 4
		4:
			if r.removed or not r.panels[pane_id].visible: return false
			if not r.panels[pane_id].collision_layer: g.fail("no reinstalled collider")
			if g.my: g.life.ask("pin/route/188/216")
			g.step_id = 5
		5:
			if not g.my:
				if g.life.cursor[1]!=Vector2(47,54): return false
				g.decide(0,"punch")
			g.step_id = 6
		6:
			if r.shattered!=1<<pane_id: return false
			if g.my:
				g.life.ask("tools/"+prior)
				g.life.ask("pin/route/192/216")
			clock = .0
			g.step_id = 7
		7:
			if not g.my and g.life.cursor[1]!=Vector2(48,54): return false
			if clock<.55: return false
			if g.work_done or g.book.data.cash!=130 or g.moving_count()!=12 or r.removed or r.shattered!=1<<pane_id or r.panels[pane_id].collision_layer:
				g.fail("stale glass after replacement")
			print("Receipt 50window role ",g.my," opening ",pane_id," broken ",r.shattered," removed ",r.removed," unchanged 12 parcels")
			return true
	return false
