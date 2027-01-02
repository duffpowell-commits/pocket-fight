extends RefCounted
## SCARS STAY (scope doc, card 3 and card 4: losing costs "a scar, a walk home"). A lost fight leaves one where the last blow landed, for good.
## The save keeps who gave it and which place it's on, never a spot on a model: the same scar finds its place again on any pet, and on the
## same pet when it's grown. forest_sim.gd adds them, beast.gd wears them, scars.gdshaderinc draws them.

const MOST := 10                 # one a place. A pet with all ten has nowhere left for another
## place -> [the bone it's on, from there, which way is out, which way the cut runs, half as long as that]. For the right side; the left is its mirror.
const PLACES := {
	"face": ["head", Vector3(0.0, 0.04, -0.13), Vector3(1.0, 0.40, -0.15), Vector3(0, -0.9, -0.45), 0.10],
	"neck": ["neck2", Vector3.ZERO, Vector3(1.0, 0.25, 0), Vector3(0, -0.7, 0.7), 0.115],
	"shoulder": ["FL0", Vector3.ZERO, Vector3(1.0, 0.10, 0), Vector3(0, -0.9, 0.35), 0.14],
	"thigh": ["HL0", Vector3(0, -0.02, 0), Vector3(1.0, 0.10, 0), Vector3(0, -0.75, 0.65), 0.15],
	"rump": ["hips", Vector3(0, 0.02, 0.02), Vector3(0.55, 1.0, 0), Vector3(0.25, -0.2, 0.95), 0.13],
}
## What was hit -> the places it can leave a mark, first the closest.
const NEAR := {"neck": ["face", "neck"], "claws": ["shoulder"], "legs": ["thigh"], "": ["rump", "shoulder", "thigh"]}
const BY := {"bat": 1, "boar": 1, "otter": 1, "moss": 3}         # a tusk cuts once, a paw three times


## The scars this one has now, and one more: [{"by", "at", "side"}...]. side is 1 for its right, -1 for its left.
static func add(had: Array, by: String, part: String, side: int) -> Array:
	var tries := []
	for place: String in NEAR.get(part, NEAR[""]) + PLACES.keys():
		tries.append([place, side])
	for place: String in NEAR.get(part, NEAR[""]) + PLACES.keys():
		tries.append([place, -side])
	for t: Array in tries:
		if not had.any(func(s: Dictionary) -> bool: return s.at == t[0] and s.side == t[1]):
			return had + [{"by": by, "at": t[0], "side": t[1]}]
	return had


## From a save: only what makes sense, one a place.
static func clean(v: Variant) -> Array:
	var out := []
	if not v is Array:
		return out
	for s: Variant in v:
		if s is Dictionary and s.get("by") is String and BY.has(s["by"]) and s.get("at") is String and PLACES.has(s["at"]) and typeof(s.get("side")) in [TYPE_INT, TYPE_FLOAT] and absf(s["side"]) == 1.0:
			var one := {"by": s["by"], "at": s["at"], "side": int(s["side"])}
			if not out.any(func(o: Dictionary) -> bool: return o.at == one.at and o.side == one.side):
				out.append(one)
	return out


static func bone(place: String, side: int) -> String:
	var b: String = PLACES[place][0]
	return b[0] + "R" + b.substr(2) if side > 0 and b[1] == "L" else b


## Where these are on this skin, for the shader: [at + lines, along + half length, out + scale, count of usable seats]. `rest` is
## bone name -> where it is, unposed. A pet grown on the device remembers its rest lying the maker's way round (`turn` brings it back to ours), and
## a big one from before it was made to fit.
static func lay(scars: Array, mesh: ArrayMesh, rest: Dictionary, turn := Basis.IDENTITY) -> Array:
	var back := turn.inverse()
	var at := PackedVector4Array()
	var along := PackedVector4Array()
	var out := PackedVector4Array()
	for s: Dictionary in scars:
		var p := seat(s.at, s.side, mesh, rest)
		if p.is_empty():
			continue
		var way: Vector3 = back * p[1]
		var up: Vector3 = back * p[2]
		at.append(Vector4(p[3].x, p[3].y, p[3].z, BY[s.by]))
		along.append(Vector4(way.x, way.y, way.z, PLACES[s.at][4]))
		out.append(Vector4(up.x, up.y, up.z, p[4]))
	var count := at.size()
	for a: PackedVector4Array in [at, along, out]:
		a.resize(MOST)
	return [at, along, out, count]


static var _seats := {}           # mesh -> {place and side: where it is}. Looking through the skin once is enough


## [the spot on the skin, which way the cut runs along it, which way is out, the spot as the skin remembers it, how much bigger that is, and the skin weights].
static func seat(place: String, side: int, mesh: ArrayMesh, rest: Dictionary) -> Array:
	var id := mesh.get_instance_id()
	var key := place + str(side)
	if not _seats.has(id):
		if _seats.size() > 4:
			_seats.clear()
		_seats[id] = {}
	if _seats[id].has(key):
		return _seats[id][key]
	var p: Array = PLACES[place]
	var turn := Vector3(side, 1, 1)
	var from: Vector3 = rest.get(bone(place, side), rest["hips"]) + (p[1] as Vector3) * turn
	var way := ((p[2] as Vector3) * turn).normalized()
	var best := INF
	var sample := []
	for i in mesh.get_surface_count():
		if not mesh.surface_get_name(i) in ["body", "head"]:
			continue
		var a := mesh.surface_get_arrays(i)
		if a[Mesh.ARRAY_CUSTOM0] == null or a[Mesh.ARRAY_NORMAL] == null:
			continue
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var c: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
		var step := c.size() / v.size()
		if step < 3:
			continue
		# Stature can change after the shader coordinates are stored. Measure over a long chord.
		var size := 1.0
		var start := Vector3(c[0], c[1], c[2])
		var longest := 0.0
		for k in range(1, v.size(), maxi(1, v.size() / 16)):
			var distance := v[k].distance_to(v[0])
			if distance > longest:
				var ratio := start.distance_to(Vector3(c[k * step], c[k * step+1], c[k * step+2])) / distance
				if is_finite(ratio) and ratio > 0.0:
					longest = distance
					size = ratio
		var chosen := -1
		for k in v.size():
			var d := v[k] - from
			var far := d.dot(way)
			var facing := n[k].dot(way)
			# A missing leg can put the nominal joint outside the skin. Prefer the nearest
			# outward-facing vertex on that side to an empty patch of air at the joint.
			var score := (d - way * far).length() * 4.0 + absf(far)
			if far <= 0.0 or facing < 0.2:
				score = 100.0 + d.length() + (1.0 - facing) * 0.2
			if v[k].x * side <= 0.0:
				score += 200.0
			if score < best and n[k].is_finite() and not n[k].is_zero_approx() and Vector3(c[k * step], c[k * step+1], c[k * step+2]).is_finite():
				best = score
				chosen = k
		if chosen < 0:
			continue
		var normal := n[chosen].normalized().lerp(way, 0.4).normalized()
		var along := (p[3] as Vector3) * turn
		along = along.slide(normal).normalized()
		if along.is_zero_approx():
			along = normal.cross(Vector3.UP if absf(normal.y) < 0.9 else Vector3.RIGHT).normalized()
		var j := chosen * step
		var links := []
		if a[Mesh.ARRAY_WEIGHTS] != null:
			var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var stride := weights.size() / v.size()
			for offset in stride:
				var index := chosen * stride + offset
				if weights[index] > 0.0:
					links.append(Vector2(bones[index], weights[index]))
		sample = [v[chosen], along, normal, Vector3(c[j], c[j+1], c[j+2]), size, links]
	_seats[id][key] = sample
	return sample
