extends RefCounted
## SNAKE. Famous for: a long body in curves with diamonds down it, a tail that stands up and rattles, a spread hood, slit eyes, a forked tongue.
const Base := preload("res://scripts/pets/pet_maker.gd")
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const COAT := {"mark": "diamond", "creep": 0.75}


## It leads standing up in front, like a cobra, with the rest of it on the ground.
static func frame() -> Dictionary:
	var L: Array = []
	for n in ["FL", "FR", "HL", "HR"]: var y := 0.09 if n[1] == "L" else -0.09; var x := 0.20 if n[0] == "F" else -0.50; L.append({"n": n, "at": [Vector3(x, y, 0.16), Vector3(x + (-0.04 if n[0] == "F" else 0.04), y, 0.11), Vector3(x, y, 0.06), Vector3(x + 0.01, y, 0.02)]})
	return {"P1": Vector3(0.40, 0, 0.60), "P0": Vector3(-0.42, 0, 0.125), "cw": 0.130, "ch": 0.125, "rw": 0.135, "rh": 0.122, "bl": 0.95, "lg": 0.0, "wing": Vector3(0.36, 0.07, 0.62), "legs": L, "midx": -0.2,
		"mid": [[Vector3(0.42, 0, 0.36), 0.135, 0.128], [Vector3(0.24, 0, 0.165), 0.142, 0.130], [Vector3(-0.08, 0, 0.130), 0.142, 0.127]]}


static func neck(F: Dictionary) -> Dictionary: # the hood: flat, and wider than the head
	var p: Vector3 = F.P1
	return {"n": [p + Vector3(0.055, 0, 0.13), p + Vector3(0.085, 0, 0.27), p + Vector3(0.16, 0, 0.39)], "w": [0.085, 0.080, 0.205, 0.195], "h": [0.075, 0.072, 0.072, 0.088], "hs": 0.170, "pitch": -4.0, "set": [0.35, 0.10]}


static func head(k: Dictionary) -> void:
	var M = load("res://scripts/pets/hand/hand_maker.gd"); var s: Base.Shapes = k.s; var hs: float = k.hs; var hf: Vector3 = k.hf; var hu: Vector3 = k.hu; var HP: Callable = k.HP; var ivory := Base.hexc("f4ead0")
	s.ball(HP.call(0, 0, 0.0), Vector3(0.92, 0.74, 0.46) * hs, hf, hu, 0.05)
	for sd: float in [1.0, -1.0]: s.ball(HP.call(-0.20, sd * 0.46, -0.14), Vector3(0.62, 0.36, 0.34) * hs, (hf - Y * (sd * 0.35)).normalized(), hu, 0.05); s.ball(HP.call(0.42, sd * 0.36, 0.24), Vector3(0.40, 0.17, 0.14) * hs, (hf - Y * (sd * 0.25)).normalized(), hu, 0.03)
	s.tube([HP.call(0.30, 0, -0.02), HP.call(0.85, 0, -0.08), HP.call(1.38, 0, -0.14)], [0.56 * hs, 0.43 * hs, 0.29 * hs], [0.34 * hs, 0.26 * hs, 0.17 * hs], 10, 0.04); s.tube([HP.call(-0.15, 0, -0.30), HP.call(0.65, 0, -0.36), HP.call(1.26, 0, -0.34)], [0.56 * hs, 0.39 * hs, 0.25 * hs], [0.15 * hs, 0.12 * hs, 0.09 * hs], 10, 0.016)
	M.eyes(k, 0.215, [56.0, 16.0, 0.38, 0.12, 0.06]); k.nose = HP.call(1.62, 0, -0.10); M.mouth(k, [[1.62, -0.235], [0.90, -0.225], [0.20, -0.17], [-0.25, -0.08]])
	for sd: float in [1.0, -1.0]: var b := Base.march(s, HP.call(1.28, 0, -0.23), Y * sd) - Y * (sd * 0.04 * hs); k.hard.append({"P": [b + hu * (0.05 * hs), b - hu * (0.17 * hs) + hf * (0.03 * hs), b - hu * (0.42 * hs) - hf * (0.07 * hs)], "R": [0.062 * hs, 0.046 * hs, 0.006 * hs], "col": ivory, "bone": 5, "cheap": 6})
	tongue(k, HP.call(1.55, 0, -0.27))


static func tongue(k: Dictionary, b: Vector3) -> void:
	var hs: float = k.hs; var hf: Vector3 = k.hf; var hu: Vector3 = k.hu; var col := Base.hexc("b8324a"); var tip: Vector3 = b + hf * (hs * 0.62) - hu * (hs * 0.16)
	k.hard.append({"P": [b - hf * (hs * 0.2), b + hf * (hs * 0.28) - hu * (hs * 0.02), tip], "R": [hs * 0.055, hs * 0.050, hs * 0.038], "col": col, "bone": 5, "cheap": 5})
	for sd: float in [1.0, -1.0]: k.hard.append({"P": [tip, tip + hf * (hs * 0.18) + Y * (sd * hs * 0.10) - hu * (hs * 0.02), tip + hf * (hs * 0.36) + Y * (sd * hs * 0.20) + hu * (hs * 0.12)], "R": [hs * 0.034, hs * 0.026, hs * 0.006], "col": col, "bone": 5, "cheap": 5})


## Down to the ground, along it, and up again at the end, however tall the body in front of it.
static func tail(F: Dictionary) -> Dictionary:
	var p: Vector3 = F.P0; var d := p.z; var x := p.x; var T: Array = [Vector3(x - 0.13, 0, d * 0.985)]; var g := 0.118
	for q in [[0.27, 0.86], [0.41, 0.58], [0.55, 0.28], [0.74, 0.04]]: T.append(Vector3(x - q[0] - 0.10 * (1.0 - q[1]) * d, 0, g + (d - g) * q[1]))
	x = T[4].x
	for q in [[0.24, 0.0], [0.45, 0.055], [0.545, 0.22], [0.50, 0.41], [0.475, 0.60]]: T.append(Vector3(x - q[0], 0, g - 0.012 + q[1]))
	return {"T": T, "w": [minf(F.rw * 0.95, 0.118), 0.112, 0.114, 0.116, 0.114, 0.108, 0.094, 0.076, 0.058, 0.042], "h": [minf(F.rh * 0.90, 0.122), 0.112, 0.112, 0.112, 0.110, 0.104, 0.092, 0.076, 0.058, 0.042]}


static func tail_end(k: Dictionary) -> void:
	var e: Vector3 = k.T[9]; var d := (e - (k.T[8] as Vector3)).normalized(); var at := e - d * 0.01; var bone := Base.hexc("e9d9ae"); var shade := Base.hexc("b48a4c")
	for i in 7:
		var r := 0.066 - 0.0062 * i; at += d * (r * 0.62); d = (d + Vector3(-0.055, 0, 0.0)).normalized(); k.hard.append({"P": [at - d * (r * 0.50), at - d * (r * 0.20), at + d * (r * 0.25), at + d * (r * 0.50)], "R": [r * 0.62, r * 1.02, r * 0.94, r * 0.55], "col": shade, "col2": bone, "bone": 13, "cheap": 9}); at += d * (r * 0.40)
	k.hard.append({"blob": at + d * 0.004, "r": Vector3(0.022, 0.018, 0.024), "col": bone, "bone": 13})
