extends StaticBody3D
## One moving coordinate system, used by both the river and railway.
## Layer 2 already participates in Footing's rotating contact solver. No
## built-in platform velocity and no teleport velocity after a rejoin.
const Shape = preload("res://valley/shape.gd")
var span := Vector2.ONE
var deck: CollisionShape3D
var pace := Vector3.ZERO
var acceleration := Vector3.ZERO
var prior := Transform3D.IDENTITY

func install(parent: Node3D,start: Transform3D,extent: Vector2,thick:=.23):
	span = extent
	collision_layer = 2
	collision_mask = 0
	transform = start
	prior = start
	parent.add_child(self)
	deck = Shape.shape(self,Vector3.DOWN*thick*.5,Vector3(span.x,thick,span.y))

func contains(at: Vector3,extra:=.0,ceiling:=1.7) -> bool:
	var p := to_local(at)
	return absf(p.x)<span.x*.5+extra and absf(p.z)<span.y*.5+extra and p.y>-.19 and p.y<ceiling

# Only for the camera during drawing. Collisions and seat placement always
# use the unmodified physics transform, including when rejoining a room.
func presented_pose() -> Transform3D:
	if is_physics_interpolated_and_enabled(): return get_global_transform_interpolated()
	return global_transform

func jump(to: Transform3D):
	pace = Vector3.ZERO
	acceleration = Vector3.ZERO
	transform = to
	prior = to
	reset_physics_interpolation()

func shift(to: Transform3D,dt: float):
	if dt<=0. or transform.origin.distance_squared_to(to.origin)>1.96:
		jump(to)
		return
	var rate := (to.origin-transform.origin)/dt
	acceleration = ((rate-pace)/dt).limit_length(19.8)
	pace = rate
	prior = transform
	transform = to

func slide_cargo(b: RigidBody3D,dt: float,drag:=.92):
	if b.freeze or not b.is_inside_tree() or dt<=0.: return
	var offset := prior.affine_inverse()*b.position
	if absf(offset.x)>span.x*.5 or absf(offset.z)>span.y*.5 or offset.y<-.18 or offset.y>1.75: return
	var step := (transform*offset)-b.position
	var relative := b.linear_velocity
	var horizontal := relative.slide(basis.y)
	var shove := -acceleration.slide(basis.y)*dt*(1.-drag*.69)
	var next := horizontal.move_toward(Vector3.ZERO,drag*dt*1.6)+shove
	if step.length_squared()>.00000001:
		b.position += step
		b.sleeping = false
	if next.distance_squared_to(horizontal)>.0000001: b.linear_velocity += next-horizontal

func crew(g,p: int) -> bool:
	var u = g.current(p)
	return u.on_road(p) and not u.seat[p] and (u.footing[p].on(self) or contains(u.players[p].global_position,.02,.34))
