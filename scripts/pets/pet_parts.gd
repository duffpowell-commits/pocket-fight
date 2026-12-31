extends RefCounted
## What each animal is known for: horns, backs, tails, faces, wings and arms, plus the claws, beaks, feathers and eyes.
## Called by pet_maker.gd with `k`, everything it knows about the body so far. Builder space: x forward, y left, z up.
## Things that grow out of the skin go into k.s (tubes and balls). Hard things go into k.hard and k.feathers.

const Maker = preload("res://scripts/pets/pet_maker.gd")
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const SIDES := [1.0, -1.0]


static func c(h: String) -> Vector3: return Maker.hexc(h)
## A point near `b`, measured in head sizes: forward, out to this side, up.
static func ah(k: Dictionary, b: Vector3, sd: float, x: float, y: float, z: float) -> Vector3: return b + k.hf * (x * k.hs) + Y * (sd * y * k.hs) + k.hu * (z * k.hs)
## A tube of horn on the head. `at` = points as [forward, out, up] from b, `r` = widths in head sizes.
static func horn(k: Dictionary, b: Vector3, sd: float, at: Array, r: Array, col: Vector3, col2: Variant = null, more := {}) -> void:
	var P: Array = []; var R: Array = []
	for q in at: P.append(ah(k, b, sd, q[0], q[1], q[2]))
	for v: float in r: R.append(v * k.hs)
	var d := {"P": P, "R": R, "col": col, "bone": 5}
	if col2 != null: d.col2 = col2
	d.merge(more, true); k.hard.append(d)
static func crown(k: Dictionary, sd: float, x: float, y: float) -> Vector3: return Maker.march(k.s, k.HP.call(x, sd * y, 0.15), (k.hu + Y * (sd * y * 1.1)).normalized())
static func snout(k: Dictionary, sd: float, x: float, y: float) -> Vector3: return Maker.march(k.s, k.HP.call(x, 0, k.zt + 0.02), (Y * sd + k.hu * y).normalized())
static func top(k: Dictionary, x: float, z: float) -> Vector3: return Maker.march(k.s, k.HP.call(x, 0, z), k.hu)
static func on_top(k: Dictionary, i: int) -> Vector3:
	var Q: PackedFloat32Array = k.Q; var a := maxi(0, i - 1) * 5; var b := mini(k.nQ - 1, i + 1) * 5
	return Vector3(Q[i * 5], 0, Q[i * 5 + 2]) - Vector3(Q[a + 2] - Q[b + 2], 0, Q[b] - Q[a]).normalized() * (Q[i * 5 + 4] * 0.8)


static func horns(k: Dictionary) -> void:
	var w = k.pet.horns; var hs: float = k.hs; var h: Dictionary = k.h; var ivory := c("efe4c8"); var ivory2 := c("d8c79a"); var tip: float = k.tipx; var zt: float = k.zt; var J := {"join": k.pet.horns != k.pet.face}
	match w:
		"deer":
			for sd: float in SIDES:
				var b := Maker.march(k.s, k.HP.call(-0.02, sd * 0.34, 0.2), (k.hu + Y * (sd * 0.45)).normalized()); var wood := c("8a6a48"); var pale := c("eadcb8"); var e := 0.8
				horn(k, b, sd, [[0, -0.05 * e, -0.15 * e], [-0.18 * e, 0.28 * e, 0.55 * e], [-0.45 * e, 0.85 * e, 1.15 * e], [-0.25 * e, 1.25 * e, 1.85 * e], [0.25 * e, 1.25 * e, 2.45 * e]], [0.108, 0.0945, 0.081, 0.0585, 0.0108], wood, pale, J)
				for q in [[[-0.16, 0.26, 0.5], [0.35, 0.35, 0.95], [0.75, 0.22, 1.35]], [[-0.42, 0.8, 1.1], [-0.75, 1.25, 1.45], [-0.7, 1.45, 1.95]], [[-0.33, 1.15, 1.62], [0.05, 0.85, 1.95], [0.22, 0.62, 2.35]]]:
					horn(k, b, sd, q.map(func(a: Array) -> Array: return [a[0] * e, a[1] * e, a[2] * e]), [0.072, 0.0522, 0.0108], wood, pale)
		"goat":
			for sd: float in SIDES:
				var b := Maker.march(k.s, k.HP.call(0.02, sd * 0.24, 0.2), (k.hu + Y * (sd * 0.3)).normalized())
				horn(k, b, sd, [[0, -0.03, -0.12], [-0.08, 0.08, 0.5], [-0.5, 0.22, 0.95], [-1.05, 0.36, 0.95], [-1.35, 0.46, 0.55]], [0.17, 0.15, 0.12, 0.08, 0.015], c("6b5842"), c("3a2d20"), {"ring": 1, "join": J.join})
		"rhino":
			for q in [[tip * 0.82, 1.55, 0.27], [tip * 0.40, 0.75, 0.20]]: horn(k, top(k, q[0], zt + 0.05), 1.0, [[-0.04, 0, -0.14], [0.04, 0, q[1] * 0.5], [-0.14, 0, q[1]]], [q[2], q[2] * 0.62, 0.02], c("6e675c"), c("9a9284"), J)
		"boar":
			for sd: float in SIDES: horn(k, snout(k, sd, tip - 0.20, -0.25), sd, [[0, -0.06, -0.02], [0.10, 0.20, 0.08], [0.10, 0.30, 0.42], [-0.10, 0.24, 0.72]], [0.10, 0.10, 0.07, 0.012], ivory, ivory2, J)
		"elephant":
			for sd: float in SIDES: horn(k, snout(k, sd, tip - 0.30, -0.5), sd, [[-0.05, -0.06, 0.0], [0.35, 0.14, -0.45], [1.05, 0.18, -0.55], [1.75, 0.06, -0.12]], [0.13, 0.125, 0.10, 0.015], ivory, ivory2, J)
		"walrus":
			for sd: float in SIDES: horn(k, k.HP.call(tip - 0.12, sd * maxf(0.16, h.mwt * 0.45), zt - 0.12), sd, [[-0.05, 0, 0.05], [0.04, 0.03, -0.55], [-0.02, 0.05, -1.15], [-0.12, 0.02, -1.60]], [0.10, 0.10, 0.075, 0.014], ivory, ivory2, J)
		"giraffe":
			for sd: float in SIDES:
				var b := crown(k, sd, -0.05, 0.26); horn(k, b, sd, [[0, -0.03, -0.1], [-0.03, 0.05, 0.30], [-0.05, 0.07, 0.52]], [0.10, 0.075, 0.085], c("b88a4c"), c("241710"), J); horn(k, b, sd, [[-0.05, 0.07, 0.50], [-0.05, 0.07, 0.62]], [0.115, 0.10], c("241710"), c("1a100a"))
		"bison":
			for sd: float in SIDES: horn(k, crown(k, sd, -0.02, 0.55), sd, [[0, -0.10, -0.10], [0, 0.32, 0.02], [0.04, 0.52, 0.36], [0.06, 0.40, 0.72]], [0.17, 0.15, 0.10, 0.015], c("4a4038"), c("17120f"), J)
		"cassowary":
			horn(k, top(k, -0.05, 0.1), 1.0, [[0.42, 0, -0.18], [0.22, 0, 0.42], [-0.18, 0, 0.70], [-0.55, 0, 0.42], [-0.66, 0, -0.18]], [0.10, 0.16, 0.19, 0.16, 0.08], c("7d6a4e"), c("4b3f30"), J)
		"beetle":
			var a := c("2e2620"); var b2 := c("5a4426"); var b := top(k, -0.05, 0.1); horn(k, b, 1.0, [[-0.25, 0, -0.2], [0.25, 0, 0.62], [1.35, 0, 1.02], [2.35, 0, 0.48]], [0.24, 0.20, 0.13, 0.05], a, b2, J); horn(k, b, 1.0, [[1.25, 0, 0.95], [1.35, 0, 0.72]], [0.09, 0.02], a, b2)
			horn(k, k.HP.call(tip - 0.1, 0, zt), 1.0, [[-0.1, 0, 0], [0.55, 0, -0.02], [1.15, 0, 0.45], [1.35, 0, 0.85]], [0.15, 0.13, 0.09, 0.02], a, b2)
		"moth", "butterfly", "bee", "mantis", "centipede":
			for sd: float in SIDES:
				var b := crown(k, sd, 0.18, 0.24); var col := c({"moth": "cdb48a", "centipede": "c8702e", "mantis": "7f9c3c"}.get(w, "2b2320")); var L: float = {"bee": 0.95, "moth": 1.05}.get(w, 1.75)
				var at: Array = [[0, -0.02, -0.05], [0.12, 0.10, 0.48], [0.55, 0.22, 0.62], [0.90, 0.30, 0.42]] if w == "bee" else [[0, -0.02, -0.05], [0.18 * L, 0.22 * L, 0.45 * L], [0.42 * L, 0.42 * L, 0.74 * L], [0.80 * L, 0.62 * L, 0.82 * L]]
				horn(k, b, sd, at, [0.045, 0.04, 0.03, 0.012] if w == "moth" else ([0.032, 0.028, 0.028, 0.028] if w == "butterfly" else [0.045, 0.036, 0.03, 0.018]), col)
				if w == "butterfly": k.hard.append({"blob": ah(k, b, sd, at[3][0], at[3][1], at[3][2]), "r": Vector3(0.10, 0.07, 0.07) * hs, "col": col, "bone": 5})
				if w == "moth":
					var P: Array = k.hard[-1].P
					for i in range(1, 10):
						var t := i / 10.0; var u := t * 3.0; var j := mini(2, int(u)); var q := Maker.cr3(P[maxi(0, j - 1)], P[j], P[j + 1], P[mini(3, j + 2)], u - j); var l := 0.34 * sin(PI * (0.12 + t * 0.8)) * hs
						for g: float in SIDES: k.hard.append({"P": [q, q + k.hf * (l * (0.55 * g + 0.25)) + Y * (sd * l * 0.35) + k.hu * (l * -0.75 * g)], "R": [0.020 * hs, 0.006 * hs], "col": col, "bone": 5})


static func back(k: Dictionary) -> void:
	var w = k.pet.back; var f: Dictionary = k.f; var Q: PackedFloat32Array = k.Q; var hard: Array = k.hard; var rng := [11]
	var rn := func() -> float: rng[0] = (rng[0] * 16807) % 2147483647; return rng[0] / 2147483647.0
	var skin := func(i: int, a: float, o: float) -> Array: # a spot on the back: i along the spine, a round it
		var m := Vector3(Q[i * 5], 0, Q[i * 5 + 2]); var n := (on_top(k, i) - m).normalized(); var d := Vector3(n.x * cos(a), sin(a), n.z * cos(a)).normalized(); return [m + Vector3(d.x * (Q[i * 5 + 4] + o), d.y * (Q[i * 5 + 3] + o), d.z * (Q[i * 5 + 4] + o)), d]
	match w:
		"shark", "orca":
			var sh: bool = w == "shark"; var b := on_top(k, k.near.call(k.mid.call(0.62 if sh else 0.58))); var z: float = 0.72 * minf(1.1, f.bl) if sh else 0.98 * minf(1.05, f.bl); var P: Array = []
			for t: float in [0.0, 0.2, 0.4, 0.6, 0.8, 1.0]: P.append(b + (Vector3(-0.23 * z * pow(t, 1.5), 0, 0.44 * z * t) if sh else Vector3(-0.16 * z * pow(t, 1.7), 0, 0.56 * z * t)))
			k.s.tube(P, [0.045, 0.028, 0.02, 0.015, 0.012, 0.008] if sh else [0.055, 0.034, 0.025, 0.018, 0.013, 0.008], ([0.25, 0.18, 0.135, 0.095, 0.055, 0.014] if sh else [0.20, 0.15, 0.115, 0.085, 0.055, 0.014]).map(func(v: float) -> float: return v * z), 9, 0.13)
		"croc":
			var i0: int = k.near.call(k.n1); var i := i0; var n: int = k.nQ
			while i < n - 5:
				var u := float(i - i0) / (n - 5 - i0); var z := 0.062 * (0.4 + 0.6 * sin(PI * minf(1.0, u * 0.9 + 0.1)))
				k.s.ball(on_top(k, i) + Vector3(-z * 0.25, 0, z * 0.5), Vector3(z * 0.85, z * 0.26, z * 0.95), Vector3(1, 0, 0.7), Z, 0.022); i += maxi(2, roundi(z * 1.75 / (k.sEnd / 76.0)))
		"zebra":
			var a: int = k.near.call(k.n3); var b: int = k.near.call(k.mid.call(0.75)); var P: Array = []; var W: Array = []; var H: Array = []
			for j in 7: P.append(on_top(k, roundi(a + (b - a) * j / 6.0)) + Z * (0.17 * 0.12)); W.append(0.03); H.append(0.17 * (0.35 + 0.55 * sin(PI * (j / 6.0 * 0.8 + 0.12))))
			k.s.tube(P, W, H, 14, 0.03, Y, "crest")
		"porcupine":
			var a: int = k.near.call(k.n2); var b: int = k.near.call(k.P0) + 2
			for j in 150:
				var i := roundi(a + (b - a) * sqrt(rn.call())); var q: Array = skin.call(i, (rn.call() - 0.5) * 2.5, -0.02); var l: float = (0.20 + 0.24 * rn.call()) * (0.5 + 0.5 * minf(1.0, float(i - a) / (b - a) * 1.6))
				hard.append({"P": [q[0], q[0] + q[1] * (l * 0.62) + Vector3(-l * 0.78, 0, l * 0.10)], "R": [0.0105, 0.0040], "col": c("231a14"), "col2": c("f0e6d2"), "bone": bone_at(k, i)})
		"thorny":
			var a: int = k.near.call(k.n3); var b := mini(k.nQ - 8, k.near.call(k.T[4])); var i := a
			while i < b:
				for g: float in [-1.15, -0.62, 0.0, 0.62, 1.15]:
					if g == 0.0 and i % 4: continue
					var u := float(i - a) / (b - a); var q: Array = skin.call(i, g + (0.18 if i % 4 else 0.0), -0.012); var l: float = (0.13 if g == 0.0 else 0.105) * (1.0 - 0.55 * maxf(0.0, u - 0.5) * 2.0) * (0.8 + 0.4 * rn.call())
					hard.append({"P": [q[0], q[0] + q[1] * (l * 0.55), q[0] + q[1] * l + Vector3(-l * 0.3, 0, 0)], "R": [0.032 * l / 0.11, 0.018 * l / 0.11, 0.003], "col": c("a86a34"), "col2": c("f3e2b8"), "bone": bone_at(k, i)})
				i += 2
		"lionfish":
			var a: int = k.near.call(k.n1); var b: int = k.near.call(k.mid.call(0.05))
			for j in 12:
				var u := j / 11.0; var i := roundi(a + (b - a) * u); var q: Vector3 = skin.call(i, 0.0, -0.02)[0]; var l := 0.42 * sin(PI * (0.18 + u * 0.72)) + 0.10; var e := q + Vector3(-0.30 * l - 0.12 * l * u, 0.05 if j % 2 else -0.05, l)
				for v in 4: hard.append({"P": [q.lerp(e, v / 4.0), q.lerp(e, (v + 1) / 4.0)], "R": [0.015 - 0.002 * v, 0.013 - 0.002 * v], "col": c("f6e8d6" if v % 2 else "a22f1f"), "bone": bone_at(k, i)})
			for sd: float in SIDES:
				for j in 7:
					var an := deg_to_rad(-28.0 + j * 20.0); var q: Vector3 = k.P1 + Vector3(0, sd * f.cw * 0.8, -0.02); var e := q + Vector3(-cos(an) * 0.42 * 0.62, sd * 0.42 * 0.62, sin(an) * 0.42)
					for v in 4: hard.append({"P": [q.lerp(e, v / 4.0), q.lerp(e, (v + 1) / 4.0)], "R": [0.013 - 0.002 * v, 0.011 - 0.002 * v], "col": c("f6e8d6" if v % 2 else "a22f1f"), "bone": 2})
		"turtle", "beetle":
			shell(k, w == "turtle")
		"frilled":
			var c0: Vector3 = k.n2.lerp(k.n3, 0.72); var ax: Vector3 = (k.hf + Vector3(0, 0, 0.15)).normalized(); var up := (Z - ax * ax.z).normalized(); var R0: float = f.nt * 0.7; var R1: float = k.hs * 2.05; var pts := PackedVector3Array(); var cl := PackedVector3Array()
			for i in 9:
				for j in 45:
					var t := i / 8.0; var a := deg_to_rad(-138.0 + 276.0 * j / 44.0); var g := 1.0 if j % 4 < 2 else -1.0; var rr := R0 + (R1 - R0) * t * (1.0 + 0.045 * g * (1.0 if t > 0.8 else 0.0)) * (1.0 - 0.18 * pow(absf(j / 22.0 - 1.0), 3.0))
					pts.append(c0 + up * (cos(a) * rr) + Y * (sin(a) * rr) + ax * (-0.16 * t * t + 0.012 * g * t)); cl.append(c("3b2415") if t > 0.90 else c("d9702c").lerp(c("f0c878"), maxf(0.0, sin(t * 15.0 + (0.6 if j % 4 < 2 else 0.0))) * 0.75))
			hard.append({"sheet": pts, "rows": 9, "cl": cl, "bone": 4, "glass": 1})


## A shell laid over the back it's on. First the skin under it is felt out, spot by spot, then a sheet is pulled tight across the bumps
## (shoulders, haunches), and the dome is raised from that. The rim turns under and into the skin all the way round, so no body, slim or wide,
## can poke through it or leave a gap below it.
static func shell(k: Dictionary, tu: bool) -> void:
	var f: Dictionary = k.f; var Q: PackedFloat32Array = k.Q; const RO := 8; const AO := 12 # rings, and spots on half a ring: the other half mirrors it
	var ic: int = k.near.call(k.mid.call(0.50)); var c0: Vector3 = Vector3(Q[ic * 5], 0, Q[ic * 5 + 2]); var rear: Vector3 = k.mid.call(0.0); var fore: Vector3 = k.mid.call(1.0); var ax := (fore - rear).normalized(); var len0: float = f.bl; var up := Y.cross(ax) * -1.0; var wide := 1.62
	var base := PackedVector3Array(); var dir := PackedVector3Array(); var skin := PackedFloat32Array()
	for i in RO + 1:
		for j in AO + 1:
			var e := PI * 0.5 * (1.0 - float(i) / RO); var a := PI * j / AO; var x := cos(e) * cos(a); var g := cos(e) * sin(a) * wide
			var m := c0 + ax * (x * len0 * (0.50 if x > 0.0 else 0.68)); var d := (up * cos(g) + Y * sin(g)).normalized(); var r: float = f.cw * 0.9
			for n in 12:
				var o := Maker.field(k.s, m + d * r); r += -o * 0.9
				if absf(o) < 0.002: break
			base.append(m); dir.append(d); skin.append(r)
	var taut := skin.duplicate()
	for n in 14:
		for i in RO + 1:
			for j in AO + 1:
				var c := i * (AO + 1) + j; var l := i * (AO + 1) + (j - 1 if j else 1); var r := i * (AO + 1) + (j + 1 if j < AO else AO - 1); var o := c + AO + 1 if i < RO else c; var u := c - AO - 1 if i else c
				taut[c] = maxf(skin[c], (taut[l] + taut[r] + taut[o] + taut[u]) * 0.25 if i < RO else (taut[l] + taut[r]) * 0.5) # the rim hugs the skin, the middle spans the bumps
	var tall: float = maxf(f.ch, maxf(f.wh, f.rh)) * (0.42 if tu else 0.26); var peak := taut[0]
	for j in AO + 1: peak = maxf(peak, taut[RO * (AO + 1) + j] * 0.97)
	peak += tall; var pts := PackedVector3Array(); var cl := PackedVector3Array(); var uv := PackedVector2Array(); var A := c("6b5630" if tu else "8a8a3c"); var E := c("b99a52" if tu else "a7a552")
	var mixed := func(arr: Variant, i: int, ti: float, j: int, tj: float) -> Variant: var a := i * (AO + 1) + j; var b := a + AO + 1; return lerp(lerp(arr[a], arr[a + 1], tj), lerp(arr[b], arr[b + 1], tj), ti)
	for i in 21:
		for j in 37:
			var u := minf(i, 19) / 19.0; var e := PI * 0.5 * (1.0 - u); var a := TAU * j / 36.0; var sd := 1.0 if j <= 18 else -1.0; var fi := minf(u * RO, RO - 0.001); var fj := minf((j if j <= 18 else 36 - j) / 18.0 * AO, AO - 0.001); var x := cos(e) * cos(a); var y := cos(e) * sin(a)
			var r: float = maxf(mixed.call(taut, int(fi), fi - int(fi), int(fj), fj - int(fj)) + 0.014, lerpf(lerpf(taut[RO * (AO + 1) + int(fj)], taut[RO * (AO + 1) + int(fj) + 1], fj - int(fj)) + 0.014, peak, pow(sin(e), 0.85))) + (0.016 * smoothstep(0.80, 0.95, u) if tu else 0.0)
			if i == 20: r = mixed.call(skin, int(fi), fi - int(fi), int(fj), fj - int(fj)) - 0.03 # the lip turns under, into the skin
			var p: Vector3 = mixed.call(base, int(fi), fi - int(fi), int(fj), fj - int(fj)) + (mixed.call(dir, int(fi), fi - int(fi), int(fj), fj - int(fj)) as Vector3).normalized() * r
			pts.append(Vector3(p.x, p.y * sd, p.z)); uv.append(Vector2(x, y) * (1.06 if i == 20 else 1.0)); cl.append(A.lerp(E, clampf(0.45 + 0.35 * sin(x * 5.0) * cos(y * 4.0), 0.0, 1.0)))
	k.hard.append({"sheet": pts, "rows": 21, "cl": cl, "uv": uv, "bone": 1, "shell": 4.0 if tu else 5.0})


## The bone that carries this spot of the spine.
static func bone_at(k: Dictionary, i: int) -> int:
	var x: float = k.Q[i * 5]
	if x < k.P0.x - 0.02: return 0
	return 3 if x > k.n1.x - 0.02 else (2 if x > (k.P0.x + k.P1.x) * 0.5 else 0)


static func tail(k: Dictionary) -> void:
	var w = k.pet.tail; var T: Array = k.T; var e: Vector3 = T[9]; var f: Dictionary = k.f
	match w:
		"orca":
			var d: Vector3 = (e - T[7]).normalized()
			for sd: float in SIDES:
				var P: Array = []
				for t: float in [0.0, 0.33, 0.66, 1.0]: P.append(e + d * (0.20 * pow(t, 1.5) - 0.02) + Y * (sd * 0.30 * t))
				k.s.tube(P, [0.085, 0.080, 0.055, 0.012], [0.032, 0.022, 0.015, 0.007], 6, 0.06, Vector3(1, 0, 0))
		"shark", "lionfish":
			var d: Vector3 = (e - T[7]).normalized()
			for q in ([[1.0, 1.0], [-1.0, 0.62]] if w == "shark" else [[1.0, 0.55], [-1.0, 0.55]]):
				var P: Array = []
				for t: float in [0.0, 0.33, 0.66, 1.0]: P.append(e + d * (0.22 * pow(t, 1.4)) + Z * (q[0] * 0.30 * q[1] * t))
				k.s.tube(P, [0.034, 0.02, 0.014, 0.007], [0.075, 0.07, 0.045, 0.012], 6, 0.06)
		"scorpion":
			for i in 8: k.hard.append({"blob": T[i + 2], "r": Vector3(0.058 - 0.002 * i, 0.060 - 0.002 * i, 0.058 - 0.002 * i), "col": c("2a2833" if i % 2 else "3a3845"), "bone": 6 + mini(7, i + 2)})
			var d: Vector3 = (e - T[8]).normalized(); var dn := (d + Vector3(0.35, 0, -0.8)).normalized(); k.hard.append({"blob": e + d * 0.05, "r": Vector3(0.072, 0.064, 0.072), "col": c("4a2f22"), "bone": 13})
			k.hard.append({"P": [e + d * 0.08, e + d * 0.14 + dn * 0.04, e + d * 0.12 + dn * 0.15], "R": [0.030, 0.020, 0.003], "col": c("4a2f22"), "col2": c("0e0b0a"), "bone": 13})
		"peacock":
			for j in 27:
				var a := deg_to_rad(-78.0 + 156.0 * j / 26.0); var d := Vector3(-0.42, sin(a), cos(a) * 0.95 + 0.10).normalized(); var v := Vector3(0.92, 0, 0.38); var nn := (v - d * v.dot(d)).normalized()
				for q in [[1.02 + 0.05 * (j % 2), 0.050, 0.0], [0.70, 0.046, 0.012]]: k.feathers.append({"o": T[1] + nn * q[2], "d": d, "n": nn, "l": q[0] * (0.80 + 0.22 * f.bl), "w": q[1], "B": c("2f8a46"), "Lt": c("8aa23a"), "Dk": c("1d4a3a"), "sh": 0.0, "j": j, "eye": 1, "bar": 0.62, "bone": 6})


static func face(k: Dictionary) -> void:
	var w: String = k.pet.face; var M: Dictionary = Maker.data.animals[w].nums.m; var hs: float = k.hs; var h: Dictionary = k.h; var tip: float = k.tipx; var zt: float = k.zt; var nose: Vector3 = k.nose; var nz: float = k.nz
	if w == "owl": horn(k, nose, 1.0, [[-0.25, 0, 0.24], [0.04, 0, 0.16], [0.17, 0, -0.08], [0.07, 0, -0.36]], [0.10, 0.15, 0.11, 0.012], c("7a5c30"), c("2a2018"))
	if M.has("beak"):
		var b: Array = M.beak; var l: float = b[0]; var d: float = b[1]; var hk: float = b[2]
		horn(k, nose, 1.0, [[-0.30, 0, 0.12], [l * 0.35, 0, 0.14], [l * 0.80, 0, 0.04 - hk * 0.10], [l, 0, -0.06 - hk * 0.62]], [d * 1.05, d * 0.95, d * 0.62, 0.02], c(b[3]), c(b[4])); horn(k, nose, 1.0, [[-0.28, 0, -0.10], [l * 0.40, 0, -0.10 - d * 0.25], [l * 0.72, 0, -0.10 - d * 0.12]], [d * 0.8, d * 0.55, 0.03], c(b[3]), c(b[4]))
	if M.get("trunk"):
		var P: Array = []; var R: Array = []
		for q in [[-0.55, 0.12, 0.50], [-0.02, -0.10, 0.40], [0.22, -0.95, 0.27], [0.10, -1.85, 0.21], [0.42, -2.35, 0.17], [0.78, -2.12, 0.13]]: P.append(k.HP.call(tip + q[0], 0, zt + q[1])); R.append(q[2] * hs)
		k.s.tube(P, R, R, 20, 0.05, Y, "trunk")
	if M.get("jaw"):
		for sd: float in SIDES: k.hard.append({"P": [k.HP.call(tip - 0.22, sd * h.mwt * 0.62, zt - 0.02), k.HP.call(tip + 0.10, sd * h.mwt * 0.74, zt - 0.05), k.HP.call(tip + 0.26, sd * 0.06, zt - 0.10)], "R": [0.075 * hs, 0.06 * hs, 0.012 * hs], "col": c("5a2a18"), "col2": c("140c09"), "bone": 5})
	if M.get("crown"):
		for j in range(-2, 3):
			var b := top(k, -0.25, 0.1); var e: Vector3 = b + k.hf * (hs * (-0.35 + j * 0.26)) + k.hu * (hs * (1.0 - 0.05 * j * j)); k.hard.append({"P": [b, e], "R": [0.022 * hs, 0.014 * hs], "col": c("1c4a8f"), "col2": c("1f8a78"), "bone": 5}); k.hard.append({"blob": e, "r": Vector3(0.11, 0.05, 0.12) * hs, "col": c("1f9a86"), "bone": 5})
	if M.get("cone"):
		var b := top(k, -0.35, 0.1); var P: Array = []
		for q in [[0.55, -0.25], [0.05, 0.12], [-0.55, 0.30], [-0.95, 0.05]]: P.append(ah(k, b, 1.0, q[0], 0, q[1]))
		k.s.tube(P, [0.16 * hs, 0.13 * hs, 0.10 * hs, 0.03 * hs], [0.16 * hs, 0.24 * hs, 0.24 * hs, 0.05 * hs], 8, 0.05)
	if M.get("horned"):
		for sd: float in SIDES: horn(k, crown(k, sd, 0.05, 0.30), sd, [[0, -0.02, -0.08], [-0.05, 0.12, 0.22], [-0.16, 0.20, 0.48]], [0.13, 0.09, 0.012], c("a86a34"), c("f3e2b8"))
	if M.get("whisk") or h.nose > 0.09 and not M.get("trunk") and not hoofed(w):
		for sd: float in SIDES: # whiskers: long and fine on most, a stiff brush on the walrus
			for j in (9 if M.get("whisk") else 4):
				if M.get("whisk"): horn(k, k.HP.call(tip + 0.06 - 0.05 * (j % 3), sd * (0.16 + 0.13 * (j % 3)), zt - 0.05 - 0.11 * (j / 3)), sd, [[0, 0, 0], [0.22, 0.20, -0.20]], [0.022, 0.008], c("f0e6d0"), c("d8caa8"))
				else: horn(k, snout(k, sd, tip - 0.10 - 0.06 * j, 0.25 - 0.16 * j), sd, [[0, 0, 0], [0.22, 0.42, 0.10 - 0.07 * j], [0.16, 0.95, -0.02 - 0.12 * j]], [0.010, 0.008, 0.003], c("f6ecd6"))
	if w == "snake":
		var b: Vector3 = k.HP.call(tip + h.mwt * 0.35, 0, zt - h.mht * 0.45); var red := c("b8324a"); k.hard.append({"P": [b + k.hf * (-0.2 * hs), b + k.hf * (0.22 * hs) - Z * (0.05 * hs), b + k.hf * (0.38 * hs) - Z * (0.1 * hs)], "R": [0.045 * hs, 0.04 * hs, 0.03 * hs], "col": red, "bone": 5})
		for sd: float in SIDES: k.hard.append({"P": [b + k.hf * (0.36 * hs) - Z * (0.095 * hs), b + k.hf * (0.52 * hs) + Vector3(0, sd * 0.08, -0.1) * hs, b + k.hf * (0.66 * hs) + Vector3(0, sd * 0.16, -0.03) * hs], "R": [0.028 * hs, 0.02 * hs, 0.005 * hs], "col": red, "bone": 5})
	if not M.has("beak") and w != "owl" and Maker.data.animals[w].nums.h.nose > 0.06: k.hard.append({"blob": nose - k.hf * (nz * 0.12) + k.hu * (nz * 0.05), "r": Vector3(nz * 0.62, nz * 0.80, nz * 0.55), "col": c({"cat": "a4583f", "rabbit": "c98a7c"}.get(w, "2a2120")), "bone": 5})
	if w != "owl" and not M.has("beak") and not M.get("bug") and not M.get("nomouth") and not M.get("trunk"): # the mouth: a line that follows the jaw
		var x0: float = tip + h.mwt * 0.3
		for sd: float in SIDES:
			var P: Array = []; var R: Array = []
			for j in 7:
				var t := j / 6.0; var o: Vector3 = k.HP.call(x0 + (0.60 - x0) * t, 0, zt - h.mht * 0.52 + t * (0.02 + h.mdrop * 0.35) + 0.13 * pow(t, 4.0))
				if Maker.field(k.s, o) > 0.0: continue
				P.append(Maker.march(k.s, o, Y * sd)); R.append(hs * 0.022)
			if P.size() > 1: k.hard.append({"P": P, "R": R, "col": c("241a1a"), "bone": 5, "line": 1})
static func hoofed(w: String) -> bool: return Maker.data.animals[w].nums.f.ungul >= 0.5


## An animal's own three colors. Pieces are built in these; the shader then turns dark, middle and light into the pet's own (made_part.gdshader).
static func raw(who: String) -> Dictionary: var q: Array = Maker.data.animals[who].nums.col; return {"base": c(q[0]), "belly": c(q[1]), "mark": c(q[2])}
static func wings(k: Dictionary) -> void:
	var w = k.pet.wings
	if w == null: return
	var f: Dictionary = k.f; var P1: Vector3 = k.P1; var P0: Vector3 = k.P0; var wb: int = k.wb; var bw := {"owl": [1.0, 0.62], "eagle": [1.16, 0.12], "vulture": [1.18, 0.05], "toucan": [0.80, 0.0]}
	match w:
		"butterfly", "moth", "bee": _sheet_wings(k, w)
		"penguin":
			for sd: float in SIDES:
				var b := Vector3(P1.x + 0.02, sd * f.cw * 0.80, P1.z + f.ch * 0.15); var far: float = maxf(f.cw * 0.80, f.rw) # it hangs clear of the flank and the haunch, or the skin would join them and tear when it folds
				k.s.tube([b + Vector3(0, -sd * 0.05, 0.02), Vector3(b.x - 0.05, sd * (f.cw * 0.80 + 0.15), b.z + 0.01), Vector3(b.x - 0.16, sd * (far + 0.27), b.z - 0.05), Vector3(b.x - 0.29, sd * (far + 0.37), b.z - 0.12)], [0.075, 0.085, 0.075, 0.034], [0.044, 0.034, 0.027, 0.020], 9, 0.05, Vector3(0.6, 0, 0.8), "wing")
		"manta":
			for sd: float in SIDES:
				var b: Vector3 = k.mid.call(0.62); k.s.tube([Vector3(b.x, sd * f.cw * 0.35, b.z), Vector3(b.x + 0.02, sd * (f.cw + 0.13), b.z + 0.08), Vector3(b.x - 0.08, sd * (f.cw + 0.34), b.z + 0.24), Vector3(b.x - 0.28, sd * (f.cw + 0.50), b.z + 0.46)], [f.bl * 0.52, f.bl * 0.44, f.bl * 0.26, 0.03], [f.wh * 0.60, 0.066, 0.046, 0.022], 14, 0.09, Vector3(1, 0, 0), "fin")
		"bat":
			for sd: float in SIDES:
				var R0 := Vector3(P1.x - 0.03, sd * f.cw * 0.55, P1.z + f.ch * 0.45); var q: float = 0.98 * maxf(0.75, f.bl + 0.08); var pt := func(x: float, y: float, z: float) -> Vector3: return R0 + Vector3(x, sd * y, z) * q
				var E: Vector3 = pt.call(-0.20, 0.24, 0.24); var K: Vector3 = pt.call(0.10, 0.46, 0.52); var tips: Array = [pt.call(0.02, 0.86, 0.98), pt.call(-0.38, 0.86, 0.72), pt.call(-0.68, 0.66, 0.36), pt.call(-0.66, 0.34, 0.02)]; var body := Vector3(P0.x + 0.06, sd * f.rw * 0.7, P0.z + f.rh * 0.35)
				var bc: Dictionary = raw("bat"); var dk: Vector3 = bc.mark.lerp(bc.base, 0.25); var mb: Vector3 = bc.mark.lerp(c("9a5a44"), 0.60); var bone := wb if sd > 0 else wb + 1
				k.s.tube([R0 + Vector3(0, -sd * f.cw * 0.25, -f.ch * 0.15), R0, E, K], [0.060, 0.050, 0.028, 0.020], [0.075, 0.060, 0.032, 0.022], 12, 0.06, Vector3(1, 0, 0), "wing"); _root_ring(k, sd, R0.lerp(E, 0.35), E - R0, 0.058)
				for t: Vector3 in tips: k.hard.append({"P": [K, K.lerp(t, 0.5) + Vector3(0, 0, 0.03), t], "R": [0.014, 0.010, 0.004], "col": dk, "bone": bone})
				k.hard.append({"P": [K, K + Vector3(0.05, 0, 0.08)], "R": [0.012, 0.002], "col": c("1a1210"), "bone": bone}); var edge: Array = tips + [body]; var pts := PackedVector3Array(); var cl := PackedVector3Array()
				for i in 11:
					var r := i / 10.0
					for s in edge.size() - 1:
						for j in 8:
							var t := j / 7.0; var a := K.lerp(R0, t) if s == 3 else K; var e: Vector3 = edge[s].lerp(edge[s + 1], t); pts.append(a.lerp(e, r * (1.0 - 0.17 * sin(PI * t))) + Vector3(0, 0, -0.03 * sin(PI * t) * sin(PI * r))); cl.append(mb.lerp(dk, 0.6 if absf(sin(r * 9.0 + t * 2.0)) < 0.12 else 0.15 * r))
				k.hard.append({"sheet": pts, "rows": 11, "cl": cl, "bone": bone, "glass": 1})
		_:
			if bw.has(w): _bird_wings(k, w, bw[w][0], bw[w][1])


## A gold cord round the root of a wing that comes from another animal.
static func _root_ring(k: Dictionary, sd: float, at: Vector3, along: Vector3, r: float) -> void:
	if k.pet.wings == (k.pet.coat if k.pet.coat else k.pet.lead): return
	var d := along.normalized(); var a := d.cross(Vector3(1, 0, 0)).normalized(); var b := d.cross(a); var P: Array = []; var R: Array = []
	for i in 13: P.append(at + (a * cos(TAU * i / 12.0) + b * sin(TAU * i / 12.0) * 1.25) * r); R.append(0.0105 + 0.004 * sin(i * 2.7))
	k.hard.append({"P": P, "R": R, "col": c("dda23c"), "gold": 1, "bone": k.wb if sd > 0 else k.wb + 1})


static func _sheet_wings(k: Dictionary, who: String) -> void:
	var f: Dictionary = k.f; var P1: Vector3 = k.P1
	var blue: Vector3 = c("1f77e0"); var K := c("0f1118"); var sky: Vector3 = c("7fc4ff"); var white := c("eef2f8"); var clear: Vector3 = c("d9d6bd"); var pale := c("f4f1e2"); var green: Vector3 = c("a5dd86"); var pink := c("b0587f")
	var z: float = (0.62 if who == "bee" else 0.86) * maxf(0.8, f.bl + 0.12)
	var fore := [[0.02, 0.02], [0.22, 0.42], [0.48, 0.86], [0.44, 1.0], [0.10, 0.92], [-0.26, 0.66], [-0.34, 0.40], [-0.12, 0.10]]
	var hind := [[-0.04, 0.02], [-0.34, 0.36], [-0.58, 0.42], [-0.74, 0.20], [-0.98, -0.18], [-1.22, -0.52], [-1.12, -0.58], [-0.80, -0.30], [-0.46, -0.12], [-0.10, -0.04]] if who == "moth" else [[-0.04, 0.02], [-0.32, 0.40], [-0.60, 0.44], [-0.72, 0.20], [-0.62, -0.06], [-0.36, -0.14], [-0.08, -0.04]]
	for sd: float in SIDES:
		var root := Vector3(P1.x - 0.02, sd * f.cw * 0.42, P1.z + f.ch * 0.74); var W := Vector3(-0.10, sd * 0.62, 0.78).normalized()
		for part in [[hind, root + Vector3(-0.03, 0, -0.01), true], [fore, root + Vector3(0.01, sd * 0.004, 0), false]]:
			var out := PackedVector2Array(); var o: Array = part[0]; var m := o.size(); var rt: Vector3 = part[1]; var pts := PackedVector3Array(); var cl := PackedVector3Array()
			for i in 31:
				var u := i / 30.0 * (m - 1); var j := mini(m - 2, int(u)); var t := u - j; var a: Array = o[maxi(0, j - 1)]; var b: Array = o[j]; var d: Array = o[j + 1]; var e: Array = o[mini(m - 1, j + 2)]
				out.append(Vector2(Maker.cr1(a[0], b[0], d[0], e[0], t), Maker.cr1(a[1], b[1], d[1], e[1], t)) * z)
			for i in 17:
				for j in 31:
					var r := i / 16.0; var t := j / 30.0; var x := out[j].x * r; var y := out[j].y * r; pts.append(rt + Vector3(1, 0, 0) * x + W * y + Vector3(0, sd * 0.05 * sin(r * 3.1), 0))
					match who:
						"butterfly": cl.append((white if sin(t * 58.0) > 0.72 and r < 0.95 else K) if r > 0.86 else blue.lerp(sky, r * 0.55))
						"moth":
							var e := Vector2(x / z - (-0.38 if part[2] else 0.10), y / z - (0.22 if part[2] else 0.62)).length(); cl.append(K if e < 0.050 else (c("f3e6b0") if e < 0.085 else (pink if not part[2] and t < 0.42 and r > 0.88 else green.lerp(c("f1f7dc"), r * 0.35))))
						_: cl.append(clear.lerp(pale, r))
			k.hard.append({"sheet": pts, "rows": 17, "cl": cl, "bone": k.wb if sd > 0 else k.wb + 1, "glass": 1, "join": k.pet.wings != (k.pet.coat if k.pet.coat else k.pet.lead)})


static func _bird_wings(k: Dictionary, who: String, size: float, bar: float) -> void:
	var f: Dictionary = k.f; var P1: Vector3 = k.P1; var z: float = size * minf(0.92, maxf(0.62, 0.50 + f.bl * 0.34)); var oc := raw(who)
	var base: Vector3 = oc.base; var lt: Vector3 = oc.belly; var dk: Vector3 = oc.mark
	for sd: float in SIDES:
		var R0 := Vector3(P1.x - 0.03, sd * f.cw * 0.55, P1.z + f.ch * 0.45); var E := R0 + Vector3(-0.17, sd * 0.20, 0.24) * z; var K := E + Vector3(0.17, sd * 0.20, 0.27) * z; var T := K + Vector3(-0.10, sd * 0.17, 0.22) * z
		k.s.tube([R0 + Vector3(0, -sd * f.cw * 0.25, -f.ch * 0.15), R0, E, K, T], [0.075, 0.062, 0.040, 0.030, 0.012], [0.095, 0.080, 0.046, 0.034, 0.012], 16, 0.075, Vector3(1, 0, 0), "wing"); _root_ring(k, sd, R0.lerp(E, 0.30), E - R0, 0.074)
		var arm := PackedVector3Array(); var kp := [R0, E, K, T]; var span := (T - R0).normalized()
		for i in 25:
			var u := i / 24.0 * 3.0; var j := mini(2, int(u)); arm.append(Maker.cr3(kp[maxi(0, j - 1)], kp[j], kp[j + 1], kp[mini(3, j + 2)], u - j))
		for row in [[17, 0, 0.074, 0.0, 0.0], [15, 1, 0.064, 0.011, 0.10], [15, 1, 0.064, -0.011, 0.10], [12, 2, 0.056, 0.021, 0.22], [12, 2, 0.056, -0.021, 0.22]]:
			for i in int(row[0]):
				var u: float = 0.02 + 0.98 * (i + 0.5) / float(row[0]); var d := Vector3(-1, sd * 0.06, -0.42).lerp(Vector3(-0.52, sd * 0.50, 0.62), pow(u, 1.25)).normalized(); var nn := d.cross(span).normalized()
				var q := u * 24.0; var j := mini(23, int(q)); var o := arm[j].lerp(arm[j + 1], q - j) + nn * (float(row[3]) * sd + (0.002 if i & 1 else -0.002))
				var l: float = 0.40 + 0.30 * sin(PI * minf(1.0, 0.12 + u * 0.72)) if row[1] == 0 else (0.28 + 0.10 * u if row[1] == 1 else 0.16)
				k.feathers.append({"o": o, "d": d, "n": nn * sd, "l": l * z, "w": row[2] * z, "B": base, "Lt": lt, "Dk": dk, "sh": row[4] * (1.0 if bar > 0.5 else 0.35), "j": i, "bar": bar, "bone": k.wb if sd > 0 else k.wb + 1})


static func arms(k: Dictionary) -> void:
	var w = k.pet.arms
	if w == null: return
	var f: Dictionary = k.f; var ch: Vector3 = k.P1 + Vector3(f.ch * 0.30, 0, -f.ch * 0.20); var z: float = maxf(0.8, f.bl + 0.12)
	for sd: float in SIDES:
		var S0 := Vector3(ch.x, sd * f.cw * 0.72, ch.z)
		var add := func(at: Array, R: Array, a: Vector3, b: Vector3, more := {}) -> void:
			var P: Array = []
			for q in at: P.append(q if q is Vector3 else Vector3(S0.x + q[0] * z, S0.y + sd * q[1] * z, maxf(0.012, S0.z + q[2] * z)))
			var d := {"P": P, "R": R, "col": a, "col2": b, "bone": 2}; d.merge(more, true); k.hard.append(d)
		match w:
			"scorpion":
				var a := c("3d3b48"); var b := c("1a1820"); var e := c("0f0d12"); add.call([[-0.05, -0.05, 0], [0.10, 0.20, 0.10], [0.34, 0.24, 0.06]], [0.034, 0.040, 0.036], a, b, {"join": true}); add.call([[0.34, 0.24, 0.06], [0.46, 0.24, 0.08], [0.60, 0.20, 0.08]], [0.050, 0.088, 0.060], a, b); add.call([[0.58, 0.23, 0.08], [0.76, 0.27, 0.10], [0.90, 0.17, 0.08]], [0.040, 0.030, 0.004], a, e); add.call([[0.56, 0.15, 0.07], [0.72, 0.09, 0.07], [0.88, 0.13, 0.07]], [0.034, 0.024, 0.004], a, e)
			"mantis":
				var a := c("9cc552"); var b := c("5f8a2c"); add.call([[-0.06, -0.06, 0], [0.14, 0.05, 0.10], [0.36, 0.07, 0.34]], [0.030, 0.034, 0.030], a, b, {"join": true}); add.call([[0.36, 0.07, 0.34], [0.50, 0.08, 0.14], [0.56, 0.07, -0.12]], [0.036, 0.044, 0.022], a, b); add.call([[0.56, 0.07, -0.12], [0.44, 0.06, 0.02], [0.38, 0.05, 0.18]], [0.022, 0.016, 0.003], b, c("2a3a14"))
				for j in 6:
					var t := j / 5.0; var x := lerpf(0.40, 0.55, t); var u := lerpf(0.27, -0.06, t); add.call([[x, 0.07, u], [x - 0.055, 0.07, u - 0.012]], [0.008, 0.001], b, c("1c2a10"))
			"shrimp":
				var a := c("2c9a72"); add.call([[-0.06, -0.06, 0], [0.16, 0.10, 0.02], [0.36, 0.12, -0.02]], [0.032, 0.036, 0.034], a, c("17506e"), {"join": true}); add.call([[0.36, 0.12, -0.02], [0.30, 0.13, 0.10], [0.42, 0.12, 0.16]], [0.040, 0.040, 0.044], a, c("e0503a")); k.hard.append({"blob": Vector3(S0.x + 0.48 * z, S0.y + sd * 0.12 * z, S0.z + 0.15 * z), "r": Vector3(0.070, 0.056, 0.062) * z, "col": c("e65a34"), "bone": 2}); add.call([[0.50, 0.12, 0.13], [0.60, 0.12, 0.05]], [0.020, 0.004], c("f2e2c4"), c("f2e2c4"))
			"octopus":
				for j in 4:
					var a: float = [0.62, 0.18, -0.22, -0.60][j]; var b := Vector3(ch.x - 0.06 - 0.13 * j, sd * f.cw * 0.55, ch.z - f.ch * 0.35); var ph := j * 0.9; var P: Array = []
					for t: float in [0.0, 0.16, 0.34, 0.52, 0.70, 0.85, 1.0]: P.append(Vector3(b.x + a * z * t + 0.05 * sin(t * 6.0 + ph), b.y + sd * (0.10 + 0.44 * t) * z + sd * 0.05 * cos(t * 7.0 + ph), maxf(0.028, b.z * (1.0 - minf(1.0, t * 2.1)) + 0.028 + ((t - 0.72) * 0.75 if t > 0.72 else 0.0))))
					add.call(P, [0.055, 0.050, 0.043, 0.035, 0.026, 0.017, 0.005], c("c65a3e"), c("eab592"), {"ring": 1, "join": true, "limb": true})
			"spider":
				for j in 2:
					var b: Vector3 = k.mid.call(0.42 if j else 0.70); var q := Vector3(b.x, sd * f.ww * 0.7, b.z + 0.02); var dx := -0.20 if j else 0.12; add.call([q, Vector3(q.x + dx * 0.4, sd * (f.ww + 0.22), b.z + 0.24), Vector3(q.x + dx * 0.9, sd * (f.ww + 0.40), b.z * 0.55), Vector3(q.x + dx * 1.2, sd * (f.ww + 0.46), 0.008)], [0.034, 0.030, 0.022, 0.008], c("5a4d46"), c("241b18"), {"join": true, "bone": 1})
			"centipede":
				for j in 9:
					var b: Vector3 = k.mid.call(maxf(0.0, 0.96 - j * 0.115)); var q := Vector3(b.x, sd * f.ww * 0.8, b.z - 0.02); var lx := 0.05 * sin(j * 1.3); add.call([q, Vector3(q.x + lx, sd * (f.ww + 0.12), b.z + 0.04), Vector3(q.x + lx * 2.0 - 0.03, sd * (f.ww + 0.20), 0.006)], [0.017, 0.014, 0.004], c("e0953a"), c("5a2212"), {"bone": 1})


# ------------------------------------------------------------------ turning hard things into triangles
static func sphere(P: PackedVector3Array, N: PackedVector3Array, I: PackedInt32Array, at: Vector3, r: Vector3, m: int) -> void:
	var s := P.size()
	for i in m + 1:
		for j in m + 1:
			var a := PI * i / m; var b := TAU * j / m; var d := Vector3(sin(a) * cos(b), sin(a) * sin(b), cos(a)); P.append(at + d * r); N.append((d / r).normalized())
	for i in m:
		for j in m:
			var a := s + i * (m + 1) + j; I.append_array(PackedInt32Array([a, a + 1, a + m + 1, a + 1, a + m + 2, a + m + 1]))


## uv2.x says how the shader draws a piece: 0 horn or claw, 1 a feather, 2 a glass wing, 3 a drawn line, 4 a turtle's shell, 5 a beetle's (their uv is the spot on the dome, -1 to 1). Plus 10 for each group that can wear its own colors: 1 wings, 2 horns, 3 back, 4 arms, 5 tail. A minus uv2.y = too thin for an outline. Color alpha is the way to a join, in tenths of a metre: the gold sits at 0.22.
static func hard_mesh(hard: Array, feathers: Array) -> Dictionary:
	var P := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var I := PackedInt32Array(); var bn := PackedInt32Array(); var hang := {}; var U := PackedVector2Array(); var K := PackedVector2Array(); var ring := 9; var n_ := 0
	var tone: Array = []; for g in 8: tone.append(PackedFloat32Array())
	var grouped := func(g: int, s0: int) -> void: # uv2.x also carries the group: kind + 10 a group
		if g == 0: return
		for i in range(s0, P.size()):
			K[i].x += 10.0 * g
			if i % 4 == 0 and C[i].a >= 0.95: tone[g].append(Maker.Rule.lab(C[i].clamp().linear_to_srgb()).x)
	for h: Dictionary in hard:
		var s0 := P.size(); n_ += 1; var id := fposmod(n_ * 0.618, 1.0); var gold: bool = h.get("join", false)
		if h.has("sheet"):
			var q: PackedVector3Array = h.sheet; var rows: int = h.rows; var m := q.size() / rows; var kind: float = h.get("shell", 2.0)
			for i in rows:
				for j in m:
					var n := (q[mini(rows - 1, i + 1) * m + j] - q[maxi(0, i - 1) * m + j]).cross(q[i * m + mini(m - 1, j + 1)] - q[i * m + maxi(0, j - 1)]); P.append(q[i * m + j]); N.append(n.normalized() if n.length() > 1e-9 else Z); var v: Vector3 = h.cl[i * m + j]; C.append(Color(v.x, v.y, v.z, clampf(i * 0.22, 0.0, 1.0) if gold else 1.0)); U.append(h.uv[i * m + j] if h.has("uv") else Vector2(float(j) / (m - 1), float(i) / (rows - 1))); K.append(Vector2(kind, id))
			for i in rows - 1:
				for j in m - 1:
					var a := s0 + i * m + j; I.append_array(PackedInt32Array([a, a + 1, a + m, a + 1, a + m + 1, a + m]) if h.has("shell") else PackedInt32Array([a, a + m, a + 1, a + 1, a + m, a + m + 1]))
		elif h.has("blob"):
			sphere(P, N, I, h.blob, h.r, 12)
			for i in P.size() - s0: C.append(Color(h.col.x, h.col.y, h.col.z)); U.append(Vector2.ZERO); K.append(Vector2(0, id))
		else:
			var kp: Array = h.P; var kr: Array = h.R; var m := kp.size(); var st := m * (3 if h.has("line") or kr[0] < 0.02 else 4); var line := PackedVector3Array(); var rad := PackedFloat32Array(); var rg := 5 if h.has("line") or kr[0] < 0.02 else ring
			if h.has("cheap"): rg = h.cheap; st = (m - 1) * int(h.get("st", 2)) # many small pieces, fewer triangles each
			for i in st + 1:
				var u := float(i) / st * (m - 1); var j := mini(m - 2, int(u)); var t := u - j; line.append(Maker.cr3(kp[maxi(0, j - 1)], kp[j], kp[j + 1], kp[mini(m - 1, j + 2)], t)); rad.append((kr[j] * (1.0 - t) + kr[j + 1] * t) * (1.0 + 0.10 * sin(i * 2.4) if h.has("ring") else 1.0))
			for i in st + 1:
				var d := (line[mini(st, i + 1)] - line[maxi(0, i - 1)]).normalized(); var A := d.cross(Y if absf(d.y) < 0.8 else Vector3(1, 0, 0)).normalized(); var E := d.cross(A); var v: Vector3 = h.col.lerp(h.col2, float(i) / st) if h.has("col2") else h.col; var al := 0.22 if h.has("gold") else (clampf((line[i] - line[0]).length() * 10.0, 0.0, 1.0) if gold else 1.0)
				for j in rg + 1:
					var a := TAU * j / rg; var o := A * cos(a) + E * sin(a); P.append(line[i] + o * (rad[i] * (1.10 if al < 0.42 and gold else 1.0))); N.append(o); C.append(Color(v.x, v.y, v.z, al)); U.append(Vector2(float(j) / rg, float(i) / st)); K.append(Vector2(3.0 if h.has("line") else 0.0, -id if rg < ring else id))
				if i > 0:
					for j in rg:
						var a := s0 + (i - 1) * (rg + 1) + j; var b := a + rg + 1; I.append_array(PackedInt32Array([a, b, a + 1, a + 1, b, b + 1]))
		for i in P.size() - s0: bn.append(h.bone)
		if h.has("limb"): # joints of its own (arm_rig.gd): `limb` is the first, on the root. Each ring hangs on the piece it's in and the ones either side, so a bend is round
			var last: int = h.P.size() - 2
			for i in P.size() - s0:
				var u: float = U[s0 + i].y * (last + 1); var j := clampi(int(u), 0, last); var t := u - j; var w := [0.5 * (1.0 - t) * (1.0 - t), 0.0, 0.5 * t * t]; w[1] = 1.0 - w[0] - w[2]
				if j == 0: w = [(1.0 - t) * (1.0 - t), 1.0 - (1.0 - t) * (1.0 - t) - w[2], w[2]] # the root itself stays on the chest
				bn[s0 + i] = h.limb + j; hang[s0 + i] = PackedFloat32Array([h.bone if j == 0 else h.limb + j - 1, w[0], h.limb + mini(j + 1, last), w[2]])
		if not h.has("gold"): grouped.call(h.get("g", 0), s0)
	for h: Dictionary in feathers:
		var o: Vector3 = h.o; var d: Vector3 = h.d; var n: Vector3 = h.n; var side := d.cross(n).normalized(); var l: float = h.l; var w0: float = h.w; var s0 := P.size(); var bb: float = h.bar; var b0: Vector3 = h.B; var lt: Vector3 = h.Lt; var dk: Vector3 = h.Dk; var sh: float = h.sh; var hb: int = h.bone; var ey: bool = h.has("eye"); var m := 14 if ey else 8; var id := fposmod(h.j * 0.618 + l, 1.0)
		for i in m + 1:
			var t := float(i) / m; var w := w0 * ((sqrt(maxf(0.0, 1.0 - pow((t - 0.86) / 0.15, 2.0))) + 0.12 if t > 0.72 else 0.30) if ey else 1.12); var q := o + d * (l * t) - n * (0.10 * l * t * t); var col := b0.lerp(dk, (1.0 if sin(t * l * 40.0 + h.j * 0.35) > 0.25 else 0.0) * bb).lerp(lt, 0.25 * bb + sh)
			for j in range(-1, 2):
				var v := col
				if ey: var e := Vector2((t - 0.86) / 0.085, j * 0.62).length(); v = c("12245e") if e < 0.45 else (c("1f9fb0") if e < 0.9 else (c("d08a34") if e < 1.35 else b0.lerp(lt, 0.3 + (0.4 if j else 0.0))))
				P.append(q + side * (j * w) + n * (-0.006 if j else 0.0)); N.append((n + side * (j * 0.45)).normalized()); C.append(Color(v.x, v.y, v.z)); bn.append(hb); U.append(Vector2(j * 0.5 + 0.5, t)); K.append(Vector2(1.5 if ey else 1.0, id))
		for i in m:
			for j in 2:
				var a := s0 + i * 3 + j; I.append_array(PackedInt32Array([a, a + 3, a + 1, a + 1, a + 3, a + 4]))
		grouped.call(h.get("g", 0), s0)
	var span := PackedVector3Array(); span.resize(8) # each group's own darkest, lightest and middle (color_rule.gd, own)
	for g in 8:
		var l: PackedFloat32Array = tone[g]
		if l.size() > 0: l.sort(); span[g] = Vector3(Maker.Rule.quant(l, 0.03), Maker.Rule.quant(l, 0.97), Maker.Rule.quant(l, 0.5))
	return {"P": P, "N": N, "C": C, "I": I, "bone": bn, "hang": hang, "uv": U, "uv2": K, "span": span}


static func eye_mesh(eyes: Array, hf: Vector3) -> Dictionary:
	var P := PackedVector3Array(); var N := PackedVector3Array(); var I := PackedInt32Array(); var gz := PackedFloat32Array(); var rn := PackedFloat32Array()
	for e in eyes:
		var s0 := P.size(); sphere(P, N, I, e.c, Vector3.ONE * e.r, 18)
		var a := acos(minf(1.0, e.d.dot(hf))); var k := minf(1.0, deg_to_rad(20.0) / maxf(a, 0.001)); var g: Vector3 = (e.d * (1.0 - k) + hf * k).normalized()
		for i in P.size() - s0: gz.append_array(PackedFloat32Array([g.x, g.y, g.z, e.sd])); rn.append_array(PackedFloat32Array([N[s0 + i].x, N[s0 + i].y, N[s0 + i].z, 0.0]))
	return {"P": P, "N": N, "I": I, "gaze": gz, "rest": rn}
