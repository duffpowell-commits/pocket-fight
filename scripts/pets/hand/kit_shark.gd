extends RefCounted
## SHARK. Famous for: the fin on its back, a tail like a crescent moon, a pointed nose over a jaw full of teeth, gill slits.
const Base := preload("res://scripts/pets/pet_maker.gd")
const Tools := preload("res://scripts/pets/hand/kit_tools.gd")
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const COAT := {"mark": "split", "creep": 0.25}


## Out of the water it props itself up on its fins.
static func frame() -> Dictionary:
	var L: Array = []
	for q in [["FL", 1.0, 0.02], ["FR", -1.0, -0.02]]: var s: float = q[1]; var o: float = q[2]; L.append({"n": q[0], "at": [Vector3(0.26, s * 0.13, 0.36), Vector3(0.20 + o, s * 0.27, 0.27), Vector3(0.12 + o, s * 0.38, 0.15), Vector3(0.02 + o, s * 0.47, 0.030)], "w": [0.050, 0.030, 0.022, 0.014], "h": [0.130, 0.110, 0.080, 0.030], "foot": "none", "r": 0.03, "reach": 0.34})
	for q in [["HL", 1.0, -0.02], ["HR", -1.0, 0.02]]: var s: float = q[1]; var o: float = q[2]; L.append({"n": q[0], "at": [Vector3(-0.42, s * 0.09, 0.33), Vector3(-0.45 + o, s * 0.17, 0.23), Vector3(-0.50 + o, s * 0.23, 0.12), Vector3(-0.56 + o, s * 0.28, 0.025)], "w": [0.036, 0.024, 0.018, 0.012], "h": [0.085, 0.070, 0.050, 0.020], "foot": "none", "r": 0.03, "reach": 0.24})
	return {"P1": Vector3(0.32, 0, 0.44), "P0": Vector3(-0.40, 0, 0.42), "cw": 0.180, "ch": 0.205, "rw": 0.115, "rh": 0.145, "bl": 0.72, "lg": 0.34, "knee": 0.0, "wing": Vector3(0.24, 0.10, 0.58), "legs": L,
		"mid": [[Vector3(0.15, 0, 0.460), 0.188, 0.222], [Vector3(-0.05, 0, 0.460), 0.175, 0.212], [Vector3(-0.23, 0, 0.440), 0.146, 0.180]]}


static func neck(F: Dictionary) -> Dictionary: # none: it runs straight into the nose
	var p: Vector3 = F.P1; var z: float = clampf(F.ch / 0.20, 0.72, 1.1); return {"n": [p + Vector3(0.10, 0, 0.02 + 0.05 * (1.1 - z)), p + Vector3(0.18, 0, 0.05), p + Vector3(0.25, 0, 0.07)], "w": [0.125 * z, 0.145 * z, 0.160 * z, 0.172 * z], "h": [0.14 * z, 0.165 * z, 0.180 * z, 0.195 * z], "hs": 0.215 * lerpf(0.85, 1.0, z), "pitch": -3.0, "set": [0.25, 0.05]}


static func head(k: Dictionary) -> void:
	var M = load("res://scripts/pets/hand/hand_maker.gd"); var s: Base.Shapes = k.s; var hs: float = k.hs; var hf: Vector3 = k.hf; var hu: Vector3 = k.hu; var HP: Callable = k.HP; var ivory := Base.hexc("f7f2e4"); var red := Base.hexc("8a2430")
	s.ball(HP.call(0, 0, 0.0), Vector3(0.86, 0.72, 0.78) * hs, hf, hu, 0.06); s.tube([HP.call(0.10, 0, 0.14), HP.call(0.85, 0, 0.10), HP.call(1.45, 0, 0.12), HP.call(1.86, 0, 0.16)], [0.64 * hs, 0.47 * hs, 0.27 * hs, 0.07 * hs], [0.52 * hs, 0.35 * hs, 0.20 * hs, 0.06 * hs], 12, 0.05)
	s.tube([HP.call(-0.10, 0, -0.42), HP.call(0.50, 0, -0.66), HP.call(0.98, 0, -0.70)], [0.54 * hs, 0.38 * hs, 0.16 * hs], [0.22 * hs, 0.15 * hs, 0.09 * hs], 8, 0.02); k.hard.append({"P": [HP.call(-0.05, 0, -0.30), HP.call(0.50, 0, -0.42), HP.call(0.96, 0, -0.44)], "R": [0.30 * hs, 0.30 * hs, 0.10 * hs], "col": red, "bone": 5, "cheap": 8})
	M.eyes(k, 0.165, [66.0, 14.0, 0.52, 0.12, 0.12]); k.nose = HP.call(1.90, 0, 0.16)
	for j in 11: # teeth, upper and lower, in the open mouth
		var a := lerpf(-1.25, 1.25, j / 10.0)
		var u: Vector3 = HP.call(0.52 + 0.66 * cos(a), 0.46 * sin(a), -0.12 - 0.05 * absf(sin(a))); k.hard.append({"P": [u + hu * (0.06 * hs), u - hu * (0.20 * hs) - hf * (0.02 * hs)], "R": [0.066 * hs, 0.006 * hs], "col": ivory, "bone": 5, "cheap": 4})
		if j % 2 == 0: var d: Vector3 = HP.call(0.40 + 0.54 * cos(a), 0.34 * sin(a), -0.64); k.hard.append({"P": [d - hu * (0.05 * hs), d + hu * (0.17 * hs)], "R": [0.056 * hs, 0.006 * hs], "col": ivory, "bone": 5, "cheap": 4})
	for sd: float in [1.0, -1.0]: # gills
		for j in 5:
			var L: Array = []; var W: Array = []
			for q in 6: var t := q / 5.0; var o: Vector3 = HP.call(-0.52 - 0.20 * j - 0.10 * sin(t * PI), 0, 0.34 - 0.80 * t); L.append(Base.march(s, o, Y * sd)); W.append(hs * 0.030 * (0.4 + sin(t * PI)))
			k.hard.append({"P": L, "R": W, "col": Base.hexc("17141a"), "bone": 4, "line": 1, "cheap": 4})


## The fin: from any body, or out of the top of a shell. It leans the way the back does, so on a bird it points behind, and it keeps clear of the head.
static func back(k: Dictionary) -> void:
	var F: Dictionary = k.F; var i: int = k.near.call(F.mid[0][0].lerp(F.mid[1][0], 0.6)); var Q: PackedFloat32Array = k.Q; var b := Vector3(Q[i * 5], 0, Q[i * 5 + 2] + Q[i * 5 + 4] * 0.80); var z: float = clampf(F.bl / 0.70, 0.85, 1.2) * 1.05
	if k.has("shell_top"): b = k.shell_top - Z * 0.05
	if k.pet.lead == "scorpion": z *= 0.72      # its tail goes over the top
	var P: Array = []; var M = load("res://scripts/pets/hand/hand_maker.gd")
	var most: int = int(k.near.call(k.P0)) - 2
	for turn in 24:
		P = []; var at: Array = M.spot(k, i, 0.0, 0.0); var up: Vector3 = ((at[1] as Vector3) * 0.75 + Z * 0.25).normalized(); var c: Vector3 = at[0] - (at[1] as Vector3) * (Q[i * 5 + 4] * 0.20)
		for t: float in [0.0, 0.2, 0.4, 0.6, 0.8, 1.0]: P.append(c + (at[2] as Vector3) * ((0.30 * pow(t, 1.5) - 0.03) * z) + up * (0.50 * z * t))
		var clear := 9.0; for p: Vector3 in P: clear = minf(clear, p.distance_to(k.hc)); clear = minf(clear, minf(p.distance_to(k.n3), p.distance_to(k.get("bag", k.n3)) - k.hs * 0.35 * float(k.has("bag"))))
		if k.pet.lead == "octopus": for p: Vector3 in P: clear = minf(clear, p.distance_to(k.n2) + k.hs * 0.35)      # hardly any back there: keep off the neck too
		if k.has("shell_top") or clear > k.hs * 1.15 + 0.22 * z: break
		if i < most: i += 2
		else: z *= 0.92
	if k.has("shell_top"):
		var pts := PackedVector3Array(); var cl := PackedVector3Array()       # hard, like the shell it stands on
		for r in 9:
			var t := r / 8.0; var c := b + Vector3((-0.30 * pow(t, 1.5) + 0.03) * z, 0, 0.50 * z * t); var h := lerpf(0.23, 0.02, pow(t, 0.8)) * z; var w := lerpf(0.045, 0.008, t) * z
			for j in 13: var a := TAU * j / 12.0; pts.append(c + Vector3(cos(a) * h, sin(a) * w, 0)); cl.append(Base.hexc("6f8596").lerp(Base.hexc("3a4c5e"), t))
		k.hard.append({"sheet": pts, "rows": 9, "cl": cl, "bone": 1, "shell": 7.0}); return
	k.fin_on = lerpf(9.0, 10.0, 0.3); k.fin_s = k.cum[i]
	P.push_front((P[0] as Vector3).lerp(P[1], -0.55))      # its foot is narrow, or it would come out under a thin body like a keel
	k.fin = k.s.tube(P, [0.040, 0.045, 0.030, 0.022, 0.017, 0.013, 0.009], [0.05, 0.25, 0.195, 0.145, 0.10, 0.060, 0.015].map(func(v: float) -> float: return v * z), 11, 0.10)


static func tail(F: Dictionary) -> Dictionary:
	var up: bool = F.P1.z - F.P0.z > 0.15; var z := 1.45 if up else 1.0      # longer on a bird, or its wings hide it
	var r: float = minf(F.rh, 0.145); return {"T": Tools.line(F.P0, [[-F.rh * 0.85, 0.01], [-F.rh * 0.85 - 0.18 * z, 0.02], [-F.rh * 0.85 - 0.38 * z, 0.04], [-F.rh * 0.85 - 0.58 * z, 0.07]], 1.0, 0.24), "w": Tools.ease([r * 0.78, r * 0.52, r * 0.30, 0.022]), "h": Tools.ease([r * 0.95, r * 0.66, r * 0.42, 0.045])}
static func tail_end(k: Dictionary) -> void: pass
static func tail_skin(k: Dictionary) -> void: # grown into the skin, before it closes
	var e: Vector3 = k.T[8]; var d := ((k.T[9] as Vector3) - (k.T[6] as Vector3)).normalized()
	for q in [[1.0, 0.56 if k.pet.lead != "owl" else 0.72], [-1.0, minf(0.36, e.z - 0.05)]]:
		var P: Array = []
		for t: float in [0.0, 0.25, 0.5, 0.75, 1.0]: P.append(e + d * (0.02 + 0.30 * pow(t, 1.5)) + Z * (q[0] * q[1] * t))
		k.s.tube(P, [0.034, 0.022, 0.017, 0.013, 0.009], [0.115, 0.100, 0.078, 0.050, 0.013], 10, 0.05)
