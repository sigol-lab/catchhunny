extends RefCounted
## Guest display in the reference frame of the current support. Rigid bodies,
## queries, grabs, mission outcomes and saves use the latest host transform.
const Space = preload("res://jobs/space.gd")
const Track = preload("res://net/motion_track.gd")
const CUTOFF_SQ := 2.25
const MAX_ERROR := .42
const HELD_ERROR := .19

class Trace:
	var track := Track.new()
	var drawn := Transform3D.IDENTITY
	var local := false

var moving := {}
var roots: Array[Node3D] = []
var last := PackedFloat32Array()

func add(s,body: RigidBody3D) -> Node3D:
	if not s.game.guest_view: return body
	# The model inside this node may be independently animated or crushed.
	var root: Node3D = s.group(Vector3.ZERO,body)
	roots.append(root)
	return root

func stop(j: int):
	if moving.erase(j): roots[j].transform = Transform3D.IDENTITY

func reset():
	for j in moving: roots[j].transform = Transform3D.IDENTITY
	moving.clear()
	last.clear()

func unchanged(s,f: PackedFloat32Array,k: int,snap: bool) -> bool:
	if snap: reset()
	if roots.is_empty() or roots.size()!=s.goods.size(): return false
	# One bulk comparison avoids touching all resting physics bodies.
	var words := f.slice(k,k+s.goods.size()*s.GOODS_SIZE)
	if last==words and not s.state.has(s.CARGO) and not s.state.has(s.HOOK): return true
	last = words
	return false

func prior(s,j: int) -> Transform3D:
	if s.tie_down.motion.has(j): return s.tie_down.pose(j,Transform3D.IDENTITY)
	return s.goods[j].transform

func received(s,j: int,was: int,owner: int,loose_on_bed: bool,before: Transform3D):
	if roots.size()<=j: return
	var local: bool = s.tie_down.motion.has(j)
	if local:
		if not loose_on_bed or was!=s.CARGO or owner!=s.owner_id[j]:
			stop(j)
			return
	elif s.state[j]!=s.LOOSE or was not in [s.LOOSE,s.CARGO]:
		stop(j)
		return
	elif was==s.CARGO:
		# Switch out of the bed's frame at the actual rendered edge.
		stop(j)
	target_changed(j,before,prior(s,j),local)

func target_changed(j: int,before: Transform3D,target: Transform3D,local: bool):
	var trace: Trace = moving.get(j)
	if not trace:
		if before.is_equal_approx(target): return
		trace = Trace.new()
		trace.local = local
		trace.drawn = before
		moving[j] = trace
	if trace.local!=local or trace.drawn.origin.distance_squared_to(target.origin)>CUTOFF_SQ:
		stop(j)

func draw(s,dt: float):
	for j in moving.keys():
		var trace: Trace = moving[j]
		if (trace.local and not s.tie_down.motion.has(j)) or (not trace.local and s.state[j]!=s.LOOSE):
			stop(j)
			continue
		blend(j,prior(s,j),dt,s.hand.has(j))

func blend(j: int,target: Transform3D,dt: float,held: bool):
	var trace: Trace = moving[j]
	var next := trace.track.sample(trace.drawn,target,dt)
	if next==target and trace.track.samples.size()<=1:
		stop(j)
		return
	var limit := HELD_ERROR if held else MAX_ERROR
	next.origin = target.origin+(next.origin-target.origin).limit_length(limit)
	trace.drawn = next
	roots[j].transform = target.affine_inverse()*next

func hand_pose(s,j: int) -> Transform3D:
	return Space.pose(s,roots[j]) if moving.has(j) else s.goods[j].transform
