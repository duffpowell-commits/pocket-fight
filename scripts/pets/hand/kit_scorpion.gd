extends RefCounted
## SCORPION. Famous for: a tail of beads that arches right over its back to a sting, and two great claws held out in front.
const Base := preload("res://scripts/pets/pet_maker.gd")
const Tools := preload("res://scripts/pets/hand/kit_tools.gd")
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const COAT := {"mark": "band", "creep": 0.1}


static func frame() -> Dictionary:
	return {"P1": Vector3(0.28, 0, 0.27), "P0": Vector3(-0.36, 0, 0.27), "cw": 0.185, "ch": 0.105, "rw": 0.150, "rh": 0.095, "bl": 0.64, "lg": 0.0, "wing": Vector3(0.20, 0.10, 0.36), "legs": Tools.ghosts(0.30, -0.32, 0.14, 0.24), "midx": 0.0, "chest": _legs,
		"mid": [[Vector3(0.13, 0, 0.280), 0.210, 0.115], [Vector3(-0.04, 0, 0.285), 0.215, 0.118], [Vector3(-0.21, 0, 0.280), 0.195, 0.110]]}
static func _legs(k: Dictionary) -> void: k.later.append(_walk)
static func _walk(k: Dictionary) -> void:
	var a: float = k.near.call(k.P1); var b: float = k.near.call(k.P0); load("res://scripts/pets/hand/kit_centipede.gd").rows_of_legs(k, [lerpf(a, b, 0.05), lerpf(a, b, 0.32), lerpf(a, b, 0.60), lerpf(a, b, 0.88)], 4, k.pal.light, k.pal.main, k.pal.dark, 1.7, false)


static func neck(F: Dictionary) -> Dictionary: # none: the face is the front of its shield
	var p: Vector3 = F.P1; var z: float = clampf(F.cw / 0.185, 0.7, 1.1); return {"n": [p + Vector3(0.07, 0, 0.02), p + Vector3(0.13, 0, 0.04), p + Vector3(0.18, 0, 0.055)], "w": [0.12 * z, 0.15 * z, 0.165 * z, 0.178 * z], "h": [0.07, 0.085, 0.092, 0.10], "hs": 0.170, "pitch": -4.0, "set": [0.30, 0.05]}


static func head(k: Dictionary) -> void:
	var M = load("res://scripts/pets/hand/hand_maker.gd"); var s: Base.Shapes = k.s; var hs: float = k.hs; var hf: Vector3 = k.hf; var hu: Vector3 = k.hu; var HP: Callable = k.HP; var a := k.pal.light as Vector3; var b := Base.hexc("0f0d12")
	s.ball(HP.call(0.05, 0, 0.0), Vector3(0.95, 0.98, 0.48) * hs, hf, hu, 0.05); s.ball(HP.call(0.62, 0, -0.04), Vector3(0.36, 0.80, 0.34) * hs, hf, hu, 0.05)
	for sd: float in [1.0, -1.0]: s.ball(HP.call(0.42, sd * 0.24, 0.34), Vector3(0.24, 0.17, 0.16) * hs, hf, hu, 0.04)
	M.eyes(k, 0.150, [34.0, 24.0, 0.42, 0.24, 0.24]); k.nose = HP.call(1.05, 0, -0.05)
	for sd: float in [1.0, -1.0]: # jaws like small pliers
		k.hard.append({"P": [HP.call(0.70, sd * 0.22, -0.14), HP.call(1.08, sd * 0.30, -0.18), HP.call(1.34, sd * 0.20, -0.30)], "R": [0.17 * hs, 0.19 * hs, 0.03 * hs], "col": a, "col2": b, "bone": 5, "cheap": 7}); k.hard.append({"P": [HP.call(1.02, sd * 0.42, -0.16), HP.call(1.26, sd * 0.40, -0.18), HP.call(1.42, sd * 0.26, -0.26)], "R": [0.08 * hs, 0.07 * hs, 0.012 * hs], "col": a, "col2": b, "bone": 5, "cheap": 5})


## The claws: a thick upper arm, a fist wider than the head, two hooked fingers.
static func arms(k: Dictionary) -> void:
	var F: Dictionary = k.F; var a := Base.hexc("81779f"); var b := Base.hexc("534b6d"); var c := Base.hexc("120e1a"); var tall: float = F.P1.z; var z: float = clampf(F.bl / 0.62, 0.85, 1.15) * (1.15 if k.pet.lead == "scorpion" else 1.0); var S := Vector3(F.P1.x + F.ch * 0.45, F.cw * 0.70, tall - F.ch * 0.25); var up := 0.10 if tall < 0.45 else -0.10
	for sd: float in [1.0, -1.0]:
		var pt := func(x: float, y: float, u: float) -> Vector3: return Vector3(S.x + x * z, sd * (S.y + y * z), S.z + u * z)
		for q in [[[0.0, -0.05, 0.0], [0.09, 0.13, 0.05], [0.16, 0.24, 0.02], 0.048, 0.056, 0.046], [[0.16, 0.24, 0.02], [0.30, 0.29, up * 0.5 + 0.03], [0.40, 0.24, up * 0.6], 0.050, 0.068, 0.048]]: k.hard.append({"P": [pt.call(q[0][0], q[0][1], q[0][2]), pt.call(q[1][0], q[1][1], q[1][2]), pt.call(q[2][0], q[2][1], q[2][2])], "R": [q[3] * z, q[4] * z, q[5] * z], "col": a, "col2": b, "bone": 2, "cheap": 8})
		k.hard.append({"blob": pt.call(0.53, 0.23, up), "r": Vector3(0.175, 0.112, 0.105) * z, "col": b, "bone": 2})
		k.hard.append({"P": [pt.call(0.60, 0.30, up + 0.02), pt.call(0.80, 0.35, up + 0.05), pt.call(0.98, 0.24, up + 0.04), pt.call(1.04, 0.15, up + 0.03)], "R": [0.066 * z, 0.056 * z, 0.030 * z, 0.005], "col": b, "col2": c, "bone": 2, "cheap": 7}); k.hard.append({"P": [pt.call(0.60, 0.15, up), pt.call(0.76, 0.09, up), pt.call(0.90, 0.09, up), pt.call(0.99, 0.13, up)], "R": [0.056 * z, 0.044 * z, 0.026 * z, 0.005], "col": b, "col2": c, "bone": 2, "cheap": 7})


## Back, up, and forward again over the hips.
static func tail(F: Dictionary) -> Dictionary:
	var z: float = clampf(F.bl / 0.64, 0.9, 1.2); return {"T": Tools.line(F.P0 + Vector3(-F.rh * 0.8, 0, 0), [[0.0, 0.02], [-0.15, 0.05], [-0.30, 0.13], [-0.42, 0.26], [-0.485, 0.42], [-0.48, 0.59], [-0.40, 0.745], [-0.265, 0.845], [-0.11, 0.87], [0.03, 0.82]], z, 0.10), "w": [0.085, 0.052, 0.044, 0.042, 0.040, 0.038, 0.036, 0.034, 0.032, 0.026], "h": [0.075, 0.050, 0.044, 0.042, 0.040, 0.038, 0.036, 0.034, 0.032, 0.026]}
static func tail_end(k: Dictionary) -> void:
	var T: Array = k.T; var a := Base.hexc("776d94"); var b := Base.hexc("4c4563")
	for i in 8: var d := ((T[i + 2] as Vector3) - (T[i + 1] as Vector3)); var p: Vector3 = T[i + 1]; var r := 0.092 - 0.0042 * i; k.hard.append({"P": [p - d * 0.05, p + d * 0.16, p + d * 0.72, p + d * 0.98], "R": [r * 0.55, r * 0.98, r, r * 0.60], "col": a if i % 2 else b, "col2": b, "bone": 6 + mini(7, i + 1), "cheap": 9})
	var e: Vector3 = T[9]; var f := (e - (T[8] as Vector3)).normalized(); var dn := (f * 0.55 - Z).normalized(); k.hard.append({"blob": e + f * 0.055, "r": Vector3(0.100, 0.086, 0.092), "col": Base.hexc("7a4a2a"), "bone": 13}); k.hard.append({"P": [e + f * 0.11, e + f * 0.19 + dn * 0.06, e + f * 0.20 + dn * 0.17, e + f * 0.13 + dn * 0.27], "R": [0.050, 0.042, 0.024, 0.003], "col": Base.hexc("7a4a2a"), "col2": Base.hexc("0e0b0a"), "bone": 13, "cheap": 8})
