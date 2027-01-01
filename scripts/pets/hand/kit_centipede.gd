extends RefCounted
## CENTIPEDE. Famous for: a back of overlapping plates, a row of legs down each side, long feelers, one long pair of legs trailing behind.
const Base := preload("res://scripts/pets/pet_maker.gd")
const Tools := preload("res://scripts/pets/hand/kit_tools.gd")
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const COAT := {"mark": "band", "creep": 0.15}


static func frame() -> Dictionary:
	return {"P1": Vector3(0.62, 0, 0.36), "P0": Vector3(-0.72, 0, 0.17), "cw": 0.150, "ch": 0.105, "rw": 0.135, "rh": 0.090, "bl": 1.30, "lg": 0.0, "wing": Vector3(0.52, 0.08, 0.44), "legs": Tools.ghosts(0.50, -0.70, 0.12, 0.16), "midx": -0.05,
		"mid": [[Vector3(0.36, 0, 0.215), 0.160, 0.105], [Vector3(0.02, 0, 0.170), 0.165, 0.100], [Vector3(-0.34, 0, 0.165), 0.155, 0.096]]}


static func neck(F: Dictionary) -> Dictionary:
	var p: Vector3 = F.P1; var z: float = clampf(F.cw / 0.15, 0.8, 1.2); return {"n": [p + Vector3(0.09, 0, 0.09), p + Vector3(0.16, 0, 0.17), p + Vector3(0.24, 0, 0.23)], "w": [0.10, 0.115, 0.125 * z, 0.14 * z], "h": [0.07, 0.080, 0.088, 0.098], "hs": 0.170, "pitch": -12.0, "set": [0.38, 0.06]}


static func head(k: Dictionary) -> void: # a flat round shield with two great hooks under it
	var M = load("res://scripts/pets/hand/hand_maker.gd"); var s: Base.Shapes = k.s; var hs: float = k.hs; var hf: Vector3 = k.hf; var hu: Vector3 = k.hu; var HP: Callable = k.HP; var a := Base.hexc("8a3a1c"); var b := Base.hexc("140c09")
	s.ball(HP.call(0.10, 0, 0.0), Vector3(0.95, 0.90, 0.40) * hs, hf, hu, 0.05); s.ball(HP.call(0.55, 0, -0.10), Vector3(0.48, 0.60, 0.30) * hs, hf, hu, 0.05); M.eyes(k, 0.155, [44.0, 26.0, 0.50, 0.24, 0.02]); k.nose = HP.call(1.05, 0, -0.05)
	for sd: float in [1.0, -1.0]:
		k.hard.append({"P": [HP.call(0.05, sd * 0.62, -0.24), HP.call(0.62, sd * 0.98, -0.34), HP.call(1.22, sd * 0.86, -0.42), HP.call(1.62, sd * 0.24, -0.46)], "R": [0.20 * hs, 0.235 * hs, 0.150 * hs, 0.012 * hs], "col": a, "col2": b, "bone": 5, "cheap": 8}); k.hard.append({"P": [HP.call(0.90, sd * 0.24, -0.22), HP.call(1.12, sd * 0.30, -0.30), HP.call(1.26, sd * 0.14, -0.40)], "R": [0.09 * hs, 0.08 * hs, 0.015 * hs], "col": a, "col2": b, "bone": 5, "cheap": 5})


static func horns(k: Dictionary) -> void: # feelers in many short pieces
	var hs: float = maxf(k.hs, 0.17); var hf: Vector3 = k.hf; var hu: Vector3 = k.hu
	for sd: float in [1.0, -1.0]:
		var b := Base.march(k.s, k.HP.call(0.36, sd * 0.24, 0.1), (hu + hf * 0.3 + Y * (sd * 0.35)).normalized()); var last := b; var n := 11
		for j in n: var t := float(j + 1) / n; var e := b + hf * (hs * (0.35 * t + 1.75 * t * t)) + Y * (sd * hs * (1.15 * t)) + hu * (hs * (2.0 * t - 1.25 * t * t)); var r := hs * lerpf(0.075, 0.030, t); k.hard.append({"P": [last, last.lerp(e, 0.6), e], "R": [r * 0.72, r * 1.10, r * 0.95], "col": Base.hexc("d2702c"), "col2": Base.hexc("8a3a1c"), "bone": 5, "cheap": 5}); last = e


## Plates and legs along whatever body it's on, from behind the shoulders to the root of the tail.
static func arms(k: Dictionary) -> void:
	var F: Dictionary = k.F; var own: bool = k.pet.lead == "centipede"; var i0: float = k.near.call(k.P1) - (4.0 if own else -1.0); var i1: float = k.near.call(k.T[1]); var n := 13 if own else 11; var M = load("res://scripts/pets/hand/hand_maker.gd"); var at: Array = []; var a := Base.hexc("b8602a"); var bare: bool = k.pet.names.has("turtle")
	for j in n:
		var b := lerpf(i0, i1, float(j) / n); var e := lerpf(i0, i1, float(j + 1) / n) + 1.5; var big := lerpf(1.0, 0.68, float(j) / n); at.append(lerpf(b, e, 0.55))
		if bare: continue
		var pts := PackedVector3Array(); var cl := PackedVector3Array(); var uv := PackedVector2Array(); var rows := 6; var cols := 15
		for r in rows:
			var t := float(r) / (rows - 1)
			for c in cols:
				var u := float(c) / (cols - 1) * -2.0 + 1.0; var au := absf(u); var tt := t + 0.20 * au * au * t; var lift := (0.010 + 0.050 * t * t * (1.0 - 0.25 * au)) * big + 0.030 * big * smoothstep(0.72, 1.0, au) * (0.3 + t)
				if r == 0: lift = -0.010
				pts.append(M.spot(k, lerpf(b, e, tt), u * deg_to_rad(110.0), lift)[0]); uv.append(Vector2(u, t)); cl.append(a)
		k.hard.append({"sheet": pts, "rows": rows, "cl": cl, "uv": uv, "bone": Tools.bone_at(k, (b + e) * 0.5), "shell": 6.0})
	rows_of_legs(k, at.slice(1, n - 1), 10 if own else 9, Base.hexc("e6a656"), Base.hexc("b8602a"), Base.hexc("4a1e12"), 1.0, true)
static func hind(F: Dictionary) -> Array: return Tools.ghosts(F.P1.x, F.P0.x, 0.09, 0.36).slice(2)


## Jointed legs in pairs, at these places on the spine. hand_pet.gd steps them in a wave.
static func rows_of_legs(k: Dictionary, at: Array, pairs: int, c0: Vector3, c1: Vector3, c2: Vector3, wide: float, trail: bool) -> void:
	var M = load("res://scripts/pets/hand/hand_maker.gd"); var had: int = k.steps.size() / 2      # a scorpion with a centipede in it has both: no two bones may have one name
	for j in pairs + (1 if trail else 0):
		var last := j == pairs; var i: float = at[mini(j, at.size() - 1)]; var f := float(j) / maxf(1.0, pairs - 1)
		for sd: float in [1.0, -1.0]:
			var q: Array = M.spot(k, i, sd * deg_to_rad(103.0), -0.018); var r: Vector3 = q[0]; var h := r.z; var par := Tools.bone_at(k, i); var w := (0.13 + 0.13 * h) * wide; var P: Array; var R: Array; var b := lerpf(0.031, 0.022, f) * (1.0 if wide <= 1.0 else 1.15); var fan := lerpf(0.05, -0.10, f) * (0.35 + h) * (1.0 if wide <= 1.0 else 2.6)
			if last: P = [r, r + Vector3(-0.17, sd * 0.15, 0.15), r + Vector3(-0.44, sd * 0.30, 0.13), Vector3(r.x - 0.74, r.y + sd * 0.40, maxf(0.02, r.z - 0.09 - h * 0.4))]; R = [0.026, 0.028, 0.019, 0.004]
			else: P = [r, r + Vector3(fan * 0.35 + 0.01, sd * w, 0.060 + 0.05 * h + 0.05 * (wide - 1.0)), Vector3(r.x + fan * 0.9, r.y + sd * (w + 0.11 * wide), h * 0.44), Vector3(r.x + fan * 1.25 - 0.045, r.y + sd * (w + 0.09 * wide), 0.004)]; R = [b, b * 1.10, b * 0.74, 0.004]
			var first: int = k.bones.size()
			for v in 3: k.bones.append({"n": "leg%d%s%d" % [had + j, "L" if sd > 0 else "R", v], "p": par if v == 0 else first + v - 1, "at": P[v]})
			for v in 3:
				var A: Vector3 = P[v]; var B: Vector3 = P[v + 1]; var bow := Vector3(0, sd * 0.10, 0.02) * A.distance_to(B) * (1.0 if v == 2 else 0.35)
				k.hard.append({"P": [A - (B - A).normalized() * (R[v] * 0.5), A.lerp(B, 0.14) + bow * 0.5, A.lerp(B, 0.55) + bow, B], "R": [R[v] * 0.55, R[v] * 1.14, lerpf(R[v], R[v + 1], 0.5) * 0.92, R[v + 1] * 0.80], "col": c0 if v < 2 else c1, "col2": c1 if v < 2 else c2, "bone": first + v, "cheap": 5})
			k.steps.append({"bone": first, "par": par, "at": P, "wave": j / float(maxi(1, pairs)), "sd": sd, "trail": last})


static func tail(F: Dictionary) -> Dictionary: # it tapers off flat
	return {"T": Tools.line(F.P0, [[-F.rh * 0.9, -0.01], [-F.rh * 0.9 - 0.12, -0.02], [-F.rh * 0.9 - 0.24, 0.0], [-F.rh * 0.9 - 0.34, 0.03]], 1.0, 0.09), "w": Tools.ease([minf(F.rw, 0.13) * 0.95, 0.10, 0.075, 0.03]), "h": Tools.ease([minf(F.rh, 0.10) * 0.95, 0.07, 0.05, 0.025])}
static func tail_end(k: Dictionary) -> void: # two long feelers behind, too
	for sd: float in [1.0, -1.0]: var e: Vector3 = k.T[8]; k.hard.append({"P": [e, e + Vector3(-0.14, sd * 0.07, 0.10), e + Vector3(-0.32, sd * 0.13, 0.09), e + Vector3(-0.50, sd * 0.17, -0.02)], "R": [0.026, 0.026, 0.018, 0.004], "col": Base.hexc("d2702c"), "col2": Base.hexc("4a1e12"), "bone": 13, "cheap": 6})
