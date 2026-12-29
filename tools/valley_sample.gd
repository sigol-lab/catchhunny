extends "res://tools/view_sample.gd"
## Run with the same scene, 60 Hz input clock, frame size, render backend
## and warm-up as view_sample. These are standpoints, not travel times.
## The unmodified early town keeps each location reproducible.
const LOCATIONS := {
	"yard": Vector3(-84.,.08,-29.),
	"shops": Vector3(-60.,.08,158.),
	"workshop": Vector3(12.,.08,158.),
	"team": Vector3(120.,.08,14.),
	"plaza": Vector3(160.,.08,222.),
	"fair": Vector3(1740.,18.43,688.),
	"shaft": Vector3(1690.,11.43,-735.),
	"coast": Vector3(2006.,22.3,259.)
}

func spots() -> Dictionary:
	return LOCATIONS
