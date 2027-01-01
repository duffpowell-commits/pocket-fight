extends RefCounted
## The coat, drawn: one small mark per lock of fur, scale or feather, lying on the skin the way the coat runs.
## The locked look (Dec 24 2026) bakes these lines into picture sheets. A pet grown on the phone has no sheets, so each
## mark is a little strip of triangles that hugs the skin and the shader draws the ink on it.
## Kinds: 0 a lock of fur (only its lines), 1 a scale, 2 a feather, 3 a crease in bare skin, 5 a loose tuft that breaks the outline.

const Maker = preload("res://scripts/pets/pet_maker.gd")
const ROWS := 4


## Which coat grows here: 0 fur, 1 scales, 2 feathers, 3 bare.
static func kind_of(c: Dictionary) -> int:
	if c.scale >= 0.4: return 1
	if c.feather >= 0.45: return 2
	return 0 if c.fur >= 0.12 else 3


static func marks(k: Dictionary, threads: bool) -> Dictionary:
	var P: PackedVector3Array = k.P; var A: Dictionary = k.A; var c1: PackedFloat32Array = A.c1; var c2: PackedFloat32Array = A.c2; var c3: PackedFloat32Array = A.c3; var c0: PackedFloat32Array = A.c0
	var kinds := {"head": kind_of(k.R.head.c), "body": kind_of(k.R.body.c), "tail": kind_of(k.R.tail.c)}; var kh: int = kinds.head; var kb: int = kinds.body; var kt: int = kinds.tail; var fh: float = k.R.head.c.fur; var fb: float = k.R.body.c.fur; var ft: float = k.R.tail.c.fur; var hs: float = k.hs
	# ---- where the marks go: spread evenly, closer together where they are small
	var seeds := PackedInt32Array(); var size := PackedFloat32Array(); var kd := PackedInt32Array(); var n := P.size(); var cell := 0.075; var grid := {}; var step := 7919
	while _gcd(step, n) != 1: step += 2
	var i := 0; var loose := 1.5 if k.rough else 1.0; var collar: float = k.get("collar", -99.0)      # a hand-shaped front animal keeps its own coat down to here
	for t in n:
		i += step
		while i >= n: i -= n
		var hd := c2[i * 4 + 3]; var tl := c3[i * 4]; var leg := c1[i * 4 + 3]; var ear := c3[i * 4 + 1]; var ey := c0[i * 4 + 3]
		if ey < 0.35: continue
		var face := hd > 0.5; var kind := kh if face or (c3[i * 4 + 2] < collar and leg < 0.5) else (kt if tl > 0.5 else kb); var fur := fh if face or c3[i * 4 + 2] < collar else (ft if tl > 0.5 else fb); var hx := c2[i * 4]; var r := 0.0; var z := 0.0
		if face and ear < 0.05 and hx > 0.55 and kind != 1: continue # the muzzle stays clean
		match kind:
			0: z = 0.112 * (0.55 + 0.55 * fur) * (1.0 - 0.48 * hd) * (1.0 - 0.34 * leg) * (1.0 - 0.35 * ear) * (1.0 + 0.30 * tl); r = z * 0.47
			1: z = 0.058 * (1.0 - 0.38 * hd) * (1.0 - 0.38 * leg) * (1.0 - 0.45 * clampf(c3[i * 4 + 3], 0.0, 1.0)); r = z * 0.80
			2: z = 0.105 * (1.0 - 0.50 * hd) * (1.0 - 0.25 * leg); r = z * 0.42
			3: z = 0.10 * (1.0 - 0.45 * hd); r = 0.125 * (1.0 - 0.30 * hd)
		r *= loose
		var p := P[i]; var gx := floori(p.x / cell); var gy := floori(p.y / cell); var gz := floori(p.z / cell); var ok := true; var w := ceili(r / cell)
		for x in range(gx - w, gx + w + 1):
			for y in range(gy - w, gy + w + 1):
				for q in range(gz - w, gz + w + 1):
					var l = grid.get((x + 512) << 20 | (y + 512) << 10 | (q + 512))
					if l != null:
						for m: int in l:
							if P[seeds[m]].distance_squared_to(p) < r * r: ok = false; break
					if not ok: break
				if not ok: break
			if not ok: break
		if not ok: continue
		var key := (gx + 512) << 20 | (gy + 512) << 10 | (gz + 512)
		if not grid.has(key): grid[key] = PackedInt32Array()
		grid[key].append(seeds.size()); seeds.append(i); size.append(z); kd.append(kind)
	# ---- loose tufts: cheeks, chest and the tail's end, big enough to cut the outline
	var ruff: float = 1.0 if fh > 0.55 else 0.0; var bib: float = 1.0 if fb > 0.55 else 0.0; var brush: float = 1.0 if ft > 0.55 else 0.0; var last := seeds.size(); var cheek: float = hs * 0.62
	for t in (n if ruff + bib + brush > 0.0 else 0):
		i += step
		while i >= n: i -= n
		var hd := c2[i * 4 + 3]; var hx := c2[i * 4]; var hy := absf(c2[i * 4 + 1]); var hz := c2[i * 4 + 2]; var z := 0.0; var p := P[i]
		if ruff > 0.0 and hd > 0.8 and c3[i * 4 + 1] < 0.02 and hx > -0.95 and hx < 0.02 and hy > 0.62 and hz < 0.10 and hz > -1.15: z = cheek
		elif bib > 0.0 and c1[i * 4 + 1] < -0.55 and hd < 0.85 and c1[i * 4 + 3] < 0.2 and hx < 0.0 and c3[i * 4] < 0.01 and hx > -2.7 and absf(c1[i * 4 + 2]) < 0.75: z = 0.135
		elif brush > 0.0 and c3[i * 4] > 0.9 and c3[i * 4 + 3] > 0.45: z = 0.10
		else: continue
		var r := z * 0.46; var ok := true
		for m in range(last, seeds.size()):
			if P[seeds[m]].distance_squared_to(p) < r * r: ok = false; break
		if ok: seeds.append(i); size.append(z); kd.append(5)
	# ---- lay each one on the skin
	var jobs := 8; var got: Array = []; got.resize(jobs); var total := seeds.size()
	Maker._run(func(j: int) -> void: got[j] = _lay(k, seeds.slice(total * j / jobs, total * (j + 1) / jobs), size.slice(total * j / jobs, total * (j + 1) / jobs), kd.slice(total * j / jobs, total * (j + 1) / jobs)), jobs, threads)
	var out := {"P": PackedVector3Array(), "N": PackedVector3Array(), "c0": PackedFloat32Array(), "c1": PackedFloat32Array(), "c2": PackedFloat32Array(), "c3": PackedFloat32Array(), "b": PackedInt32Array(), "w": PackedFloat32Array(), "uv": PackedVector2Array(), "uv2": PackedVector2Array()}
	for g in got:
		for a: String in out: out[a].append_array(g[a])
	var I := PackedInt32Array(); var per := ROWS * 2
	for m in out.P.size() / per:
		for row in ROWS - 1:
			var a: int = m * per + row * 2; I.append(a); I.append(a + 1); I.append(a + 2); I.append(a + 1); I.append(a + 3); I.append(a + 2)
	out.I = I; out.count = total
	return out


static func _gcd(a: int, b: int) -> int:
	while b != 0:
		var t := a - (a / b) * b; a = b; b = t
	return a


static func _lay(k: Dictionary, seeds: PackedInt32Array, size: PackedFloat32Array, kd: PackedInt32Array) -> Dictionary:
	var P: PackedVector3Array = k.P; var N: PackedVector3Array = k.N; var A: Dictionary = k.A; var way: PackedVector3Array = A.way; var id: PackedInt32Array = k.id; var D: PackedFloat32Array = k.D; var lo: Vector3 = k.lo; var g: float = k.g; var nx: int = k.nx; var ny: int = k.ny; var nz: int = k.nz; var Z := nx * ny
	var a0: PackedFloat32Array = A.c0; var a1: PackedFloat32Array = A.c1; var a2: PackedFloat32Array = A.c2; var a3: PackedFloat32Array = A.c3; var ab: PackedInt32Array = A.b; var aw: PackedFloat32Array = A.w
	var oP := PackedVector3Array(); var oN := PackedVector3Array(); var c0 := PackedFloat32Array(); var c1 := PackedFloat32Array(); var c2 := PackedFloat32Array(); var c3 := PackedFloat32Array(); var ob := PackedInt32Array(); var ow := PackedFloat32Array(); var uv := PackedVector2Array(); var uv2 := PackedVector2Array()
	for m in seeds.size():
		var i := seeds[m]; var z := size[m]; var kind := kd[m]; var p := P[i]; var fl := way[i]; var nn := N[i]; var rnd := fposmod(float(i) * 0.6180339, 1.0); var wide := 0.0; var from := 0.0; var long := 1.0
		if kind == 0: wide = 0.27; from = -0.42; long = 1.40
		elif kind == 1: wide = 0.56; from = -0.62; long = 1.28
		elif kind == 2: wide = 0.36; from = -0.45; long = 1.30
		elif kind == 3: wide = 0.16; from = -0.5; long = 1.0
		else: wide = 0.30; from = -0.20; long = 1.30
		if kind == 0 or kind == 5: # hair never lies quite straight
			var side0 := nn.cross(fl); fl = (fl + side0 * (rnd - 0.5) * (0.85 if kind == 5 else 0.50)).normalized()
		p += fl * (from * z); var w := z * wide; var hop := z * long / (ROWS - 1); var at := i
		for row in ROWS:
			var t := float(row) / (ROWS - 1)
			if row > 0: p += fl * hop
			# back onto the skin: down the field to where it reads zero
			for again in 2:
				var gx := clampf((p.x - lo.x) / g, 1.0, nx - 2.001); var gy := clampf((p.y - lo.y) / g, 1.0, ny - 2.001); var gz := clampf((p.z - lo.z) / g, 1.0, nz - 2.001); var x := int(gx); var y := int(gy); var q := int(gz); var fx := gx - x; var fy := gy - y; var fz := gz - q; var o := q * Z + y * nx + x
				var d := lerpf(lerpf(lerpf(D[o], D[o + 1], fx), lerpf(D[o + nx], D[o + nx + 1], fx), fy), lerpf(lerpf(D[o + Z], D[o + Z + 1], fx), lerpf(D[o + Z + nx], D[o + Z + nx + 1], fx), fy), fz)
				if absf(d) < 0.5: p -= nn * clampf(d, -0.03, 0.03)
				if again == 0: # the skin's own point nearest here lends its colors, bones and direction
					var best := -1; var bd := 1e9
					for dz in 3:
						for dy in 3:
							for dx in 3:
								var c := o + (dz - 1) * Z + (dy - 1) * nx + dx - 1
								if c < 0 or c >= id.size(): continue
								var v := id[c]
								if v >= 0:
									var e := P[v].distance_squared_to(p)
									if e < bd: bd = e; best = v
					if best >= 0: at = best; nn = N[at]
			var f2 := way[at]; fl = (fl * 0.5 + f2 * 0.5); fl -= nn * fl.dot(nn); fl = fl.normalized(); var side := nn.cross(fl).normalized(); var lift := 0.0022; var src := i if kind == 1 or kind == 2 else at
			if kind == 5: lift = 0.004 + z * (0.30 if z > 0.12 else 0.24) * t * t
			elif kind == 1 or kind == 2: lift = 0.0022 + 0.0035 * t
			for sd in 2:
				var s := 1.0 if sd == 0 else -1.0; oP.append(p + side * (w * s) + nn * lift); oN.append((nn + side * (s * (0.35 if kind == 5 else 0.12))).normalized()); uv.append(Vector2(t, s)); uv2.append(Vector2(kind, rnd))
				c0.append(p.x + side.x * w * s); c0.append(p.y + side.y * w * s); c0.append(p.z + side.z * w * s); c0.append(a0[at * 4 + 3])
				for c in 4: c1.append(a1[src * 4 + c]); c2.append(a2[src * 4 + c]); c3.append(a3[src * 4 + c]); ob.append(ab[at * 4 + c]); ow.append(aw[at * 4 + c])
	return {"P": oP, "N": oN, "c0": c0, "c1": c1, "c2": c2, "c3": c3, "b": ob, "w": ow, "uv": uv, "uv2": uv2}
