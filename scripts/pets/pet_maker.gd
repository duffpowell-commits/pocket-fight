extends RefCounted
## Grows one blended pet on the player's own device: numbers -> round shapes -> one skin -> bones -> ink.
## Nothing is baked: a saved pet is its recipe (pet_recipe.gd) and grows again from it.
##   var p := PetMaker.build(recipe)        the raw pieces, safe on any thread
##   made_pet.gd turns them into something that walks and fights
## Builder space is x forward, y left, z up; made_pet.gd turns it to face -z like every pet in the game.
## No `%`, no shared constant arrays and no calls on objects in the hot loops: any of those makes Godot's threads
## wait for each other, up to 20 times slower.

const Parts = preload("res://scripts/pets/pet_parts.gd")
const PetInk = preload("res://scripts/pets/pet_ink.gd")
const B := 4                     # samples along one block edge
static var data: Dictionary


static func load_data() -> void:
	if data.is_empty(): data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/pets/pet_animals.json"))

static func hexc(h: String) -> Vector3:
	var c := Color.html(h)
	return Vector3(pow(c.r, 2.2), pow(c.g, 2.2), pow(c.b, 2.2))

static func ss(a: float, b: float, x: float) -> float:
	x = clampf((x - a) / (b - a), 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)

static func other(names: Array, who: String) -> Array:
	return names.filter(func(n: String) -> bool: return n != who)

## The lead keeps 70%. A loud trait holds 60% whoever leads. A part's owner keeps its own numbers.
static func mix_nums(names: Array, boss: String, sect: String, own: Dictionary) -> Dictionary:
	var out := {}
	for k: String in data.animals[boss].nums[sect]:
		var w := {}
		for n: String in names: w[n] = 0.70 if n == boss else 0.30 / maxf(1.0, names.size() - 1)
		var say: Array = []
		if own.get(k): say = [own[k]]
		elif sect == "f": say = names.filter(func(n: String) -> bool: return k in data.loud_nums.get(n, []))
		if say.size() > 0:
			var sw := 0.0; var rw := 0.0
			for n: String in names:
				if n in say: sw += w[n]
				else: rw += w[n]
			var q := maxf(1.0 if own.get(k) else 0.60, sw)
			if rw == 0.0: rw = 1.0
			for n: String in names: w[n] = q / say.size() if n in say else w[n] / rw * (1.0 - q)
		var t := 0.0; var v := 0.0
		for n: String in names: t += w[n]
		for n: String in names: v += w[n] / t * float(data.animals[n].nums[sect][k])
		out[k] = v
	return out

static func loud_mark(n: String) -> float:
	var p: Dictionary = data.animals[n].nums.p
	return maxf(p.stripe, maxf(p.spot, p.diamond))

## THE COLOR RULE (Duff, Dec 24 2026: "1, all over / And customizable at the pet screen"): the lead animal's colors go all over. The
## numbers are the art lane's (color_rule.gd): a borrowed part keeps its own light and dark and takes the leader's hue and strength of color.
## A grown pet has no color sheets, so the leader is read from its three colors, main, second and markings, and a part from its own.
## `pet.colors` is what the player changed: {"all": ["Blue", "", ""], "wings": [...], "eyes": ["Gold"]}, "" = leave it matching.
## Gives {"all": [main, second, markings], "face": ..., "tail": ..., "wings": ..., "horns": ..., "back": ..., "arms": ..., "eyes": [iris],
## "rule": the leader's ramp, "how": {part: OWN, MATCH or PICKED}}.
enum {OWN, MATCH, PICKED}
const Rule = preload("res://scripts/color_rule.gd")
const COLORS := {"Rust": "dd5a1e", "Red": "b8322a", "Rose": "dc7a8c", "Plum": "7d4a8c", "Violet": "6c5bb8", "Blue": "2f6fbe", "Sky": "7fb8dc", "Teal": "2f8a85", "Mint": "8fc9a4", "Moss": "5f8a3a", "Lime": "a9b83c", "Gold": "d9a52e", "Sand": "d2ae7c", "Cream": "fbeccb", "Brown": "7a4a2a", "Ash": "8d9096", "Coal": "2c2b30", "Snow": "ece8df"}
const TARGETS := ["all", "face", "tail", "wings", "horns", "back", "arms", "eyes"]
const LIT := {"scorpion": ["4b4660", "948bb0", "191622"], "porcupine": ["5e4c3e", "a8916f", "241a14"]}      # hand-shaped: too dark to show their own ink
const LOOKS := {"scorpion": "e0a53a", "porcupine": "c98434", "turtle": "d29a38", "centipede": "f0b83c", "peacock": "d8a040"}      # and eyes that show in a dark face
static func colors_of(pet: Dictionary) -> Dictionary:
	load_data(); var own: String = pet.coat if pet.get("coat") else pet.lead; var a: Dictionary = data.animals; var hand := by_hand(pet); var pick: Dictionary = pet.get("colors", {}); var out := {}
	var lay := func(under: Array, at: String) -> Array:
		var o := under.duplicate(); var q: Array = pick.get(at, [])
		for i in mini(o.size(), q.size()): if COLORS.has(q[i]): o[i] = hexc(COLORS[q[i]])
		return o
	var col: Array = LIT[own] if hand and LIT.has(own) else a[own].nums.col; out.all = lay.call([hexc(col[0]), hexc(col[1]), hexc(col[2])], "all")
	if not pick.has("all"): out.all[2] = _readable(out.all[0], out.all[2])
	out.rule = leader_ramp(out.all); out.how = {}
	for t: String in ["face", "tail", "wings", "horns", "back", "arms"]:
		var from: Variant = pet.get(t); out.how[t] = PICKED if pick.has(t) else (OWN if from == own and not pick.has("all") else MATCH); var base: Array = out.all
		if t in ["face", "tail"] and from != own: base = matched(out.rule, a[from].nums.m.hd if t == "face" and a[from].nums.m.has("hd") else a[from].nums.col)
		elif t == "face" and a[own].nums.m.has("hd") and not pick.has("all"): var hd: Array = a[own].nums.m.hd; base = [hexc(hd[0]), hexc(hd[1]), hexc(hd[2])]                # a vulture's own bare head stays bare
		out[t] = lay.call(base, t)
	if hand and pet.get("back") == "porcupine" and out.how.back == MATCH: out.how.back = OWN      # white and black quills, on anybody: it's how you know them
	out.eyes = lay.call([hexc(LOOKS[pet.eyes] if hand and LOOKS.has(pet.eyes) else a[pet.eyes].nums.col[3])], "eyes"); return out
## The leader as color_rule.gd wants it: about as much of each color as its body shows.
static func leader_ramp(three: Array) -> Dictionary:
	var p := PackedVector3Array()
	for q in [[0, 60], [1, 28], [2, 12]]: var v := Rule.lab(screen(three[q[0]])); for i: int in q[1]: p.append(v)
	return Rule.ramp(p)
## Another animal's three colors, moved to the leader's.
static func matched(rule: Dictionary, col: Array) -> Array:
	var l: Array = []; for i in 3: l.append(Rule.lab(Color(col[i])).x)
	var o := Vector3([l[0], l[1], l[2]].min(), [l[0], l[1], l[2]].max(), l[0]); var out: Array = []
	for i in 3: var m := Rule.move(Color(col[i]), rule, o).srgb_to_linear(); out.append(Vector3(m.r, m.g, m.b))
	out[2] = _readable(out[0], out[2]); return out
static func screen(v: Vector3) -> Color: return Color(v.x, v.y, v.z).linear_to_srgb().clamp()
static func light_of(v: Vector3) -> float: return sqrt(maxf(0.0, v.x * 0.2126 + v.y * 0.7152 + v.z * 0.0722))
## Markings the same shade as the coat would vanish on a guest's stripes or diamonds, so they go darker, or lighter on a dark coat.
static func _readable(main: Vector3, mark: Vector3) -> Vector3:
	if absf(light_of(main) - light_of(mark)) >= 0.14: return mark
	return main * 0.35 if light_of(main) > 0.34 else main * 2.4 + Vector3.ONE * 0.05


## Markings for one part of the body, and what covers it: fur, scale, feather. Its colors come from colors_of.
static func region(names: Array, who: String, at := "") -> Dictionary:
	var g: Dictionary = data.animals[who].nums; var m: Dictionary = g.m
	var c: Dictionary = g.c.duplicate(); var p: Dictionary = g.p.duplicate()
	if at == "head" and m.has("hs"): c.merge(m.hs, true)
	var ot := other(names, who); var own := loud_mark(who) > 0.5; var guest := ""
	for n: String in ot:
		if loud_mark(n) > 0.5: guest = n; break
	if guest != "":
		var gp: Dictionary = data.animals[guest].nums.p
		for k in ["stripe", "spot", "diamond"]: p[k] = maxf(p[k], gp[k] * (0.45 if own else 0.66))
		if not own and (gp.stripe > 0.9 or gp.spot > 0.8): p.freq = gp.freq
	if at == "tail" and m.has("ring"): p.stripe = 1; p.freq = m.ring
	if at == "head" and m.has("hd"): p.stripe = 0; p.spot = 0; p.diamond = 0; p.dorsal = 0.2
	return {"c": c, "p": p, "m": m}

# ------------------------------------------------------------------ shapes
class Shapes:
	const Maker = preload("res://scripts/pets/pet_maker.gd")
	## A tube is a run of 5 floats a point (x, y, z, width, height). A ball is an oval with its own axes.
	var tubes: Array[PackedFloat32Array] = []
	var tk := PackedFloat32Array()      # how softly each tube melts in
	var tlat := PackedVector3Array()    # which way each tube is wide
	var ttag: Array[String] = []
	var balls: Array[Array] = []        # [center, radii, a, b, u, k, op]

	func tube(P: Array, W: Array, H: Array, n := 16, k := 0.04, lat := Vector3(0, 1, 0), tag := "") -> PackedFloat32Array:
		var o := PackedFloat32Array()
		var m := P.size()
		for i in n + 1:
			var u := float(i) / n * (m - 1); var j := mini(m - 2, int(u)); var t := u - j
			var a := maxi(0, j - 1); var d := mini(m - 1, j + 2)
			var q: Vector3 = Maker.cr3(P[a], P[j], P[j + 1], P[d], t)
			o.append_array(PackedFloat32Array([q.x, q.y, q.z, maxf(0.003, Maker.cr1(W[a], W[j], W[j + 1], W[d], t)), maxf(0.003, Maker.cr1(H[a], H[j], H[j + 1], H[d], t))]))
		tubes.append(o); tk.append(k); tlat.append(lat); ttag.append(tag)
		return o

	func ball(c: Vector3, r: Vector3, fw := Vector3(1, 0, 0), up := Vector3(0, 0, 1), k := 0.04, op := 1.0) -> void:
		var a := fw.normalized(); var b := up.cross(a).normalized()
		balls.append([c, r, a, b, a.cross(b), k, op])

static func cr1(a: float, b: float, c: float, d: float, t: float) -> float:
	return 0.5 * (2.0 * b + (c - a) * t + (2.0 * a - 5.0 * b + 4.0 * c - d) * t * t + (3.0 * b - a - 3.0 * c + d) * t * t * t)
static func cr3(a: Vector3, b: Vector3, c: Vector3, d: Vector3, t: float) -> Vector3:
	return 0.5 * (2.0 * b + (c - a) * t + (2.0 * a - 5.0 * b + 4.0 * c - d) * t * t + (3.0 * b - a - 3.0 * c + d) * t * t * t)

## Distance to one tapering, oval piece of a tube.
static func seg_d(p: Vector3, q: PackedFloat32Array, i: int, lat: Vector3) -> float:
	var a := Vector3(q[i], q[i + 1], q[i + 2]); var d := Vector3(q[i + 5], q[i + 6], q[i + 7]) - a
	var e := p - a; var t := clampf(e.dot(d) / (d.length_squared() + 1e-12), 0.0, 1.0); e -= d * t
	var w := q[i + 3] + (q[i + 8] - q[i + 3]) * t; var h := q[i + 4] + (q[i + 9] - q[i + 4]) * t
	var s := e.dot(lat); var n := maxf(0.0, e.length_squared() - s * s); var iw := 1.0 / (w * w); var ih := 1.0 / (h * h)
	var k0 := sqrt(s * s * iw + n * ih)
	if k0 < 1e-6: return -minf(w, h)
	return k0 * (k0 - 1.0) / sqrt(s * s * iw * iw + n * ih * ih)
static func ball_d(p: Vector3, b: Array) -> float:
	var d: Vector3 = p - b[0]; var r: Vector3 = b[1]
	var q := Vector3(d.dot(b[2]), d.dot(b[3]), d.dot(b[4])) / r; var k1 := (q / r).length()
	if k1 < 1e-9: return -minf(r.x, minf(r.y, r.z))
	var k0 := q.length(); return k0 * (k0 - 1.0) / k1
static func smin(a: float, b: float, k: float) -> float:
	var q := maxf(k - absf(a - b), 0.0) / k
	return minf(a, b) - q * q * q * k / 6.0
static func field(s: Shapes, p: Vector3) -> float:
	var d := 1.0
	for t in s.tubes.size():
		var q := s.tubes[t]; var lat := s.tlat[t]; var m := 1e9
		for i in range(0, q.size() - 5, 5): m = minf(m, seg_d(p, q, i, lat))
		d = smin(d, m, s.tk[t])
	for b in s.balls:
		if b[6] > 0.0: d = smin(d, ball_d(p, b), b[5])
	return d
## Walk from inside the body out to the skin.
static func march(s: Shapes, o: Vector3, d: Vector3) -> Vector3:
	var t := 0.0
	for i in 60:
		var q := field(s, o + d * t)
		if q > -0.0008: break
		t += maxf(0.0015, -q * 0.8)
	return o + d * t

## The most triangles a pet may have, wherever it goes: the first pet's, which phones carry two of.
const BUDGET := 45778


## Version 2 pets are hand-shaped: every part whole, from the animal that gives it (hand/hand_maker.gd). A pet kept before that stays version 1 and
## grows here, looking as it always did.
static func by_hand(recipe: Dictionary) -> bool: return int(recipe.get("v", 1)) >= 2
static func _hand() -> GDScript: return load("res://scripts/pets/hand/hand_maker.gd")      # it leans on this file, so it can't be preloaded here


## A pet grown as finely as the budget allows. A big or a five animal one gets slightly wider spacing in its skin; its shape, ink and parts are
## the same. Feathers, arms and marks don't shrink with the spacing, so a rough one grown first says how much is left for the skin.
static func whole(recipe: Dictionary, threads := true) -> Dictionary:
	if by_hand(recipe): return _hand().whole(recipe, threads)
	return build(recipe, spacing(recipe, threads), threads)


static func spacing(recipe: Dictionary, threads := true) -> float:
	var g := build(recipe, 3.0, threads)
	var skin: float = g.I.size() / 3.0 * 9.6
	var rest: float = (g.extra.I.size() + g.eye.I.size()) / 3.0 + maxf(g.marks.I.size() / 3.0 * 3.8, 3400.0)
	return clampf(sqrt(skin / maxf(BUDGET - rest, 9000.0)), 1.0, 1.5)


# ------------------------------------------------------------------ the pet
## Grows one pet. `pet` holds names, lead and the eleven parts (pet_recipe.gd checks it first). `coarse` 1 is the real thing, 1.55 a quicker
## body for the edit screen. `plain` = the numbers only, without the changes that help it walk (the tests compare those).
static func build(pet: Dictionary, coarse := 1.0, threads := true, plain := false) -> Dictionary:
	if not again:
		return _build(pet, coarse, threads, plain)
	var id := [pet, coarse, plain].hash()
	_door.lock(); var had: Dictionary = _had.get(id, {}); _door.unlock()
	if had.is_empty():
		had = _build(pet, coarse, threads, plain); _door.lock(); _had[id] = had; _door.unlock()
	return had.duplicate()


## For a test that opens the same screens with the same pet over and over: grown once, it's handed out again. The game never sets this.
static var again := false:
	set(v):
		again = v
		_door.lock(); _had.clear(); _door.unlock()
static var _had := {}
static var _door := Mutex.new()


static func _build(pet: Dictionary, coarse: float, threads: bool, plain: bool) -> Dictionary:
	if by_hand(pet): return _hand().build(pet, coarse * 1.25, threads)
	var clock := Time.get_ticks_usec(); var ms := {}; load_data()
	var names: Array = pet.names; var y := _numbers(pet); var f: Dictionary = y.f; var h: Dictionary = y.h
	var s := Shapes.new(); var hard: Array[Dictionary] = []; var Y := Vector3(0, 1, 0); var Z := Vector3(0, 0, 1); var sides := [1.0, -1.0]
	# ---- one spine from the head to the tip of the tail
	var ung: float = f.ungul; var legs: bool = f.lg > 0.1
	var L := func(a: float, c: float) -> float: return a * (1.0 - ung) + c * ung
	var zs: float = f.lg + f.ch * 0.35 if legs else f.ch * 0.98; var zh: float = f.lh + f.rh * 0.35 if legs else f.rh * 0.98
	var P1 := Vector3(f.bl / 2.0, 0, zs); var P0 := Vector3(-f.bl / 2.0, 0, zh)
	var mid := func(t: float) -> Vector3: return P0.lerp(P1, t) + Z * (f.arch * 4.0 * t * (1.0 - t))
	var na := deg_to_rad(f.na)
	var n1: Vector3 = P1 + Vector3(0.10 * f.nl + f.ch * 0.35, 0, f.ch * 0.18) + Vector3(cos(na), 0, sin(na)) * (f.nl * 0.30)
	var n2: Vector3 = n1 + Vector3(cos(na * 1.12), 0, sin(na * 1.12)) * (f.nl * 0.42) + Vector3(-0.03 * f.nl, 0, 0)
	var n3: Vector3 = n2 + Vector3(cos(na * 0.85), 0, sin(na * 0.85)) * (f.nl * 0.36)
	var hs: float = f.hs; var hf := Vector3(cos(deg_to_rad(-4.0)), 0, sin(deg_to_rad(-4.0))); var hu := hf.cross(Y)
	var hc: Vector3 = n3 + hf * (hs * 0.35) + hu * (hs * 0.12)
	var nT := 9; var T: Array[Vector3] = [P0 + (Vector3(-f.rh * 0.95, 0, f.rh * 0.30) if legs else Vector3(-0.2, 0, 0))]; var p: Vector3 = T[0]
	for i in nT:
		var t := (i + 0.5) / nT; var a := deg_to_rad(f.ta) + deg_to_rad(f.tc) * pow(maxf(0.0, t - 0.15) / 0.85, 1.5)
		p += Vector3(-cos(a) * f.tl / nT, 0, sin(a) * f.tl / nT)
		T.append(Vector3(p.x, 0, maxf(p.z, f.tt + 0.02 + (0.03 if legs else 0.0))))
	var rump := P0 + (Vector3(-f.rh * 0.55, 0, f.rh * 0.10) if legs else Vector3(-0.1, 0, 0))
	var TW: Array = []
	for i in nT + 1:
		var t := i / (nT * 0.5); TW.append(f.tb * (1.0 - t) + f.tm * t if t < 1.0 else f.tm * (2.0 - t) + f.tt * (t - 1.0))
	TW[0] = TW[0] * 0.45 + f.rh * 0.7 * 0.55; TW[1] = TW[1] * 0.74 + f.rh * 0.7 * 0.26; TW[2] = TW[2] * 0.92 + f.rh * 0.7 * 0.08
	var S: Array = [hc - hf * (hs * 0.25), n3, n2, n1, P1, mid.call(0.72), mid.call(0.45), mid.call(0.2), P0, rump]; S.append_array(T)
	var W: Array = [hs * 0.55, f.nt * 0.78, f.nt * 0.80, f.nt * 0.55 + f.cw * 0.5, f.cw * 0.98, f.cw * 1.02, f.ww * 1.02, (f.ww + f.rw) / 2.0, f.rw, f.rw * 0.78]; W.append_array(TW)
	var H: Array = [hs * 0.55, f.nt * 0.95, f.nt, f.nt * 0.6 + f.ch * 0.52, f.ch, f.ch * 1.03, f.wh, (f.wh + f.rh) / 2.0, f.rh, f.rh * 0.76]; H.append_array(TW)
	var Q := s.tube(S, W, H, 76, 0.05, Y, "spine"); var nQ := Q.size() / 5
	var near := func(q: Vector3) -> int:
		var b := 0; var m := 1e9
		for i in nQ:
			var d := Vector3(Q[i * 5], Q[i * 5 + 1], Q[i * 5 + 2]).distance_squared_to(q)
			if d < m: m = d; b = i
		return b
	var cum := PackedFloat32Array([0.0])
	for i in range(1, nQ): cum.append(cum[i - 1] + Vector2(Q[i * 5] - Q[i * 5 - 5], Q[i * 5 + 2] - Q[i * 5 - 3]).length())
	var sN1 := cum[near.call(n1)]; var sNeck := cum[near.call(n2)]; var sHead := cum[near.call(n3)]; var sSh := cum[near.call(P1)]; var sHip := cum[near.call(P0)]
	var sTail := cum[near.call(T[0])]; var sEnd := cum[nQ - 1]
	# ---- bones, with the same names every pet in the game has, so every walk and every attack already works on it
	var bones: Array[Dictionary] = [{"n": "hips", "p": -1, "at": P0}, {"n": "mid", "p": 0, "at": mid.call(0.5)}, {"n": "chest", "p": 1, "at": P1}, {"n": "neck1", "p": 2, "at": n1}, {"n": "neck2", "p": 3, "at": n2}, {"n": "head", "p": 4, "at": n3}]
	var tail_s := PackedFloat32Array()
	for i in 8:
		bones.append({"n": "tail%d" % i, "p": 0 if i == 0 else 5 + i, "at": T[i]}); tail_s.append(cum[near.call(T[i])])
	var claw := hexc("2a2320"); var hoofs := ung >= 0.5; var FT: Dictionary = data.animals[pet.feet if pet.feet else pet.lead].nums.m; var knees := PackedFloat32Array(); var lg_line := PackedFloat32Array()
	if legs:
		s.ball(P1 + Vector3(0.03, 0, -f.ch * 0.55), Vector3(f.ch * 0.75, f.cw * 0.70, f.ch * 0.62), Vector3(1, 0, 0), Z, 0.12)
		for sd: float in sides:
			s.ball(P1 + Vector3(-0.02, sd * f.cw * 0.62, f.ch * 0.02), Vector3(f.ch * 0.62, f.cw * 0.46, f.ch * 0.92), Vector3(1, 0, 0.35), Z, 0.09)
			s.ball(P0 + Vector3(0.02, sd * f.rw * 0.58, -f.rh * 0.18), Vector3(f.rh * 0.95, f.rw * 0.55, f.rh), Vector3(1, 0, -0.45), Z, 0.10)
	var st: float = 0.10 * minf(f.lg, 0.9)
	for leg in [[false, 1.0, 0.9 * st + 0.02], [false, -1.0, -1.2 * st], [true, 1.0, -1.3 * st], [true, -1.0, st]]:
		var hind: bool = leg[0]; var sd: float = leg[1]; var off: float = leg[2]
		var J: Vector3 = P0 + Vector3(-0.01, sd * f.rw * 0.62, -f.rh * 0.2) if hind else P1 + Vector3(0.01, sd * f.cw * 0.62, -f.ch * 0.25)
		var HH := J.z; var ch: float = f.rh if hind else f.ch; var cw: float = f.rw if hind else f.cw; var th: float = f.legt
		var r: float = 0.062 * f.paw * pow(cw / 0.14, 0.6); var fy := J.y * 0.96
		if not plain and not hoofs: fy = sd * maxf(absf(fy), r + 0.035) # big paws stand apart, or the skin between them would stretch
		var kick := sd * (absf(fy) - absf(J.y * 0.96)); var foot := Vector3(J.x + off + (0.02 if hind else 0.035) * HH, fy, 0); var pts: Array; var w4: Array; var h4: Array
		if not hind:
			pts = [J, Vector3(J.x - L.call(0.10, 0.05) * HH + off * 0.15, J.y * 1.06, L.call(0.57, 0.62) * HH), Vector3(J.x + 0.01 * HH + off * 0.65, J.y + kick, L.call(0.20, 0.36) * HH), Vector3(foot.x - 0.015, foot.y, L.call(0.055, 0.10))]
			w4 = [0.5 * cw, 0.36 * cw * th, L.call(0.25, 0.21) * cw * th, L.call(0.27, 0.17) * cw * th]; h4 = [0.62 * ch, 0.34 * ch * th, L.call(0.20, 0.19) * ch * th, L.call(0.20, 0.155) * ch * th]
		else:
			pts = [J, Vector3(J.x + L.call(0.13, 0.10) * HH + off * 0.2, J.y * 1.1, L.call(0.58, 0.64) * HH), Vector3(J.x - L.call(0.20, 0.17) * HH + off * 0.55, J.y + kick, L.call(0.28, 0.44) * HH), Vector3(foot.x - L.call(0.06, 0.03) * HH - 0.01, foot.y, L.call(0.06, 0.10))]
			foot = Vector3(pts[3].x + 0.025, foot.y, 0)
			w4 = [0.5 * cw, 0.46 * cw * th, L.call(0.21, 0.20) * cw * th, L.call(0.25, 0.17) * cw * th]; h4 = [0.9 * ch, 0.56 * ch * th, L.call(0.22, 0.22) * ch * th, L.call(0.19, 0.155) * ch * th]
		var bi := bones.size(); var ln := ("H" if hind else "F") + ("L" if sd > 0 else "R")
		for i in 4: bones.append({"n": ln + str(i), "p": (0 if hind else 2) if i == 0 else bi + i - 1, "at": pts[i]})
		lg_line.append_array(PackedFloat32Array([J.x, J.z, pts[1].x, pts[1].z, pts[2].x, pts[2].z, pts[3].x, absf(J.y), ch])); knees.append_array(PackedFloat32Array([pts[1].z, pts[2].z, pts[3].z]))
		if not legs: continue # a long body keeps the bones, so nothing in the fight has to ask, but nothing hangs on them
		for i in 4: w4[i] = maxf(w4[i], 0.024); h4[i] = maxf(h4[i], 0.024)
		s.tube(pts, w4, h4, 12, 0.07, Y, "leg")
		if not hoofs:
			s.ball(foot + Vector3(0.012, 0, r * 0.62), Vector3(r * 1.12, r * 0.92, r * 0.66), Vector3(1, 0, 0), Z, 0.035)
			var tal := 1.9 if (pet.feet if pet.feet else pet.lead) in ["owl", "eagle", "cassowary"] else 1.0; var tk := pow(tal, 0.4)
			for a: float in [-1.2, 0.0, 1.2]:
				var c := foot + Vector3(r * (0.98 - 0.12 * absf(a)), a * r * 0.5, r * 0.42)
				s.ball(c, Vector3(r * 0.5, r * 0.33, r * 0.4), Vector3(1, 0, 0), Z, 0.012)
				if not FT.get("nc"):
					var d := Vector3(1, a * 0.1, -0.42).normalized(); var q := c + d * (r * 0.36) + Z * (r * 0.1)
					hard.append({"P": [q, q + d * (r * 0.3 * tal), q + d * (r * 0.55 * tal) - Z * (r * 0.1 * tal)], "R": [r * 0.14 * tk, r * 0.11 * tk, r * 0.02], "col": claw, "bone": bi + 3})
		else:
			var q := foot + Vector3(-0.012, 0, 0.115)
			hard.append({"P": [q, foot + Vector3(0.012, 0, 0.055), foot + Vector3(0.03, 0, 0.004)], "R": [r * 0.66, r * 0.86, r * 1.08], "col": claw, "bone": bi + 3, "cap": 1})
			s.ball(q + Z * 0.012, Vector3(r * 0.85, r * 0.72, r * 0.45), Vector3(1, 0, 0), Z, 0.03)
	# ---- head
	var HP := func(x: float, y_: float, z: float) -> Vector3: return hc + hf * (x * hs) + Y * (y_ * hs) + hu * (z * hs)
	s.ball(hc, Vector3(hs * h.sl, hs * h.sw, hs * h.sh), hf, hu, 0.05)
	var zt: float = -0.20 - h.mdrop; var tipx: float = 0.66 + h.ml
	s.tube([HP.call(0.15, 0, -0.12), HP.call(0.55 + h.ml * 0.35, 0, -0.18 - h.mdrop * 0.4), HP.call(tipx, 0, zt)], [hs * h.mwb * 1.05, hs * (h.mwb * 0.45 + h.mwt * 0.55), hs * h.mwt * 0.86], [hs * h.mhb, hs * (h.mhb * 0.5 + h.mht * 0.5), hs * h.mht * 0.92], 8, 0.045)
	s.tube([HP.call(0, 0, -0.42 * h.sh - 0.08), HP.call(0.45 + h.ml * 0.35, 0, -0.40 - h.mdrop * 0.6), HP.call(tipx - 0.16, 0, zt - h.mht * 0.92)], [hs * h.mwb, hs * h.mwt * 0.95, hs * h.mwt * 0.62], [hs * 0.26, hs * 0.17, hs * 0.12], 8, 0.03)
	for sd: float in sides: s.ball(HP.call(0.16, sd * h.sw * 0.62, -0.34 * h.sh), Vector3(hs * 0.5, hs * (0.20 + 0.20 * h.cheek), hs * (0.26 + 0.24 * h.cheek)), hf, hu, 0.05)
	var er: float = hs * h.er; var eyes: Array[Dictionary] = []
	for sd: float in sides:
		var a := deg_to_rad(h.eaz); var e := deg_to_rad(h.eel); var d := (hf * (cos(e) * cos(a)) + Y * (sd * cos(e) * sin(a)) + hu * sin(e)).normalized()
		eyes.append({"c": march(s, HP.call(0.15, sd * 0.12, 0.02), d) - d * (er * 0.62), "d": d, "sd": sd, "r": er * 1.03})
	for e in eyes:
		var c: Vector3 = e.c; var d: Vector3 = e.d; var ti := deg_to_rad(h.etilt)
		s.ball(c, Vector3(er * 1.12, er * 1.16, er * 1.1), d, hu, 0.045)
		s.ball(c + d * (er * 0.22) + hu * (er * 0.8), Vector3(er * 0.62, er * 0.95, er * (0.22 + 0.25 * h.brow)), d + hu * 0.1, (hu + Y * (e.sd * 0.25)).normalized(), 0.05)
		s.ball(c + d * (er * 0.98) - hu * (er * 0.04), Vector3(er * 1.02, er, er * 0.80), d, (hu * cos(ti) - Y * (e.sd * sin(ti))).normalized(), 0.012, -1.0)
	var two := eyes.duplicate()
	if pet.eyes == "spider":
		for q in [[62.0, 22.0, 0.52], [96.0, 30.0, 0.44]]:
			for sd: float in sides:
				var a := deg_to_rad(q[0]); var e := deg_to_rad(q[1]); var d := (hf * (cos(e) * cos(a)) + Y * (sd * cos(e) * sin(a)) + hu * sin(e)).normalized()
				eyes.append({"c": march(s, HP.call(0.05, sd * 0.12, 0.10), d) - d * (er * q[2] * 0.35), "d": d, "sd": sd, "r": er * q[2]})
	var nd := ((HP.call(tipx + 0.05, 0, zt + h.mht * 0.35) as Vector3) - (HP.call(0.4, 0, -0.12) as Vector3)).normalized()
	var nose := march(s, HP.call(0.4, 0, -0.12), nd); var nz: float = h.nose * hs
	var ears: Array[Dictionary] = []; var eb := bones.size()
	for sd: float in sides: # the ear bones are there even when the ears aren't
		var ea := deg_to_rad(h.eara); var up := (hu * cos(ea) + Y * (sd * sin(ea)) - hf * 0.10).normalized()
		var b := march(s, HP.call(-0.10, sd * h.sw * 0.30, 0.1), (hu + Vector3(-0.12 * hf.x, sd * 0.62, 0)).normalized()); bones.append({"n": "earL" if sd > 0 else "earR", "p": 5, "at": b})
		if h.earl <= 0.08: continue
		var el: float = hs * h.earl; var ew: float = hs * h.earw; var fc := (hf * 0.8 + Y * (sd * 0.52)).normalized(); var la := up.cross(fc).normalized()
		var ep: Array = []; var ewid: Array = []; var eh: Array = []
		for t: float in [0.0, 0.2, 0.45, 0.7, 0.88, 1.0]:
			ep.append(b + up * (el * (1.12 * t - 0.12)) - hf * (el * 0.06 * t * t)); ewid.append(ew * maxf(0.07, pow(1.0 - t, 0.35 + 0.75 * h.earp) * (1.0 + 0.55 * t * (1.0 - h.earp * 0.6)))); eh.append(maxf(0.011, hs * (0.115 - 0.06 * t)))
		ears.append({"Q": s.tube(ep, ewid, eh, 9, 0.028, la, "ear"), "lat": la, "face": fc, "b": b, "up": up, "el": el})
	var wb := bones.size()
	for sd: float in sides: bones.append({"n": "wingL" if sd > 0 else "wingR", "p": 2, "at": Vector3(P1.x - 0.03, sd * f.cw * 0.5, P1.z + f.ch * 0.5)})
	# ---- what each animal is known for
	var k := {"pet": pet, "names": names, "f": f, "h": h, "s": s, "hard": hard, "hs": hs, "hf": hf, "hu": hu, "hc": hc, "HP": HP, "zt": zt, "tipx": tipx, "nose": nose, "nz": nz, "P0": P0, "P1": P1, "mid": mid, "n1": n1, "n2": n2, "n3": n3, "T": T, "Q": Q, "nQ": nQ, "near": near, "sEnd": sEnd, "wb": wb, "feathers": [] as Array[Dictionary]}
	for part in [[Parts.horns, 2], [Parts.back, 3], [Parts.tail, 5], [Parts.face, 0], [Parts.wings, 1], [Parts.arms, 4]]: # each group of pieces can wear its own colors
		var h0 := hard.size(); var f0: int = k.feathers.size(); part[0].call(k)
		for i in range(h0, hard.size()): hard[i].g = part[1]
		for i in range(f0, k.feathers.size()): k.feathers[i].g = part[1]
	var limbs: Array[Dictionary] = [] # an octopus's arms get joints of their own, after every bone the walk and the fight know
	for h_: Dictionary in hard:
		if h_.has("limb"):
			var P_: Array = h_.P; var r_: Array = h_.R; h_.limb = bones.size(); limbs.append({"bone": bones.size(), "at": PackedVector3Array(P_), "r": PackedFloat32Array(r_.map(func(q: float) -> float: return q * 1.12 + 0.014))})
			for j in P_.size() - 1: bones.append({"n": "arm%d_%d" % [limbs.size() - 1, j], "p": h_.bone if j == 0 else bones.size() - 1, "at": P_[j]})
	ms.shape = _lap(clock); clock = Time.get_ticks_usec()

	# ---- one skin over all of it
	var lo := Vector3.INF; var hi := -Vector3.INF
	for q in s.tubes:
		for i in range(0, q.size(), 5):
			var c := Vector3(q[i], q[i + 1], q[i + 2]); var r := Vector3.ONE * maxf(q[i + 3], q[i + 4]); lo = lo.min(c - r); hi = hi.max(c + r)
	for b in s.balls:
		var r := Vector3.ONE * maxf(b[1].x, maxf(b[1].y, b[1].z)); lo = lo.min(b[0] - r); hi = hi.max(b[0] + r)
	lo -= Vector3.ONE * 0.05; hi += Vector3.ONE * 0.05; lo.z = maxf(lo.z, -0.03)
	var ext := hi - lo; var g := maxf(0.0145, pow(ext.x * ext.y * ext.z / 1.05e6, 1.0 / 3.0)) * coarse
	var bx := ceili((ceilf(ext.x / g) + 2) / B); var by := ceili((ceilf(ext.y / g) + 2) / B); var bz := ceili((ceilf(ext.z / g) + 2) / B)
	var flat := _flatten(s, g); var layers: Array = []; layers.resize(bz)
	_run(func(z: int) -> void: layers[z] = _layer(flat, lo, g, bx, by, z), bz, threads)
	var D := PackedFloat32Array(); var on: Array = []
	for l in layers: D.append_array(l[0]); on.append(l[1])
	ms.field = _lap(clock); clock = Time.get_ticks_usec()

	var nx := bx * B; var ny := by * B; var nz_ := bz * B; var parts: Array = []; parts.resize(bz)
	_run(func(z: int) -> void: parts[z] = _verts(D, on[z], lo, g, nx, ny, nz_), bz, threads)
	var P := PackedVector3Array(); var N := PackedVector3Array(); var cells := PackedInt32Array(); var id := PackedInt32Array(); id.resize(D.size()); id.fill(-1)
	for q in parts: P.append_array(q[0]); N.append_array(q[1]); cells.append_array(q[2])
	for i in cells.size(): id[cells[i]] = i
	var tri: Array = []; var jobs := 8; tri.resize(jobs)
	_run(func(j: int) -> void: tri[j] = _tris(D, id, cells, cells.size() * j / jobs, cells.size() * (j + 1) / jobs, nx, ny), jobs, threads)
	var I := PackedInt32Array()
	for q in tri: I.append_array(q)
	ms.skin = _lap(clock); clock = Time.get_ticks_usec()

	# ---- where each point sits on the animal: colors, marks and bones all read from this
	var info := {"Q": Q, "cum": cum, "hc": hc, "hf": hf, "hu": hu, "hs": hs, "ears": ears, "eb": eb, "sHead": sHead, "sNeck": sNeck, "sN1": sN1, "sSh": sSh, "sHip": sHip, "sTail": sTail, "sEnd": sEnd, "lg": f.lg if legs else 0.0, "bl": f.bl, "tl": f.tl, "tail_s": tail_s, "knees": knees, "legs": lg_line,
		"midx": (P0.x + P1.x) / 2.0, "wing": [], "wbox": [], "wlat": [], "eyes": two, "er": er, "cw": f.cw, "wb": wb, "nose": nose}
	for i in s.tubes.size():
		if s.ttag[i] == "wing":
			var wq := s.tubes[i]; var bx_ := AABB(Vector3(wq[0], wq[1], wq[2]), Vector3.ZERO); info.wing.append(wq); info.wlat.append(s.tlat[i])
			for q in range(0, wq.size(), 5): bx_ = bx_.expand(Vector3(wq[q], wq[q + 1], wq[q + 2]))
			info.wbox.append(bx_.grow(0.16))
	var at: Array = []; at.resize(jobs)
	_run(func(j: int) -> void: at[j] = _attrs(P.slice(P.size() * j / jobs, P.size() * (j + 1) / jobs), N.slice(P.size() * j / jobs, P.size() * (j + 1) / jobs), info), jobs, threads)
	var A := {"c0": PackedFloat32Array(), "c1": PackedFloat32Array(), "c2": PackedFloat32Array(), "c3": PackedFloat32Array(), "b": PackedInt32Array(), "w": PackedFloat32Array(), "way": PackedVector3Array()}
	for q in at:
		for a: String in A: A[a].append_array(q[a])
	ms.paint = _lap(clock); clock = Time.get_ticks_usec()
	var R := {"head": region(names, pet.face, "head"), "body": region(names, pet.coat if pet.coat else pet.lead), "tail": region(names, pet.tail, "tail")}
	var marks := PetInk.marks({"P": P, "N": N, "A": A, "id": id, "D": D, "lo": lo, "g": g, "nx": nx, "ny": ny, "nz": nz_, "R": R, "hs": hs, "lg": f.lg, "rough": coarse > 1.5}, threads)
	ms.ink = _lap(clock); clock = Time.get_ticks_usec()
	var extra := Parts.hard_mesh(hard, k.feathers); var eye := Parts.eye_mesh(eyes, hf)
	ms.parts = _lap(clock)
	return {"P": P, "N": N, "I": I, "A": A, "marks": marks, "extra": extra, "eye": eye, "bones": bones, "R": R, "look": {"bug": data.animals[pet.eyes].nums.m.get("bug", 0), "pw": h.pw, "ph": h.ph, "tilt": deg_to_rad(h.etilt)},
		"eyes": two, "lo": lo, "hi": hi, "ms": ms, "leg": f.lg if legs else 0.0, "wb": wb, "limbs": limbs, "joins": joins(pet), "shapes": s, "colors": colors_of(pet)}

## Which parts come from another animal than the coat, so gold runs along where they meet.
static func joins(pet: Dictionary) -> Dictionary:
	var c: String = pet.coat if pet.coat else pet.lead
	return {"head": pet.face != c, "tail": pet.tail != c, "feet": pet.feet != null and pet.feet != c, "ears": pet.ears != null and pet.ears != pet.face, "wings": pet.wings != null and pet.wings != c}

static func _numbers(pet: Dictionary) -> Dictionary:
	var names: Array = pet.names; var own_f := {"ta": pet.tail, "tc": pet.tail, "tl": pet.tail, "tb": pet.tail, "tm": pet.tail, "tt": pet.tail}
	if pet.feet: own_f.ungul = pet.feet; own_f.paw = pet.feet
	var f := mix_nums(names, pet.lead, "f", own_f); var own_h := {"pw": pet.eyes, "ph": pet.eyes, "er": pet.eyes, "etilt": pet.eyes}
	if pet.ears: own_h.merge({"earl": pet.ears, "earw": pet.ears, "earp": pet.ears, "eara": pet.ears})
	var h := mix_nums(names, pet.face, "h", own_h); var tf: Dictionary = data.animals[pet.tail].nums.f; f.tl = tf.tl * (0.55 + 0.45 * f.bl / tf.bl) # a tail is sized for the body it lands on
	if not pet.ears: h.earl = 0.0
	f.hs *= 1.24; f.paw *= 1.2; f.nt *= 1.1
	return {"f": f, "h": h}

static func _lap(from: int) -> int: return (Time.get_ticks_usec() - from) / 1000
static func _run(c: Callable, n: int, threads: bool) -> void:
	if threads and OS.has_feature("threads"): WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(c, n, -1, true))
	else:
		for i in n: c.call(i)

# ------------------------------------------------------------------ the field
## Every shape as plain floats. Tube pieces: a, d, w, dw, h, dh, 1/len2, lat, reach = 16. Balls: c, a/r, b/r, u/r, 1/r, k, op, reach = 18.
static func _flatten(s: Shapes, g: float) -> Dictionary:
	var seg := PackedFloat32Array(); var first := PackedInt32Array(); var tk := PackedFloat32Array(s.tk)
	for t in s.tubes.size():
		first.append(seg.size() / 16); var q := s.tubes[t]; var l := s.tlat[t]
		for i in range(0, q.size() - 5, 5):
			var d := Vector3(q[i + 5] - q[i], q[i + 6] - q[i + 1], q[i + 7] - q[i + 2])
			seg.append_array(PackedFloat32Array([q[i], q[i + 1], q[i + 2], d.x, d.y, d.z, q[i + 3], q[i + 8] - q[i + 3], q[i + 4], q[i + 9] - q[i + 4], 1.0 / (d.length_squared() + 1e-12), l.x, l.y, l.z, maxf(maxf(q[i + 3], q[i + 4]), maxf(q[i + 8], q[i + 9])) + s.tk[t] + 2.0 * g, t]))
	first.append(seg.size() / 16)
	var ball := PackedFloat32Array()
	for op: float in [1.0, -1.0]:
		for b in s.balls:
			if b[6] != op: continue
			var c: Vector3 = b[0]; var r: Vector3 = b[1]; var A: Vector3 = b[2] / r.x; var E: Vector3 = b[3] / r.y; var U: Vector3 = b[4] / r.z
			ball.append_array(PackedFloat32Array([c.x, c.y, c.z, A.x, A.y, A.z, E.x, E.y, E.z, U.x, U.y, U.z, 1.0 / r.x, 1.0 / r.y, 1.0 / r.z, b[5], op, maxf(r.x, maxf(r.y, r.z)) + b[5] + 2.0 * g]))
	return {"seg": seg, "first": first, "tk": tk, "ball": ball}

## One slice of blocks. Only blocks the skin passes near are worked out point by point; the rest are just "in" or "out".
## `sure`: how far past a block the skin must seem to be before it's left out. A flat wide ear is nearer than its sums say.
static func _layer(flat: Dictionary, lo: Vector3, g: float, bx: int, by: int, bz: int, sure := 1.35) -> Array:
	var seg: PackedFloat32Array = flat.seg; var tk: PackedFloat32Array = flat.tk; var ball: PackedFloat32Array = flat.ball
	var nx := bx * B; var ny := by * B; var out := PackedFloat32Array(); out.resize(nx * ny * B); out.fill(1.0)
	var on := PackedInt32Array(); var bs := B * g; var hd := 1.5 * g # block center to its outer samples, per axis
	var ls: Array = []; ls.resize(bx * by); var cz := lo.z + bz * bs + hd
	for i in seg.size() / 16:
		var o := i * 16; var r := seg[o + 14] + hd; var az := seg[o + 2]; var dz := seg[o + 5]
		if cz < minf(az, az + dz) - r or cz > maxf(az, az + dz) + r: continue
		var ax := seg[o] - lo.x - hd; var ay := seg[o + 1] - lo.y - hd; var ex := ax + seg[o + 3]; var ey := ay + seg[o + 4]
		var x0 := maxi(0, ceili((minf(ax, ex) - r) / bs)); var x1 := mini(bx - 1, floori((maxf(ax, ex) + r) / bs))
		for y in range(maxi(0, ceili((minf(ay, ey) - r) / bs)), mini(by - 1, floori((maxf(ay, ey) + r) / bs)) + 1):
			for x in range(x0, x1 + 1):
				if ls[y * bx + x] == null: ls[y * bx + x] = PackedInt32Array()
				ls[y * bx + x].append(i)
	var lb: Array = []; lb.resize(bx * by)
	for i in ball.size() / 18:
		var o := i * 18; var r := ball[o + 17] + hd
		if absf(cz - ball[o + 2]) > r: continue
		var ax := ball[o] - lo.x - hd; var ay := ball[o + 1] - lo.y - hd
		for y in range(maxi(0, ceili((ay - r) / bs)), mini(by - 1, floori((ay + r) / bs)) + 1):
			for x in range(maxi(0, ceili((ax - r) / bs)), mini(bx - 1, floori((ax + r) / bs)) + 1):
				if lb[y * bx + x] == null: lb[y * bx + x] = PackedInt32Array()
				lb[y * bx + x].append(i)
	var one := PackedFloat32Array(); one.resize(1); var tmp := PackedFloat32Array(); tmp.resize(64); var blk := PackedFloat32Array(); blk.resize(64)
	var none := PackedInt32Array(); var band := hd * 1.7321 + 2.6 * g; var o0 := Vector3(lo.x, lo.y, lo.z + bz * bs)
	for y in by:
		for x in bx:
			var c := y * bx + x
			if ls[c] == null and lb[c] == null: continue
			var a: PackedInt32Array = none if ls[c] == null else ls[c]; var b: PackedInt32Array = none if lb[c] == null else lb[c]
			var org := o0 + Vector3(x * bs, y * bs, 0.0)
			_eval(seg, tk, ball, a, b, org + Vector3(hd, hd, hd), g, 1, tmp, one)
			var at := (y * B) * nx + x * B
			if one[0] > band * sure: continue
			if one[0] < -band * sure:
				for k in B:
					for j in B:
						var q := (k * ny + j) * nx + at
						out[q] = -1.0; out[q + 1] = -1.0; out[q + 2] = -1.0; out[q + 3] = -1.0
				continue
			_eval(seg, tk, ball, a, b, org, g, B, tmp, blk); on.append(bz * B * ny * nx + at); var w := 0
			for k in B:
				for j in B:
					var q := (k * ny + j) * nx + at
					out[q] = blk[w]; out[q + 1] = blk[w + 1]; out[q + 2] = blk[w + 2]; out[q + 3] = blk[w + 3]; w += 4
	return [out, on]

static func _eval(seg: PackedFloat32Array, tk: PackedFloat32Array, ball: PackedFloat32Array, a: PackedInt32Array, b: PackedInt32Array, org: Vector3, g: float, n: int, tmp: PackedFloat32Array, out: PackedFloat32Array) -> void:
	var total := n * n * n
	for i in total: out[i] = 1.0; tmp[i] = 9.0
	var cur := -1; var k := 0.0; var last := a.size() - 1
	for li in a.size():
		var o := a[li] * 16; var t := int(seg[o + 15]); cur = t
		var ax := seg[o]; var ay := seg[o + 1]; var az := seg[o + 2]; var dx := seg[o + 3]; var dy := seg[o + 4]; var dz := seg[o + 5]
		var w0 := seg[o + 6]; var dw := seg[o + 7]; var h0 := seg[o + 8]; var dh := seg[o + 9]; var il := seg[o + 10]; var lx := seg[o + 11]; var ly := seg[o + 12]; var lz := seg[o + 13]
		var w := 0
		for z in n:
			var pz := org.z + z * g - az
			for y in n:
				var py := org.y + y * g - ay; var px := org.x - ax; var base := (py * dy + pz * dz) * il; var stp := dx * il
				for x in n:
					var u := clampf(px * stp + base, 0.0, 1.0)
					var ex := px - dx * u; var ey := py - dy * u; var ez := pz - dz * u
					var s := ex * lx + ey * ly + ez * lz; var s2 := s * s; var n2 := maxf(0.0, ex * ex + ey * ey + ez * ez - s2)
					var iw := 1.0 / (w0 + dw * u); var ih := 1.0 / (h0 + dh * u); iw *= iw; ih *= ih
					var k2 := s2 * iw + n2 * ih; var d := -0.02
					if k2 > 1e-9: d = (k2 - sqrt(k2)) / sqrt(s2 * iw * iw + n2 * ih * ih)
					if d < tmp[w]: tmp[w] = d
					w += 1; px += g
		if li == last or int(seg[a[li + 1] * 16 + 15]) != cur:
			k = tk[cur]
			for i in total:
				var p := out[i]; var q := tmp[i]; var m := maxf(k - absf(p - q), 0.0) / k
				out[i] = minf(p, q) - m * m * m * k / 6.0; tmp[i] = 9.0
	for li in b.size():
		var o := b[li] * 18
		var cx := ball[o]; var cy := ball[o + 1]; var cz := ball[o + 2]; var a0 := ball[o + 3]; var a1 := ball[o + 4]; var a2 := ball[o + 5]; var b0 := ball[o + 6]; var b1 := ball[o + 7]; var b2 := ball[o + 8]; var u0 := ball[o + 9]; var u1 := ball[o + 10]; var u2 := ball[o + 11]
		var ra := ball[o + 12]; var rb := ball[o + 13]; var rc := ball[o + 14]; var kk := ball[o + 15]; var op := ball[o + 16]; var w := 0
		for z in n:
			var pz := org.z + z * g - cz
			for y in n:
				var py := org.y + y * g - cy; var px := org.x - cx
				for x in n:
					var A := px * a0 + py * a1 + pz * a2; var E := px * b0 + py * b1 + pz * b2; var U := px * u0 + py * u1 + pz * u2
					var k2 := A * A + E * E + U * U; A *= ra; E *= rb; U *= rc; var k1 := A * A + E * E + U * U; var d := -0.01
					if k1 > 1e-12: d = (k2 - sqrt(k2)) / sqrt(k1)
					var p := out[w] * op; var m := maxf(kk - absf(p - d), 0.0) / kk
					out[w] = op * (minf(p, d) - m * m * m * kk / 6.0); w += 1; px += g

# ------------------------------------------------------------------ the skin
static func _verts(D: PackedFloat32Array, on: PackedInt32Array, lo: Vector3, g: float, nx: int, ny: int, nz: int) -> Array:
	var P := PackedVector3Array(); var N := PackedVector3Array(); var cells := PackedInt32Array(); var Y := nx; var Z := nx * ny
	for b in on.size():
		var o0 := on[b]; var bz := o0 / Z; var r := o0 - bz * Z; var by := r / nx; var bx := r - by * nx
		for k in B:
			for j in B:
				var o := o0 + k * Z + j * Y - 1
				for i in B:
					o += 1
					if bx + i >= nx - 1 or by + j >= ny - 1 or bz + k >= nz - 1: continue
					var d0 := D[o]; var d1 := D[o + 1]; var d2 := D[o + Y]; var d3 := D[o + Y + 1]; var d4 := D[o + Z]; var d5 := D[o + Z + 1]; var d6 := D[o + Z + Y]; var d7 := D[o + Z + Y + 1]
					var neg := d0 < 0.0
					if neg == (d1 < 0.0) and neg == (d2 < 0.0) and neg == (d3 < 0.0) and neg == (d4 < 0.0) and neg == (d5 < 0.0) and neg == (d6 < 0.0) and neg == (d7 < 0.0): continue
					var n := 0.0; var sx := 0.0; var sy := 0.0; var sz := 0.0
					if (d0 < 0.0) != (d1 < 0.0):
						var t := d0 / (d0 - d1); n += 1.0; sx += t
					if (d2 < 0.0) != (d3 < 0.0):
						var t := d2 / (d2 - d3); n += 1.0; sx += t; sy += 1.0
					if (d4 < 0.0) != (d5 < 0.0):
						var t := d4 / (d4 - d5); n += 1.0; sx += t; sz += 1.0
					if (d6 < 0.0) != (d7 < 0.0):
						var t := d6 / (d6 - d7); n += 1.0; sx += t; sy += 1.0; sz += 1.0
					if (d0 < 0.0) != (d2 < 0.0):
						var t := d0 / (d0 - d2); n += 1.0; sy += t
					if (d1 < 0.0) != (d3 < 0.0):
						var t := d1 / (d1 - d3); n += 1.0; sx += 1.0; sy += t
					if (d4 < 0.0) != (d6 < 0.0):
						var t := d4 / (d4 - d6); n += 1.0; sy += t; sz += 1.0
					if (d5 < 0.0) != (d7 < 0.0):
						var t := d5 / (d5 - d7); n += 1.0; sx += 1.0; sy += t; sz += 1.0
					if (d0 < 0.0) != (d4 < 0.0):
						var t := d0 / (d0 - d4); n += 1.0; sz += t
					if (d1 < 0.0) != (d5 < 0.0):
						var t := d1 / (d1 - d5); n += 1.0; sx += 1.0; sz += t
					if (d2 < 0.0) != (d6 < 0.0):
						var t := d2 / (d2 - d6); n += 1.0; sy += 1.0; sz += t
					if (d3 < 0.0) != (d7 < 0.0):
						var t := d3 / (d3 - d7); n += 1.0; sx += 1.0; sy += 1.0; sz += t
					var fx := sx / n; var fy := sy / n; var fz := sz / n
					cells.append(o); P.append(Vector3(lo.x + (bx + i + fx) * g, lo.y + (by + j + fy) * g, lo.z + (bz + k + fz) * g))
					var gx := 0.0; var gy := 0.0; var gz := 0.0
					if bx + i > 0 and by + j > 0 and bz + k > 0 and bx + i < nx - 2 and by + j < ny - 2 and bz + k < nz - 2:
						for c in 8:
							var q := o + (c & 1) + ((c >> 1) & 1) * Y + (c >> 2) * Z
							var w := (fx if c & 1 else 1.0 - fx) * (fy if c & 2 else 1.0 - fy) * (fz if c & 4 else 1.0 - fz)
							gx += w * (D[q + 1] - D[q - 1]); gy += w * (D[q + Y] - D[q - Y]); gz += w * (D[q + Z] - D[q - Z])
					N.append(Vector3(gx, gy, gz).normalized())
	return [P, N, cells]

static func _tris(D: PackedFloat32Array, id: PackedInt32Array, cells: PackedInt32Array, from: int, to: int, nx: int, ny: int) -> PackedInt32Array:
	var I := PackedInt32Array(); var Y := nx; var Z := nx * ny
	for i in range(from, to):
		var o := cells[i]; var s := D[o] < 0.0; var st := 1; var u := Y; var v := Z
		for ax in 3:
			if (D[o + st] < 0.0) != s:
				var a := -1; var b := -1; var d := -1
				if o >= u + v: a = id[o - u - v]; b = id[o - v]; d = id[o - u]
				if a >= 0 and b >= 0 and d >= 0:
					if s: I.append(a); I.append(i); I.append(b); I.append(a); I.append(d); I.append(i)
					else: I.append(a); I.append(b); I.append(i); I.append(a); I.append(i); I.append(d)
			var t := st; st = u; u = v; v = t
	return I

## For each point: how far along the spine, how high on the body, where on the head, how much leg, tail and ear, which way the coat runs, and its bones.
static func _attrs(P: PackedVector3Array, N: PackedVector3Array, f: Dictionary) -> Dictionary:
	var Q: PackedFloat32Array = f.Q; var cum: PackedFloat32Array = f.cum; var hc: Vector3 = f.hc; var hf: Vector3 = f.hf; var hu: Vector3 = f.hu; var hs: float = f.hs; var nose: Vector3 = f.nose
	var sHead: float = f.sHead; var sNeck: float = f.sNeck; var sN1: float = f.sN1; var sSh: float = f.sSh; var sHip: float = f.sHip; var sTail: float = f.sTail; var sEnd: float = f.sEnd; var lg: float = f.lg; var bl: float = f.bl; var tl: float = f.tl; var midx: float = f.midx; var cw: float = f.cw; var wb: int = f.wb; var eb: int = f.eb
	var ts: PackedFloat32Array = f.tail_s; var kn: PackedFloat32Array = f.knees; var lp: PackedFloat32Array = f.legs; var nQ := cum.size(); var er: float = f.er; var e0: Vector3 = f.eyes[0].c; var e1: Vector3 = f.eyes[1].c
	var c0 := PackedFloat32Array(); var c1 := PackedFloat32Array(); var c2 := PackedFloat32Array(); var c3 := PackedFloat32Array(); var BI := PackedInt32Array(); var BW := PackedFloat32Array(); var way := PackedVector3Array(); var sMid := (sSh + sHip) * 0.5
	for i in P.size():
		var p := P[i]; var b := 0; var m := 1e9; var j := 0
		while j < nQ: # coarse, then fine
			var o := j * 5; var dx := p.x - Q[o]; var dz := p.z - Q[o + 2]; var d := sqrt(dx * dx + p.y * p.y + dz * dz) - maxf(Q[o + 4], 0.02) * 0.6
			if d < m: m = d; b = j
			j += 4
		j = maxi(0, b - 3); var je := mini(nQ - 1, b + 3)
		while j <= je:
			var o := j * 5; var dx := p.x - Q[o]; var dz := p.z - Q[o + 2]; var d := sqrt(dx * dx + p.y * p.y + dz * dz) - maxf(Q[o + 4], 0.02) * 0.6
			if d < m: m = d; b = j
			j += 1
		var j0 := maxi(0, b - 1) * 5; var j1 := mini(nQ - 1, b + 1) * 5; var o := b * 5; var tx := Q[j1] - Q[j0]; var tz := Q[j1 + 2] - Q[j0 + 2]; var len_ := maxf(1e-6, sqrt(tx * tx + tz * tz))
		var rx := p.x - Q[o]; var rz := p.z - Q[o + 2]; var s := cum[b] + (rx * tx + rz * tz) / len_; var up := (rx * tz - rz * tx) / len_; var rr := Q[o + 4]
		var hl := p - hc; var hx := hl.dot(hf) / hs; var hy := hl.y / hs; var hz := hl.dot(hu) / hs; var hr := sqrt(hx * hx + hy * hy + hz * hz); var ear := 0.0; var wing := 0.0; var ew := 0.0; var fl := Vector3(tx / len_, 0.0, tz / len_ - 0.22)
		if hz > -1.2 and hx < 2.0 and hx > -3.0:
			for e: Dictionary in f.ears:
				var el: float = e.el; var a := (p - (e.b as Vector3)).dot(e.up) / el
				if a < -0.02 or (p - (e.b as Vector3)).length_squared() > el * el * 4.0: continue
				var eq: PackedFloat32Array = e.Q; var lat: Vector3 = e.lat; var d := 1e9
				for k in range(0, eq.size() - 5, 5): d = minf(d, seg_d(p, eq, k, lat))
				var v := ss(0.02, -0.002, d) * ss(-0.02, 0.18, a)
				if v > 0.0: ear = maxf(ear, v * (1.0 if N[i].dot(e.face) > 0.15 else 0.5)); ew = maxf(ew, v * ss(0.05, 0.40, a)); fl = fl.lerp(e.up, v)
		var wd := 1.0                                # how far from the wing: only what is near it goes along with it, never a haunch that happens to be wide
		if absf(p.y) > cw * 0.55 and f.wing.size() > 0:
			for k in f.wing.size():
				var wq: PackedFloat32Array = f.wing[k]
				if (wq[wq.size() - 4] > 0.0) != (p.y > 0.0) or not (f.wbox[k] as AABB).has_point(p): continue
				var d := 1e9; var lat: Vector3 = f.wlat[k]
				for q in range(15, wq.size() - 5, 5): d = minf(d, seg_d(p, wq, q, lat))
				wd = minf(wd, d)
				if d < 0.012: wing = 1.0
		var hd := 0.0
		if wing == 0.0: hd = maxf(1.0 - ss(sHead * 0.7, sNeck * 1.02 + 0.02, s), maxf(1.0 if hx > 0.2 and hy * hy + hz * hz < 4.84 else 0.0, 1.0 if ear > 0.0 else 0.0))
		var leg := 0.0; var tail := 0.0
		if wing == 0.0:
			if lg > 0.0 and hd < 0.5 and s > sSh - 0.35 and s < sHip + 0.35: leg = ss(-rr * 0.75, -rr * 1.7, up) * ss(lg * 1.02, lg * 0.72, p.z)
			tail = ss(sHip - bl * 0.45, sTail + tl * 0.30, s) * (1.0 - leg)
		if ear == 0.0 and hx > -0.5: fl = fl.lerp((p - nose).normalized() + Vector3(0, 0, -0.10), ss(-0.5, 0.2, hx))
		fl = fl.lerp(Vector3(-0.16, 0.0, -1.0), leg); fl -= N[i] * fl.dot(N[i]); way.append(fl.normalized() if fl.length_squared() > 1e-6 else Vector3(-1, 0, 0))
		c0.append(p.x); c0.append(p.y); c0.append(p.z); c0.append(minf(ss(er, er * 1.9, p.distance_to(e0)), ss(er, er * 1.9, p.distance_to(e1))))
		c1.append(s); c1.append(up / maxf(rr, 0.02)); c1.append(p.y / maxf(rr, 0.02)); c1.append(leg)
		c2.append(hx); c2.append(hy); c2.append(hz); c2.append(hd)
		c3.append(tail); c3.append(ear); c3.append(maxf(rr, 0.03)); c3.append(minf(1.05, (s - sTail) / maxf(0.05, sEnd - sTail)) * minf(1.0, tl / 0.35))
		# bones: at most four each
		var w0 := 1.0; var ba := 0; var bb := 0; var wt := 0.0 # ba holds 1-wt, bb holds wt
		var hw := 0.0
		if wing == 0.0 and s < sSh:
			hw = maxf(1.0 - ss(1.0, 2.0, hr), ss(0.0, 0.9, hz) if hx > -1.6 and hr < 5.0 else 0.0) * (1.0 - ss(sNeck, sN1, s))
			if absf(hy) < 3.0 and hz > -4.5: hw = maxf(hw, ss(0.2, 0.9, hx))
		if hw > 0.0 or s < (sHead + sNeck) * 0.5: ba = 4; bb = 5; wt = maxf(hw, ss(sNeck, sHead, s))
		elif s < (sNeck + sN1) * 0.5: ba = 3; bb = 4; wt = ss((sN1 + sNeck) * 0.5, sNeck - 0.02, s) * 0.5 + 0.5
		elif s < (sN1 + sSh) * 0.5: ba = 2; bb = 3; wt = ss((sN1 + sSh) * 0.5, (sNeck + sN1) * 0.5, s)
		elif s < sSh + (sMid - sSh) * 0.4: ba = 2
		elif s < sMid: ba = 2; bb = 1; wt = ss(sSh + (sMid - sSh) * 0.4, sMid, s)
		elif s < sHip - 0.02: ba = 1; bb = 0; wt = ss(sMid, sHip - 0.02, s)
		elif s < sTail - 0.02: ba = 0
		else:
			ba = 0; bb = 6; wt = ss(sTail - 0.02, ts[0] + (ts[1] - ts[0]) * 0.5, s); var q := 1
			while q < 8:
				var h0 := ts[q] - (ts[q] - ts[q - 1]) * 0.5; var h1 := (ts[q] + ts[q + 1]) * 0.5 if q < 7 else sEnd
				if s >= h0: ba = 5 + q; bb = 6 + q; wt = ss(h0, h1, s)
				q += 1
		var b2 := 0; var b3 := 0; var w2 := 0.0; var w3 := 0.0
		if ew > 0.0: b2 = eb if p.y > 0.0 else eb + 1; w2 = ew; w0 = 1.0 - ew
		elif wing > 0.0 or (wd < 0.06 and hw < 0.05): b2 = wb if p.y > 0.0 else wb + 1; w2 = ss(cw * 0.75, cw * 1.35, absf(p.y)) * ss(0.06, 0.012, wd); w0 = 1.0 - w2
		elif lg > 0.0 and p.z < lg * 0.98 and hd < 0.9 and (tail < 0.9 or leg > 0.0) and p.x < lp[6] + 0.4:
			var li := (2 if p.x < midx else 0) + (0 if p.y > 0.0 else 1); var kz := kn[li * 3]; var hz_ := kn[li * 3 + 1]; var az := kn[li * 3 + 2]; var c := li * 9; var lx := lp[c + 6]
			# a leg pulls only what is near its own line, so the belly stays with the body
			if p.z > lp[c + 3]: lx = lerpf(lp[c + 2], lp[c], clampf((p.z - lp[c + 3]) / maxf(0.01, lp[c + 1] - lp[c + 3]), 0.0, 1.0))
			elif p.z > lp[c + 5]: lx = lerpf(lp[c + 4], lp[c + 2], (p.z - lp[c + 5]) / maxf(0.01, lp[c + 3] - lp[c + 5]))
			var own := (1.0 - ss(lp[c + 8] * 0.55, lp[c + 8] * 0.95, absf(p.x - lx))) * ss(lp[c + 7] * 0.10, lp[c + 7] * 0.62, absf(p.y))
			var lw := ss(lg * 0.98, lg * 0.62, p.z) * maxf(own, ss(lp[c + 3] * 1.05, lp[c + 3] * 0.72, p.z)) * maxf(ss(0.0, lp[c + 7] * 0.5, absf(p.y)), ss(hz_ * 1.3, hz_ * 0.8, p.z) if absf(p.y) > 0.01 else 0.0)
			w0 = 1.0 - lw; var lb := 14 + li * 4; var foot := ss(az * 1.35, az * 0.75, p.z); var hock := ss(hz_ * 1.25, hz_ * 0.80, p.z); var knee := ss(kz * 1.18, kz * 0.86, p.z)
			if foot > 0.0: b2 = lb + 2; b3 = lb + 3; w3 = lw * foot
			elif hock > 0.0: b2 = lb + 1; b3 = lb + 2; w3 = lw * hock
			else: b2 = lb; b3 = lb + 1; w3 = lw * knee
			w2 = lw - w3
		BI.append(ba); BI.append(bb); BI.append(b2); BI.append(b3)
		BW.append(w0 * (1.0 - wt)); BW.append(w0 * wt); BW.append(w2); BW.append(w3)
	return {"c0": c0, "c1": c1, "c2": c2, "c3": c3, "b": BI, "w": BW, "way": way}
