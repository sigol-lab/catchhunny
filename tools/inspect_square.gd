extends "res://tests/road.gd"
## Development only. Estimate separate groups at the same frozen instant.
## No camera or simulation advances between the measures.
const R = preload("res://village/resident.gd")
var residents := []
var small_parts := []
var trucks := []
var details := []
var all := []
var prev := PackedInt64Array()
func gather(n: Node):
	if n is R: residents.append(n)
	if n is GeometryInstance3D and n.is_visible_in_tree():
		all.append(n)
		if n is MeshInstance3D and n.mesh:
			var b: Vector3 = n.get_aabb().size*n.global_basis.get_scale().abs()
			if b.length_squared()<.34 and n.global_position.distance_squared_to(g.cam.position)>380.: small_parts.append(n)
			if b.length_squared()<.18: details.append(n)
	for child in n.get_children(): gather(child)
func sample(name: String,items: Array,shadows:=false):
	var changed := []
	for node in items:
		if shadows:
			if node.cast_shadow==1: node.cast_shadow = 0; changed.append(node)
		elif node.visible: node.hide(); changed.append(node)
	for j in 4: await RenderingServer.frame_post_draw
	var measures := PackedInt64Array([Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	if prev.size()==0: prev = measures
	print(name," ",items.size()," ",measures," savings ",prev[0]-measures[0]," ",prev[1]-measures[1])
	for node in changed:
		if shadows: node.cast_shadow = 1
		else: node.show()
func start():
	await town()
	place(0,Vector2(-.96,5.8))
	place(1,Vector2(.96,5.8))
	await frames(117)
	for car in g.site.rigs: trucks.append(car)
	gather(g)
	await sample("all",[])
	await sample("residents",residents)
	await sample("small",small_parts)
	await sample("details",details)
	await sample("vehicles",trucks)
	await sample("crew",[g.players[0],g.players[1]])
	await sample("shadows",all,true)
	await sample("tiniest shadows",details,true)
	await sample("town",[g.site.scenery])
	await sample("land",[g.site.land])
	await sample("avenue",[g.site.avenue])
	await end("frozen draw contributions")
