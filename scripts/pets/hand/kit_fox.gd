extends RefCounted
## FOX. Famous for: a brush of a tail with a pale tip, tall black-backed ears, a thin sharp snout between white cheeks, black stockings.
const Base := preload("res://scripts/pets/pet_maker.gd")
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const COAT := {"mark": "plain"}


static func frame() -> Dictionary:
	var L: Array = []
	for q in [["FL", 1.0, 0.05], ["FR", -1.0, -0.06]]: var y: float = q[1]; var o: float = q[2]; L.append({"n": q[0], "at": [Vector3(0.30, y * 0.070, 0.56), Vector3(0.245 + o * 0.2, y * 0.085, 0.385), Vector3(0.285 + o * 0.7, y * 0.080, 0.175), Vector3(0.275 + o, y * 0.080, 0.050)], "w": [0.060, 0.042, 0.029, 0.027], "h": [0.100, 0.052, 0.032, 0.029], "foot": "paw", "r": 0.050})
	for q in [["HL", 1.0, -0.07], ["HR", -1.0, 0.06]]: var y: float = q[1]; var o: float = q[2]; L.append({"n": q[0], "at": [Vector3(-0.33, y * 0.070, 0.56), Vector3(-0.255 + o * 0.2, y * 0.095, 0.375), Vector3(-0.430 + o * 0.6, y * 0.085, 0.215), Vector3(-0.385 + o, y * 0.085, 0.050)], "w": [0.064, 0.056, 0.029, 0.027], "h": [0.135, 0.080, 0.034, 0.030], "foot": "paw", "r": 0.048})
	return {"P1": Vector3(0.30, 0, 0.625), "P0": Vector3(-0.32, 0, 0.605), "cw": 0.112, "ch": 0.168, "rw": 0.100, "rh": 0.130, "bl": 0.62, "lg": 0.58, "knee": 0.18, "wing": Vector3(0.22, 0.06, 0.70), "legs": L,
		"mid": [[Vector3(0.15, 0, 0.628), 0.108, 0.150], [Vector3(-0.02, 0, 0.640), 0.092, 0.118], [Vector3(-0.18, 0, 0.632), 0.092, 0.115]], "chest": _chest}
static func _chest(k: Dictionary) -> void:
	for sd: float in [1.0, -1.0]:
		k.s.ball(k.P1 + Vector3(-0.01, sd * 0.062, -0.02), Vector3(0.100, 0.052, 0.150), Vector3(1, 0, 0.35), Z, 0.08); k.s.ball(k.P0 + Vector3(0.01, sd * 0.055, -0.03), Vector3(0.125, 0.055, 0.130), Vector3(1, 0, -0.45), Z, 0.08)
	k.s.ball(k.P1 + Vector3(0.095, 0, -0.03), Vector3(0.095, 0.085, 0.135), Vector3(1, 0, 0.8), Z, 0.08)           # the bib


static func neck(F: Dictionary) -> Dictionary:
	var p: Vector3 = F.P1; var z: float = clampf(F.ch / 0.168, 0.85, 1.25)
	return {"n": [p + Vector3(0.10, 0, 0.10) * z, p + Vector3(0.165, 0, 0.20) * z, p + Vector3(0.215, 0, 0.30) * z], "w": [0.105, 0.088, 0.092, 0.100], "h": [0.105, 0.100, 0.115, 0.140], "hs": 0.200, "pitch": -6.0, "set": [0.30, 0.16]}


static func head(k: Dictionary) -> void:
	var M = load("res://scripts/pets/hand/hand_maker.gd"); var s: Base.Shapes = k.s; var hs: float = k.hs; var hf: Vector3 = k.hf; var hu: Vector3 = k.hu; var HP: Callable = k.HP
	s.ball(HP.call(0, 0, 0.04), Vector3(0.86, 0.80, 0.66) * hs, hf, hu, 0.05); s.ball(HP.call(0.28, 0, 0.16), Vector3(0.48, 0.44, 0.34) * hs, hf, hu, 0.05)
	for sd: float in [1.0, -1.0]: s.ball(HP.call(0.02, sd * 0.56, -0.28), Vector3(0.48, 0.40, 0.40) * hs, (hf - Y * (sd * 0.35)).normalized(), hu, 0.05)          # wide cheeks
	s.tube([HP.call(0.30, 0, -0.10), HP.call(0.78, 0, -0.20), HP.call(1.22, 0, -0.30), HP.call(1.62, 0, -0.36)], [0.48 * hs, 0.315 * hs, 0.215 * hs, 0.145 * hs], [0.42 * hs, 0.315 * hs, 0.220 * hs, 0.140 * hs], 12, 0.04)     # a snout like a pencil
	s.tube([HP.call(0.05, 0, -0.42), HP.call(0.60, 0, -0.48), HP.call(1.08, 0, -0.54), HP.call(1.42, 0, -0.55)], [0.38 * hs, 0.24 * hs, 0.155 * hs, 0.100 * hs], [0.20 * hs, 0.14 * hs, 0.095 * hs, 0.065 * hs], 10, 0.018)
	M.eyes(k, 0.215, [40.0, 12.0, 0.26, 0.10, 0.03]); var n: Vector3 = HP.call(1.72, 0, -0.31); k.nose = n; k.hard.append({"blob": n, "r": Vector3(0.125, 0.145, 0.110) * hs, "col": Base.hexc("1d1718"), "bone": 5})
	M.mouth(k, [[1.68, -0.475], [1.10, -0.44], [0.66, -0.38], [0.46, -0.27]])
	for sd: float in [1.0, -1.0]:
		for j in 4:
			var b := Base.march(s, HP.call(1.28 - 0.10 * j, 0, -0.34), (Y * sd + hu * (0.2 - 0.18 * j)).normalized()); var e := b + hf * (hs * 0.10) + Y * (sd * hs * 0.55) + hu * (hs * (0.16 - 0.14 * j)); k.hard.append({"P": [b, b.lerp(e, 0.5) + hu * (hs * 0.05), e], "R": [0.011 * hs, 0.009 * hs, 0.003 * hs], "col": Base.hexc("f6ecd6"), "bone": 5, "cheap": 3})
	if k.pet.names.has("snake") and k.pet.lead != "fox" or k.pet.eyes == "snake": load("res://scripts/pets/hand/kit_snake.gd").tongue(k, HP.call(1.52, 0, -0.50))


static func ears(k: Dictionary) -> void:
	var M = load("res://scripts/pets/hand/hand_maker.gd"); var hs: float = k.hs
	if k.has("bag"): # a round bag of a head has no corners: a pair of them low on its sides, turned out, not one party hat on top
		var from: Vector3 = k.bag - (k.hu as Vector3) * (hs * 0.10) + (k.hf as Vector3) * (hs * 0.15)
		for sd: float in [1.0, -1.0]:
			var out: Vector3 = (Y * (sd * 0.80) + k.hu * 0.62 - k.hf * 0.05).normalized(); M.ear(k, sd, Base.march(k.s, from, out), out, (k.hf * 0.90 + Y * (sd * 0.30) - k.hu * 0.20).normalized(), hs * 1.25, hs * 0.52, [1.05, 1.0, 0.86, 0.60, 0.32, 0.06], 0.05)
		return
	for sd: float in [1.0, -1.0]:
		var up: Vector3 = (k.hu + Y * (sd * 0.40) - k.hf * 0.10).normalized(); M.ear(k, sd, Base.march(k.s, k.HP.call(-0.16, sd * 0.26, 0.1), (k.hu + Y * (sd * 0.62)).normalized()), up, (k.hf * 0.84 + Y * (sd * 0.50)).normalized(), hs * 1.70, hs * 0.70, [0.86, 1.0, 0.86, 0.56, 0.27, 0.05], 0.05)


## The brush: thin at the root, fatter than its own waist by the middle, up to a point.
static func tail(F: Dictionary) -> Dictionary:
	var p: Vector3 = F.P0; var z: float = clampf(F.bl / 0.62, 0.9, 1.4); var T: Array = []
	for q in [[-0.11, 0.035], [-0.22, 0.035], [-0.35, 0.005], [-0.49, -0.015], [-0.64, 0.010], [-0.78, 0.085], [-0.89, 0.195], [-0.965, 0.325], [-1.00, 0.46], [-1.005, 0.60]]: T.append(p + Vector3(q[0] * z, 0, q[1] * z))
	for i in 10: T[i].z = maxf(T[i].z, 0.17)
	return {"T": T, "w": [0.070, 0.056, 0.074, 0.108, 0.140, 0.156, 0.150, 0.122, 0.078, 0.018], "h": [0.085, 0.058, 0.078, 0.114, 0.150, 0.168, 0.160, 0.130, 0.082, 0.018]}
