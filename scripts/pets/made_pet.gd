extends RefCounted
## Turns what pet_maker.gd grows into what the rest of the game already uses: a PetData (one mesh on the usual bones, facing -z)
## and the locked look's materials. pet_3d.gd and beast.gd walk and fight with it like with any baked pet.
##   var d := MadePet.data(PetMaker.build(recipe))
##   MadePet.dress(mesh_instance, d.get_meta("made"))

const Maker = preload("res://scripts/pets/pet_maker.gd")
const PetData = preload("res://scripts/pet_data.gd")
const PET = preload("res://shaders/made_pet.gdshader")
const PART = preload("res://shaders/made_part.gdshader")
const HAND_PET = preload("res://shaders/hand_pet.gdshader")      # the same look for hand-shaped pets: their markings keep their pattern
const HAND_PART = preload("res://shaders/hand_part.gdshader")
const SKINS := [PET, HAND_PET]
const PARTS := [PART, HAND_PART]
const EYE = preload("res://shaders/made_eye.gdshader")
const LINE = preload("res://shaders/made_line.gdshader")
const TURN := Basis(Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0))      # x forward, y left, z up -> Godot, facing -z
const F4 := Mesh.ARRAY_CUSTOM_RGBA_FLOAT
static var _grain: ImageTexture3D
static var _dots: ImageTexture


static func data(g: Dictionary) -> Resource:
	var d := PetData.new(); var mesh := ArrayMesh.new(); var turn := Transform3D(TURN, Vector3.ZERO)
	for b: Dictionary in g.bones: d.bone_names.append(b.n); d.bone_parents.append(b.p); d.bone_pos.append(TURN * (b.at as Vector3))
	var custom := (F4 << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (F4 << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) | (F4 << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT) | (F4 << Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT)
	var a := _arrays(turn, g.P, g.N, g.I); a[Mesh.ARRAY_CUSTOM0] = g.A.c0; a[Mesh.ARRAY_CUSTOM1] = g.A.c1; a[Mesh.ARRAY_CUSTOM2] = g.A.c2; a[Mesh.ARRAY_CUSTOM3] = g.A.c3; a[Mesh.ARRAY_BONES] = g.A.b; a[Mesh.ARRAY_WEIGHTS] = g.A.w
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, custom); mesh.surface_set_name(0, "body")
	var m: Dictionary = g.marks
	if m.P.size() > 0:
		a = _arrays(turn, m.P, m.N, m.I); a[Mesh.ARRAY_CUSTOM0] = m.c0; a[Mesh.ARRAY_CUSTOM1] = m.c1; a[Mesh.ARRAY_CUSTOM2] = m.c2; a[Mesh.ARRAY_CUSTOM3] = m.c3; a[Mesh.ARRAY_BONES] = m.b; a[Mesh.ARRAY_WEIGHTS] = m.w; a[Mesh.ARRAY_TEX_UV] = m.uv; a[Mesh.ARRAY_TEX_UV2] = m.uv2
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, custom); mesh.surface_set_name(mesh.get_surface_count() - 1, "marks")
	var e: Dictionary = g.extra
	if e.P.size() > 0:
		a = _arrays(turn, e.P, e.N, e.I); var c := PackedColorArray(); c.resize(e.C.size()); var rest := PackedFloat32Array(); rest.resize(e.P.size() * 4)
		for i in c.size(): var q: Color = e.C[i]; c[i] = Color(sqrt(maxf(q.r, 0.0)), sqrt(maxf(q.g, 0.0)), sqrt(maxf(q.b, 0.0)), q.a); rest[i * 4] = e.P[i].x; rest[i * 4 + 1] = e.P[i].y; rest[i * 4 + 2] = e.P[i].z
		a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_CUSTOM0] = rest; a[Mesh.ARRAY_TEX_UV] = e.uv; a[Mesh.ARRAY_TEX_UV2] = e.uv2; _stiff(a, e.bone, e.hang); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, F4 << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); mesh.surface_set_name(mesh.get_surface_count() - 1, "claws")
	e = g.eye; a = _arrays(turn, e.P, e.N, e.I); a[Mesh.ARRAY_CUSTOM0] = e.rest; a[Mesh.ARRAY_CUSTOM1] = e.gaze; var hb := PackedInt32Array(); hb.resize(e.P.size()); hb.fill(5); _stiff(a, hb)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (F4 << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (F4 << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)); mesh.surface_set_name(mesh.get_surface_count() - 1, "eye")
	d.mesh = mesh; var ankle := 0.10
	for b: Dictionary in g.bones: if b.n == "FL2": ankle = clampf((b.at as Vector3).z * 0.95, 0.06, 0.20)
	mesh.set_meta("span", g.extra.span); d.set_meta("made", {"R": g.R, "colors": g.colors, "look": g.look, "joins": g.joins, "ankle": ankle, "wing": g.wb, "hand": g.get("hand", {}), "steps": g.get("steps", []), "fan": g.get("fan", []).map(func(f: Array) -> Array: return [f[0], Transform3D(TURN, Vector3.ZERO) * (f[1] as Vector3).normalized()]), "limbs": g.limbs.map(func(l: Dictionary) -> Dictionary: return {"bone": l.bone, "at": Transform3D(TURN, Vector3.ZERO) * (l.at as PackedVector3Array), "r": l.r}), "ms": g.ms, "size": AABB(Vector3(-g.hi.y, 0, -g.hi.x), Vector3(g.hi.y - g.lo.y, g.hi.z, g.hi.x - g.lo.x))})
	return d


static func _arrays(turn: Transform3D, P: PackedVector3Array, N: PackedVector3Array, I: PackedInt32Array) -> Array:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = turn * P; a[Mesh.ARRAY_NORMAL] = turn * N; a[Mesh.ARRAY_INDEX] = I; return a
static func _stiff(a: Array, bone: PackedInt32Array, hang := {}) -> void:
	var b := PackedInt32Array(); var w := PackedFloat32Array(); b.resize(bone.size() * 4); w.resize(bone.size() * 4)
	for i in bone.size(): b[i * 4] = bone[i]; w[i * 4] = 1.0
	for i: int in hang: # point -> [the bone before, its share, the bone after, its share]
		var q: PackedFloat32Array = hang[i]; b[i * 4 + 1] = int(q[0]); w[i * 4 + 1] = q[1]; b[i * 4 + 2] = int(q[2]); w[i * 4 + 2] = q[3]; w[i * 4] = 1.0 - q[1] - q[3]
	a[Mesh.ARRAY_BONES] = b; a[Mesh.ARRAY_WEIGHTS] = w


## Puts the locked look on a grown pet. `mark` 1 is up close; the fight camera wants more (mix_look.gd). `lines` false drops the
## little marks and the outline, for a phone that struggles.
static func dress(body: MeshInstance3D, made: Dictionary, mark := 1.0, lines := true) -> void:
	var hand: Dictionary = made.get("hand", {}); var R: Dictionary = made.R; var j: Dictionary = made.joins; var v3 := func(v: Vector3) -> Vector3: return v
	for i in body.mesh.get_surface_count():
		var nm := (body.mesh as ArrayMesh).surface_get_name(i); var m := ShaderMaterial.new()
		match nm:
			"body", "marks":
				m.shader = PET if hand.is_empty() else HAND_PET; m.set_shader_parameter("marks", nm == "marks")
				for k in [["H", "head"], ["B", "body"], ["T", "tail"]]:
					var r: Dictionary = R[k[1]]; m.set_shader_parameter(k[0] + "c", Vector4(r.c.fur, r.c.scale, r.c.feather, r.c.gloss)); m.set_shader_parameter(k[0] + "p", Vector4(r.p.stripe, r.p.spot, r.p.diamond, r.p.dorsal))
				var h: Dictionary = R.head.m; m.set_shader_parameter("fq", Vector3(R.head.p.freq, R.body.p.freq, R.tail.p.freq)); m.set_shader_parameter("line", h.line); m.set_shader_parameter("facem", Vector4(h.get("disc", 0), h.get("mask", 0), h.get("patch", 0), 0)); pass
				m.set_shader_parameter("tip", R.tail.m.tip); m.set_shader_parameter("sock", R.body.m.sock); m.set_shader_parameter("joined", Vector4(j.head, j.tail, j.feet, j.ears)); m.set_shader_parameter("ankle", made.ankle)
			"claws": m.shader = PART if hand.is_empty() else HAND_PART
			"eye":
				m.shader = EYE; m.set_shader_parameter("pupil", Vector4(made.look.pw, made.look.ph, made.look.tilt, made.look.bug)); body.set_surface_override_material(i, m); continue
		if nm in ["body", "marks"]: for k: String in hand: m.set_shader_parameter(k, hand[k])
		m.set_shader_parameter("mark", mark); m.set_shader_parameter("grain_tex", grain()); m.set_shader_parameter("dot_tex", dot_sheet())
		if lines and nm != "marks":
			var l := ShaderMaterial.new(); l.shader = LINE; l.set_shader_parameter("width", (0.0066 if nm == "body" else 0.0038) * lerpf(1.0, mark, 0.5)); m.next_pass = l
		if nm == "marks" and not lines: m.shader = null
		body.set_surface_override_material(i, m)
	color(body, made.colors)


## New colors on a pet that is already standing there, at once: `c` is PetMaker.colors_of(recipe). Nothing grows again.
static func color(body: MeshInstance3D, c: Dictionary) -> void:
	for i in body.mesh.get_surface_count():
		var m := body.get_surface_override_material(i) as ShaderMaterial
		if m == null: continue
		if m.shader in SKINS:
			for k in [["H", "face"], ["B", "all"], ["T", "tail"]]: m.set_shader_parameter(k[0] + "b", c[k[1]][0]); m.set_shader_parameter(k[0] + "l", c[k[1]][1]); m.set_shader_parameter(k[0] + "m", c[k[1]][2])
			m.set_shader_parameter("pc", c.face[1])
		elif m.shader in PARTS:
			m.set_shader_parameter("gold_", c.all[1]); m.set_shader_parameter("mark_", c.all[2])
			m.set_shader_parameter("swap", swaps(c, body.mesh.get_meta("span")))
		elif m.shader == EYE: m.set_shader_parameter("iris", c.eyes[0] * 1.25)


## What each group of pieces turns its own colors into, by how light they are: 32 steps from black to white, a row a group. Alpha 0 = leave it.
## A matching group follows color_rule.gd. One the player picked colors for wears those three, whatever it was made in: a pale wing too.
static func swaps(c: Dictionary, span: PackedVector3Array) -> ImageTexture:
	var im := Image.create(32, 8, false, Image.FORMAT_RGBA8); var Rule := Maker.Rule; var row := 0
	for t: String in ["wings", "horns", "back", "arms", "tail", "arms", "back"]: # the last two: a guest's, beside the coat's own (hand_maker.gd)
		row += 1; var o := span[row]; var how: int = Maker.MATCH if row > 5 and c.how[t] == Maker.OWN else c.how[t]
		if o.y <= 0.0 or how == Maker.OWN: continue
		var three: Array = c[t].map(func(v: Vector3) -> Vector3: return Rule.lab(Maker.screen(v)))
		for x in 32:
			var l := x / 31.0; var q := Color(l * l * l, l * l * l, l * l * l).linear_to_srgb()
			if how == Maker.MATCH: q = Rule.move(q, c.rule, o)
			elif t == "horns": q = Rule.rgb((three[2] as Vector3).lerp(three[1], smoothstep(minf(o.x, o.y - 0.25), o.y, l)))
			else: q = Rule.rgb(((three[2] as Vector3).lerp(three[0], smoothstep(minf(o.x, o.z - 0.15), o.z - 0.02, l))).lerp(three[1], 0.8 * smoothstep(o.z + 0.02, maxf(o.y, o.z + 0.18), l)))
			var k := q.srgb_to_linear(); im.set_pixel(x, row, Color(sqrt(k.r), sqrt(k.g), sqrt(k.b), 1.0))
	return ImageTexture.create_from_image(im)


## Where a grown pet's raw skin shows (beast.gd): legs, neck, snout, 0 to 1.
static func set_raw(body: MeshInstance3D, raw: Vector3) -> void:
	for i in body.mesh.get_surface_count():
		var m := body.get_surface_override_material(i) as ShaderMaterial
		if m != null and m.shader in SKINS: m.set_shader_parameter("raw", raw)


## A 32-step block of random grey that tiles, so a point needs one look instead of eight sums.
static func grain() -> ImageTexture3D:
	if _grain == null:
		var rng := RandomNumberGenerator.new(); rng.seed = 24; var s: Array[Image] = []
		for z in 32:
			var b := PackedByteArray(); b.resize(1024)
			for i in 1024: b[i] = rng.randi() & 255
			s.append(Image.create_from_data(32, 32, false, Image.FORMAT_R8, b))
		_grain = ImageTexture3D.new(); _grain.create(Image.FORMAT_R8, 32, 32, 32, false, s)
	return _grain


## 12 by 12 needle points, each somewhere in its own square, as distance to the nearest one. Tiles.
static func dot_sheet() -> ImageTexture:
	if _dots == null:
		var rng := RandomNumberGenerator.new(); rng.seed = 1224; var q := PackedVector2Array(); var n := 12; var s := 10; var b := PackedByteArray(); b.resize(n * s * n * s)
		for i in n * n: q.append(Vector2(0.2 + 0.6 * rng.randf(), 0.2 + 0.6 * rng.randf()))
		for y in n * s:
			for x in n * s:
				var p := Vector2(x + 0.5, y + 0.5) / s; var cx := int(p.x); var cy := int(p.y); var d := 9.0
				for dy in range(-1, 2):
					for dx in range(-1, 2): d = minf(d, p.distance_to(q[posmod(cy + dy, n) * n + posmod(cx + dx, n)] + Vector2(cx + dx, cy + dy)))
				b[y * n * s + x] = clampi(roundi(d / 1.5 * 255.0), 0, 255)
		var im := Image.create_from_data(n * s, n * s, false, Image.FORMAT_R8, b); im.generate_mipmaps(); _dots = ImageTexture.create_from_image(im)
	return _dots
