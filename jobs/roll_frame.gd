extends RefCounted
## A detached, tumbling road vehicle no longer needs throttle and owner
## fields. Keeping spin and 3D velocity avoids a new drop on reconnect.
const TAG := 7
const HEIGHT_UNITS := 512.
const SIDE_UNITS := .75
const VERTICAL_UNITS := .375
const ANGULAR_UNITS := .1

static func pack(r,f: PackedFloat32Array,k: int,crew: int):
	var d = r.dynamics
	# Yaw and two horizontal components share 24 exact bits. Roll and
	# pitch keep the same 12-bit scale as supported vehicles.
	var yaw := roundi(d.heading*4096./TAU)&4095
	var x := clampi(roundi(d.loose_velocity.x/SIDE_UNITS),-31,31)+31
	var z := clampi(roundi(d.loose_velocity.z/SIDE_UNITS),-31,31)+31
	var y := clampi(roundi(d.loose_velocity.y/VERTICAL_UNITS),-63,63)+63
	var height := clampi(roundi(r.position.y*HEIGHT_UNITS),-262144,262143)+262144
	var spin := clampi(roundi(d.spin/ANGULAR_UNITS),-60,60)+60
	# Keep the direction of travel across the +/- PI seam. Rounding
	# +PI to -PI mid-rescue would invert the next gravity impulse.
	var roll := roundi(d.lean*4096./TAU)&4095
	if roll==2048 and d.lean>0.: roll = 2047
	var pitch := roundi(d.pitch*4096./TAU)&4095
	f[k+2] = float(yaw|(x<<12)|(z<<18))/32.
	f[k+3] = float(roll|(pitch<<12))/32.
	f[k+4] = float(height|((y&31)<<19))/32.
	# Crew occupies bits 0..11. In [458752,524288) a float32 retains
	# five bits below the decimal point. Negative marker still truncates
	# to the original passenger record. Guest and save use the same words.
	var marker := (TAG<<16)|((spin&3)<<14)|((y>>5)<<12)|crew
	f[k+6] = -(float(marker+1)+float(spin>>2)/32.)

static func supported(f: PackedFloat32Array,k: int) -> bool:
	return f[k+2]>=0. and f[k+2]<524288. and f[k+3]>=0. and f[k+3]<524288. and f[k+4]>=0. and f[k+4]<524288.

static func unpack(r,f: PackedFloat32Array,k: int,marker: int) -> Transform3D:
	var d = r.dynamics
	var a := roundi(f[k+2]*32.)
	var b := roundi(f[k+3]*32.)
	var c := roundi(f[k+4]*32.)
	var extra := roundi((-f[k+6]-float(marker+1))*32.)
	var speed_y := ((c>>19)&31)|(((marker>>12)&3)<<5)
	var spin := ((marker>>14)&3)|(extra<<2)
	var y := float((c&524287)-262144)/HEIGHT_UNITS
	d.mode = d.AIR
	d.resting_on_tool = .0
	d.owner_id = -1
	d.pending_bind = false
	d.kick = Vector3.ZERO
	d.heading = wrapf(float(a&4095)*TAU/4096.,-PI,PI)
	d.pitch = wrapf(float((b>>12)&4095)*TAU/4096.,-PI,PI)
	d.lean = wrapf(float(b&4095)*TAU/4096.,-PI,PI)
	d.spin = clampf((spin-60)*ANGULAR_UNITS,-6.,6.)
	d.loose_velocity = Vector3((((a>>12)&63)-31)*SIDE_UNITS,(speed_y-63)*VERTICAL_UNITS,(((a>>18)&63)-31)*SIDE_UNITS).limit_length(22.)
	var rot := Basis.from_euler(Vector3(d.pitch,d.heading,d.lean))
	return Transform3D(rot,Vector3(f[k],y,f[k+1]))
