extends RefCounted
const L = preload("res://home/layout.gd")
const Collection = preload("res://home/collection.gd")
static var workshop: Collection
const Props = preload("res://home/props.gd")
const Living = preload("res://home/living.gd")
const PACKS := [preload("res://home/tea.gd"),preload("res://home/study.gd"),
	preload("res://home/garden.gd"),preload("res://home/souvenirs.gd"),preload("res://home/outdoor.gd")]
static var painters := {}
const Catalog = preload("res://furniture.gd")
const CREAM := "fff1d0"
const PLANK := "b2794e"
const BARK := "734535"
const STEEL := "58626f"
const RUBBER := "3d3440"
const GOLD := "ffbc3d"
const SKY := "9ed3d2"
const SEA := "287e7d"
const BRICK := "d96452"

# IDs 20 through 40 are part of existing plot saves. Changing the mesh
# must not alter their order, material ownership or reachable doorways.
const FITTINGS := [
	"clapboard","sash","portal","divider","plaid","parquet","pavers","porcelain",
	"joinery","tyres","compressor","toolchest","photostand","hoist","hose",
	"pasture","lantern","tulips","settee","topiary","postbox"
]

static func decorate(g,root: Node3D,k: int,dye: int) -> void:
	var size := L.extent(k)
	var skin: String = L.PIGMENT[dye]
	if k>=61:
		var pack := (k-61)/10
		if not painters.has(pack):
			painters[pack] = PACKS[pack].new()
			painters[pack].init(g)
		painters[pack].create(root,k,skin if dye else "")
		if k==79:
			var date: Label3D = root.get_node("Motion")
			if g.get("font"):
				date.font = g.font
			Props.pose_prop(date,k,g.calendar)
		return
	if k>=41:
		if Living.furnish(g,root,k,skin if dye else ""): return
		if not workshop:
			workshop = Collection.new()
			workshop.init(g)
		workshop.create(root,k,skin if dye else "")
		return
	if k<20:
		var body: Node3D = g.group(root,Vector3.UP*size.y/2)
		if k==0 and not dye and 1 in g.book.data.owned:
			skin = "58cbae"
			dye = 4
		Catalog.model(g,body,k,skin if dye else "")
		return
	if g.field_art.enabled:
		var key: String = "plot_"+FITTINGS[k-20]
		if g.field_art.stamp(root,"homestead",key,Transform3D.IDENTITY,99.,true,false,"#"+skin if dye else ""):
			return
	if not dye:
		skin = [PLANK,PLANK,PLANK,PLANK,BRICK,"cd985e","c08061","77979b",SEA,STEEL,BRICK,BRICK,
			BARK,SEA,SEA,CREAM,"28554d",PLANK,PLANK,"70a24e",BRICK][k-20]
	match k:
		20,21,22,23:
			var w := size.x
			var old_window := k==21
			if k!=22:
				g.box(root,Vector3(0,1.19,0),Vector3(w,2.38,0.14),skin,0.03)
				for i in int(w*2):
					var x := (i+0.5)*0.5-w/2
					g.box(root,Vector3(x,1.19,0),Vector3(0.482,2.3,0.18),skin,0.018)
				g.box(root,Vector3(0,0.16,0),Vector3(w,0.25,0.208),BARK)
			if old_window:
				g.box(root,Vector3(0,1.365,0),Vector3(1.56,1.24,0.214),CREAM,0.052)
				g.box(root,Vector3(0,1.366,0),Vector3(1.41,1.10,0.228),SKY)
				g.box(root,Vector3(0,1.37,0),Vector3(0.074,1.16,0.256),CREAM)
				g.box(root,Vector3(0,1.34,0),Vector3(1.45,0.068,0.256),CREAM)
				g.box(root,Vector3(0,0.745,0),Vector3(1.68,0.095,0.364),CREAM)
			for side in [-1,1]:
				g.box(root,Vector3(side*(w/2-0.078),1.18,0),Vector3(0.15,2.39,0.218),skin if k==22 else BARK)
			g.box(root,Vector3(0,2.37,0),Vector3(w,0.17,0.25),CREAM)
		24:
			g.box(root,Vector3(0,0.009,0),size,skin,0.035)
			g.box(root,Vector3(0,0.026,0),size-Vector3(0.22,0.016,0.19),CREAM)
			g.box(root,Vector3(0,0.035,0),size-Vector3(0.33,0.02,0.29),skin)
			for i in 19:
				for side in [-1,1]:
					g.box(root,Vector3(side*1.36,0.01,(i-9)*0.094),Vector3(0.126,0.02,0.046),CREAM)
			for i in 3:
				g.box(root,Vector3(i*0.74-0.74,0.04,0),Vector3(0.39,0.015,0.39),CREAM).rotation.y = PI/4
		25,26,27:
			var nx := 1 if k==25 else 2
			var nz := 5 if k==25 else (4 if k==26 else 2)
			g.box(root,Vector3.ZERO,Vector3(1.997,0.02,1.997),BARK,0)
			for x in nx:
				for z in nz:
					var p := Vector3(-1+(x*2+1.0)/nx,0.013,-1+(z*2+1.0)/nz)
					g.box(root,p,Vector3(2.0/nx-0.018,0.026,2.0/nz-0.015),skin,0.01)
		28:
			for side in [-1,1]:
				for s in [-1,1]:
					g.box(root,Vector3(side*1.08,0.45,s*0.31),Vector3(0.174,0.9,0.15),skin)
			g.box(root,Vector3(0,0.88,0),Vector3(2.47,0.15,0.91),PLANK)
			g.box(root,Vector3(0,1.41,-0.37),Vector3(2.3,0.98,0.15),skin,0.05)
			for i in 5:
				var x := (i-2)*0.34
				g.box(root,Vector3(x,1.43,-0.27),Vector3(0.088,0.46,0.077),CREAM)
				g.box(root,Vector3(x,1.26,-0.25),Vector3(0.115,0.255,0.086),BRICK if i%2 else GOLD)
				if i%2==0:
					g.box(root,Vector3(x,1.65,-0.25),Vector3(0.29,0.119,0.091),STEEL)
			g.box(root,Vector3(-0.63,1.111,0.167),Vector3(0.71,0.32,0.41),BRICK,0.075)
			g.box(root,Vector3(-0.63,1.306,0.167),Vector3(0.32,0.095,0.13),RUBBER)
		29:
			for side in [-1,1]:
				g.box(root,Vector3(0.856*side,0.93,0),Vector3(0.15,1.86,0.78),skin)
			for j in 2:
				g.box(root,Vector3(0,0.166+0.86*j,0),Vector3(1.86,0.13,0.82),skin)
				for i in 4:
					var at := Vector3((i-1.5)*0.38,0.58+0.86*j,0)
					g.cylinder(root,at,0.379,0.33,RUBBER).rotation.z = PI/2
					g.cylinder(root,at,0.371,0.35,STEEL).rotation.z = PI/2
					g.cylinder(root,at,0.206,0.364,CREAM).rotation.z = PI/2
		30:
			g.ball(root,Vector3(0,0.42,0),Vector3(1.41,0.57,0.74),skin)
			g.box(root,Vector3(-0.28,0.83,0),Vector3(0.56,0.39,0.42),STEEL,0.11)
			g.cylinder(root,Vector3(0.18,0.916,0.14),0.172,0.075,CREAM).rotation.x = PI/2
			g.box(root,Vector3(0.186,0.93,0.193),Vector3(0.038,0.177,0.042),RUBBER).rotation.z = 0.35
			for s in [-1,1]:
				g.cylinder(root,Vector3(0.37*s,0.165,0.17),0.176,0.37,RUBBER).rotation.x = PI/2
		31:
			g.box(root,Vector3(0,0.66,0),Vector3(1.5,1.16,0.75),skin,0.08)
			g.box(root,Vector3(0,1.25,0),Vector3(1.54,0.095,0.78),RUBBER)
			for j in 4:
				g.box(root,Vector3(0,0.37+j*0.223,0.39),Vector3(1.33,0.066,0.093),CREAM)
			for s in [-1,1]:
				g.ball(root,Vector3(0.58*s,0.126,0.17),Vector3(0.259,0.24,0.22),RUBBER)
		32:
			g.box(root,Vector3(0,1.32,0),Vector3(1.88,1.37,0.15),skin,0.07)
			g.box(root,Vector3(0,1.32,0.08),Vector3(1.74,1.23,0.039),CREAM)
			for side in [-1,1]:
				g.box(root,Vector3(side*0.59,0.41,0),Vector3(0.096,0.835,0.109),skin)
				g.box(root,Vector3(side*0.59,0.075,0),Vector3(0.15,0.13,0.48),skin)
			g.ball(root,Vector3(0,1.32,0.11),Vector3(0.66,0.47,0.052),GOLD)
			for i in [-1,1]:
				g.ball(root,Vector3(i*0.23,1.51,0.122),Vector3(0.33,0.28,0.053),SKY)
				g.ball(root,Vector3(i*0.089,1.32,0.145),Vector3(0.06,0.09,0.061),RUBBER)
		33:
			for s in [-1,1]:
				g.box(root,Vector3(s*2.0,1.57,0),Vector3(0.34,3.14,0.54),skin)
				g.box(root,Vector3(s*2.0,0.083,0),Vector3(0.45,0.16,0.92),RUBBER)
				g.box(root,Vector3(s*1.95,1.31,0.32),Vector3(0.29,0.44,0.16),GOLD)
			g.box(root,Vector3(0,3.09,0),Vector3(4.31,0.19,0.55),skin)
		34:
			g.box(root,Vector3(0,0.73,0),Vector3(1.03,1.45,0.76),skin,0.11)
			g.box(root,Vector3(0,1.485,0),Vector3(1.135,0.18,0.83),CREAM)
			g.cylinder(root,Vector3(0,0.88,0.4),0.389,0.13,RUBBER).rotation.x = PI/2
			g.cylinder(root,Vector3(0,0.88,0.446),0.263,0.17,SKY).rotation.x = PI/2
			g.box(root,Vector3(0.22,1.23,0.54),Vector3(0.71,0.14,0.12),GOLD).rotation.z = -0.38
		35:
			for s in [-1,1]:
				g.box(root,Vector3(s*0.91,0.48,0),Vector3(0.16,0.96,0.16),skin)
				g.box(root,Vector3(0,0.49+0.2*s,0),Vector3(2,0.18,0.09),skin)
		36:
			g.cylinder(root,Vector3(0,1,0),0.083,2.01,skin)
			g.cylinder(root,Vector3(0,0.136,0),0.197,0.27,skin)
			g.ball(root,Vector3(0,2.17,0),Vector3(0.51,0.61,0.51),"ffe3a5")
			g.cylinder(root,Vector3(0,2.423,0),0.292,0.18,skin).mesh.top_radius=0.095
		37:
			g.box(root,Vector3(0,0.226,0),Vector3(1.4,0.44,0.55),skin,0.067)
			for j in 9:
				var at := Vector3((j-4)*0.142,0.56+0.066*sin(j*5),0.124*cos(j*3))
				g.ball(root,at,Vector3(0.28,0.3,0.28),[CREAM,BRICK,GOLD][j%3])
		38:
			Catalog.legs(g,root,size,0.32,STEEL)
			for k2 in 3:
				g.box(root,Vector3(0,0.43,(k2-1)*0.27),Vector3(2.12,0.16,0.252),skin)
			g.box(root,Vector3(0,0.75,-0.334),Vector3(2.11,0.59,0.138),skin)
			g.box(root,Vector3(0,0.78,-0.261),Vector3(2,0.052,0.032),BARK)
		39:
			g.tree(Vector3.ZERO,root)
		40:
			g.box(root,Vector3(0,0.56,0),Vector3(0.14,1.116,0.14),PLANK)
			g.box(root,Vector3(0,1.22,0),Vector3(0.61,0.49,0.66),skin,0.19)
			g.box(root,Vector3(0,1.23,0.335),Vector3(0.42,0.056,0.034),RUBBER)

static func collider(g,body: StaticBody3D,k: int) -> void:
	var size := L.extent(k)
	if L.layer(k)!=2:
		return
	if k==22 or k==33:
		var w := 0.16 if k==22 else 0.35
		for s in [-1,1]:
			g.solid(body,Vector3(s*(size.x-w)/2,size.y/2,0),Vector3(w,size.y,0.24 if k==22 else 0.52))
		return
	g.solid(body,Vector3.UP*size.y/2,size)
