extends RefCounted
## Pooled geometry only. Flight follows gravity and the local road height.
## Fragments never become grab candidates or networked rigid bodies.
static var shapes := {}
static var lens: StandardMaterial3D
var last_glass := -1
var last_tip := Vector3.INF
var pieces := []
var timer := 0.
var stone_count := 0
var air := preload("res://village/motes.gd").new()

static func splinter(parent: Node3D,at: Vector3,seed: int,large:=false) -> MeshInstance3D:
	var id := posmod(seed*17,7)+int(large)*7
	if not shapes.has(id):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var size := (.052+float(id%7)*.021)*(1.59 if large else 1.)
		var a := Vector3(-.64,-.45,0)*size
		var b := Vector3(.21+.12*float(id%4),-.36,0)*size
		var c := Vector3(sin(id*1.31)*.67,.84,0)*size
		var top := Vector3.BACK*.012
		for v in [a,b,c,a+top,c+top,b+top,a,a+top,b,b,a+top,b+top,b,b+top,c,c,b+top,c+top,c,c+top,a,a,c+top,a+top]:
			st.add_vertex(v)
		st.generate_normals()
		if not lens:
			lens = StandardMaterial3D.new()
			lens.albedo_color = Color(.568,.875,.954,.798)
			lens.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			lens.cull_mode = BaseMaterial3D.CULL_DISABLED
			lens.metallic = .39
			lens.roughness = .16
		st.set_material(lens)
		shapes[id] = st.commit()
	var shard := MeshInstance3D.new()
	shard.mesh = shapes[id]
	parent.add_child(shard)
	shard.position = at
	shard.rotation = Vector3(.13*seed,.91*seed,.33*seed)
	shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return shard

func glass(r,level: int):
	if last_glass==r.broken: return
	var delta: int = r.broken&~last_glass if last_glass>=0 else 0
	last_glass = r.broken
	if not delta: return
	for i in mini(r.glass.size(),4):
		if not (delta&(1<<i)): continue
		var window: MeshInstance3D = r.glass[i]
		var at: Vector3 = r.site.to_local(window.to_global(window.get_aabb().get_center()))
		for n in [5,10,15][level]:
			if pieces.size()>=42: break
			var path := Vector3(sin(n*2.37)*1.976,1.+cos(n*1.97),sin(n*1.07)*2.3)
			var shape := splinter(r,Vector3.ZERO,n+i)
			shape.top_level = true
			shape.global_position = r.site.to_global(at+path*.131)
			pieces.append([shape,path-r.basis.z*r.speed*.22,.92])

func sand(r,level: int,dt: float):
	var tip: Vector3 = r.tool.tip_position()
	var prev := last_tip
	last_tip = tip
	timer = maxf(.0,timer-dt)
	if not prev.is_finite() or (r.pilot<0 and not r.operating): return
	var swing := tip-prev
	var height: float = r.site.game.floor_at(tip)
	if tip.y>height+.42 or swing.length_squared()>1.8 or swing.length()<dt*.159: return
	var pos: Vector3 = r.site.to_global(Vector3(tip.x,maxf(tip.y,height+.078),tip.z))
	var drive := swing.normalized()
	air.emit(r,"Soil",pos,Color(.76,.599,.39,.464),7+level*5,.637,Vector2(.513,.476),Vector3(.221,.041,.12),Vector3.UP*.83+drive*.518,-Vector3.UP*.34)
	if timer>.0 or pieces.size()>=12: return
	timer = .14
	for k in level+1:
		stone_count += 1
		var angle := float(stone_count)*2.407
		var chip: MeshInstance3D = r.site.game.ball(r,Vector3.ZERO,Vector3.ONE,"80604b" if k else "bd9163",8)
		chip.top_level = true
		chip.global_position = pos
		chip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var size := (.023+.041*absf(cos(angle)))*Vector3(1.4,1.,1.57)
		var vel := drive*.91+Vector3(sin(angle),1.63+.77*sin(5.*angle),cos(angle))
		pieces.append([chip,vel,.65,size])

func update(r,dt: float):
	if not r.is_visible_in_tree() or not r.site or not r.site.game: return
	var g = r.site.game
	var close: bool = g.players.size()==2 and g.players[g.my].global_position.distance_squared_to(r.global_position)<1296.
	var level: int = g.life.preferences.effects() if "life" in g else 1
	if close:
		glass(r,level)
		if r.kind in [r.DIGGER,r.LOADER] and r.tool and r.bucket: sand(r,level,dt)
	else:
		last_glass = r.broken
		last_tip = Vector3.INF
	air.finish()
	for i in range(pieces.size()-1,-1,-1):
		var row: Array = pieces[i]
		row[2] -= dt
		var piece: Node3D = row[0]
		if row[2]<=0. or not close:
			piece.queue_free()
			pieces.remove_at(i)
			continue
		row[1].y -= dt*9.81
		var at: Vector3 = piece.global_position+row[1]*dt
		var floor_y: float = g.floor_at(g.to_local(at))+g.global_position.y+.043
		if at.y<floor_y:
			at.y = floor_y
			row[1] *= Vector3(.79,-.34,.79)
		piece.global_position = at
		piece.rotation += Vector3(7.,12.,4.)*dt
		piece.scale = (row[3] if row.size()>3 else Vector3.ONE)*clampf(row[2]*4.7,.01,1.)
