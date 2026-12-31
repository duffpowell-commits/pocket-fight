extends RefCounted
## PEACOCK. Famous for: a great fan of feathers with an eye on every one, a small crowned head on a long thin neck.
const Base := preload("res://scripts/pets/pet_maker.gd")
const Tools := preload("res://scripts/pets/hand/kit_tools.gd")
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const COAT := {"mark": "scallop", "creep": 0.35}


static func frame() -> Dictionary:
	var L: Array = Tools.ghosts(0.18, -0.02, 0.09, 0.50).slice(0, 2)
	for q in [["HL", 1.0, 0.03], ["HR", -1.0, -0.03]]: var s: float = q[1]; var o: float = q[2]; L.append({"n": q[0], "at": [Vector3(-0.03, s * 0.070, 0.52), Vector3(0.035 + o * 0.2, s * 0.090, 0.37), Vector3(-0.045 + o * 0.6, s * 0.090, 0.22), Vector3(0.005 + o, s * 0.090, 0.055)], "w": [0.066, 0.052, 0.024, 0.021], "h": [0.100, 0.062, 0.025, 0.022], "foot": "talon", "r": 0.050})
	return {"P1": Vector3(0.17, 0, 0.68), "P0": Vector3(-0.19, 0, 0.60), "cw": 0.135, "ch": 0.160, "rw": 0.120, "rh": 0.130, "bl": 0.42, "lg": 0.50, "knee": 0.0, "wing": Vector3(0.10, 0.10, 0.76), "legs": L, "midx": 0.12,
		"mid": [[Vector3(0.08, 0, 0.665), 0.148, 0.170], [Vector3(-0.02, 0, 0.650), 0.150, 0.168], [Vector3(-0.11, 0, 0.630), 0.140, 0.155]]}


static func neck(F: Dictionary) -> Dictionary: # an S
	var p: Vector3 = F.P1; var w: float = clampf(F.cw / 0.14, 0.8, 1.2); return {"n": [p + Vector3(0.125, 0, 0.12), p + Vector3(0.115, 0, 0.32), p + Vector3(0.155, 0, 0.50)], "w": [0.055, 0.052, 0.060, 0.088 * w], "h": [0.055, 0.054, 0.064, 0.105 * w], "hs": 0.120, "pitch": -4.0, "set": [0.35, 0.25]}


static func head(k: Dictionary) -> void:
	var M = load("res://scripts/pets/hand/hand_maker.gd"); var s: Base.Shapes = k.s; var hs: float = k.hs; var hf: Vector3 = k.hf; var hu: Vector3 = k.hu; var HP: Callable = k.HP; var a := Base.hexc("cfc7b4"); var b := Base.hexc("6d644f")
	s.ball(HP.call(0, 0, 0.0), Vector3(0.86, 0.66, 0.72) * hs, hf, hu, 0.05); s.ball(HP.call(0.48, 0, -0.05), Vector3(0.42, 0.38, 0.40) * hs, hf, hu, 0.05); M.eyes(k, 0.27, [58.0, 10.0, 0.20, 0.10, 0.06]); k.nose = HP.call(0.95, 0, -0.06)
	k.hard.append({"P": [HP.call(0.62, 0, 0.0), HP.call(1.05, 0, -0.02), HP.call(1.42, 0, -0.14), HP.call(1.56, 0, -0.34)], "R": [0.21 * hs, 0.17 * hs, 0.10 * hs, 0.012 * hs], "col": a, "col2": b, "bone": 5, "cheap": 7}); k.hard.append({"P": [HP.call(0.58, 0, -0.18), HP.call(1.0, 0, -0.22), HP.call(1.34, 0, -0.24)], "R": [0.15 * hs, 0.11 * hs, 0.03 * hs], "col": a, "col2": b, "bone": 5, "cheap": 6})
static func horns(k: Dictionary) -> void: # the crown
	var hs: float = maxf(k.hs * 0.8, 0.125)
	for j in range(-3, 4): var b := Base.march(k.s, k.HP.call(-0.12 + j * 0.03, j * 0.03, 0.2), k.hu); var e: Vector3 = b + k.hf * (hs * (-0.40 + j * 0.27)) + k.hu * (hs * (1.45 - 0.055 * j * j)); k.hard.append({"P": [b, e], "R": [0.026 * hs, 0.018 * hs], "col": Base.hexc("1c4a8f"), "bone": 5, "cheap": 4}); k.hard.append({"P": [e - k.hu * (0.10 * hs), e + (e - b).normalized() * (0.10 * hs), e + (e - b).normalized() * (0.24 * hs)], "R": [0.05 * hs, 0.135 * hs, 0.02 * hs], "col": Base.hexc("1f9a86"), "col2": Base.hexc("1c5bb0"), "bone": 5, "cheap": 5})


## The fan stands at the root of any tail, open, taller than the animal in front of it.
static func fan(k: Dictionary) -> void:
	var F: Dictionary = k.F; var i: int = k.near.call(k.T[0]); var Q: PackedFloat32Array = k.Q; var o := Vector3(Q[i * 5] - 0.01, 0, Q[i * 5 + 2] + Q[i * 5 + 4] * 0.45); var z: float = clampf(F.bl / 0.60, 0.82, 1.15); var v := Vector3(0.94, 0, 0.32)
	for r in 3:
		var n: int = [25, 24, 17][r]; var l: float = [1.16, 0.90, 0.62][r] * z
		for j in n:
			var a := deg_to_rad(-88.0 + 176.0 * (j + (0.5 if r == 1 else 0.0)) / (n - 1.0 + (0.0 if r != 1 else 0.0))); var d := Vector3(-0.36, sin(a), cos(a) * 0.98 + 0.06).normalized(); var nn := (v - d * v.dot(d)).normalized(); k.feathers.append({"o": o + nn * (0.012 * r) + d * 0.02, "d": d, "n": nn, "l": l * (1.0 + 0.04 * (j % 2)), "w": [0.066, 0.058, 0.050][r] * z, "B": Base.hexc("2f8a46"), "Lt": Base.hexc("8aa23a"), "Dk": Base.hexc("1d4a3a"), "sh": 0.0, "j": j, "eye": 1, "bar": 0.62, "bone": 0, "fan": mini(6, int(7.0 * (a / deg_to_rad(176.0) + 0.5)))})


static func tail(F: Dictionary) -> Dictionary:
	return {"T": Tools.line(F.P0, [[-F.rh * 0.85, 0.02], [-F.rh * 0.85 - 0.08, 0.02], [-F.rh * 0.85 - 0.17, -0.01], [-F.rh * 0.85 - 0.27, -0.06]], 1.0, 0.08), "w": Tools.ease([F.rw * 0.85, 0.085, 0.065, 0.03]), "h": Tools.ease([F.rh * 0.85, 0.080, 0.045, 0.018])}
