extends Control
## A local camera, never a pause command. The partner keeps working.
var g
var active := false
var held := false
var aim_both := true
var grid := true
var turn := .0
var start_turn := .0
var tilt := .0
var zoom := 6.
var height := 1.
var last_fov := 53.
var last_ui := false
var rig: CanvasLayer
var message := ""
var until := 0
var waiting := false
var mark := 0
# Only transient directions, never real street signs, are put on layer 19.
const GUIDES := 1<<18
var old_mask := 0

static func guide(item: VisualInstance3D):
	item.layers = GUIDES
	if item is GeometryInstance3D: item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func setup(game):
	g = game
	rig = CanvasLayer.new()
	rig.layer = 43
	rig.name = "Viewfinder"
	g.add_child(rig)
	rig.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()

func open():
	if active or not g.hand_available() or g.album.busy: return
	var unit = g.current(g.my)
	if unit.seat[g.my] and unit.mounted_driver(g.my):
		var body = unit.mounted_body(g.my)
		var speed: float = unit.speed if body==unit.truck else body.speed
		if absf(speed)>.92:
			g.album.announce("차를 멈춘 뒤 촬영 모드를 열 수 있어요")
			return
	active = true
	mark += 1
	last_ui = g.ui.visible
	last_fov = g.cam.fov
	old_mask = g.cam.cull_mask
	g.cam.cull_mask = old_mask & ~GUIDES
	g.cam.release_cursor()
	g.cam.outline.hide()
	g.ui.hide()
	g.mouse_hand = false
	g.key_hand = false
	g.motion[g.my] = Vector2.ZERO
	aim_both = true
	height = 1.01
	zoom = 5.76
	turn = atan2(g.cam.global_basis.z.x,g.cam.global_basis.z.z)
	start_turn = turn
	tilt = .186
	until = 0
	waiting = false
	show()
	queue_redraw()

func close():
	if not active: return
	active = false
	held = false
	mark += 1
	waiting = false
	hide()
	g.cam.fov = last_fov
	g.cam.cull_mask = old_mask
	g.cam.fresh = true
	g.ui.visible = last_ui

func take():
	if waiting or g.album.busy: return
	var stamp := mark
	waiting = true
	hide()
	await g.album.capture("우리 둘의 하루")
	if stamp!=mark or not active: return
	waiting = false
	until = Time.get_ticks_msec()+2400
	message = g.album.notice.text
	show()
	queue_redraw()

func input(event: InputEvent):
	if event is InputEventKey and event.pressed and not event.echo:
		var key: int = g.binds.code(event)
		if key==KEY_ESCAPE:
			close()
			return
		if waiting: return
		if g.binds.action(event)=="photo":
			if event.shift_pressed: close()
			else: take()
		elif key==KEY_TAB: grid = not grid
		elif key==KEY_F: aim_both = not aim_both
		elif key==KEY_C: g.album.cards.next_sticker()
		elif key==KEY_V: turn = wrapf(turn+PI,-PI,PI)
		elif key==KEY_R:
			turn = start_turn
			height = 1.01
			tilt = .186
			zoom = 5.76
		queue_redraw()
	elif event is InputEventMouseButton:
		if event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]: held = event.pressed
		elif event.pressed:
			if event.button_index==MOUSE_BUTTON_WHEEL_UP: zoom = maxf(1.72,zoom-.37)
			if event.button_index==MOUSE_BUTTON_WHEEL_DOWN: zoom = minf(12.8,zoom+.37)
	elif held and event is InputEventMouseMotion:
		turn -= event.relative.x*.007
		tilt = clampf(tilt+event.relative.y*.004,-.47,1.28)

func follow(unit,dt: float):
	if not active: return
	if not g.online or not g.hud.visible or g.waiting_ui.visible:
		close()
		return
	if until and Time.get_ticks_msec()>until:
		until = 0
		queue_redraw()
	var y := float(Input.is_physical_key_pressed(KEY_E))-float(Input.is_physical_key_pressed(KEY_Q))
	height = clampf(height+y*dt*1.67,.42,3.76)
	var focus: Vector3 = unit.players[g.my].global_position
	var partner = g.current(1-g.my)
	var pal: Vector3 = partner.players[1-g.my].global_position
	if aim_both and partner.players[1-g.my].is_visible_in_tree() and focus.distance_squared_to(pal)<100.:
		focus = focus.lerp(pal,.5)
	focus.y += height
	var arm := Vector3(sin(turn)*cos(tilt),sin(tilt),cos(turn)*cos(tilt))
	var dest := focus+arm*zoom
	dest.y = maxf(dest.y,unit.floor_at(unit.to_local(dest))+unit.global_position.y+.19)
	var ray := PhysicsRayQueryParameters3D.create(focus,dest,1)
	var hit: Dictionary = g.cam.get_world_3d().direct_space_state.intersect_ray(ray)
	if hit: dest = focus+arm*maxf(.33,focus.distance_to(hit.position)-.16)
	g.cam.global_position = dest
	g.cam.look_at(focus)
	g.cam.fov = 45.
	preload("res://village/collection.gd").sightline(dest,focus)

func _draw():
	if not active: return
	var ink := Color(1.,1.,.95,.71)
	var box := Rect2(32.,28.,size.x-64.,size.y-94.)
	if grid:
		for k in [1.,2.]:
			var fraction: float = k/3.
			var x := box.position.x+box.size.x*fraction
			var y := box.position.y+box.size.y*fraction
			draw_line(Vector2(x,box.position.y),Vector2(x,box.end.y),Color(1,1,1,.272),1.,true)
			draw_line(Vector2(box.position.x,y),Vector2(box.end.x,y),Color(1,1,1,.272),1.,true)
	for p in [box.position,Vector2(box.position.x,box.end.y),Vector2(box.end.x,box.position.y),box.end]:
		var axis: Vector2 = (box.get_center()-p).sign()
		draw_line(p,p+Vector2(axis.x*36.,0),ink,3.,true)
		draw_line(p,p+Vector2(0,axis.y*32.),ink,3.,true)
	var label := "드래그  회전    휠  거리    Q E  높이    V  반대편    F  %s    C  %s    R  초기화    Tab  격자    %s  촬영    Esc  닫기"%["두 사람" if aim_both else "나",g.album.cards.sticker_name(),g.binds.label("photo")]
	if until: label = message
	var w := minf(size.x-32.,g.font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+56.)
	var card := StyleBoxFlat.new()
	card.bg_color = Color(.12,.135,.153,.83)
	card.set_corner_radius_all(17)
	draw_style_box(card,Rect2((size.x-w)*.5,size.y-54,w,38))
	draw_string(g.font,Vector2((size.x-w)*.5+8.,size.y-29.),label,HORIZONTAL_ALIGNMENT_CENTER,w-16,16,Color("fff3cf"))
