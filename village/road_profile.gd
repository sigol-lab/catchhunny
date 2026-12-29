extends RefCounted
## Centre lines and widths come from the renderer at build time. Both
## players sample this one immutable grid in map coordinates, including
## the temporary street attached to a second contract.
const CELL := 32.
const APRON := 2.5
var bins := {}

func lane(a: Vector2,b: Vector2,half_width: float,paved:=true):
	var reach := Vector2.ONE*(half_width+APRON)
	var lo := Vector2i(((a.min(b)-reach)/CELL).floor())
	var hi := Vector2i(((a.max(b)+reach)/CELL).floor())
	var entry := [a,b,half_width,paved]
	for x in range(lo.x,hi.x+1):
		for y in range(lo.y,hi.y+1):
			var cell := Vector2i(x,y)
			if not bins.has(cell): bins[cell] = []
			bins[cell].append(entry)

func route(path: PackedVector2Array,half_width: float,paved:=true):
	for j in range(1,path.size()):
		lane(path[j-1],path[j],half_width,paved)

# The sign distinguishes sealed roads (+) from earth and gravel (-).
# Keep full travel speed to the actual edge, then blend to field speed.
# At intersections use the best surface, even when crossing a district.
func coverage(p: Vector2) -> float:
	var bin := Vector2i((p/CELL).floor())
	if not bins.has(bin): return 0.
	var best := 0.
	for row in bins[bin]:
		var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p,row[0],row[1]))-float(row[2])
		if d>=APRON: continue
		if d<=0. and row[3]: return 1.
		var share := 1.-smoothstep(0.,APRON,d)
		if share>absf(best) or (row[3] and share==absf(best)):
			best = share if row[3] else -share
	return best
