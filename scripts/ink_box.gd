extends StyleBox
## A button or a panel cut out of paper by hand and inked like the animals (docs/style-guide.md): an uneven edge, a pen line that's
## heavier underneath, tattoo dots where it turns dark, and gold along a panel's top corner. Drawn, not a picture, so it's sharp at any size.

@export var fill := Color("f3e2bd")
@export var line := Color("2f242f")
@export var dot := Color("2f242f")
@export var weight := 2.4          # the pen, at its thinnest
@export var dots := 0.5            # how far up from the bottom corner the dots reach, 0 none
@export var gold := false          # a gold seam along the edge, with its cracks
@export var drop := 3.0            # the dark edge under it

const GOLD := [Color("815219"), Color("dda23c"), Color("ffe7a2")]
const CUT := 13.0                  # corners


var _p := PackedVector2Array()      # everything goes to the screen as one piece: a hundred dots drawn one by one would be a hundred pieces
var _c := PackedColorArray()
var _i := PackedInt32Array()


func _draw(on: RID, r: Rect2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(r.size))
	_p.clear(); _c.clear(); _i.clear()
	var edge := _edge(r.grow(-weight), rng)
	if drop > 0.0:
		_shape(_moved(edge, Vector2(drop * 0.3, drop)), line)
	_shape(edge, fill)
	if dots > 0.0:
		_dots(r.grow(-weight * 2.0 - 2.0), rng)
	_pen(edge, r)
	if gold:
		_seam(r, rng)
	RenderingServer.canvas_item_add_triangle_array(on, _i, _p, _c)


func _shape(p: PackedVector2Array, c: Color) -> void:
	var s := _p.size()
	for k in Geometry2D.triangulate_polygon(p):
		_i.append(s + k)
	_p.append_array(p)
	for k in p.size():
		_c.append(c)


## A round spot with a soft rim half a unit wide, so it isn't jagged.
func _spot(at: Vector2, radius: float, c: Color) -> void:
	var s := _p.size()
	var n := 8 if radius < 3.0 else 12
	_p.append(at)
	_c.append(c)
	for k in n:
		var way := Vector2.from_angle(TAU * k / n)
		_p.append(at + way * maxf(0.1, radius - 0.35))
		_p.append(at + way * (radius + 0.45))
		_c.append(c)
		_c.append(Color(c, 0.0))
	for k in n:
		var a := s + 1 + k * 2
		var b := s + 1 + ((k + 1) % n) * 2
		_i.append_array(PackedInt32Array([s, a, b, a, a + 1, b, b, a + 1, b + 1]))


func _stroke(p: Vector2, q: Vector2, c: Color, wide: float) -> void:
	var s := _p.size()
	var side := (q - p).orthogonal().normalized()
	for k: Array in [[-wide * 0.5 - 0.45, 0.0], [-wide * 0.5 + 0.35, c.a], [wide * 0.5 - 0.35, c.a], [wide * 0.5 + 0.45, 0.0]]:
		_p.append(p + side * k[0])
		_p.append(q + side * k[0])
		_c.append(Color(c, k[1]))
		_c.append(Color(c, k[1]))
	for k in 3:
		var a := s + k * 2
		_i.append_array(PackedInt32Array([a, a + 1, a + 2, a + 2, a + 1, a + 3]))


## Eight corners cut by hand, with a point or two between them that isn't quite in line.
func _edge(r: Rect2, rng: RandomNumberGenerator) -> PackedVector2Array:
	var c := minf(CUT, r.size.y * 0.3)
	var a := r.position
	var b := r.end
	var j := func(k: float) -> float: return rng.randf_range(-k, k)
	var round_: Array[Vector2] = [Vector2(a.x + c * 1.2, a.y), Vector2(b.x - c, a.y), Vector2(b.x, a.y + c * 0.9), Vector2(b.x, b.y - c),
		Vector2(b.x - c * 1.3, b.y), Vector2(a.x + c, b.y), Vector2(a.x, b.y - c * 1.1), Vector2(a.x, a.y + c)]
	var out := PackedVector2Array()
	for i in 8:
		var p := round_[i]
		var q := round_[(i + 1) % 8]
		out.append(p + Vector2(j.call(1.2), j.call(1.2)))
		var far := p.distance_to(q)
		if i % 2 == 0:
			var n := 1 + int(far / 130.0)
			for k in n:
				out.append(p.lerp(q, (k + 0.5 + j.call(0.18)) / n) + (q - p).orthogonal().normalized() * j.call(1.3))
		else:                                                          # the corner itself: one more snip, a little outside the straight cut
			out.append((p + q) * 0.5 + ((p + q) * 0.5 - r.get_center()).normalized() * far * 0.16)
	return out


func _moved(p: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	return Transform2D(0.0, by) * p


## The outline, as its own thin shape a side: thick under, thin on top.
func _pen(edge: PackedVector2Array, r: Rect2) -> void:
	for i in edge.size():
		var p := edge[i]
		var q := edge[(i + 1) % edge.size()]
		var low := ((p.y + q.y) * 0.5 - r.position.y) / maxf(1.0, r.size.y)
		_stroke(p, q, line, weight * lerpf(0.85, 1.7, low * low))
		_spot(q, weight * lerpf(0.42, 0.85, low * low), line)


## Ink dots, touching at the bottom corner, thinning out toward the light.
func _dots(r: Rect2, rng: RandomNumberGenerator) -> void:
	var step := 6.5
	var tall := minf(r.size.y * dots, 30.0)
	var wide := minf(r.size.x * 0.42, 130.0)
	var row := 0
	var y := r.end.y - 3.0
	while y > r.end.y - tall:
		var x := r.end.x - 4.0 - (step * 0.5 if row % 2 == 1 else 0.0)
		while x > r.end.x - wide:
			var k := 1.0 - Vector2((r.end.x - x) / wide, (r.end.y - y) / tall).length()
			var corner := Vector2(maxf(0.0, x - (r.end.x - CUT)), maxf(0.0, y - (r.end.y - CUT)))
			if k > 0.04 and corner.x + corner.y < CUT * 0.95:
				_spot(Vector2(x, y) + Vector2(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5)), 0.5 + 1.7 * k, Color(dot, dot.a * minf(1.0, 0.35 + k)))
			x -= step
		y -= step * 0.87
		row += 1


## Gold where two pieces were joined: along the top left, an ink rim, a bright ridge, and a few cracks running out of it.
func _seam(r: Rect2, rng: RandomNumberGenerator) -> void:
	var c := CUT
	var path := PackedVector2Array([Vector2(r.position.x + 3, r.position.y + minf(r.size.y * 0.55, 150.0)), Vector2(r.position.x + 3, r.position.y + c + 4), Vector2(r.position.x + c + 4, r.position.y + 3),
		Vector2(r.position.x + minf(r.size.x * 0.5, 230.0), r.position.y + 3)])
	var line_ := PackedVector2Array()
	for i in path.size() - 1:
		var n := maxi(1, int(path[i].distance_to(path[i + 1]) / 16.0))
		for k in n:
			line_.append(path[i].lerp(path[i + 1], float(k) / n) + Vector2(rng.randf_range(-1.6, 1.6), rng.randf_range(-1.6, 1.6)))
	line_.append(path[path.size() - 1])
	var cracks: Array[PackedVector2Array] = []
	for i in range(2, line_.size() - 1, 4):
		var out := (r.get_center() - line_[i]).normalized().rotated(rng.randf_range(-0.7, 0.7))
		var one := PackedVector2Array([line_[i]])
		for k in 3:
			one.append(one[k] + out.rotated(rng.randf_range(-0.6, 0.6)) * rng.randf_range(4.0, 8.0))
		cracks.append(one)
	for pass_: Array in [[line, 7.5, 3.6], [GOLD[0], 5.0, 2.2], [GOLD[1], 3.6, 1.4], [GOLD[2], 1.2, 0.0]]:
		var by := Vector2(-0.6, -0.8) if pass_[2] == 0.0 else Vector2.ZERO
		for i in line_.size() - 1:
			var thin := lerpf(1.0, 0.35, absf(float(i) / (line_.size() - 1) - 0.4) * 1.6)
			_stroke(line_[i] + by, line_[i + 1] + by, pass_[0], pass_[1] * thin)
			_spot(line_[i + 1] + by, pass_[1] * thin * 0.5, pass_[0])
		if pass_[2] > 0.0:
			for one in cracks:
				for i in one.size() - 1:
					_stroke(one[i], one[i + 1], pass_[0], pass_[2] * (1.0 - i * 0.28))
