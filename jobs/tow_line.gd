extends MultiMeshInstance3D
## One draw call for a sagging line. Body-local transforms keep both ends
## aligned after a street origin change or interpolation of the two drivers.
const N := 12
var last_local := Vector3.INF
var last_guide := Vector3.INF
var last_pose := Transform3D.IDENTITY
var last_length := -1.
var wave := 0.
var middle := Vector3.ZERO

func setup(r):
	name = "WinchLine"
	r.add_child(self)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = r.wire.mesh
	material_override = r.wire.material_override
	multimesh.instance_count = N
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func shape(r,start: Vector3,end: Vector3,excess: float):
	show()
	var local: Transform3D = r.transform.affine_inverse()
	var guide := local*start
	var hook := local*end
	var strain: float = r.dynamics.strain
	wave = smoothstep(.019,.97,strain)*.039 if r.dynamics.tow_id>=0 else 0.
	if wave==0. and hook.is_equal_approx(last_local) and guide.is_equal_approx(last_guide) and last_pose==r.transform and is_equal_approx(last_length,excess): return
	last_local = hook
	last_guide = guide
	last_pose = r.transform
	last_length = excess
	var along := start.direction_to(end)
	var sideways := along.cross(Vector3.UP)
	var sag := minf(1.15,sqrt(.36*start.distance_to(end)*excess))
	var previous := guide
	for i in range(1,N+1):
		var t := float(i)/N
		var point := start.lerp(end,t)
		if i<N and excess>.001:
			var weight := 4.*t*(1.-t)
			point.y = maxf(r.site.game.floor_at(point)+.046,point.y-sag*weight)
			point += sideways*weight*minf(.38,excess*.16)*sin(t*TAU)
		if wave>0. and i<N:
			var phase: float = r.site.game.clock_time*32.+t*TAU*2.
			point += (sideways*sin(phase)+Vector3.UP*cos(phase)*.46)*wave*sin(PI*t)
		if i==N/2: middle = point
		var at := local*point
		var step := at-previous
		var rot := Basis(Quaternion(Vector3.BACK,step.normalized())) if step.length_squared()>.00000001 else Basis.IDENTITY
		multimesh.set_instance_transform(i-1,Transform3D(rot.scaled_local(Vector3(1,1,step.length()+.004)),(at+previous)*.5))
		previous = at
