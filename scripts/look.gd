extends RefCounted
## WILDMADE'S LOOK, locked by Duff on Dec 24 2026 ("Lock that in to theres our art style for the game"): flat cartoon colour,
## tattoo dots, brush lines that draw each animal's own coat, glass in the wings, gold where animals meet.
## Every mark is read off the animal's own sheets, so it sits where that animal is and rides on the body.
##
## An animal's folder holds: pet.res, pet_0/1_color (body, head), pet_0/1_ink (r line, g pane edge, b pane, a distance from a
## join), pet_0/1_ink2 (r pen line, g comb, b shade under the next lock, a light streak), look.json (eye), and wings.res +
## wings_color if it has any.

const BODY := preload("res://shaders/pet_look.gdshader")
const LINE := preload("res://shaders/pet_line.gdshader")
const EYE := preload("res://shaders/pet_eye.gdshader")
const INK := Color(0.05, 0.04, 0.06)
## What the phone draws: name, outline round the body.  LOW drops the dots and the outline, MEDIUM only the dots.
const DETAIL := ["LOW", "MEDIUM", "FULL"]

static var _kept := {}                       # a mesh -> the same mesh that remembers its rest


## A copy of a mesh that also remembers where each point stood and faced before any bone moved it, so the ink rides on the skin.
static func with_rest(src: ArrayMesh) -> ArrayMesh:
	if _kept.has(src):
		return _kept[src]
	var out := ArrayMesh.new()
	out.blend_shape_mode = src.blend_shape_mode
	for i in src.get_blend_shape_count():
		out.add_blend_shape(src.get_blend_shape_name(i))
	var f := (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	for i in src.get_surface_count():
		var a := src.surface_get_arrays(i)
		a[Mesh.ARRAY_CUSTOM0] = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).to_byte_array().to_float32_array()
		a[Mesh.ARRAY_CUSTOM1] = (a[Mesh.ARRAY_NORMAL] as PackedVector3Array).to_byte_array().to_float32_array()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, src.surface_get_blend_shape_arrays(i), {}, f)
		out.surface_set_name(i, src.surface_get_name(i))
	_kept[src] = out
	return out


## The ink round a shape: a line with a hand in it, heavier underneath.
static func line(width: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = LINE
	for p: Array in [["width", width], ["rough", 0.12], ["low", 0.75], ["ink", INK]]:
		m.set_shader_parameter(p[0], p[1])
	return m


## Dress a body and its wings. `mark` 1 = seen up close; more for the fight camera, so dots and gold hold their size on screen.
static func dress(body: MeshInstance3D, wings: Array, folder: String, mark: float, detail: int) -> void:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(folder + "/look.json"))
	var wide := lerpf(1.0, mark, 0.5)
	for i in body.mesh.get_surface_count():
		var nm: String = body.mesh.surface_get_name(i)
		var m := ShaderMaterial.new()
		if nm == "eye":
			m.shader = EYE
			m.set_shader_parameter("iris", Color(info["iris"]))
			m.set_shader_parameter("pupil", Vector2(info["pw"], info["ph"]))
			body.set_surface_override_material(i, m)
			continue
		_body(m, mark, detail)
		if nm in ["body", "head"]:
			var s := 0 if nm == "body" else 1
			for t: String in ["color", "ink", "ink2"]:
				m.set_shader_parameter(t + "_tex", load("%s/pet_%d_%s.png" % [folder, s, t]))
			if detail > 0:
				m.next_pass = line(0.0058 * wide)
		else:
			m.set_shader_parameter("plain", true)
			if detail > 0 and nm != "whiskers":
				m.next_pass = line(0.0040 * wide)
		body.set_surface_override_material(i, m)
	for w: MeshInstance3D in wings:
		var m := ShaderMaterial.new()
		_body(m, mark, detail)
		m.set_shader_parameter("part", true)
		m.set_shader_parameter("color_tex", load(folder + "/wings_color.png"))
		m.set_shader_parameter("moth", 1.0 if info["moth"] else 0.0)
		if info["moth"]:
			m.set_shader_parameter("ink_tex", load(folder + "/wings_ink.png"))
		if detail > 0:
			m.next_pass = line(0.0048 * wide)
		w.material_override = m


static func _body(m: ShaderMaterial, mark: float, detail: int) -> void:
	m.shader = BODY
	m.set_shader_parameter("mark", mark)
	m.set_shader_parameter("detail", detail)


## Something of the place: a hill, a rock, a trunk. One flat colour in two tones, and the same line round it.
static func thing(c: Color, width := 0.0012) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/thing.gdshader")
	m.set_shader_parameter("color", c)
	var l := line(width)
	l.set_shader_parameter("rest_ok", false)
	m.next_pass = l
	return m


# Creator-only 2D equivalent of Look #6. The old creator stores shapes rather than
# species or baked sheets. Duff's Dec 25 ruling maps existing part types, never saves.
const INK_2D := Color("2f242f")
const GOLD_2D := [Color("815219"), Color("dda23c"), Color("ffe7a2")]

static func coat_2d(body: String) -> String:
	match body:
		"Bean": return "feather"
		"Slink": return "scale"
		_: return "fur"


static func tail_2d(tail: String) -> String:
	return "fur" if tail == "Puff" else "scale"


static func capsule_2d(a: Vector2, b: Vector2, width: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var angle := (b - a).angle()
	for i in range(9):
		points.append(a + Vector2.from_angle(angle + PI * 0.5 + i * PI / 8.0) * width * 0.5)
	for i in range(9):
		points.append(b + Vector2.from_angle(angle - PI * 0.5 + i * PI / 8.0) * width * 0.5)
	return points


static func _inside_2d(points: PackedVector2Array, p: Vector2, margin: float = 0.0) -> bool:
	if not Geometry2D.is_point_in_polygon(p, points):
		return false
	if margin > 0.0:
		for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			if not Geometry2D.is_point_in_polygon(p + d * margin, points):
				return false
	return true


static func _stroke_2d(canvas: CanvasItem, bounds: PackedVector2Array, points: PackedVector2Array, color: Color, width: float) -> void:
	for p in points:
		if not _inside_2d(bounds, p, width * 0.6):
			return
	canvas.draw_polyline(points, color, width, true)


## Draws coat marks inside the actual moving part silhouette, never as a screen-space
## overlay. The two flat tones, shadow dots, and material-specific brush strokes share
## the palette and pen treatment with the baked 3D look.
static func coat_shape_2d(canvas: CanvasItem, points: PackedVector2Array, color: Color, material: String) -> void:
	if points.size() < 3:
		return
	if material == "glass":
		_glass_2d(canvas, points, color)
		return
	canvas.draw_colored_polygon(points, color)
	var bounds := Rect2(points[0], Vector2.ZERO)
	for p in points:
		bounds = bounds.expand(p)
	if bounds.size.x < 6.0 or bounds.size.y < 6.0:
		return
	var mid := bounds.position.y + bounds.size.y * 0.52
	var shadow_clip := PackedVector2Array([Vector2(bounds.position.x - 1.0, mid + bounds.size.y * 0.04),
		Vector2(bounds.position.x + bounds.size.x * 0.23, mid - bounds.size.y * 0.02),
		Vector2(bounds.position.x + bounds.size.x * 0.52, mid + bounds.size.y * 0.06),
		Vector2(bounds.position.x + bounds.size.x * 0.78, mid - bounds.size.y * 0.04),
		Vector2(bounds.end.x + 1.0, mid - bounds.size.y * 0.10), bounds.end + Vector2.ONE,
		Vector2(bounds.position.x - 1.0, bounds.end.y + 1.0)])
	var shadow := color.darkened(0.20)
	for region in Geometry2D.intersect_polygons(points, shadow_clip):
		if region.size() >= 3:
			canvas.draw_colored_polygon(region, shadow)
	var line_color := color.lightened(0.40) if color.get_luminance() < 0.20 else INK_2D.lerp(color, 0.35)
	var step := clampf(minf(bounds.size.x, bounds.size.y) / 8.0, 3.4, 5.5)
	# Dots grow toward the bottom, leaving the light half quiet.
	var height := bounds.size.y
	var y := bounds.position.y + height * 0.52
	var row := 0
	while y < bounds.end.y - 1.0:
		var x := bounds.position.x + step * (0.5 if row % 2 == 0 else 1.0)
		var weight := clampf((y - mid) / maxf(height * 0.48, 1.0), 0.0, 1.0)
		var radius := lerpf(0.38, step * 0.28, weight)
		while x < bounds.end.x:
			var at := Vector2(x, y)
			if _inside_2d(points, at, radius + 0.6):
				canvas.draw_circle(at, radius, line_color.lerp(shadow, 0.26))
			x += step
		y += step
		row += 1
	if material == "horn":
		# Curved ridges, not fur on bone, beak, or spikes.
		for j in range(1, 4):
			var yy := bounds.position.y + height * float(j) / 5.0
			_stroke_2d(canvas, points, PackedVector2Array([Vector2(bounds.position.x + bounds.size.x * 0.34, yy),
				Vector2(bounds.position.x + bounds.size.x * 0.55, yy + 1.5), Vector2(bounds.position.x + bounds.size.x * 0.70, yy)]), line_color, 1.2)
		return
	# Deliberately small number of strokes: texture supports the silhouette, not a
	# uniform wallpaper. Small shapes automatically receive fewer marks.
	var cols := clampi(ceili(bounds.size.x / 11.0), 2, 9)
	var rows := clampi(ceili(bounds.size.y / 12.0), 2, 7)
	var sx := bounds.size.x / cols
	var sy := bounds.size.y / rows
	for iy in range(rows):
		for ix in range(cols):
			# Deterministic variation local to each material: no swimming or repeated stamp grid.
			var jx := sin(ix * 5.27 + iy * 3.71) * 0.17 if material == "fur" else 0.0
			var jy := cos(ix * 3.29 + iy * 4.13) * 0.16 if material == "fur" else 0.0
			var p := bounds.position + Vector2((ix + 0.50 + (0.12 if iy % 2 else 0.0) + jx) * sx, (iy + 0.55 + jy) * sy)
			var w := 0.85 if iy < rows * 0.5 else 1.35
			match material:
				"scale", "plates":
					var dx := sx * (0.46 if material == "scale" else 0.60)
					var dy := sy * 0.42
					_stroke_2d(canvas, points, PackedVector2Array([p + Vector2(0, -dy), p + Vector2(dx, 0), p + Vector2(0, dy),
						p + Vector2(-dx, 0), p + Vector2(0, -dy)]), line_color, w)
					_stroke_2d(canvas, points, PackedVector2Array([p + Vector2(0, -dy * 0.6), p + Vector2(0, dy * 0.5)]), line_color, 1.0)
				"feather":
					var feather := PackedVector2Array([p + Vector2(-sx * 0.26, -sy * 0.35), p + Vector2(-sx * 0.30, sy * 0.05),
						p + Vector2(0, sy * 0.48), p + Vector2(sx * 0.28, sy * 0.05), p + Vector2(sx * 0.25, -sy * 0.35)])
					_stroke_2d(canvas, points, feather, line_color, w)
					_stroke_2d(canvas, points, PackedVector2Array([p + Vector2(0, -sy * 0.28), p + Vector2(0, sy * 0.38)]), line_color, 1.0)
					_stroke_2d(canvas, points, PackedVector2Array([p + Vector2(-sx * 0.21, -sy * 0.06), p + Vector2(0, sy * 0.09), p + Vector2(sx * 0.21, -sy * 0.06)]), line_color, 1.0)
				_: # fur follows the coat in short sweeping, pointed locks.
					var flow := -0.23 + (float(iy) / rows) * 0.52 + jx
					var a := p + Vector2(-sx * 0.38, -sy * 0.32)
					var tip := p + Vector2(sx * 0.38, sy * flow)
					var bend := p + Vector2(-sx * 0.04, -sy * 0.02)
					_stroke_2d(canvas, points, PackedVector2Array([a, bend, tip]), line_color, w)
					_stroke_2d(canvas, points, PackedVector2Array([p + Vector2(-sx * 0.32, sy * 0.04), p + Vector2(sx * 0.03, sy * 0.20), tip]), line_color, w * 0.72)


static func _glass_2d(canvas: CanvasItem, points: PackedVector2Array, color: Color) -> void:
	# Each real wing triangle is a pane. No transparency over the creature that
	# would reveal marks beneath it; two clear flat tints give the glass its light.
	var indices := Geometry2D.triangulate_polygon(points)
	for j in range(0, indices.size(), 3):
		var pane := PackedVector2Array([points[indices[j]], points[indices[j + 1]], points[indices[j + 2]]])
		var tint := color.lightened(0.35 + 0.13 * float(int(j / 3.0) % 3)) if j % 2 == 0 else color.darkened(0.18)
		canvas.draw_colored_polygon(pane, tint)
		var rim := pane.duplicate()
		rim.append(pane[0])
		canvas.draw_polyline(rim, INK_2D, 2.4, true)
		var center := (pane[0] + pane[1] + pane[2]) / 3.0
		canvas.draw_line(center.lerp(pane[0], 0.25), center.lerp(pane[1], 0.38), tint.lightened(0.4), 1.2, true)


static func seam_2d(canvas: CanvasItem, a: Vector2, b: Vector2) -> void:
	# A short raised gold ridge and ink rim where two different materials join.
	var toward := (b - a).normalized()
	var side := toward.orthogonal()
	var ridge := PackedVector2Array([a, a.lerp(b, 0.30) + side * 1.0, a.lerp(b, 0.56) - side * 0.8, b])
	canvas.draw_polyline(ridge, INK_2D, 4.9, true)
	canvas.draw_polyline(ridge, GOLD_2D[0], 3.9, true)
	canvas.draw_polyline(ridge, GOLD_2D[1], 2.6, true)
	canvas.draw_polyline(ridge, GOLD_2D[2], 0.9, true)
	var start := a.lerp(b, 0.44)
	var end := start + side * 4.0 + toward * 1.5
	canvas.draw_polyline(PackedVector2Array([start, start + side * 2.0, end]), GOLD_2D[0], 1.3, true)


static func eye_2d(canvas: CanvasItem, center: Vector2, radius: float, iris: Color, pupil: Color, tiny: bool) -> void:
	var r := radius * (0.60 if tiny else 1.0)
	canvas.draw_circle(center, r + 1.3, INK_2D)
	canvas.draw_circle(center, r, Color("fbeccb"))
	var ic := center + Vector2(r * 0.13, 0.0)
	canvas.draw_circle(ic, r * 0.79, INK_2D)
	canvas.draw_circle(ic, r * 0.68, iris)
	for j in 8:
		var direction := Vector2.from_angle(TAU * j / 8.0)
		canvas.draw_line(ic + direction * r * 0.49, ic + direction * r * 0.66, INK_2D, 0.7, true)
	canvas.draw_circle(ic, r * 0.53, pupil)
	canvas.draw_circle(ic + Vector2(-r * 0.16, -r * 0.19), r * 0.13, Color("fbeccb"))
