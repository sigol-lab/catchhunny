extends "res://festival.gd"
# Larger trades have a self-contained site; the player, camera, truck and
# authoritative room keep the same controls when a site changes.
const Garage = preload("res://jobs/garage.gd")
const Inn = preload("res://jobs/renovate.gd")
var garage: Garage
var inn: Inn
var site

func configure_work(next: int, view_only: bool) -> void:
	if site:
		site.leave()
		site = null
	super.configure_work(next,view_only)
	if next in [Job.SCRAP,Job.RESTORE]:
		if not garage:
			garage = Garage.new()
			add_child(garage)
			garage.init(self)
		site = garage
		site.enter(next==Job.RESTORE)
	elif next==Job.REMODEL:
		if not inn:
			inn = Inn.new()
			add_child(inn)
			inn.init(self)
		site = inn
		site.enter(false)

func physics_pause(paused: bool) -> void:
	if site:
		guest_view = false
		site.pause(paused)
	else:
		super.physics_pause(paused)

func tick(dt: float) -> void:
	if not site:
		super.tick(dt)
		return
	if not finished:
		elapsed += dt
	site.tick(dt)

func animate(dt: float) -> void:
	if site:
		site.animate(dt)
	super.animate(dt)

func act(p: int, key: String) -> void:
	if site and site.consume(p,key):
		return
	super.act(p,key)
	if site and (hit[1-p]>0.22 or pulling[p]):
		site.unhold(1-p)

func stumble(p: int) -> void:
	if site:
		site.unhold(p)
	super.stumble(p)

func hand_task(p: int,k: int) -> Vector3:
	if site and not seat[p]:
		return site.hand_point(p,k)
	return super.hand_task(p,k)

func seat_z() -> float:
	return 0.02 if job==Job.RESTORE else super.seat_z()

func walk_speed(p: int) -> float:
	if site and not pulling[p]:
		return site.speed(p)
	return super.walk_speed(p)

func carrying_heavy(p: int) -> bool:
	if job==Job.REMODEL:
		return inn.hand[p]>=0
	return garage.hand[p]==Garage.POWER if site else super.carrying_heavy(p)

func adjust_step(p: int, step: Vector3) -> Vector3:
	return site.adjust(p,step) if site else super.adjust_step(p,step)
