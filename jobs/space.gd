extends RefCounted
## Two work sites can have different local origins in one World3D.
## Simulation positions, cargo and snapshots stay local. Godot queries use
## world coordinates. A site's parent is translated and never rotated.
static func point(site: Node3D,part: Node3D,offset:=Vector3.ZERO) -> Vector3:
	return part.to_global(offset)-site.global_position

static func local(site: Node3D,part: Node3D,pos: Vector3) -> Vector3:
	return part.to_local(pos+site.global_position)

static func pose(site: Node3D,part: Node3D) -> Transform3D:
	return part.global_transform.translated(-site.global_position)

static func ray(site: Node3D,a: Vector3,b: Vector3,mask: int) -> PhysicsRayQueryParameters3D:
	return PhysicsRayQueryParameters3D.create(a+site.global_position,b+site.global_position,mask)
