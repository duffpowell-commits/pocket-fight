extends RefCounted
## Small helpers the kits share.
const Base := preload("res://scripts/pets/pet_maker.gd")
const Y := Vector3(0, 1, 0)


## Four legs. d: fx fz hx hz = where front and hind start, y = how far apart, bend = how much the joints zigzag, w h = widths of the front
## (four each, hind the same times `hw`), foot, r.
static func four(d: Dictionary) -> Array:
	var L: Array = []; var b: float = d.get("bend", 0.06); var y: float = d.y; var out: float = d.get("out", 1.1); var hw: float = d.get("hw", 1.15); var st: float = d.get("stag", 0.05)
	for q in [["FL", 1.0, st], ["FR", -1.0, -st]]:
		var s: float = q[1]; var o: float = q[2]; var x: float = d.fx; var z: float = d.fz; L.append({"n": q[0], "at": [Vector3(x, s * y, z), Vector3(x - b * 0.8 + o * 0.2, s * y * out, z * 0.66), Vector3(x - b * 0.1 + o * 0.7, s * y * out, z * 0.33), Vector3(x + o, s * y * out, 0.055)], "w": d.w, "h": d.h, "foot": d.foot, "r": d.r, "reach": d.get("reach", 0.2)})
	for q in [["HL", 1.0, -st], ["HR", -1.0, st]]:
		var s: float = q[1]; var o: float = q[2]; var x: float = d.hx; var z: float = d.hz; L.append({"n": q[0], "at": [Vector3(x, s * y, z), Vector3(x + b + o * 0.2, s * y * out, z * 0.68), Vector3(x - b * 1.2 + o * 0.6, s * y * out, z * 0.38), Vector3(x - b * 0.6 + o, s * y * out, 0.055)], "w": d.w.map(func(v: float) -> float: return v * hw), "h": [d.h[0] * hw * 1.1, d.h[1] * hw * 1.2, d.h[2] * hw, d.h[3] * hw], "foot": d.foot, "r": d.r, "reach": d.get("reach", 0.2)})
	return L


## Bones for the walk and the fight, nothing hanging on them: a body that stands on something else.
static func ghosts(x0: float, x1: float, y: float, h: float) -> Array:
	var L: Array = []
	for n: String in ["FL", "FR", "HL", "HR"]: var s := y if n[1] == "L" else -y; var x := x0 if n[0] == "F" else x1; var b := -0.04 if n[0] == "F" else 0.04; L.append({"n": n, "at": [Vector3(x, s, h), Vector3(x + b, s, h * 0.68), Vector3(x, s, h * 0.36), Vector3(x + 0.01, s, 0.02)]})
	return L


## Ten tail points from hip offsets, scaled, kept off the ground.
static func line(p: Vector3, at: Array, z: float, floor_: float) -> Array:
	var T: Array = []
	for i in 10: var u := i / 9.0 * (at.size() - 1); var j := mini(at.size() - 2, int(u)); var t := u - j; var a: Array = at[maxi(0, j - 1)]; var b: Array = at[j]; var c: Array = at[j + 1]; var d: Array = at[mini(at.size() - 1, j + 2)]; T.append(Vector3(p.x + Base.cr1(a[0], b[0], c[0], d[0], t) * z, 0, maxf(floor_, p.z + Base.cr1(a[1], b[1], c[1], d[1], t) * z)))
	return T
static func ease(a: Array) -> Array:
	var o: Array = []
	for i in 10: var u := i / 9.0 * (a.size() - 1); var j := mini(a.size() - 2, int(u)); o.append(lerpf(a[j], a[j + 1], u - j))
	return o


## The bone that carries this spot of the spine.
static func bone_at(k: Dictionary, i: float) -> int:
	var s: float = k.cum[clampi(roundi(i), 0, k.nQ - 1)]; var m: Dictionary = k.at
	if s < m.n2: return 4
	if s < m.n1: return 3
	if s < m.chest + (m.hip - m.chest) * 0.25: return 2
	if s < m.chest + (m.hip - m.chest) * 0.75: return 1
	if s < m.tail: return 0
	for j in range(7, -1, -1): if s >= m.t[j]: return 6 + j
	return 6
