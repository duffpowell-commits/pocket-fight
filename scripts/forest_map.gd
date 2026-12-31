extends RefCounted
## The Forest as plain shapes: where the trees, the stream, the tall grass and home are. No drawing and no rules here.
## forest_sim.gd asks it what a body stands in, forest_place.gd draws it. Same shapes every time.

const HOME := Vector3(0, 0, 19.0)
const HOME_ROOM := 3.6                       # how close counts as home
const DEN := Vector3(-3.0, 0, -15.0)         # where the boar sleeps
const MOSS := Vector3(17.0, 0, -13.0)         # Old Moss's clearing
const TREE := MOSS + Vector3(1.7, 0, 2.3)     # the tree his treehouse is in. He walks round it
const TREE_ROOM := 0.62
const LADDER_TOP := 2.80                    # the edge of the boards it hangs from
const LADDER_OUT := 1.54                    # and how far that is from the middle of the tree
const LADDER_WAY := Vector3(-0.51, 0, 0.86)   # the side its rope ladder hangs on, facing the tall grass
const RANGE := 9.0                           # how far from there it wanders
const WET := 1.55                            # half the stream's width
## Tall grass: [middle, radius]. One lies beside the path from home, one by the water, the rest round the boar's ground.
const GRASS := [[Vector3(5.5, 0, 9.5), 2.6], [Vector3(-7.0, 0, 5.8), 2.4], [Vector3(4.6, 0, -5.4), 2.8], [Vector3(-10.5, 0, -8.0), 2.9],
	[Vector3(5.8, 0, -13.5), 2.7], [Vector3(-3.4, 0, -21.0), 2.5], [Vector3(14.0, 0, -4.5), 3.0], [Vector3(-16.5, 0, 9.0), 2.8]]
const EDGE := 27.0

static var _trees: Array = []


## The middle of the stream at this x.
static func stream(x: float) -> float:
	return 1.7 * sin(x * 0.21) + 0.07 * x + 1.0


static func wet(p: Vector3) -> bool:
	return absf(p.z - stream(p.x)) < WET


static func in_grass(p: Vector3) -> bool:
	for g: Array in GRASS:
		if Vector2(p.x - g[0].x, p.z - g[0].z).length() < g[1]:
			return true
	return false


static func at_home(p: Vector3) -> bool:
	return p.distance_to(HOME) < HOME_ROOM


## [spot, how thick the trunk is, how tall, which kind]. Clear of the water, the grass, home, the den and the way out.
static func trees() -> Array:
	if not _trees.is_empty():
		return _trees
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var tries := 0
	while _trees.size() < 62 and tries < 4000:
		tries += 1
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * (EDGE - 1.0)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		if absf(p.z - stream(p.x)) < WET + 1.0 or p.distance_to(HOME) < 5.5 or p.distance_to(DEN) < 4.2:
			continue
		if absf(p.x - 1.0) < 2.3 and p.z > -4.0:                             # the way from home to the water stays open
			continue
		if GRASS.any(func(g): return p.distance_to(g[0]) < g[1] + 0.5) or _trees.any(func(t): return p.distance_to(t[0]) < 2.9):
			continue
		_trees.append([p, rng.randf_range(0.20, 0.38), rng.randf_range(5.0, 8.0), rng.randi() % 3])
	_trees = _trees.filter(func(t: Array) -> bool: return t[0].distance_to(MOSS) > 4.6 and t[0].distance_to(TREE) > 5.2)      # taken out last, so every other tree stays where it was
	return _trees


## Where a body this wide ends up if it walks into a trunk: beside it.
## Old Moss takes the ladder by one rung and stands up with it. Which rung (0 is the top one) and how high he gets it before it all goes over the
## edge depend on how big he is; how high it is now, on how far up the ladder is (0..1).
const RUNG_GAP := 0.36
const RUNGS := 7
const OVER := 0.85

static func ladder_takes(size: float) -> int:
	return clampi(roundi((LADDER_TOP - 0.57 * size) / RUNG_GAP) - 1, 0, RUNGS - 1)


static func ladder_grip(up: float, size: float) -> float:
	var from := LADDER_TOP - RUNG_GAP * (ladder_takes(size) + 1)
	var to := maxf(from, minf(2.32, 1.326 * size))
	return lerpf(from, to, up / OVER) if up < OVER else lerpf(to, LADDER_TOP, (up - OVER) / (1.0 - OVER))


static func push_out(p: Vector3, wide: float) -> Vector3:
	for t: Array in trees():
		var d := Vector2(p.x - t[0].x, p.z - t[0].z)
		var need: float = t[1] + wide
		if d.length_squared() < need * need:
			var out := (d.normalized() if d.length() > 0.001 else Vector2.RIGHT) * need
			p = Vector3(t[0].x + out.x, p.y, t[0].z + out.y)
	var d := Vector2(p.x - TREE.x, p.z - TREE.z)
	var need := TREE_ROOM + wide
	if d.length() < need:
		var out := (d.normalized() if d.length() > 0.001 else Vector2.LEFT) * need
		p = Vector3(TREE.x + out.x, p.y, TREE.z + out.y)
	return p
