extends RefCounted
## Pets whose animals are shaped by hand. No numbers are averaged: every part of the recipe (pet_recipe.gd) is grown whole by the animal that
## gives it, at the size it needs to be known by its shadow. One kit file per animal:
##   frame()      the body it stands in when it leads          neck(F)   how its neck and head sit on any body
##   head(k)      ears(k)      horns(k)      wings(k)      back(k)      arms(k)      tail(F), tail_end(k)
##   COAT         its markings: they keep their pattern whatever the colors (hand_pet.gdshader), and run on into the next animal's
## The skin, bones, ink and drawing are the game's own (pet_maker.gd). Builder space: x forward, y left, z up.

const Base := preload("res://scripts/pets/pet_maker.gd")
const Parts := preload("res://scripts/pets/pet_parts.gd")
const Ink := preload("res://scripts/pets/pet_ink.gd")
const KIT := {"fox": preload("res://scripts/pets/hand/kit_fox.gd"), "porcupine": preload("res://scripts/pets/hand/kit_porcupine.gd"), "giraffe": preload("res://scripts/pets/hand/kit_giraffe.gd"), "elephant": preload("res://scripts/pets/hand/kit_elephant.gd"), "owl": preload("res://scripts/pets/hand/kit_owl.gd"), "peacock": preload("res://scripts/pets/hand/kit_peacock.gd"), "shark": preload("res://scripts/pets/hand/kit_shark.gd"), "octopus": preload("res://scripts/pets/hand/kit_octopus.gd"), "snake": preload("res://scripts/pets/hand/kit_snake.gd"), "turtle": preload("res://scripts/pets/hand/kit_turtle.gd"), "centipede": preload("res://scripts/pets/hand/kit_centipede.gd"), "scorpion": preload("res://scripts/pets/hand/kit_scorpion.gd")}
const KNOWN := {"wings": ["owl"], "horns": ["elephant", "giraffe", "centipede"], "back": ["turtle", "porcupine", "shark"], "arms": ["scorpion", "centipede", "octopus"]}      # what an animal is known by grows even when another one holds that part: a fin stands on a shell
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const SIDES := [1.0, -1.0]
const SURE := 2.6                # how far from the skin the grower still looks (pet_maker.gd, _layer)
const ROUND := 10                # markings meet all the way round the body: this many half steps
const KIND := {"plain": 0.0, "patch": 1.0, "diamond": 2.0, "fleck": 3.0, "crease": 4.0, "cobble": 5.0, "band": 6.0, "split": 7.0, "blotch": 8.0, "scallop": 9.0}


static func whole(recipe: Dictionary, threads := true) -> Dictionary:
	var g := build(recipe, 3.0, threads); var c := _first(g); g = build(recipe, c, threads)
	for again in 3: # more little marks than guessed: the skin gives way, a shade wider
		if _tris(g) <= Base.BUDGET: break
		c = _wider(g, c); g = build(recipe, c, threads)
	return g


static func _tris(g: Dictionary) -> int: return (g.I.size() + g.marks.I.size() + g.extra.I.size() + g.eye.I.size()) / 3
static func _first(g: Dictionary) -> float: return clampf(sqrt(g.I.size() / 3.0 * 9.6 / maxf(Base.BUDGET - (g.extra.I.size() + g.eye.I.size()) / 3.0 - g.marks.I.size() / 3.0 * 3.6, 9000.0)), 0.75, 2.2)
static func _wider(g: Dictionary, c: float) -> float: return c * sqrt(g.I.size() / 3.0 / maxf(6000.0, g.I.size() / 3.0 - (_tris(g) - Base.BUDGET) * 1.25 - 300.0))


## The same pet, for a browser: no spare thread there, so it grows a slice at a time between frames, and the page never stands still for long.
## `coarse` 1 = whole(), anything else = one build().
## `still` says whether anybody is waiting for it: when nobody is, it stops at the next slice and gives {}.
static func slowly(recipe: Dictionary, coarse: float, tree: SceneTree, still := Callable()) -> Dictionary:
	if coarse != 1.0: return await _between(recipe, coarse, tree, still)
	var g: Dictionary = await _between(recipe, 3.0, tree, still)
	if g.is_empty(): return g
	var c := _first(g); g = await _between(recipe, c, tree, still)
	for again in 3:
		if g.is_empty() or _tris(g) <= Base.BUDGET: break
		c = _wider(g, c); g = await _between(recipe, c, tree, still)
	return g
static func _between(recipe: Dictionary, coarse: float, tree: SceneTree, still: Callable) -> Dictionary:
	var f := {"ask": true}; build(recipe, coarse, false, f); f.erase("ask"); f.layers = []; await tree.process_frame; var t := Time.get_ticks_msec()
	for z: int in f.bz:
		if not _go_on(still): return {}
		f.layers.append(Base._layer(f.flat, f.lo, f.g, f.bx, f.by, z, f.sure))
		if Time.get_ticks_msec() - t > 24: await tree.process_frame; t = Time.get_ticks_msec()
	await tree.process_frame; return build(recipe, coarse, false, f) if _go_on(still) else {}
static func _go_on(still: Callable) -> bool: return still.is_null() or still.is_valid() and still.call()


## `field`: the slow half, worked out beforehand (slowly). With "ask" in it, it only gets told what there is to work out.
static func build(pet: Dictionary, coarse := 1.0, threads := true, field := {}) -> Dictionary:
	var clock := Time.get_ticks_usec(); var ms := {}; Base.load_data(); var s := Base.Shapes.new(); var hard: Array[Dictionary] = []; var bones: Array[Dictionary] = []
	var c := Base.colors_of(pet); var lead = KIT[pet.lead]; var F: Dictionary = lead.frame()
	if pet.face == "giraffe" and pet.lead in ["snake", "centipede"]: F = KIT.giraffe.stand(F)      # a body with no legs of its own is carried by the ones in front
	var P1: Vector3 = F.P1; var P0: Vector3 = F.P0; var nk: Dictionary = KIT[pet.face].neck(F); var throat: String = pet.face; var tl: Dictionary = KIT[pet.tail].tail(F); var T: Array = tl.T
	for i in T.size(): T[i].z = maxf(T[i].z, tl.h[i] + 0.006)      # it lies on the ground, not in it
	if pet.face != "giraffe" and pet.names.has("giraffe"): throat = "giraffe"      # a long neck, or a hood, is worth more than a face's own neck
	elif pet.face != "snake" and pet.tail != "snake" and pet.names.has("snake") and pet.lead != "snake": throat = "snake"
	if throat != pet.face: var o: Dictionary = KIT[throat].neck(F); nk.n = o.n; nk.w = [minf(nk.w[0], o.w[0] * 1.5), o.w[1], o.w[2], o.w[3]]; nk.h = [minf(nk.h[0], o.h[0] * 1.5), o.h[1], o.h[2], o.h[3]]
	# ---- one line from the head to the tip of the tail
	var n1: Vector3 = nk.n[0]; var n2: Vector3 = nk.n[1]; var n3: Vector3 = nk.n[2]; var hs: float = nk.hs; var pitch := deg_to_rad(nk.pitch); var hf := Vector3(cos(pitch), 0, sin(pitch)); var hu := hf.cross(Y); var hc: Vector3 = n3 + hf * (hs * nk.set[0]) + hu * (hs * nk.set[1])
	var S: Array = [hc - hf * (hs * 0.25), n3, n2, n1, P1]; var W: Array = nk.w + [F.cw]; var H: Array = nk.h + [F.ch]
	for m in F.mid: S.append(m[0]); W.append(m[1]); H.append(m[2])
	S.append(P0); W.append(F.rw); H.append(F.rh); S.append_array(T); W.append_array(tl.w); H.append_array(tl.h)
	var Q := s.tube(S, W, H, 90, 0.05, Y, "spine"); var nQ := Q.size() / 5
	var near := func(q: Vector3) -> int:
		var b := 0; var m := 1e9
		for i in nQ:
			var d := Vector2(Q[i * 5] - q.x, Q[i * 5 + 2] - q.z).length_squared()
			if d < m: m = d; b = i
		return b
	var cum := PackedFloat32Array([0.0])
	for i in range(1, nQ): cum.append(cum[i - 1] + Vector2(Q[i * 5] - Q[i * 5 - 5], Q[i * 5 + 2] - Q[i * 5 - 3]).length())
	var at_s := func(q: Vector3) -> float: return cum[near.call(q)]
	# ---- the bones every pet has, same names and order, so every walk and attack already works
	for b in [["hips", -1, P0], ["mid", 0, F.mid[1][0]], ["chest", 1, P1], ["neck1", 2, n1], ["neck2", 3, n2], ["head", 4, n3]]: bones.append({"n": b[0], "p": b[1], "at": b[2]})
	var tail_s := PackedFloat32Array()
	for i in 8: bones.append({"n": "tail%d" % i, "p": 0 if i == 0 else 5 + i, "at": T[i]}); tail_s.append(at_s.call(T[i]))
	var HP := func(x: float, y: float, z: float) -> Vector3: return hc + hf * (x * hs) + Y * (y * hs) + hu * (z * hs)
	var k := {"pet": pet, "F": F, "f": {"cw": F.cw, "ch": F.ch, "rw": F.rw, "rh": F.rh, "bl": F.bl, "wh": F.ch, "ww": F.cw, "nt": nk.w[2]}, "s": s, "hard": hard, "feathers": [] as Array[Dictionary], "bones": bones, "pal": {"main": c.all[0], "light": c.all[1], "dark": c.all[2]}, "hs": hs, "hf": hf, "hu": hu, "hc": hc, "HP": HP, "Q": Q, "nQ": nQ, "near": near, "cum": cum, "sEnd": cum[nQ - 1], "P0": P0, "P1": P1, "n1": n1, "n2": n2, "n3": n3, "T": T, "mid": func(t: float) -> Vector3: return P0.lerp(P1, t),
		"knees": PackedFloat32Array(), "lines": PackedFloat32Array(), "steps": [] as Array[Dictionary], "stick": [] as Array[Dictionary], "later": [], "at": {"n2": at_s.call(n2), "n1": at_s.call(n1), "chest": at_s.call(P1), "hip": at_s.call(P0), "tail": at_s.call(T[0]), "t": tail_s}, "legs": [] as Array[Dictionary], "ears": [] as Array[Dictionary], "eyes": [] as Array[Dictionary]}
	if F.get("chest"): F.chest.call(k)
	var trousers := 0.0      # who holds the middle may bring its own hind legs, or stand there on its arms
	for w: String in ["centipede", "octopus", "owl"]:
		if w != pet.lead and w in pet.names and F.lg > 0.0 and F.legs[0].has("w") and (w != "owl" or pet.wings == "owl"):
			F.legs = F.legs.filter(func(l: Dictionary) -> bool: return l.n[0] == "F") + KIT[w].hind(F); trousers = 1.0 if w == "owl" else 0.0; break
	for l in F.legs: _leg(k, l)
	KIT[pet.face].head(k); k.eb = bones.size()
	if pet.ears != null and KIT[pet.ears].has_method("ears"): KIT[pet.ears].ears(k)
	while bones.size() < k.eb + 2: bones.append({"n": "earL" if bones.size() == k.eb else "earR", "p": 5, "at": HP.call(-0.1, 0.3 if bones.size() == k.eb else -0.3, 0.5)})
	k.wb = bones.size()
	for sd: float in SIDES: bones.append({"n": "wingL" if sd > 0 else "wingR", "p": 2, "at": F.wing * Vector3(1, sd, 1)})
	if KIT[throat].has_method("neck_end"): KIT[throat].neck_end(k)
	if KIT[pet.tail].has_method("tail_skin"): KIT[pet.tail].tail_skin(k)
	for c_: Callable in k.later: c_.call(k)
	var g_ := 0; var own: String = pet.coat if pet.get("coat") else pet.lead; for h_: Dictionary in hard: if h_.has("tone") and pet.face != own: h_.g = 6      # an octopus's beard, on somebody else's coat
	for part: String in ["wings", "horns", "back", "arms"]:       # each group of pieces can wear its own colors
		g_ += 1; var h0 := hard.size(); var f0: int = k.feathers.size(); var who = pet.get(part)
		if part == "horns" and who == null and (pet.face == "peacock" or pet.names.has("peacock") and pet.face != "elephant"): KIT.peacock.horns(k)
		for n: String in KNOWN[part]: if n == who or who != null and n in pet.names:
			var h2 := hard.size(); KIT[n].call(part, k)
			for i in range(h2, hard.size()): hard[i].g = {"back": 7, "arms": 6}.get(part, g_) if who == own and n != own else g_      # the coat's own piece keeps its colors; a guest standing beside it takes the coat's
		for i in range(h0, hard.size()): if not hard[i].has("g"): hard[i].g = g_
		for i in range(f0, k.feathers.size()): k.feathers[i].g = g_
	var h1 := hard.size(); var f1: int = k.feathers.size()
	if KIT[pet.tail].has_method("tail_end"): KIT[pet.tail].tail_end(k)
	if pet.names.has("peacock"): KIT.peacock.fan(k)
	for i in range(h1, hard.size()): hard[i].g = 5
	for i in range(f1, k.feathers.size()): k.feathers[i].g = 5
	var limbs: Array[Dictionary] = []      # an octopus's arms get joints of their own (arm_rig.gd), after every bone the walk and the fight know
	for h_: Dictionary in hard:
		if not h_.has("limb"): continue
		var P_: Array = h_.P; h_.limb = bones.size(); h_.cheap = 8; h_.st = 3; limbs.append({"bone": bones.size(), "at": PackedVector3Array(P_), "r": PackedFloat32Array(h_.R.map(func(q: float) -> float: return q * 1.12 + 0.014))})
		for j in P_.size() - 1: bones.append({"n": "arm%d_%d" % [limbs.size() - 1, j], "p": h_.bone if j == 0 else bones.size() - 1, "at": P_[j]})
	var fan: Array = []      # a peacock's fan in seven pieces, so it can close when there's something to see behind it (pet_3d.gd, set_fan)
	for f_: Dictionary in k.feathers:
		if not f_.has("fan"): continue
		while fan.size() <= int(f_.fan): fan.append([bones.size(), Vector3.ZERO]); bones.append({"n": "fan%d" % (fan.size() - 1), "p": 0, "at": f_.o})
		f_.bone = fan[f_.fan][0]; fan[f_.fan][1] += f_.d
	for q: Dictionary in k.stick: var on: Dictionary = hard[q.on]; q.bone = int(on.limb) + mini(q.joint, on.P.size() - 2); q.g = on.get("g", 0); hard.append(q)
	ms.shape = Base._lap(clock); clock = Time.get_ticks_usec()

	# ---- one skin over all of it (the game's own grower)
	var lo := Vector3.INF; var hi := -Vector3.INF
	for q in s.tubes:
		for i in range(0, q.size(), 5): var p := Vector3(q[i], q[i + 1], q[i + 2]); var r := Vector3.ONE * maxf(q[i + 3], q[i + 4]); lo = lo.min(p - r); hi = hi.max(p + r)
	for b in s.balls: var r := Vector3.ONE * maxf(b[1].x, maxf(b[1].y, b[1].z)); lo = lo.min(b[0] - r); hi = hi.max(b[0] + r)
	lo -= Vector3.ONE * 0.05; hi += Vector3.ONE * 0.05; lo.z = maxf(lo.z, -0.09)
	var B := Base.B; var ext := hi - lo; var g := 0.0150 * coarse; var bx := ceili((ceilf(ext.x / g) + 2) / B); var by := ceili((ceilf(ext.y / g) + 2) / B); var bz := ceili((ceilf(ext.z / g) + 2) / B)
	var sure := 3.8 if ["turtle", "elephant", "shark"].any(func(n: String) -> bool: return n in pet.names) else SURE      # a belly plate, a big ear, a fin: so flat and wide that a corner once got lost
	var flat := Base._flatten(s, g); var layers: Array = field.get("layers", [])
	if field.has("ask"): field.merge({"flat": flat, "lo": lo, "g": g, "bx": bx, "by": by, "bz": bz, "sure": sure}); return {}
	if layers.is_empty(): layers.resize(bz); Base._run(func(z: int) -> void: layers[z] = Base._layer(flat, lo, g, bx, by, z, sure), bz, threads)
	var D := PackedFloat32Array(); var on: Array = []
	for l in layers: D.append_array(l[0]); on.append(l[1])
	ms.field = Base._lap(clock); clock = Time.get_ticks_usec()
	var nx := bx * B; var ny := by * B; var nz := bz * B; var parts: Array = []; parts.resize(bz); Base._run(func(z: int) -> void: parts[z] = Base._verts(D, on[z], lo, g, nx, ny, nz), bz, threads)
	var P := PackedVector3Array(); var N := PackedVector3Array(); var cells := PackedInt32Array(); var id := PackedInt32Array(); id.resize(D.size()); id.fill(-1)
	for q in parts: P.append_array(q[0]); N.append_array(q[1]); cells.append_array(q[2])
	for i in cells.size(): id[cells[i]] = i
	for i in P.size(): if P[i].z < 0.0: P[i].z = P[i].z * 0.1      # flat soles
	var jobs := 8; var tri: Array = []; tri.resize(jobs); Base._run(func(j: int) -> void: tri[j] = Base._tris(D, id, cells, cells.size() * j / jobs, cells.size() * (j + 1) / jobs, nx, ny), jobs, threads)
	var I := PackedInt32Array()
	for q in tri: I.append_array(q)
	ms.skin = Base._lap(clock); clock = Time.get_ticks_usec()

	# ---- where each point sits on the animal
	var sSh: float = at_s.call(P1); var sHip: float = at_s.call(P0); var sTail: float = at_s.call(T[0]); var sEnd := cum[nQ - 1]; var lg: float = F.lg
	var info := {"Q": Q, "cum": cum, "hc": hc, "hf": hf, "hu": hu, "hs": hs, "ears": k.ears, "eb": k.eb, "sHead": at_s.call(n3), "sNeck": at_s.call(n2), "sN1": at_s.call(n1), "sSh": sSh, "sHip": sHip, "sTail": sTail, "sEnd": sEnd, "lg": 0.0, "bl": F.bl, "tl": sEnd - sTail, "tail_s": tail_s, "knees": k.knees, "legs": k.lines,
		"midx": F.get("midx", (P0.x + P1.x) * 0.5), "wing": [], "wbox": [], "wlat": [], "eyes": k.eyes, "er": k.er, "cw": F.cw, "wb": k.wb, "nose": k.nose}
	for i in s.tubes.size():
		if s.ttag[i] == "wing":
			var wq := s.tubes[i]; var bx_ := AABB(Vector3(wq[0], wq[1], wq[2]), Vector3.ZERO); info.wing.append(wq); info.wlat.append(s.tlat[i])
			for q in range(0, wq.size(), 5): bx_ = bx_.expand(Vector3(wq[q], wq[q + 1], wq[q + 2]))
			info.wbox.append(bx_.grow(0.16))
	var at: Array = []; at.resize(jobs); Base._run(func(j: int) -> void: at[j] = Base._attrs(P.slice(P.size() * j / jobs, P.size() * (j + 1) / jobs), N.slice(P.size() * j / jobs, P.size() * (j + 1) / jobs), info), jobs, threads)
	var A := {"c0": PackedFloat32Array(), "c1": PackedFloat32Array(), "c2": PackedFloat32Array(), "c3": PackedFloat32Array(), "b": PackedInt32Array(), "w": PackedFloat32Array(), "way": PackedVector3Array()}
	for q in at:
		for a: String in A: A[a].append_array(q[a])
	# ---- THE MARKINGS KEEP THEIR SHAPE. Each step along the back is as long as a step round it, so a marking is as wide as it's long on a thin
	# neck and on a broad chest. c1.x = steps so far, c3.z = metres so far. The front animal ends at `collar`, the last one starts at `rear`.
	var step := PackedFloat32Array([0.0]); var collar: float = at_s.call(n1) if pet.face != pet.lead or throat != pet.lead else -9.0; var rear: float = sTail if pet.tail != pet.lead else 99.0
	for i in range(1, nQ): step.append(step[i - 1] + (cum[i] - cum[i - 1]) / (TAU * maxf(0.03, (Q[i * 5 + 3] + Q[i * 5 + 4]) * 0.5) / ROUND))
	for i in P.size():
		var m: float = A.c1[i * 4]; var u := clampf(m, 0.0, sEnd - 0.001); var j := cum.bsearch(u); j = clampi(j, 1, nQ - 1); var t := (u - cum[j - 1]) / maxf(1e-5, cum[j] - cum[j - 1])
		if k.has("trunk") and P[i].x > n3.x and _near_line(k.trunk, P[i]) < hs * 0.55: A.c2[i * 4 + 3] = 1.0; A.b[i * 4] = 5; A.w[i * 4] = 1.0; A.w[i * 4 + 1] = 0.0; A.w[i * 4 + 2] = 0.0; A.w[i * 4 + 3] = 0.0; A.c1[i * 4 + 3] = 0.0; m = 0.0
		A.c1[i * 4] = lerpf(step[j - 1], step[j], t) + minf(0.0, m) * 14.0; A.c3[i * 4 + 2] = m
		if lg > 0.0 and P[i].z < lg * 1.05 and A.c3[i * 4 + 1] < 0.05 and k.legs.size() > 0: # what is near a leg's own line belongs to that leg, however close the tail or belly hangs
			var v := _on_leg(k.legs, P[i]); var f_: float = v[0] * Base.ss(0.0, 0.045, absf(P[i].y)) * Base.ss(lg * 1.05, lg * 0.85, P[i].z)
			if f_ > 0.0:
				A.c1[i * 4 + 3] = v[5]; var o := i * 4; var w_: Vector3 = (A.way[i] as Vector3).lerp(Vector3(-0.16, 0, -1), v[5]); w_ -= N[i] * w_.dot(N[i])
				if w_.length_squared() > 0.01: A.way[i] = w_.normalized()
				var w0: float = A.w[o] + (A.w[o + 2] if A.b[o + 2] < 14 else 0.0) + 0.0; var w1: float = A.w[o + 1]; var t_ := maxf(1e-5, w0 + w1)
				if w1 > w0: A.b[o] = A.b[o + 1]                      # keep the stronger of the body's two, then the leg's two
				A.b[o + 1] = v[1]; A.b[o + 2] = v[2]; A.b[o + 3] = 0; A.w[o] = 1.0 - f_; A.w[o + 1] = f_ * (1.0 - v[3]); A.w[o + 2] = f_ * v[3]; A.w[o + 3] = 0.0
		if pet.tail != pet.lead: A.c3[i * 4] = Base.ss(rear - 0.06, rear + 0.06, m) * (1.0 - Base.ss(0.1, 0.4, A.c1[i * 4 + 3]))
	_ease(A, P, k, {"id": id, "cells": cells, "nx": nx, "Z": nx * ny, "g": g, "hc": hc, "hs": hs})
	ms.paint = Base._lap(clock); clock = Time.get_ticks_usec()
	var R := {"head": Base.region([pet.face], pet.face, "head"), "body": Base.region([pet.lead], pet.lead), "tail": Base.region([pet.tail], pet.tail, "tail")}
	var marks := Ink.marks({"P": P, "N": N, "A": A, "id": id, "D": D, "lo": lo, "g": g, "nx": nx, "ny": ny, "nz": nz, "R": R, "hs": hs, "lg": lg, "rough": coarse > 2.0, "collar": collar}, threads)
	ms.ink = Base._lap(clock); clock = Time.get_ticks_usec()
	var extra := Parts.hard_mesh(hard, k.feathers); var eye := Parts.eye_mesh(k.eyes, hf); ms.parts = Base._lap(clock); var hb: Dictionary = Base.data.animals[pet.eyes].nums; var E: Vector3 = k.eyes[0].c + (k.eyes[0].d as Vector3) * k.er - hc
	var kind := func(who: String) -> float: return KIND[KIT[who].COAT.mark]
	var look := {"zone": Vector3(kind.call(throat), kind.call(pet.lead), kind.call(pet.tail)), "edge": Vector4(collar, rear, 0.16, KIT[pet.tail].COAT.get("creep", 0.3)), "disc": Vector4(E.dot(hf) / hs, absf(E.y) / hs, E.dot(hu) / hs, k.er / hs * (2.0 if pet.eyes == "owl" else 2.6) if pet.eyes == "owl" or pet.face == "owl" else 0.0), "facekind": kind.call(pet.face), "tear": 1.0 if pet.face == "fox" else 0.0, "patchy": 0.75 if pet.lead == "giraffe" else 0.0, "knee": F.get("knee", 0.2), "trousers": Vector2(trousers, info.midx), "big": 0.6 if pet.names.has("snake") and not pet.names.has("giraffe") else 1.0}
	return _fit({"P": P, "N": N, "I": I, "A": A, "marks": marks, "extra": extra, "eye": eye, "bones": bones, "R": R, "look": {"bug": hb.m.get("bug", 0), "pw": hb.h.pw, "ph": hb.h.ph, "tilt": deg_to_rad(hb.h.etilt)}, "eyes": k.eyes, "lo": lo, "hi": hi.max(Vector3(0, 0.3, HP.call(0, 0, 2.0).z)), "ms": ms, "leg": lg, "wb": k.wb, "limbs": limbs,
		"joins": {"head": pet.face != pet.lead, "tail": pet.tail != pet.lead, "feet": false, "ears": pet.ears != null and pet.ears != pet.face, "wings": false}, "shapes": s, "colors": c, "steps": k.steps, "fan": fan, "hand": look})


## Which bone along the back each point follows, evened out over the skin. With no neck to speak of, or a fin right behind one, the skin went from
## the chest to the head within a finger's width, and tore like a sail when it bit. The head itself stays stiff, and so does a fin.
static func _ease(A: Dictionary, P: PackedVector3Array, k: Dictionary, f: Dictionary) -> void:
	const LINE := [13, 12, 11, 10, 9, 8, 7, 6, 0, 1, 2, 3, 4, 5]      # bones from the tip of the tail to the head
	var n := P.size(); var at := PackedFloat32Array(); at.resize(34); var cells: PackedInt32Array = f.cells; var id: PackedInt32Array = f.id; var hop: Array[int] = [1, -1, f.nx, -f.nx, f.Z, -f.Z]; var B: PackedInt32Array = A.b; var W: PackedFloat32Array = A.w
	for i in 14: at[LINE[i]] = i
	for i in range(14, 34): at[i] = 13.0 if i in [30, 31] else (10.0 if i > 31 or i < 22 else 8.0)
	var u := PackedFloat32Array(); u.resize(n); var part := PackedFloat32Array(); part.resize(n); var pin := PackedByteArray(); pin.resize(n); var fin: PackedFloat32Array = k.get("fin", PackedFloat32Array()); var hc: Vector3 = f.hc; var hs: float = f.hs
	for i in n:
		var c := 0.0; var s := 0.0; var o := i * 4; var all := 0.0
		for q in 4: var w := W[o + q]; all += w * at[B[o + q]] if B[o + q] < 34 else 0.0; if B[o + q] < 14: c += w; s += w * at[B[o + q]]
		u[i] = s / c if c > 0.02 else all; part[i] = c
		var wing := 0.0; for q in 4: if B[o + q] == 32 or B[o + q] == 33: wing += W[o + q]
		if wing > 0.12: pin[i] = 1; u[i] = 10.0      # and an arm is the chest's
		elif A.c3[o + 1] > 0.02: pin[i] = 1; u[i] = 13.0      # an ear is the head's, whatever neck it hangs beside
		elif u[i] > 12.6 and P[i].distance_to(hc) < hs * 0.85 or A.c2[o + 3] > 0.99 and u[i] > 12.99 and P[i].x > hc.x: pin[i] = 1; u[i] = 13.0
		elif fin.size() > 0 and P[i].z > fin[2] + 0.08:
			for q in range(0, fin.size() - 5, 5):
				if Base.seg_d(P[i], fin, q, Y) < 0.02: pin[i] = 1; u[i] = k.fin_on; A.c1[o] = minf(A.c1[o], k.fin_s); break
	var u0 := u.duplicate(); var hold: float = pow(f.g / 0.12, 2.0); var far: float = 1.7      # each point leans on its own bone and on its neighbors, over about 12 cm; `far` gets there in fewer rounds
	for turn in clampi(int(0.50 / f.g), 8, 24):
		var i := 0 if turn % 2 == 0 else n - 1; var by := 1 if turn % 2 == 0 else -1
		while i >= 0 and i < n:
			if pin[i] == 0:
				var c := cells[i]; var s := u0[i] * hold; var m := hold
				for q in hop:
					var e := id[c + q]
					if e >= 0: s += u[e]; m += 1.0
				u[i] += (s / m - u[i]) * far
			i += by
	for i in n:
		var o := i * 4; var c := part[i]
		if c <= 0.02: continue
		var x := [-1, -1]; var y := [0.0, 0.0]      # at most two bones that aren't along the back: a leg's
		for q in 4:
			if B[o + q] >= 14 and W[o + q] > 0.0: var z := 0 if y[0] <= y[1] else 1; if W[o + q] > y[z]: x[z] = B[o + q]; y[z] = W[o + q]
		var j := clampi(int(u[i]), 0, 12); var t := clampf(u[i] - j, 0.0, 1.0); var whole: float = c + y[0] + y[1]
		B[o] = LINE[j]; B[o + 1] = LINE[j + 1]; W[o] = c * (1.0 - t) / whole; W[o + 1] = c * t / whole
		for q in 2: B[o + 2 + q] = maxi(0, x[q]); W[o + 2 + q] = y[q] / whole
	A.b = B; A.w = W


## A giraffe and a scorpion have to fit in one fight and on one phone. Tall or long ones are made smaller, all of them together, once they're grown,
## so their proportions and their markings stay as they were shaped.
static func _fit(g: Dictionary) -> Dictionary:
	var top := 0.0; var fore := -9.0; var back := 9.0; var side := 0.0
	for q: PackedVector3Array in [g.P, g.extra.P]:
		for i in range(0, q.size(), 5): var p := q[i]; top = maxf(top, p.z); fore = maxf(fore, p.x); back = minf(back, p.x); side = maxf(side, absf(p.y))
	var z := clampf(minf(1.75 / maxf(top, 0.1), 2.65 / maxf(fore - back, 0.1)), 0.60, 1.0); g.lo = Vector3(back, -side, minf(0.0, g.lo.z)) * z; g.hi = Vector3(fore, side, top) * z
	for q: Dictionary in [g, g.marks, g.extra, g.eye]: q.P = Transform3D(Basis.from_scale(Vector3.ONE * z), Vector3.ZERO) * (q.P as PackedVector3Array)
	for b: Dictionary in g.bones: b.at *= z
	for q: Dictionary in g.steps: q.at = q.at.map(func(p: Vector3) -> Vector3: return p * z)
	for q: Dictionary in g.limbs: q.at = PackedVector3Array(Array(q.at).map(func(p: Vector3) -> Vector3: return p * z)); q.r = PackedFloat32Array(Array(q.r).map(func(r: float) -> float: return r * z))
	for e: Dictionary in g.eyes: e.c *= z; e.r *= z
	for i in g.shapes.tubes.size(): g.shapes.tubes[i] = PackedFloat32Array(Array(g.shapes.tubes[i]).map(func(v: float) -> float: return v * z)); g.shapes.tk[i] *= z
	for b: Array in g.shapes.balls: b[0] *= z; b[1] *= z; b[5] *= z
	g.leg *= z; g.size = z; return g


## One leg: four bones, a tapered tube, a foot. No widths = bones only, for a body that stands on something else.
static func _leg(k: Dictionary, l: Dictionary) -> void:
	var pts: Array = l.at; var bi: int = k.bones.size(); var s: Base.Shapes = k.s; var claw := Base.hexc("2a2320")
	for i in 4: k.bones.append({"n": l.n + str(i), "p": (0 if l.n[0] == "H" else 2) if i == 0 else bi + i - 1, "at": pts[i]})
	if not l.has("w"): k.lines.append_array(PackedFloat32Array([-99, 0.36, -99, 0.0001, -99, 0.00005, -99, 0.09, 0.0001])); k.knees.append_array(PackedFloat32Array([0.0001, 0.00008, 0.00005])); return
	k.lines.append_array(PackedFloat32Array([pts[0].x, pts[0].z, pts[1].x, pts[1].z, pts[2].x, pts[2].z, pts[3].x, absf(pts[0].y), l.get("reach", 0.20)])); k.knees.append_array(PackedFloat32Array([pts[1].z, pts[2].z, pts[3].z]))
	k.legs.append({"at": PackedVector3Array([pts[0], pts[1], pts[2], pts[3], Vector3(pts[3].x + 0.02, pts[3].y, 0.0)]), "r": PackedFloat32Array([maxf(l.w[0], l.h[0]), maxf(l.w[1], l.h[1]), maxf(l.w[2], l.h[2]), maxf(l.w[3], l.h[3]) + 0.01, maxf(l.get("r", 0.05) * 1.6, 0.05)]), "b": bi})
	s.tube(pts, l.w, l.h, 14, 0.06, Y, "leg"); var r: float = l.get("r", 0.05); var f := Vector3(pts[3].x, pts[3].y, 0)
	match l.foot:
		"paw":
			s.ball(f + Vector3(0.018, 0, r * 0.62), Vector3(r * 1.15, r * 0.88, r * 0.66), Vector3(1, 0, 0), Z, 0.03)
			for a: float in [-1.0, 0.0, 1.0]:
				var q := f + Vector3(0.018 + r * (0.98 - 0.12 * absf(a)), a * r * 0.52, r * 0.42); s.ball(q, Vector3(r * 0.5, r * 0.33, r * 0.40), Vector3(1, 0, 0), Z, 0.010); var d := Vector3(1, a * 0.1, -0.42).normalized()
				k.hard.append({"P": [q + d * (r * 0.36) + Z * (r * 0.1), q + d * (r * 0.66) + Z * (r * 0.1), q + d * (r * 0.95)], "R": [r * 0.15, r * 0.11, r * 0.02], "col": claw, "bone": bi + 3, "cheap": 5})
		"hoof": # split
			for a: float in [1.0, -1.0]: var q: Vector3 = pts[3] + Vector3(0.008, a * r * 0.52, -0.012); k.hard.append({"P": [q, q + Vector3(0.016, a * 0.004, -0.024), Vector3(q.x + 0.040, q.y + a * 0.006, 0.004)], "R": [r * 0.70, r * 0.80, r * 0.86], "col": Base.hexc("1d1a17"), "col2": Base.hexc("3a332c"), "bone": bi + 3, "cheap": 7})
		"pad": # a round pillar with toenails
			s.ball(f + Z * 0.05, Vector3(r, r * 0.92, 0.065), Vector3(1, 0, 0), Z, 0.03)
			for a: float in [-0.85, -0.3, 0.3, 0.85]: k.hard.append({"blob": f + Vector3(cos(a) * r * 0.94, sin(a) * r * 0.88, 0.032), "r": Vector3(0.018, 0.026, 0.030), "col": Base.hexc("e2d6bd"), "bone": bi + 3})
		"stump":
			s.ball(f + Z * 0.045, Vector3(r * 1.05, r * 0.95, 0.055), Vector3(1, 0, 0), Z, 0.03)
			for a: float in [-0.7, 0.0, 0.7]: var q := f + Vector3(cos(a) * r * 0.92, sin(a) * r * 0.86, 0.034); var d := Vector3(cos(a), sin(a), -0.35).normalized(); k.hard.append({"P": [q - d * 0.012, q + d * 0.024, q + d * 0.050], "R": [0.022, 0.018, 0.004], "col": claw, "bone": bi + 3, "cheap": 5})
		"talon": # three toes forward and one back, each with a long hook
			var skin := Base.hexc("c99a3a")
			for a: float in [-0.55, 0.0, 0.55, PI]:
				var d := Vector3(cos(a), sin(a), 0); var z := r * (1.7 if a < 3.0 else 1.1); k.hard.append({"P": [f + Z * (r * 0.9), f + d * (z * 0.55) + Z * (r * 0.62), f + d * z + Z * (r * 0.34)], "R": [r * 0.42, r * 0.36, r * 0.30], "col": skin, "bone": bi + 3, "cheap": 6})
				k.hard.append({"P": [f + d * (z * 0.96) + Z * (r * 0.40), f + d * (z * 1.30) + Z * (r * 0.52), f + d * (z * 1.62) + Z * (r * 0.02)], "R": [r * 0.26, r * 0.20, r * 0.02], "col": claw, "bone": bi + 3, "cheap": 6})


static func _near_line(at: Array, p: Vector3) -> float:
	var m := 9.0
	for i in at.size() - 1: var a: Vector3 = at[i]; var d: Vector3 = at[i + 1] - a; m = minf(m, (p - a - d * clampf((p - a).dot(d) / d.length_squared(), 0.0, 1.0)).length())
	return m


## Which leg a point is on: [how much of it the leg moves, its two bones, their shares, -, how much it counts as leg for the coat].
static func _on_leg(legs: Array[Dictionary], p: Vector3) -> Array:
	var best := 9.0; var out: Array = [0.0, 0, 0, 0.0, 0.0, 0.0]
	for l in legs:
		var at: PackedVector3Array = l.at; var r: PackedFloat32Array = l.r
		if absf(p.y - at[1].y) > 0.30 or p.y * at[0].y < 0.0: continue
		for j in 4:
			var a := at[j]; var d := at[j + 1] - a; var t := clampf((p - a).dot(d) / maxf(1e-6, d.length_squared()), 0.0, 1.0); var m := (p - a - d * t).length() / lerpf(r[j], r[j + 1], t)
			if m >= best: continue
			best = m; var u := j + t; var top := Base.ss(0.05, 0.85, u); var near := Base.ss(1.75, 1.15, m); var f := top * near
			var c := mini(3, int(u)); var x := u - c; var b0: int = l.b + c; var b1 := b0; var w := 0.0
			if c < 3 and x > 0.72: b1 = b0 + 1; w = Base.ss(0.72, 1.28, x)
			elif c > 0 and x < 0.28: b1 = b0; b0 -= 1; w = Base.ss(-0.28, 0.28, x)
			out = [f, b0, b1, w, 0.0, Base.ss(0.35, 0.80, u) * near]
	return out


## Eyes for a head: this head's place for them, whoever's eyes they are. `e` = [turned out, up, forward, out, up] and how big its own would be.
static func eyes(k: Dictionary, own: float, e: Array) -> void:
	var s: Base.Shapes = k.s; var hs: float = k.hs; var hf: Vector3 = k.hf; var hu: Vector3 = k.hu; var pet: Dictionary = k.pet; var big: float = {"owl": 0.33, "octopus": 0.27, "snake": 0.20, "fox": 0.20}.get(pet.eyes, 0.0); var er := hs * (own if pet.eyes == pet.face or big == 0.0 else maxf(own, big)); var a := deg_to_rad(e[0]); var u := deg_to_rad(e[1])
	for sd: float in SIDES: var d := (hf * (cos(u) * cos(a)) + Y * (sd * cos(u) * sin(a)) + hu * sin(u)).normalized(); k.eyes.append({"c": Base.march(s, k.HP.call(e[2], sd * e[3], e[4]), d) - d * (er * 0.60), "d": d, "sd": sd, "r": er * 1.03})
	for q in k.eyes:
		var c: Vector3 = q.c; var d: Vector3 = q.d; var tilt := deg_to_rad(Base.data.animals[pet.eyes].nums.h.etilt)
		s.ball(c, Vector3(er * 1.10, er * 1.18, er * 1.10), d, hu, 0.035); s.ball(c + d * (er * 0.26) + hu * (er * 0.84), Vector3(er * 0.66, er * 1.05, er * 0.34), d + hu * 0.1, (hu + Y * (q.sd * 0.3)).normalized(), 0.04)
		s.ball(c + d * (er * 0.98) - hu * (er * 0.03), Vector3(er * 1.02, er * 1.02, er * (0.94 if pet.eyes == "owl" else 0.80)), d, (hu * cos(tilt) - Y * (q.sd * sin(tilt))).normalized(), 0.012, -1.0)
	k.er = er


## An ear as a leaf of skin. `wide` = its width at six places from root to tip.
static func ear(k: Dictionary, sd: float, root: Vector3, up: Vector3, face: Vector3, el: float, ew: float, wide: Array, bend := 0.06, thick := 0.10) -> void:
	var la := up.cross(face).normalized(); var P: Array = []; var W: Array = []; var H: Array = []; k.bones.append({"n": "earL" if sd > 0 else "earR", "p": 5, "at": root})
	for t: float in [0.0, 0.15, 0.40, 0.65, 0.85, 1.0]: P.append(root + up * (el * (1.10 * t - 0.10)) - k.hf * (el * bend * t * t)); W.append(ew * wide[P.size() - 1]); H.append(maxf(0.011, k.hs * (thick - thick * 0.55 * t)))
	k.ears.append({"Q": k.s.tube(P, W, H, 10, 0.026, la, "ear"), "lat": la, "face": face, "b": root, "up": up, "el": el})


## A spot on the body: i along the spine, `a` round it from the top, `o` out from the skin. Gives [point, out, along].
static func spot(k: Dictionary, i: float, a: float, o: float) -> Array:
	var Q: PackedFloat32Array = k.Q; var j := clampi(int(i), 0, k.nQ - 2); var t := i - j; var v := PackedFloat32Array()
	for q in 5: v.append(lerpf(Q[j * 5 + q], Q[j * 5 + 5 + q], t))
	var d := Vector3(Q[j * 5 + 5] - Q[j * 5], 0, Q[j * 5 + 7] - Q[j * 5 + 2]).normalized(); var up := Vector3(d.z, 0, -d.x); var n := (up * (cos(a) / v[4]) + Y * (sin(a) / v[3])).normalized()
	return [Vector3(v[0], 0, v[2]) + up * (cos(a) * v[4]) + Y * (sin(a) * v[3]) + n * o, n, d]


## A mouth line, felt out on the skin from points in the middle of the head.
static func mouth(k: Dictionary, at: Array) -> void:
	for sd: float in SIDES:
		var L: Array = []; var R: Array = []
		for j in 8:
			var u := j / 7.0 * (at.size() - 1); var i := mini(at.size() - 2, int(u)); var t := u - i; var o: Vector3 = k.HP.call(lerpf(at[i][0], at[i + 1][0], t), 0, lerpf(at[i][1], at[i + 1][1], t))
			if Base.field(k.s, o) > 0.0: continue
			L.append(Base.march(k.s, o, Y * sd)); R.append(k.hs * 0.024 * (1.0 - 0.05 * j))
		if L.size() > 1: k.hard.append({"P": L, "R": R, "col": Base.hexc("241a1a"), "bone": 5, "line": 1})
