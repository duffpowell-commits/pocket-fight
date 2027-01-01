extends RefCounted
## PORCUPINE. Famous for: a coat of long banded quills that stands up like a crown behind the head and sweeps back past the tail.
const Base := preload("res://scripts/pets/pet_maker.gd")
const Tools := preload("res://scripts/pets/hand/kit_tools.gd")
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const COAT := {"mark": "plain", "creep": 0.1}


static func frame() -> Dictionary:
	return {"P1": Vector3(0.24, 0, 0.36), "P0": Vector3(-0.28, 0, 0.42), "cw": 0.165, "ch": 0.170, "rw": 0.215, "rh": 0.220, "bl": 0.52, "lg": 0.30, "knee": 0.10, "wing": Vector3(0.18, 0.10, 0.46), "legs": Tools.four({"fx": 0.25, "fz": 0.28, "hx": -0.28, "hz": 0.30, "y": 0.125, "bend": 0.035, "w": [0.070, 0.058, 0.044, 0.040], "h": [0.090, 0.064, 0.046, 0.042], "foot": "paw", "r": 0.060, "stag": 0.03}),
		"mid": [[Vector3(0.12, 0, 0.410), 0.200, 0.205], [Vector3(-0.03, 0, 0.455), 0.230, 0.235], [Vector3(-0.17, 0, 0.455), 0.235, 0.240]]}


static func neck(F: Dictionary) -> Dictionary:
	var p: Vector3 = F.P1; return {"n": [p + Vector3(0.08, 0, 0.05), p + Vector3(0.14, 0, 0.09), p + Vector3(0.20, 0, 0.12)], "w": [0.10, 0.115, 0.125, 0.14], "h": [0.11, 0.125, 0.135, 0.15], "hs": 0.175, "pitch": -10.0, "set": [0.30, 0.05]}


static func head(k: Dictionary) -> void: # a blunt soft face: big round nose, small eyes, two long front teeth
	var M = load("res://scripts/pets/hand/hand_maker.gd"); var s: Base.Shapes = k.s; var hs: float = k.hs; var hf: Vector3 = k.hf; var hu: Vector3 = k.hu; var HP: Callable = k.HP; var ink := Base.hexc("1d1718")
	s.ball(HP.call(0, 0, 0.0), Vector3(0.80, 0.70, 0.66) * hs, hf, hu, 0.05); s.tube([HP.call(0.25, 0, -0.06), HP.call(0.70, 0, -0.16), HP.call(1.05, 0, -0.24)], [0.50 * hs, 0.44 * hs, 0.36 * hs], [0.44 * hs, 0.38 * hs, 0.31 * hs], 10, 0.05); s.ball(HP.call(1.10, 0, -0.20), Vector3(0.24, 0.36, 0.28) * hs, hf, hu, 0.04); s.tube([HP.call(0.05, 0, -0.44), HP.call(0.55, 0, -0.52), HP.call(0.95, 0, -0.54)], [0.38 * hs, 0.30 * hs, 0.20 * hs], [0.18 * hs, 0.15 * hs, 0.10 * hs], 8, 0.018)
	M.eyes(k, 0.170, [52.0, 14.0, 0.28, 0.12, 0.06]); k.nose = HP.call(1.32, 0, -0.14); k.hard.append({"blob": HP.call(1.28, 0, -0.14), "r": Vector3(0.12, 0.25, 0.155) * hs, "col": ink, "bone": 5}); M.mouth(k, [[1.22, -0.46], [0.90, -0.42], [0.50, -0.38]])
	for sd: float in [1.0, -1.0]:
		k.hard.append({"P": [HP.call(1.16, sd * 0.055, -0.38), HP.call(1.18, sd * 0.055, -0.52), HP.call(1.15, sd * 0.050, -0.68)], "R": [0.060 * hs, 0.062 * hs, 0.040 * hs], "col": Base.hexc("e8a24a"), "bone": 5, "cheap": 5})
		for j in 5: var b := Base.march(s, HP.call(1.02 - 0.06 * j, 0, -0.18), (Y * sd + hu * (0.25 - 0.17 * j)).normalized()); var e := b - hf * (hs * 0.10) + Y * (sd * hs * 0.72) + hu * (hs * (0.24 - 0.16 * j)); k.hard.append({"P": [b, b.lerp(e, 0.5) + hu * (hs * 0.06), e], "R": [0.013 * hs, 0.010 * hs, 0.003 * hs], "col": Base.hexc("f0e6d2"), "bone": 5, "cheap": 3})
	_crown(k)
static func ears(k: Dictionary) -> void:
	var M = load("res://scripts/pets/hand/hand_maker.gd"); var hs: float = k.hs
	for sd: float in [1.0, -1.0]: M.ear(k, sd, Base.march(k.s, k.HP.call(-0.14, sd * 0.34, 0.1), (k.hu * 0.7 + Y * sd).normalized()), (k.hu * 0.6 + Y * (sd * 0.75) - k.hf * 0.2).normalized(), (k.hf * 0.9 + Y * (sd * 0.35)).normalized(), hs * 0.42, hs * 0.26, [0.9, 1.0, 1.0, 0.86, 0.6, 0.3], 0.0)


static func _quill(k: Dictionary, a: Vector3, d: Vector3, l: float, r: float, bone: int, part := false) -> void: # white, black, white, black
	var bend := Vector3(-0.06, 0, -0.03) * l; var P := [a, a + d * (l * 0.34) + bend * 0.1, a + d * (l * 0.68) + bend * 0.45, a + d * l + bend]; var w := Base.hexc("f4ecd8"); var b := Base.hexc("1c1512")
	for i in 3: k.hard.append({"P": [P[i], P[i + 1]], "R": [r * [0.80, 1.0, 0.72][i], r * [1.0, 0.72, 0.08][i]], "col": [w, b, w][i], "bone": bone, "cheap": 3})
static func _crown(k: Dictionary) -> void: # thin ones over the top of the head
	var hs: float = k.hs
	for j in 11: var a := lerpf(-1.0, 1.0, j / 10.0); var d: Vector3 = (k.hu * (1.0 - 0.25 * absf(a)) - k.hf * 0.75 + Y * (a * 0.55)).normalized(); _quill(k, Base.march(k.s, k.HP.call(-0.18 - 0.05 * (j % 2), a * 0.34, 0.15), (k.hu + Y * a * 0.6).normalized()) - d * 0.01, d, hs * (1.25 - 0.35 * absf(a)), hs * 0.040, 5)


## The coat of quills, from behind the head to the hips. With a shell in the way they stand round it instead.
static func back(k: Dictionary) -> void:
	var M = load("res://scripts/pets/hand/hand_maker.gd"); var F: Dictionary = k.F; var a: float = k.near.call(k.n1); var b: float = k.near.call(k.P0) + 3.0; var z: float = clampf(F.bl / 0.60, 0.8, 1.25); var shell: bool = k.pet.names.has("turtle") or k.pet.names.has("centipede"); var rows := 9; var fan: bool = k.pet.names.has("peacock")      # a fan would swallow them: there they stand up in front of it, and over the head
	if (fan or shell or k.pet.lead == "owl") and k.pet.face != "porcupine": _crown(k)
	for r in rows:
		var t := float(r) / (rows - 1); var i := lerpf(a, b, t); var n := 7 if r % 2 else 8
		if shell and t > 0.18 and t < 0.86 or fan and t > 0.62: continue
		for c in n:
			var u := (c + 0.5) / n * 2.0 - 1.0; var q: Array = M.spot(k, i, u * 1.45, -0.02); var out: Vector3 = q[1]; var along: Vector3 = q[2]; var lean := lerpf(0.45, 1.25, t) if not fan else lerpf(-0.10, 0.35, t); var d := (out + along * lean + Z * 0.15).normalized(); var l := (0.36 + 0.22 * sin(PI * (0.15 + 0.7 * t))) * z * (1.0 - 0.30 * u * u); _quill(k, q[0], d, l * (0.94 + 0.12 * fposmod(c * 0.618 + r * 0.37, 1.0)), 0.0165 * z, Tools.bone_at(k, i))


static func tail(F: Dictionary) -> Dictionary:
	return {"T": Tools.line(F.P0, [[-F.rh * 0.75, 0.0], [-F.rh * 0.75 - 0.08, -0.02], [-F.rh * 0.75 - 0.15, -0.05], [-F.rh * 0.75 - 0.21, -0.07]], 1.0, 0.09), "w": Tools.ease([0.11, 0.085, 0.06, 0.03]), "h": Tools.ease([0.12, 0.085, 0.06, 0.03])}
static func tail_end(k: Dictionary) -> void:
	for j in 16: var a := TAU * j / 16.0; var d := (Vector3(-1, 0, 0.05) + (Y * cos(a) + Z * sin(a)) * 0.55).normalized(); _quill(k, (k.T[5] as Vector3) + d * 0.02, d, 0.26, 0.014, 10)
