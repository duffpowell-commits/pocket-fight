extends RefCounted
## OCTOPUS. Famous for: long curling arms with rows of suckers, a great soft bag of a head, sideways slit eyes that stick out.
const Base := preload("res://scripts/pets/pet_maker.gd")
const Tools := preload("res://scripts/pets/hand/kit_tools.gd")
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const COAT := {"mark": "blotch", "creep": 0.3}


## It stands on its arms, with the bag of its body tipped up and back.
static func frame() -> Dictionary:
	return {"P1": Vector3(0.10, 0, 0.46), "P0": Vector3(-0.20, 0, 0.62), "cw": 0.175, "ch": 0.150, "rw": 0.215, "rh": 0.205, "bl": 0.42, "lg": 0.0, "wing": Vector3(0.04, 0.13, 0.62), "legs": Tools.ghosts(0.14, -0.12, 0.12, 0.40), "midx": 0.0,
		"mid": [[Vector3(0.04, 0, 0.485), 0.180, 0.160], [Vector3(-0.04, 0, 0.525), 0.190, 0.175], [Vector3(-0.12, 0, 0.575), 0.205, 0.192]]}


static func neck(F: Dictionary) -> Dictionary:
	var p: Vector3 = F.P1; return {"n": [p + Vector3(0.06, 0, 0.07), p + Vector3(0.11, 0, 0.14), p + Vector3(0.16, 0, 0.21)], "w": [0.115, 0.110, 0.115, 0.135], "h": [0.115, 0.110, 0.115, 0.130], "hs": 0.200, "pitch": 0.0, "set": [0.15, 0.35]}


static func head(k: Dictionary) -> void: # the bag leans back over the neck; the eyes ride on two bumps
	var M = load("res://scripts/pets/hand/hand_maker.gd"); var s: Base.Shapes = k.s; var hs: float = k.hs; var hf: Vector3 = k.hf; var hu: Vector3 = k.hu; var HP: Callable = k.HP
	s.ball(HP.call(0.10, 0, 0.0), Vector3(0.70, 0.66, 0.60) * hs, hf, hu, 0.06); s.ball(HP.call(-0.42, 0, 0.92), Vector3(0.92, 0.88, 1.22) * hs, (hf + hu * 0.35).normalized(), (hu - hf * 0.35).normalized(), 0.09)
	k.bag = HP.call(-0.42, 0, 0.92)
	for sd: float in [1.0, -1.0]: s.ball(HP.call(0.30, sd * 0.46, 0.24), Vector3(0.34, 0.30, 0.34) * hs, hf, hu, 0.05)
	M.eyes(k, 0.265, [48.0, 12.0, 0.32, 0.38, 0.24]); k.nose = HP.call(0.80, 0, -0.20)
	for sd: float in [1.0, -1.0]: k.hard.append({"P": [HP.call(-0.10, sd * 0.42, -0.24), HP.call(0.10, sd * 0.74, -0.30), HP.call(0.34, sd * 0.86, -0.26)], "R": [0.16 * hs, 0.14 * hs, 0.17 * hs], "col": k.pal.main, "col2": k.pal.dark, "bone": 5, "cheap": 8})      # the breathing pipes
	for j in 4: # short arms round the mouth, like a beard
		var a := lerpf(-0.75, 0.75, j / 3.0); var b: Vector3 = HP.call(0.52, a * 0.55, -0.36); _arm(k, [b, b + hf * (0.28 * hs) + Y * (a * 0.20 * hs) - hu * (0.42 * hs), b + hf * (0.34 * hs) + Y * (a * 0.45 * hs) - hu * (0.92 * hs), b + hf * (0.66 * hs) + Y * (a * 0.62 * hs) - hu * (1.18 * hs), b + hf * (0.90 * hs) + Y * (a * 0.60 * hs) - hu * (0.96 * hs)], 0.150 * hs, 5, false)


static func _arm(k: Dictionary, P: Array, r: float, bone: int, limb := true) -> void:
	var m := P.size(); var R: Array = []; var c := Base.hexc("b9553c"); var u := Base.hexc("f0cfae")
	for i in m: R.append(r * lerpf(1.0, 0.10, pow(float(i) / (m - 1), 0.9)))
	var d := {"P": P, "R": R, "col": c, "col2": Base.hexc("d98a64"), "bone": bone, "tone": 1}
	if limb: d.limb = true
	else: d.cheap = 7
	k.hard.append(d)


## The long ones. On its own body all eight; on another's, three a side in place of the hind legs, spread wide so they show.
static func arms(k: Dictionary) -> void:
	var F: Dictionary = k.F; var own: bool = k.pet.lead == "octopus"; var hip: Vector3 = F.P0.lerp(F.P1, 0.5 if own else 0.12); var h: float = maxf(0.10, hip.z - F.rh * 0.35); var w: float = lerpf(F.rw, F.cw, 0.3) * 0.62; var fans: Array = [62.0, 22.0, -22.0, -62.0] if own else [18.0, -22.0, -60.0]; var z: float = clampf(F.bl / 0.6, 0.9, 1.15) * (1.0 if not own else 1.05)
	for sd: float in [1.0, -1.0]:
		for j in fans.size():
			var a := deg_to_rad(fans[j] + sd * 5.0); var d := Vector3(sin(a), sd * cos(a), 0); var b := Vector3(hip.x + 0.16 * sin(a) * z, sd * w, h); var s := Vector3(d.y, -d.x, 0) * (1.0 if (j + int(sd > 0)) % 2 else -1.0); var P: Array = []
			for q in [[0.0, 1.0, 0.0], [0.17, 1.02 if h < 0.45 else 0.78, 0.03], [0.34, 0.42, 0.06], [0.49, 0.0, 0.04], [0.68, 0.0, -0.04], [0.85, 0.32 / h * 0.40, -0.05], [0.83, 0.32 / h * 1.0, 0.03]]: P.append(b * Vector3(1, 1, 0) + d * (q[0] * z) + s * (q[2] * z) + Z * maxf(0.050 if q[0] < 0.7 else 0.03, h * q[1]))
			_arm(k, P, 0.074 * z, 0)
			for i in 11: # suckers down the inside
				var u := 1.3 + i * 0.42; var c := mini(5, int(u)); var t := u - c; var q := Base.cr3(P[maxi(0, c - 1)], P[c], P[c + 1], P[mini(6, c + 2)], t); var r := 0.074 * z * lerpf(1.0, 0.10, pow(u / 6.0, 0.9)); var f := ((P[c + 1] as Vector3) - (P[c] as Vector3)).normalized(); var side := f.cross(Z).normalized() * (1.0 if f.cross(Z).dot(Vector3(0, 0, 1) + d * 0.2) > 0 else 1.0); var n := (side * -sd * 0.5 + d * 0.6 - Z * 0.25 if u < 3.4 else side * (1.0 if side.dot(d) >= 0 else -1.0) + Z * 0.2).normalized(); n = (n - f * n.dot(f)).normalized()
				k.stick.append({"P": [q + n * (r * 0.80), q + n * (r * 1.16)], "R": [r * 0.40, r * 0.52], "col": Base.hexc("f3dcc0"), "col2": Base.hexc("e0a07e"), "cheap": 5, "on": k.hard.size() - 1, "joint": c})
static func hind(F: Dictionary) -> Array: return Tools.ghosts(F.P1.x, F.P0.x, 0.09, 0.36).slice(2)


static func tail(F: Dictionary) -> Dictionary: # one more arm
	var p: Vector3 = F.P0; var h: float = p.z; var x: float = -F.rh * 0.8; return {"T": Tools.line(p, [[x, -0.02], [x - 0.14, -0.30 * h], [x - 0.28, -0.68 * h], [x - 0.46, 0.055 - h], [x - 0.66, 0.05 - h], [x - 0.80, 0.16 - h], [x - 0.76, 0.32 - h], [x - 0.65, 0.33 - h]], 1.0, 0.045), "w": Tools.ease([0.10, 0.082, 0.070, 0.058, 0.046, 0.034, 0.022, 0.008]), "h": Tools.ease([0.10, 0.082, 0.070, 0.058, 0.046, 0.034, 0.022, 0.008])}
