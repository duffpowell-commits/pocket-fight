extends RefCounted
## OWL. Famous for: two huge eyes in a round flat face, tufts like horns, broad round wings, feathered legs that end in hooks.
const Base := preload("res://scripts/pets/pet_maker.gd")
const Parts := preload("res://scripts/pets/pet_parts.gd")
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const COAT := {"mark": "fleck", "creep": 0.1}


## Upright on two legs.
static func frame() -> Dictionary:
	var L: Array = []
	for n in ["FL", "FR"]: var y := 0.10 if n[1] == "L" else -0.10; L.append({"n": n, "at": [Vector3(0.18, y, 0.62), Vector3(0.14, y, 0.50), Vector3(0.17, y, 0.38), Vector3(0.17, y, 0.30)]})
	for q in [["HL", 1.0, 0.035], ["HR", -1.0, -0.035]]: var y: float = q[1]; var o: float = q[2]; L.append({"n": q[0], "at": [Vector3(-0.02, y * 0.095, 0.46), Vector3(0.055 + o * 0.2, y * 0.120, 0.315), Vector3(-0.030 + o * 0.6, y * 0.125, 0.185), Vector3(0.010 + o, y * 0.125, 0.060)], "w": [0.085, 0.092, 0.062, 0.036], "h": [0.120, 0.105, 0.068, 0.038], "foot": "talon", "r": 0.062})
	return {"P1": Vector3(0.15, 0, 0.80), "P0": Vector3(-0.17, 0, 0.47), "cw": 0.205, "ch": 0.190, "rw": 0.165, "rh": 0.150, "bl": 0.46, "lg": 0.46, "knee": 0.10, "wing": Vector3(0.10, 0.14, 0.88), "legs": L, "midx": 0.12,
		"mid": [[Vector3(0.09, 0, 0.72), 0.215, 0.205], [Vector3(0.01, 0, 0.63), 0.210, 0.200], [Vector3(-0.08, 0, 0.55), 0.195, 0.180]]}


## Its hind legs on somebody else's body: feather trousers down to the hocks, then hooks.
static func hind(F: Dictionary) -> Array:
	var L: Array = []; var p: Vector3 = F.P0; var h: float = p.z
	for q in [["HL", 1.0, -0.05], ["HR", -1.0, 0.07]]:
		var y: float = q[1] * clampf(F.rw / 0.17, 1.0, 1.35); var o: float = q[2]; L.append({"n": q[0], "at": [Vector3(p.x + 0.02, y * 0.080, h * 0.90), Vector3(p.x + 0.095 + o * 0.2, y * 0.118, h * 0.62), Vector3(p.x - 0.070 + o * 0.6, y * 0.125, h * 0.345), Vector3(p.x - 0.015 + o, y * 0.125, 0.066)], "w": [0.080, 0.092, 0.064, 0.034], "h": [0.135, 0.115, 0.074, 0.036], "foot": "talon", "r": 0.070})
	return L


static func neck(F: Dictionary) -> Dictionary:
	var p: Vector3 = F.P1; return {"n": [p + Vector3(0.05, 0, 0.09), p + Vector3(0.08, 0, 0.17), p + Vector3(0.10, 0, 0.25)], "w": [0.14, 0.145, 0.15, 0.16], "h": [0.13, 0.135, 0.14, 0.155], "hs": 0.205, "pitch": -3.0, "set": [0.20, 0.25]}


static func head(k: Dictionary) -> void:
	var M = load("res://scripts/pets/hand/hand_maker.gd"); var s: Base.Shapes = k.s; var hs: float = k.hs; var hf: Vector3 = k.hf; var hu: Vector3 = k.hu; var HP: Callable = k.HP
	s.ball(HP.call(-0.05, 0, 0.02), Vector3(0.80, 1.12, 0.92) * hs, hf, hu, 0.05); s.ball(HP.call(0.30, 0, -0.06), Vector3(0.46, 1.16, 0.90) * hs, hf, hu, 0.05); s.ball(HP.call(0.62, 0, 0.12), Vector3(0.20, 0.16, 0.52) * hs, hf, hu, 0.05)
	M.eyes(k, 0.36, [20.0, 3.0, 0.20, 0.44, 0.06]); k.nose = HP.call(0.95, 0, -0.25); var b: Vector3 = HP.call(0.74, 0, -0.14); var a := Base.hexc("8a6a34"); var z := Base.hexc("2a2018")
	k.hard.append({"P": [b + hu * (0.20 * hs) - hf * (0.10 * hs), b + hf * (0.20 * hs) + hu * (0.04 * hs), b + hf * (0.27 * hs) - hu * (0.24 * hs), b + hf * (0.10 * hs) - hu * (0.52 * hs)], "R": [0.07 * hs, 0.150 * hs, 0.110 * hs, 0.012 * hs], "col": a, "col2": z, "bone": 5})


## The two tufts.
static func ears(k: Dictionary) -> void:
	var M = load("res://scripts/pets/hand/hand_maker.gd"); var hs: float = k.hs
	for sd: float in [1.0, -1.0]:
		var up: Vector3 = (k.hu * 0.80 + Y * (sd * 0.62) - k.hf * 0.12).normalized(); M.ear(k, sd, Base.march(k.s, k.HP.call(0.06, sd * 0.45, 0.2), (k.hu + Y * (sd * 0.6)).normalized()), up, (k.hf * 0.9 + Y * (sd * 0.3)).normalized(), hs * 0.95, hs * 0.24, [1.0, 1.0, 0.80, 0.52, 0.26, 0.05], 0.16, 0.13)


static func tail(F: Dictionary) -> Dictionary: # short and broad, under a fan
	var p: Vector3 = F.P0; var T: Array = []
	for i in 10: var t := i / 9.0; T.append(p + Vector3(-F.rh * 0.75 - 0.24 * t, 0, 0.02 - 0.10 * t))
	return {"T": T, "w": [0.12, 0.11, 0.105, 0.10, 0.095, 0.09, 0.08, 0.07, 0.055, 0.03], "h": [0.11, 0.095, 0.080, 0.066, 0.054, 0.044, 0.036, 0.029, 0.022, 0.014]}
static func tail_end(k: Dictionary) -> void:
	var oc := Parts.raw("owl"); var o: Vector3 = k.T[4]; var b: Vector3 = ((k.T[8] as Vector3) - (k.T[3] as Vector3)).normalized(); var up := Vector3(-b.z, 0, b.x) * (1.0 if b.x > 0 else -1.0)
	for r in 2:
		for j in 9: var a := deg_to_rad(-34.0 + 8.5 * j); var d := (b * cos(a) + Y * sin(a)).normalized(); k.feathers.append({"o": o + up * (0.018 - 0.022 * r) + Y * (sin(a) * 0.05), "d": d, "n": up, "l": 0.34 if r == 0 else 0.42, "w": 0.052, "B": oc.base, "Lt": oc.belly, "Dk": oc.mark, "sh": 0.1 if r == 0 else 0.0, "j": j, "bar": 0.9, "bone": 9})


## Wide, round-ended and barred, held half open: from the side they're the biggest thing on the pet.
static func wings(k: Dictionary) -> void:
	var F: Dictionary = k.F; var oc := Parts.raw("owl"); var z: float = 1.0; var R: Vector3 = F.wing
	for sd: float in [1.0, -1.0]:
		var R0 := R * Vector3(1, sd, 1); var E := R0 + Vector3(-0.20, sd * 0.20, 0.22) * z; var K := E + Vector3(0.15, sd * 0.24, 0.32) * z; var T := K + Vector3(-0.16, sd * 0.16, 0.24) * z; var bone: int = k.wb if sd > 0 else k.wb + 1
		k.s.tube([R0 + Vector3(0, -sd * 0.05, -0.04), R0, E, K, T], [0.085, 0.072, 0.050, 0.038, 0.014], [0.105, 0.090, 0.056, 0.042, 0.014], 16, 0.07, Vector3(1, 0, 0), "wing"); Parts._root_ring(k, sd, R0.lerp(E, 0.30), E - R0, 0.084)
		var arm := PackedVector3Array(); var kp := [R0, E, K, T]; var span := (T - R0).normalized()
		for i in 25: var u := i / 24.0 * 3.0; var j := mini(2, int(u)); arm.append(Base.cr3(kp[maxi(0, j - 1)], kp[j], kp[j + 1], kp[mini(3, j + 2)], u - j))
		for row in [[15, 0, 0.104, 0.0, 0.0], [12, 1, 0.088, 0.013, 0.10], [12, 1, 0.088, -0.013, 0.10], [10, 2, 0.074, 0.026, 0.22], [10, 2, 0.074, -0.026, 0.22]]:
			for i in int(row[0]):
				var u: float = 0.02 + 0.98 * (i + 0.5) / float(row[0]); var d := Vector3(-1, sd * 0.06, -0.50).lerp(Vector3(-0.42, sd * 0.42, 0.80), pow(u, 1.35)).normalized(); var nn := d.cross(span).normalized(); var q := u * 24.0; var j := mini(23, int(q)); var o := arm[j].lerp(arm[j + 1], q - j) + nn * (float(row[3]) * sd + (0.002 if i & 1 else -0.002))
				var l: float = 0.56 + 0.26 * sin(PI * minf(1.0, 0.10 + u * 0.74)) if row[1] == 0 else (0.38 + 0.12 * u if row[1] == 1 else 0.21); k.feathers.append({"o": o, "d": d, "n": nn * sd, "l": l * z, "w": row[2] * z, "B": oc.base, "Lt": oc.belly, "Dk": oc.mark, "sh": row[4], "j": i, "bar": 1.0, "bone": bone})
