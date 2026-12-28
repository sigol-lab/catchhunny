extends "res://tools/view_sample.gd"
## Close views using the same timing, graphics options, active simulation
## and safety guards as the town tour. Only the tool poses and camera are scripted.
const MODELS := {
	"pickup":[1,Vector3(0,1.3,0),7.8,.78],
	"digger":[4,Vector3(0,1.9,-1.2),10.7,1.16],
	"ladder":[13,Vector3(0,2.5,1.3),12.1,1.02],
	"fire":[18,Vector3(0,1.6,0),9.7,.77]
}
const NEARBY := Vector3(21,.05,-6)
var rig
var spec: Array
var index := 0

func spots() -> Dictionary:
	var v := {}
	for key in MODELS: v[key] = NEARBY
	return v

func sample(label0: String,mode: int):
	spec = MODELS[label0]
	g.site.bring_out(0,spec[0])
	rig = g.site.rigs[g.site.Fleet.FIRST]
	rig.transform = Transform3D(Basis(Vector3.UP,-PI/2),Vector3(29,0,-12))
	rig.target_pose = rig.transform
	rig.force_update_transform()
	rig.reset_physics_interpolation()
	g.calendar.restore(147*2400+(2020 if label0=="fire" else 1432))
	g.calendar.light(g)
	index = -WARM
	await super.sample(label0,mode)
	if rig.kind!=spec[0] or not (rig.pickup if rig.kind==1 else rig.fleet_model) or not g.cam.is_position_in_frustum(rig.global_position) or index!=COUNT:
		print("FAIL missing vehicle ",label0)
		ok = false
	if "--snapshots" in args and mode==1:
		root.get_texture().get_image().save_png("res://"+label0+".png")

func before_draw():
	if not rig: return
	var t := clampf(float(index)/(COUNT-1),0.,1.)
	index += 1
	var a := .5-.5*cos(t*TAU)
	var aim: Vector3 = spec[1]
	var distance: float = spec[2]
	rig.operating = rig.kind!=1
	match rig.kind:
		1:
			rig.controls_cab.hinge = 2
			rig.controls_cab.doors[1].rotation.y = 1.07*a
			rig.tail.rotation.x = 1.49*a
		4:
			rig.height = .73+1.6*a
			rig.reach = 4.4-.48*a
			rig.yaw_arm = -.2-.24*a
			rig.tilt = -.79+.62*a
		13:
			rig.reach = 4.16+3.42*a
			rig.height = .063+.435*a
			rig.yaw_arm = .165*a
			aim += a*Vector3(0,1.35,1.32)
			distance += 2.*a
		18:
			rig.controls_cab.lamps(g,rig.lights,rig.blinkers,true,false,false)
			rig.yaw_arm = .32-.67*a
			rig.height = .08+.4*a
	rig.update_gear()
	var angle: float = spec[3]+(t-.5)*.64
	var eye := Vector3(sin(angle),.25+.08*t,-cos(angle)).normalized()
	var here: Vector3 = rig.to_global(aim)
	g.cam.fov = 39.
	g.cam.position = here+rig.basis*eye*distance
	g.cam.look_at(here)
	g.cam.reset_physics_interpolation()
