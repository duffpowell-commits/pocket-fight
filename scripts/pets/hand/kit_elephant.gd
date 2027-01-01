extends RefCounted
## ELEPHANT. Famous for: the trunk, ears like sails, tusks, legs like tree trunks under a barrel of a body.
const Base := preload("res://scripts/pets/pet_maker.gd")
const Tools := preload("res://scripts/pets/hand/kit_tools.gd")
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const COAT := {"mark": "crease", "creep": 0.15}


static func frame() -> Dictionary:
	return {"P1": Vector3(0.36, 0, 0.90), "P0": Vector3(-0.42, 0, 0.84), "cw": 0.265, "ch": 0.300, "rw": 0.255, "rh": 0.285, "bl": 0.78, "lg": 0.72, "knee": 0.0, "wing": Vector3(0.28, 0.17, 1.08), "legs": Tools.four({"fx": 0.38, "fz": 0.72, "hx": -0.42, "hz": 0.70, "y": 0.165, "bend": 0.022, "out": 1.04, "hw": 1.05, "w": [0.130, 0.112, 0.098, 0.105], "h": [0.150, 0.118, 0.102, 0.112], "foot": "pad", "r": 0.125, "stag": 0.06, "reach": 0.28}),
		"mid": [[Vector3(0.18, 0, 0.950), 0.290, 0.325], [Vector3(-0.04, 0, 0.965), 0.300, 0.335], [Vector3(-0.25, 0, 0.925), 0.285, 0.320]]}


static func neck(F: Dictionary) -> Dictionary: # none to speak of: the head sits against the shoulders
	var p: Vector3 = F.P1; var z: float = clampf(F.ch / 0.30, 0.45, 1.0); return {"n": [p + Vector3(0.11, 0, 0.10) * z, p + Vector3(0.19, 0, 0.18) * z, p + Vector3(0.27, 0, 0.25) * z], "w": [0.15 * z, 0.18 * z, 0.21 * z, 0.235 * z], "h": [0.17 * z, 0.20 * z, 0.23 * z, 0.265 * z], "hs": lerpf(0.215, 0.285, (z - 0.45) / 0.55), "pitch": -8.0, "set": [0.28, 0.24]}


static func head(k: Dictionary) -> void:
	var M = load("res://scripts/pets/hand/hand_maker.gd"); var s: Base.Shapes = k.s; var hs: float = k.hs; var hf: Vector3 = k.hf; var hu: Vector3 = k.hu; var HP: Callable = k.HP
	s.ball(HP.call(0, 0, 0.0), Vector3(0.78, 0.74, 0.88) * hs, hf, hu, 0.06)
	for sd: float in [1.0, -1.0]: s.ball(HP.call(-0.02, sd * 0.24, 0.62), Vector3(0.52, 0.36, 0.42) * hs, hf, hu, 0.06); s.ball(HP.call(0.34, sd * 0.36, -0.42), Vector3(0.42, 0.26, 0.36) * hs, hf, hu, 0.05)     # two domes, and cheeks that hold the tusks
	s.tube([HP.call(0.10, 0, -0.62), HP.call(0.45, 0, -0.82), HP.call(0.72, 0, -0.98)], [0.34 * hs, 0.24 * hs, 0.10 * hs], [0.22 * hs, 0.17 * hs, 0.09 * hs], 8, 0.04)
	# the trunk: down past the knees of its own face, then curled up at the end like a question mark
	var low: float = minf(2.75, ((k.hc as Vector3).z - 0.13) / hs); var P: Array = []; var R: Array = []
	for q in [[0.30, -0.10, 0.44], [0.78, -0.38, 0.35], [1.00, -0.85, 0.27], [1.02, -1.40, 0.225], [1.12, -1.95, 0.19], [1.45, -2.28, 0.165], [1.86, -2.20, 0.145], [2.02, -1.86, 0.135]]: P.append(HP.call(q[0], 0, maxf(q[1], -low + (0.0 if q[1] < -2.1 else 0.0)) if low >= 2.3 else q[1] * low / 2.45)); R.append(q[2] * hs)
	s.tube(P, R, R, 30, 0.05, Y, "trunk"); k.trunk = P
	for j in 15: # rings round it, drawn
		var u := 0.9 + j * 0.42; var i := mini(6, int(u)); var t := u - i; var c := Base.cr3(P[maxi(0, i - 1)], P[i], P[i + 1], P[mini(7, i + 2)], t); var d: Vector3 = ((P[i + 1] as Vector3) - (P[i] as Vector3)).normalized(); var r := lerpf(R[i], R[i + 1], t) * 1.02; var n := Vector3(d.z, 0, -d.x); var L: Array = []; var W: Array = []
		if n.x < 0: n = -n
		for q in 7: var a := lerpf(-1.25, 1.25, q / 6.0); L.append(c + n * (cos(a) * r) + Y * (sin(a) * r)); W.append(hs * 0.018 * (1.0 - absf(a) * 0.45))
		k.hard.append({"P": L, "R": W, "col": Base.hexc("241a1a"), "bone": 5, "line": 1, "cheap": 3})
	M.eyes(k, 0.135, [62.0, 4.0, 0.36, 0.16, -0.06]); k.nose = HP.call(0.9, 0, -0.5)
	for sd: float in [1.0, -1.0]: var b := Base.march(s, HP.call(0.40, 0, -0.66), (Y * sd - hu * 0.05).normalized()); k.hard.append({"P": [b, b + hf * (0.20 * hs) - hu * (0.03 * hs)], "R": [0.02 * hs, 0.012 * hs], "col": Base.hexc("241a1a"), "bone": 5, "line": 1})


## Sails: as tall as the head and wider.
static func ears(k: Dictionary) -> void:
	var M = load("res://scripts/pets/hand/hand_maker.gd"); var hs: float = maxf(k.hs, 0.185); var z := 1.0 if k.pet.face == "elephant" else 0.92
	var low := 1.0 - smoothstep(0.36, 0.50, (k.hc as Vector3).z); z *= 1.0 - 0.18 * low      # near the ground they lift clear of the front legs
	var winged: bool = k.pet.wings == "owl" and k.pet.lead != "elephant"; z *= 0.84 if winged else 1.0      # and clear of a wing: smaller, straight out
	for sd: float in [1.0, -1.0]:
		var up: Vector3 = (Y * (sd * 0.90) - k.hf * (0.40 if not winged else -0.10) + k.hu * (0.10 + 0.80 * low)).normalized(); var face: Vector3 = (k.hf * 0.90 + Y * (sd * 0.40)).normalized(); var root := Base.march(k.s, k.HP.call(-0.20, sd * 0.18, 0.05), (Y * sd + k.hu * 0.1).normalized())
		M.ear(k, sd, root, up, face, hs * 1.75 * z, hs * 1.20 * z, [0.42, 0.72, 1.0, 1.02, 0.80, 0.30], 0.10, 0.15)


static func horns(k: Dictionary) -> void: # tusks
	var hs: float = k.hs; var hf: Vector3 = k.hf; var hu: Vector3 = k.hu; var own: bool = k.pet.face == "elephant"
	for sd: float in [1.0, -1.0]:
		var b := Base.march(k.s, k.HP.call(0.46, sd * 0.20, -0.55), (hf * 0.6 + Y * (sd * 0.7) - hu * 0.3).normalized()) if own else Base.march(k.s, k.HP.call(0.62, 0, -0.34), (Y * sd - hu * 0.25).normalized()); var l: float = 1.0 if own else 0.85
		k.hard.append({"P": [b - hf * (0.14 * hs), b + hf * (0.42 * l * hs) + Y * (sd * 0.16 * hs) - hu * (0.34 * l * hs), b + hf * (1.00 * l * hs) + Y * (sd * 0.22 * hs) - hu * (0.40 * l * hs), b + hf * (1.55 * l * hs) + Y * (sd * 0.10 * hs) + hu * (0.02 * hs)], "R": [0.105 * hs, 0.115 * hs, 0.088 * hs, 0.012 * hs], "col": Base.hexc("f1e7cd"), "col2": Base.hexc("dccb9c"), "bone": 5, "cheap": 7, "join": not own})


static func tail(F: Dictionary) -> Dictionary:
	return {"T": Tools.line(F.P0, [[-F.rh * 0.86, 0.02], [-F.rh * 0.86 - 0.07, -0.05], [-F.rh * 0.86 - 0.10, -0.17], [-F.rh * 0.86 - 0.09, -0.30], [-F.rh * 0.86 - 0.12, -0.42]], 1.0, 0.10), "w": Tools.ease([0.060, 0.034, 0.026, 0.021, 0.018]), "h": Tools.ease([0.070, 0.036, 0.026, 0.021, 0.018])}
static func tail_end(k: Dictionary) -> void: load("res://scripts/pets/hand/kit_giraffe.gd").tail_end(k)
