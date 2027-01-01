extends RefCounted
## GIRAFFE. Famous for: the neck, the patches, two furry knobs, long lashes on a long soft face, legs like stilts.
const Base := preload("res://scripts/pets/pet_maker.gd")
const Tools := preload("res://scripts/pets/hand/kit_tools.gd")
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const COAT := {"mark": "patch", "creep": 0.3}


static func frame() -> Dictionary:
	return {"P1": Vector3(0.36, 0, 1.15), "P0": Vector3(-0.34, 0, 0.98), "cw": 0.150, "ch": 0.225, "rw": 0.125, "rh": 0.165, "bl": 0.70, "lg": 1.02, "knee": 0.34, "wing": Vector3(0.30, 0.09, 1.25), "legs": Tools.four({"fx": 0.38, "fz": 1.02, "hx": -0.36, "hz": 0.92, "y": 0.095, "bend": 0.060, "w": [0.066, 0.050, 0.036, 0.031], "h": [0.110, 0.064, 0.040, 0.033], "foot": "hoof", "r": 0.040, "stag": 0.06}), "chest": _chest,
		"mid": [[Vector3(0.20, 0, 1.115), 0.148, 0.205], [Vector3(0.00, 0, 1.065), 0.140, 0.185], [Vector3(-0.18, 0, 1.020), 0.130, 0.170]]}
## The front half of a giraffe, standing, on a body that would lie on the ground.
static func stand(F: Dictionary) -> Dictionary:
	var G := frame(); var o := F.duplicate(); var L: Array = []
	for l in G.legs:
		if l.n[0] != "F": continue
		var q: Dictionary = l.duplicate(true)
		for i in 4: q.at[i].x += 0.10
		L.append(q)
	o.merge({"P1": Vector3(0.46, 0, 1.13), "P0": Vector3(-0.78, 0, 0.42), "cw": 0.172, "ch": 0.235, "rw": 0.122, "rh": 0.128, "bl": 1.0, "lg": 1.02, "knee": 0.34, "midx": -0.2, "wing": Vector3(0.36, 0.10, 1.22), "legs": L + Tools.ghosts(0.0, -0.74, 0.09, 0.36).slice(2), "chest": _front, "mid": [[Vector3(0.18, 0, 1.00), 0.168, 0.212], [Vector3(-0.14, 0, 0.81), 0.158, 0.180], [Vector3(-0.46, 0, 0.61), 0.142, 0.152]]}, true); return o
static func _front(k: Dictionary) -> void:
	for sd: float in [1.0, -1.0]: k.s.ball(k.P1 + Vector3(0.02, sd * 0.080, -0.08), Vector3(0.14, 0.078, 0.20), Vector3(1, 0, 0.25), Z, 0.10); k.s.ball(k.F.legs[0 if sd > 0 else 1].at[2] + Vector3(0.006, 0, 0), Vector3(0.048, 0.046, 0.058), Vector3(1, 0, 0), Z, 0.03)
static func _chest(k: Dictionary) -> void:
	for sd: float in [1.0, -1.0]:
		k.s.ball(k.P1 + Vector3(0.0, sd * 0.075, -0.07), Vector3(0.13, 0.070, 0.19), Vector3(1, 0, 0.25), Z, 0.10); k.s.ball(k.P0 + Vector3(0.0, sd * 0.070, -0.05), Vector3(0.15, 0.066, 0.16), Vector3(1, 0, -0.4), Z, 0.10)
		for i in [2, 2]: k.s.ball(k.F.legs[0 if sd > 0 else 1].at[i] + Vector3(0.006, 0, 0), Vector3(0.048, 0.046, 0.058), Vector3(1, 0, 0), Z, 0.03)     # knees like doorknobs


## However short the animal, the neck is long.
static func neck(F: Dictionary) -> Dictionary:
	var p: Vector3 = F.P1; var z: float = clampf(F.bl / 0.70, 0.78, 1.0); var w: float = clampf(F.cw / 0.15, 0.7, 1.1)
	return {"n": [p + Vector3(0.18, 0, 0.24) * z, p + Vector3(0.33, 0, 0.68) * z, p + Vector3(0.43, 0, 1.10) * z], "w": [0.085, 0.066, 0.080 * w, 0.112 * w], "h": [0.090, 0.080, 0.106 * w, 0.165 * w], "hs": 0.195, "pitch": -13.0, "set": [0.42, 0.30], "long": 1.0}


static func head(k: Dictionary) -> void:
	var M = load("res://scripts/pets/hand/hand_maker.gd"); var s: Base.Shapes = k.s; var hs: float = k.hs; var hf: Vector3 = k.hf; var hu: Vector3 = k.hu; var HP: Callable = k.HP; var hard: Array = k.hard
	s.ball(HP.call(0, 0, 0.02), Vector3(0.70, 0.47, 0.52) * hs, hf, hu, 0.05); s.ball(HP.call(0.16, 0, 0.36), Vector3(0.36, 0.27, 0.24) * hs, hf, hu, 0.05)
	s.tube([HP.call(0.10, 0, -0.04), HP.call(0.75, 0, -0.17), HP.call(1.35, 0, -0.33), HP.call(1.86, 0, -0.45)], [0.44 * hs, 0.31 * hs, 0.235 * hs, 0.25 * hs], [0.44 * hs, 0.33 * hs, 0.25 * hs, 0.22 * hs], 14, 0.04); s.ball(HP.call(1.92, 0, -0.46), Vector3(0.25, 0.27, 0.22) * hs, (hf - hu * 0.25).normalized(), hu, 0.035)
	for sd: float in [1.0, -1.0]: s.ball(HP.call(1.88, sd * 0.15, -0.33), Vector3(0.17, 0.10, 0.11) * hs, hf, hu, 0.03); s.ball(HP.call(0.10, sd * 0.27, -0.24), Vector3(0.42, 0.18, 0.36) * hs, hf, hu, 0.05)
	s.tube([HP.call(-0.10, 0, -0.38), HP.call(0.55, 0, -0.50), HP.call(1.25, 0, -0.61), HP.call(1.74, 0, -0.70)], [0.33 * hs, 0.22 * hs, 0.16 * hs, 0.17 * hs], [0.24 * hs, 0.17 * hs, 0.11 * hs, 0.10 * hs], 12, 0.018)
	M.eyes(k, 0.235, [64.0, 10.0, 0.24, 0.10, 0.03]); var er: float = k.er
	for e in k.eyes:                                           # lashes: a fan off the upper lid, longest at the back
		var c: Vector3 = e.c; var d: Vector3 = e.d; var f := hu.cross(d).normalized(); var back := -f if f.dot(hf) > 0.0 else f
		for j in 6: var t := j / 5.0; var w := lerpf(-1.05, 1.05, t); var b := c + d * (er * 0.86) + hu * (er * (0.78 - 0.24 * w * w)) + back * (er * w * 0.95); var l := er * lerpf(0.75, 1.30, t); hard.append({"P": [b - d * (er * 0.15), b + d * (l * 0.62) + hu * (l * 0.20) + back * (l * w * 0.35), b + d * (l * 0.92) + hu * (l * 0.72) + back * (l * w * 0.62)], "R": [er * 0.095, er * 0.070, er * 0.015], "col": Base.hexc("17100d"), "bone": 5, "line": 1, "cheap": 4})
	k.nose = HP.call(2.10, 0, -0.42); M.mouth(k, [[2.06, -0.60], [1.5, -0.47], [0.62, -0.32]])
	for sd: float in [1.0, -1.0]: var n := Base.march(s, HP.call(1.90, sd * 0.08, -0.33), (Y * sd + hf * 0.5 + hu * 0.25).normalized()); hard.append({"P": [n + hf * (hs * 0.09) - hu * (hs * 0.05), n + hu * (hs * 0.02), n - hf * (hs * 0.10) + hu * (hs * 0.02)], "R": [hs * 0.024, hs * 0.044, hs * 0.016], "col": Base.hexc("241a1a"), "bone": 5, "line": 1})


static func ears(k: Dictionary) -> void:
	var M = load("res://scripts/pets/hand/hand_maker.gd"); var hs: float = k.hs
	for sd: float in [1.0, -1.0]: M.ear(k, sd, Base.march(k.s, k.HP.call(-0.32, sd * 0.16, 0.14), (Y * sd + k.hu * 0.35).normalized()), (Y * (sd * 0.90) + k.hu * 0.26 - k.hf * 0.42).normalized(), (k.hf * 0.82 - k.hu * 0.30 + Y * (sd * 0.25)).normalized(), hs * 1.12, hs * 0.25, [0.42, 0.72, 1.0, 0.86, 0.48, 0.10], 0.0)


## Two knobs, thick, with a black tuft on top.
static func horns(k: Dictionary) -> void:
	var hs: float = k.hs; var hf: Vector3 = k.hf; var hu: Vector3 = k.hu; var ink := Base.hexc("1a1512")
	for sd: float in [1.0, -1.0]:
		var b := Base.march(k.s, k.HP.call(-0.06, sd * 0.20, 0.2), (hu + Y * (sd * 0.18)).normalized()); var up := (hu - hf * 0.26 + Y * (sd * 0.26)).normalized(); var top := b + up * (hs * 0.92)
		k.hard.append({"P": [b - up * (hs * 0.14), b + up * (hs * 0.30), b + up * (hs * 0.62), top], "R": [0.150 * hs, 0.105 * hs, 0.095 * hs, 0.120 * hs], "col": Base.hexc("e3b76c"), "col2": Base.hexc("9a6a34"), "bone": 5, "cheap": 7}); k.hard.append({"blob": top + up * (hs * 0.06), "r": Vector3(0.175, 0.170, 0.165) * hs, "col": ink, "bone": 5})
		for j in 7: var a := TAU * j / 7.0; var q := (hf * cos(a) + Y * sin(a)) * 0.6 + up; k.hard.append({"P": [top + up * (hs * 0.08) + q * (hs * 0.06), top + up * (hs * 0.10) + q.normalized() * (hs * 0.27)], "R": [0.045 * hs, 0.006 * hs], "col": ink, "bone": 5, "cheap": 4})


## A short stiff brush down the back of its neck.
static func neck_end(k: Dictionary) -> void:
	var M = load("res://scripts/pets/hand/hand_maker.gd"); var a: float = k.near.call(k.n3) + 1; var b: float = k.near.call(k.P1) - 1; var n := 44
	for j in n:
		var t := float(j) / (n - 1); var i := lerpf(a, b, t); var l := 0.088 * sin(PI * (0.20 + 0.72 * t)) + 0.022; var q: Array = M.spot(k, i, 0.0, -0.012); var back: Vector3 = q[2]; var side := Y * (0.012 * (1 if j % 2 else -1)); var up: Vector3 = q[1]
		if up.x > 0.0: up = -up
		k.hard.append({"P": [q[0] + side, q[0] + up * (l * 0.6) + back * (l * 0.10) + side * 1.4, q[0] + up * l + back * (l * 0.45) + side], "R": [0.021, 0.018, 0.004], "col": k.pal.dark * 0.7, "col2": k.pal.main, "bone": Tools.bone_at(k, i), "cheap": 5})


static func tail(F: Dictionary) -> Dictionary:
	return {"T": Tools.line(F.P0, [[-F.rh * 0.8, 0.03], [-F.rh * 0.8 - 0.10, -0.03], [-F.rh * 0.8 - 0.16, -0.17], [-F.rh * 0.8 - 0.17, -0.32], [-F.rh * 0.8 - 0.15, -0.46]], 1.0, 0.10), "w": Tools.ease([0.050, 0.030, 0.022, 0.018, 0.016]), "h": Tools.ease([0.060, 0.032, 0.023, 0.018, 0.016])}
static func tail_end(k: Dictionary) -> void:
	var e: Vector3 = k.T[9]
	for j in 12: var a := TAU * j / 12.0; var o := Vector3(cos(a), sin(a), 0); k.hard.append({"P": [e + Z * 0.05 + o * 0.008, e + o * 0.030 - Z * 0.06, e + o * 0.022 - Z * (0.17 + 0.03 * sin(j * 2.1))], "R": [0.014, 0.017, 0.003], "col": Base.hexc("1a1512"), "bone": 13, "cheap": 4})
