extends "res://festival.gd"
# Larger trades have a self-contained site; the player, camera, truck and
# authoritative room keep the same controls when a site changes.
const Garage = preload("res://jobs/garage.gd")
const Inn = preload("res://jobs/renovate.gd")
var garage: Garage
var inn: Inn
var site
var parked_town
var prepared_field
const Field = preload("res://jobs/field.gd")
const FIELDS := {
	"tow":preload("res://jobs/tow.gd"),
	"demo":preload("res://jobs/demo.gd"),
	"delivery":preload("res://jobs/delivery.gd"),
	"assemble":preload("res://jobs/assemble.gd"),
	"window":preload("res://jobs/window.gd"),
	"camp":preload("res://jobs/camp.gd"),
	"salvage":preload("res://jobs/salvage.gd"),
	"snow":preload("res://jobs/snow.gd"),
	"ranch":preload("res://jobs/ranch.gd"),
	"garden":preload("res://jobs/garden.gd"),
	"park":preload("res://jobs/park.gd"),
	"boat":preload("res://jobs/boat.gd"),
	"restore":preload("res://jobs/restore.gd"),
	"repair":preload("res://jobs/repair.gd"),
	"village":preload("res://jobs/village.gd"),
	"machines":preload("res://jobs/machines.gd"),
	"recycle":preload("res://jobs/recycle.gd"),
	"depot":preload("res://jobs/depot.gd"),
	"lights":preload("res://jobs/lights.gd"),
	"civil":preload("res://jobs/civil.gd"),
	"brigade":preload("res://jobs/brigade.gd"),
	"yard":preload("res://jobs/test_track.gd"),
	"aquarium":preload("res://jobs/aquarium.gd"),
	"piano":preload("res://jobs/piano.gd"),
	"wedding":preload("res://jobs/wedding.gd"),
	"studio":preload("res://jobs/studio.gd"),
	"patisserie":preload("res://jobs/patisserie.gd"),
	"refuge":preload("res://jobs/refuge.gd"),
	"flood":preload("res://jobs/flood.gd"),
	"parade":preload("res://jobs/parade.gd"),
	"clifftow":preload("res://jobs/clifftow.gd"),
	"lumber":preload("res://jobs/lumber.gd"),
	"inflatable":preload("res://jobs/inflatable.gd"),
	"balloon":preload("res://jobs/balloon.gd"),
	"span":preload("res://jobs/footbridge.gd"),
	"gust":preload("res://jobs/turbines.gd"),
	"harbour":preload("res://jobs/settlement.gd")
}

func configure_work(next: int, view_only: bool) -> void:
	if site:
		site.leave()
		site = null
	super.configure_work(next,view_only)
	if next in [Job.SCRAP,Job.RESTORE]:
		if garage and garage.roadside!=street_plot:
			garage.free()
			garage = null
		if not garage:
			garage = Garage.new()
			add_child(garage)
			garage.init(self)
		site = garage
		site.enter(next==Job.RESTORE)
	elif next==Job.REMODEL:
		if inn and inn.roadside!=street_plot:
			inn.free()
			inn = null
		if not inn:
			inn = Inn.new()
			add_child(inn)
			inn.init(self)
		site = inn
		site.enter(false)
	elif next==Job.VILLAGE and parked_town:
		site = parked_town
		parked_town = null
		training_area.hide()
		training_ground.collision_layer = 0
		truck.hide()
		truck.collision_layer = 0
		truck.position = Vector3.DOWN*12
		bounds = Rect2(-site.area,2.0*site.area)
	elif field_job():
		var key := Atlas.trade(next)
		var scene = FIELDS.get(key)
		if not scene:
			push_error("Missing work site: "+key)
			return
		if prepared_field:
			site = prepared_field
			prepared_field = null
			site.activate(self)
		else:
			site = scene.new()
			add_child(site)
			site.enter(self,next)

func field_job() -> bool:
	return job>=Atlas.FIRST

func street():
	return site if job==Job.VILLAGE else parked_town

func road_origin() -> Vector3:
	var roads = street()
	if not is_instance_valid(roads):
		return Vector3.INF
	return roads.datum

func floor_at(at: Vector3) -> float:
	var offset := road_origin()
	if offset.is_finite():
		var coord := Vector2(at.x+offset.x,at.z+offset.z)
		if not MountainRoad.inner(coord):
			return MountainRoad.elevation(coord)
	return super.floor_at(at)

func holding_work(p: int) -> bool:
	if carried[p]!=0 or held[p]>=0 or (moving_job() and grabbing[p]>=0):
		return true
	if site and site.hand[p]>=0:
		return true
	return field_job() and site and (site.pushing[p]>=0 or site.fixed_view(p))

func on_road(p: int) -> bool:
	if job==Job.VILLAGE:
		return true
	if not parked_town:
		return false
	if parked_town.vehicle(p) or parked_town.seated[p]>=0 or parked_town.hand[p]>=0 or parked_town.pushing[p]>=0:
		return true
	return not at_site(p)

# on_road selects which world owns interaction and physics. An unassigned
# vehicle can be physically inside a job and still use all its town controls.
# The clock and wayfinding must use the player's actual place instead.
func at_site(p: int) -> bool:
	if not street_plot or not parked_town: return false
	if holding_work(p): return true
	var here: Vector3 = players[p].position
	var lot: Array = parked_town.Roads.LOTS[job]
	return absf(here.x)<=lot[0] and here.z>=-lot[1] and here.z<=lot[2]+.32

# Pick the closest actual chassis, even in the shared parking area or
# after a machine from the garage has been driven through the job gate.
func street_vehicle(p: int):
	if not parked_town:
		return null
	if seat[p]:
		return parked_town.vehicle(p)
	var r = parked_town.nearest_rig(p)
	if not r:
		return null
	var other = site.nearest_rig(p) if field_job() else null
	if not other and (moving_job() or job in [Job.MOVE,Job.BIG_WASH,Job.RESTORE]) and near_truck(p):
		other = truck
	var here := players[p].position
	return r if not other or here.distance_squared_to(r.position)<here.distance_squared_to(other.position) else null

func street_action(p: int,key: String) -> bool:
	if not parked_town or holding_work(p):
		return false
	var town = parked_town
	if seat[p]:
		return town.vehicle(p)!=null
	if town.hand[p]>=0 or town.seated[p]>=0 or town.pushing[p]>=0:
		return true
	if key=="ride":
		return street_vehicle(p)!=null
	if key=="grab" and town.nearest(p)>=0:
		return true
	if key=="recover" and town.recoverable_case(p)>=0:
		return true
	# The loading forecourt is also a working area for dropped furniture.
	var gap: Vector3 = players[p].position-town.gate()
	if absf(gap.x)<9.9 and gap.z>=0 and gap.z<19.0 and key in ["grab","strap","recover"]:
		return false
	return on_road(p)

func in_cab(i: int) -> bool:
	return seat[i] and not (parked_town and parked_town.vehicle(i))

func mounted_body(pn: int) -> Node3D:
	if parked_town and parked_town.vehicle(pn):
		return parked_town.vehicle(pn)
	if field_job() and site:
		var rig = site.vehicle(pn)
		if rig:
			return rig
	return truck

func mounted_driver(pn: int) -> bool:
	if parked_town and parked_town.vehicle(pn):
		return parked_town.driving(pn)
	return site.driving(pn) if field_job() and site else driver==pn

func seated_pose(i: int,d: Dictionary) -> void:
	if parked_town and parked_town.vehicle(i):
		parked_town.seat_pose(i,d)
		return
	if field_job():
		site.seat_pose(i,d)
		return
	super.seated_pose(i,d)

func physics_pause(paused: bool) -> void:
	if parked_town:
		parked_town.pause(paused)
	if site:
		guest_view = false
		site.pause(paused)
	else:
		super.physics_pause(paused)

func tick(dt: float) -> void:
	if not site:
		super.tick(dt)
		return
	if counting_time():
		elapsed += dt
	site.tick(dt)

func animate(dt: float) -> void:
	if site:
		site.animate(dt)
	super.animate(dt)

func act(p: int, key: String) -> void:
	if street_action(p,key):
		if not parked_town.consume(p,key):
			basic_action(p,key)
		if hit[1-p]>0.22 or pulling[p]:
			parked_town.unhold(1-p)
			if site:
				site.unhold(1-p)
		return
	if site and site.consume(p,key):
		return
	super.act(p,key)
	if site and (hit[1-p]>0.22 or pulling[p]):
		site.unhold(1-p)

func stumble(p: int) -> void:
	if parked_town:
		parked_town.unhold(p)
	if site:
		site.unhold(p)
	super.stumble(p)

func hand_task(p: int,k: int) -> Vector3:
	if parked_town and on_road(p):
		return parked_town.hand_point(p,k)
	if site and not seat[p]:
		return site.hand_point(p,k)
	return super.hand_task(p,k)

func seat_z() -> float:
	return 0.02 if job==Job.RESTORE else super.seat_z()

func walk_speed(p: int) -> float:
	if parked_town and on_road(p) and not pulling[p]:
		return parked_town.speed(p)
	if site and not pulling[p]:
		return site.speed(p)
	return super.walk_speed(p)

func carrying_heavy(p: int) -> bool:
	if parked_town and on_road(p):
		return parked_town.hand[p]>=0 or parked_town.pushing[p]>=0
	if field_job():
		return site.hand[p]>=0 or site.pushing[p]>=0
	if job==Job.REMODEL:
		return inn.hand[p]>=0
	return garage.hand[p]==Garage.POWER if site else super.carrying_heavy(p)

func adjust_step(p: int, step: Vector3) -> Vector3:
	if parked_town and on_road(p):
		return parked_town.adjust(p,step)
	return site.adjust(p,step) if site else super.adjust_step(p,step)
