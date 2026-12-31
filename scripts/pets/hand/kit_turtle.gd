extends RefCounted
## TURTLE. Famous for: a high domed shell of plates with a rim all round, a wrinkled neck, a hooked beak, stubby legs.
const Base := preload("res://scripts/pets/pet_maker.gd")
const Tools := preload("res://scripts/pets/hand/kit_tools.gd")
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const COAT := {"mark": "cobble", "creep": 0.2}


static func frame() -> Dictionary:
	return {"P1": Vector3(0.32, 0, 0.30), "P0": Vector3(-0.34, 0, 0.28), "cw": 0.200, "ch": 0.130, "rw": 0.200, "rh": 0.120, "bl": 0.66, "lg": 0.26, "knee": 0.0, "wing": Vector3(0.24, 0.12, 0.42), "legs": Tools.four({"fx": 0.30, "fz": 0.25, "hx": -0.32, "hz": 0.24, "y": 0.205, "out": 1.32, "bend": 0.020, "hw": 1.0, "w": [0.088, 0.082, 0.074, 0.078], "h": [0.095, 0.088, 0.078, 0.082], "foot": "stump", "r": 0.082, "stag": 0.03, "reach": 0.24}),
		"mid": [[Vector3(0.16, 0, 0.320), 0.255, 0.145], [Vector3(-0.01, 0, 0.330), 0.275, 0.150], [Vector3(-0.18, 0, 0.315), 0.250, 0.140]]}


static func neck(F: Dictionary) -> Dictionary:
	var p: Vector3 = F.P1; return {"n": [p + Vector3(0.11, 0, 0.05), p + Vector3(0.21, 0, 0.15), p + Vector3(0.29, 0, 0.27)], "w": [0.080, 0.076, 0.082, 0.100], "h": [0.078, 0.076, 0.082, 0.098], "hs": 0.165, "pitch": -6.0, "set": [0.42, 0.12]}


static func head(k: Dictionary) -> void:
	var M = load("res://scripts/pets/hand/hand_maker.gd"); var s: Base.Shapes = k.s; var hs: float = k.hs; var hf: Vector3 = k.hf; var hu: Vector3 = k.hu; var HP: Callable = k.HP; var a := Base.hexc("8d8352"); var b := Base.hexc("4a4428")
	s.ball(HP.call(0, 0, 0.02), Vector3(0.86, 0.66, 0.58) * hs, hf, hu, 0.05); s.ball(HP.call(0.48, 0, -0.04), Vector3(0.50, 0.50, 0.46) * hs, hf, hu, 0.05); s.tube([HP.call(-0.10, 0, -0.34), HP.call(0.40, 0, -0.42), HP.call(0.80, 0, -0.42)], [0.48 * hs, 0.40 * hs, 0.26 * hs], [0.18 * hs, 0.15 * hs, 0.10 * hs], 8, 0.016)
	M.eyes(k, 0.215, [54.0, 14.0, 0.34, 0.10, 0.10]); k.nose = HP.call(1.02, 0, 0.0)
	k.hard.append({"P": [HP.call(0.52, 0, 0.10), HP.call(0.86, 0, 0.08), HP.call(1.06, 0, -0.12), HP.call(1.00, 0, -0.48)], "R": [0.20 * hs, 0.270 * hs, 0.190 * hs, 0.015 * hs], "col": a, "col2": b, "bone": 5}); k.hard.append({"P": [HP.call(0.35, 0, -0.40), HP.call(0.68, 0, -0.42), HP.call(0.90, 0, -0.38)], "R": [0.20 * hs, 0.19 * hs, 0.06 * hs], "col": a, "col2": b, "bone": 5, "cheap": 7})
	M.mouth(k, [[0.80, -0.27], [0.45, -0.25], [0.0, -0.17]])


## The dome, laid over whatever back it's on, with a peak on each plate down the middle.
static func back(k: Dictionary) -> void:
	var F: Dictionary = k.F; var M = load("res://scripts/pets/hand/hand_maker.gd"); var pal := [Base.hexc("70582f"), Base.hexc("c4a457"), Base.hexc("3a2f1a")]; var P0: Vector3 = k.P0; var P1: Vector3 = k.P1; var ax := (P1 - P0).normalized(); var up := Vector3(-ax.z, 0, ax.x); var ln: float = (P1 - P0).length(); var c := P0.lerp(P1, 0.47); var rows := 13; var cols := 41
	var wide: float = maxf(F.cw, F.rw); var tall: float = maxf(F.ch, F.rh)
	for m in F.mid: wide = maxf(wide, m[1]); tall = maxf(tall, m[2] + absf((m[0] - c).dot(up)))
	var A: float = ln * 0.5 + maxf(F.rh, F.ch) * 0.70 + 0.03; var W: float = wide * 1.26 + 0.075; var H: float = maxf(tall * 1.20 + 0.05, W * 0.86); var drop: float = minf(tall * 0.42, 0.10); var pts := PackedVector3Array(); var cl := PackedVector3Array(); var uv := PackedVector2Array(); k.shell_top = c + up * H
	for i in rows: # rings from the peak out; the last two make the rim and the turned-under lip
		var t := minf(float(i) / (rows - 3), 1.0); var e := t * PI * 0.5; var lip := maxi(0, i - (rows - 3))
		for j in cols:
			var a := TAU * j / (cols - 1); var r := sin(e) * (1.0 + (0.085 if lip == 1 else 0.0)) * (0.80 if lip == 2 else 1.0); var x := cos(a) * r; var y := sin(a) * r; var h := H * pow(maxf(0.0, cos(e)), 0.92) - drop * smoothstep(0.55, 1.0, t) - (0.018 if lip == 1 else (0.045 if lip == 2 else 0.0))
			var bump := 0.0
			if absf(y) < 0.34 and lip == 0: bump = 0.030 * (0.5 + 0.5 * cos((x * 2.4) * TAU)) * (1.0 - absf(y) / 0.34) * (1.0 - t * 0.5)
			if lip == 1: h += 0.014 * cos(a * 24.0) ; r = 1.0
			pts.append(c + ax * (x * A) + Y * (y * W) + up * (h + bump)); uv.append(Vector2(cos(a), sin(a)) * (t * 0.93 + 0.035 * lip)); cl.append((pal[0] as Vector3).lerp(pal[1], clampf(0.40 + 0.40 * sin(x * 7.0) * cos(y * 6.0), 0.0, 1.0)))
	k.hard.append({"sheet": pts, "rows": rows, "cl": cl, "uv": uv, "bone": 1, "shell": 4.0})
	var b := c - up * (drop + 0.02); var deep: float = clampf(maxf(0.05, tall * 0.55), 0.03, maxf(0.03, b.z - A * 0.9 * absf(ax.z) - 0.01)); b.z = maxf(b.z, deep + 0.01); k.s.ball(b, Vector3(A * 0.90, W * 0.86, deep), ax, up, 0.05)              # and a belly plate, so nothing shows a gap


static func tail(F: Dictionary) -> Dictionary:
	return {"T": Tools.line(F.P0, [[-F.rh * 0.9, 0.0], [-F.rh * 0.9 - 0.08, -0.03], [-F.rh * 0.9 - 0.17, -0.07], [-F.rh * 0.9 - 0.27, -0.08]], 1.0, 0.045), "w": Tools.ease([0.085, 0.056, 0.034, 0.008]), "h": Tools.ease([0.075, 0.052, 0.032, 0.008])}
