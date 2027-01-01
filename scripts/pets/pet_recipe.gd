extends RefCounted
## What a pet IS: a short list of choices, never a model (scope doc: "a saved pet is a list of choices").
## The body grows again from it every time (pet_maker.gd), so a save is a few hundred letters and can be sent as a code.
##   {"v": 1, "names": ["fox","owl","snake"], "lead": "fox", "face": "fox", "eyes": "owl", ... "colors": {}, "name": "", "fight": []}
## Limits from the scope: two to five animals, eleven parts, three animal moves in a fight.

const Maker = preload("res://scripts/pets/pet_maker.gd")
const SaveFile = preload("res://scripts/save_game.gd")
const V := 2                       # 2 = hand-shaped (pets/hand/), 1 = a pet kept before that: it keeps the look it had
const SHAPED := ["fox", "porcupine", "giraffe", "elephant", "owl", "peacock", "shark", "octopus", "snake", "turtle", "centipede", "scorpion"]      # shaped by hand so far, two a group. New pets are made of these; the rest come back as they're done
const MAX := 5
const MIN := 2
const FIGHT := 3
const PATH := "user://pet.json"
const PARTS := ["body", "face", "eyes", "ears", "horns", "wings", "back", "arms", "coat", "tail", "feet"]
const OFF := ["ears", "wings", "horns", "back", "arms", "feet"]       # parts a pet can go without ("feet" off = the body's own)
const GROWN := ["wings", "horns", "back", "arms"]                      # parts only some animals have
const PLAIN := {"wings": ["penguin", "manta"], "back": ["shark", "orca", "croc", "zebra"]}      # grown as part of the skin, so they wear the coat
static var _gives := {}


static func animals() -> Dictionary:
	Maker.load_data(); return Maker.data.animals
static func order() -> Array:
	Maker.load_data(); return Maker.data.order


## The animals a new pet can be made of.
static func open() -> Array: return order().filter(func(k: String) -> bool: return k in SHAPED)
## Which of them can give this part.
static func offers(part: String) -> Array: return gives(part).filter(func(k: String) -> bool: return k in SHAPED)
static func shaped(names: Array) -> bool: return names.all(func(k: Variant) -> bool: return k in SHAPED)


## Every animal that can give this part, in any version.
static func gives(part: String) -> Array:
	if _gives.is_empty():
		var a := animals()
		for p: String in PARTS:
			match p:
				"ears": _gives[p] = order().filter(func(k: String) -> bool: return a[k].loud.ears > 0 or k == "hyena")
				"feet": _gives[p] = order().filter(func(k: String) -> bool: return Maker.data.feet.has(k))
				"wings", "horns", "back", "arms": _gives[p] = order().filter(func(k: String) -> bool: return p in a[k].sig)
				_: _gives[p] = order().duplicate()
	return _gives[part]


## The best of `from` by `score`, the first one on a tie.
static func best(from: Array, score: Callable) -> Variant:
	var b: Variant = null; var top := -INF
	for k in from:
		var s: float = score.call(k)
		if s > top: top = s; b = k
	return b


## Who gives what when nobody has said: horns, wings, a back or arms come with the animal known for them, the rest goes to
## whoever is best known for it, and nobody is left without a part.
static func parts_for(names: Array, lead: String, face: String) -> Dictionary:
	var a := animals(); var got := {}
	for p: String in GROWN:
		var first := names.filter(func(k: String) -> bool: return a[k].sig.size() > 0 and a[k].sig[0] == p); var any := names.filter(func(k: String) -> bool: return k in gives(p)); got[p] = first[0] if first.size() > 0 else (any[0] if any.size() > 0 else null)
	got.coat = lead; got.feet = lead if Maker.data.feet.has(lead) else null; got.eyes = null; got.ears = null; got.tail = null
	var busy := [lead, face, got.wings, got.horns, got.back, got.arms]
	for k: String in names.filter(func(q: String) -> bool: return not q in busy):
		var p: Variant = best(["eyes", "ears", "tail"].filter(func(q: String) -> bool: return got[q] == null and k in gives(q)), func(q: String) -> float: return a[k].loud[q])
		if p != null: got[p] = k
	for p: String in ["eyes", "ears", "tail"]:
		if got[p] == null: got[p] = best(names.filter(func(k: String) -> bool: return k in gives(p)), func(k: String) -> float: return a[k].loud[p] + (0.9 if p != "tail" and k == face or p == "tail" and k == lead else 0.0))
	var jobs := func(k: String) -> int:
		var n := int(k == lead) + int(k == face)
		for p in ["eyes", "ears", "tail", "wings", "horns", "back", "arms"]: n += int(got[p] == k)
		return n
	for k: String in names:
		if jobs.call(k) > 0: continue
		var spare: Variant = null
		for p: String in a[k].sig + ["tail", "eyes", "ears"]:
			if k in gives(p) and (got[p] == null or jobs.call(got[p]) > 1): spare = p; break
		got[spare if spare != null else "coat"] = k
	if got.ears != null and jobs.call(got.ears) > 1 and not face in gives("ears") and a[got.ears].loud.ears < 2: got.ears = null # a beak or a shell doesn't need small round ears
	return got


static func fresh(names: Array, lead: String, face: String) -> Dictionary:
	var r := {"v": V if shaped(names) else 1, "names": names.duplicate(), "lead": lead, "face": face, "colors": {}, "name": "", "fight": []}; r.merge(parts_for(names, lead, face)); return r


static func who(r: Dictionary, part: String) -> Variant: return r.lead if part == "body" else r.get(part)
static func _put(r: Dictionary, part: String, k: Variant) -> void: r["lead" if part == "body" else part] = k


## What this animal gives the pet, as part names. The body's own coat and feet don't count.
## The same in words. A hand-shaped animal is known by more than the parts you can swap: its neck, its fan, its rows of legs.
const ALSO := {"giraffe": "neck", "peacock": "fan"}
static func words(r: Dictionary, k: String) -> Array:
	var o := jobs(r, k).map(func(p: String) -> String: return word(p, k))
	if r.v >= V:
		if k == "snake" and r.face != "snake" and r.tail != "snake" and r.lead != "snake": o.append("hood")
		elif ALSO.has(k): o.append(ALSO[k])
		for p: String in {"turtle": ["back"], "porcupine": ["back"], "shark": ["back"], "centipede": ["arms"], "scorpion": ["arms"], "octopus": ["arms"]}.get(k, []): if not word(p, k) in o: o.append(word(p, k))
	return o
static func jobs(r: Dictionary, k: String) -> Array: return PARTS.filter(func(p: String) -> bool: return who(r, p) == k and not (p in ["coat", "feet"] and r.lead == k))


## A pet as a short code to read out or send: which animals, who leads, whose face, then who gives each part, a letter an animal.
static func code(r: Dictionary) -> String:
	var s: String = "W%d-" % r.v
	for k: Variant in r.names: s += _letter(k)
	s += "-" + _letter(r.lead) + _letter(r.face) + "-"
	for p: String in PARTS.slice(2): s += _letter(r[p])
	return s
static func _letter(k: Variant) -> String: var i := order().find(k); return "0" if i < 0 else String.chr((65 if i < 26 else 71) + i)


## A recipe from anywhere (a save, a friend's code, an older version) made safe, or {} if it can't be a pet.
static func clean(d: Variant) -> Dictionary:
	if not d is Dictionary or not d.get("names") is Array: return {}
	var a := animals(); var names: Array = []
	for k in d.names:
		if k is String and a.has(k) and not k in names and names.size() < MAX: names.append(k)
	if names.size() < MIN: return {}
	var lead: String = d.lead if d.get("lead") is String and d.lead in names else names[0]; var face: String = d.face if d.get("face") is String and d.face in names else lead; var r := fresh(names, lead, face); r.v = V if int(d.get("v", 1)) >= V and shaped(names) else 1
	for p: String in PARTS:
		if p in ["body", "face"] or not d.has(p): continue
		var k: Variant = d[p]
		if k == null and p in OFF: r[p] = null
		elif k is String and k in names and k in gives(p): r[p] = k
	if d.get("colors") is Dictionary:
		for t: String in Maker.TARGETS:
			var q: Variant = d.colors.get(t)
			if q is Array: for i in mini(q.size(), slots(t)): if q[i] is String and Maker.COLORS.has(q[i]): r = paint(r, t, i, q[i])
	if d.get("name") is String: r.name = tidy(d.name)
	if d.get("fight") is Array: r.fight = pick(d.fight, names)
	return r


## A pet's name: one line, no more than 16 letters.
static func tidy(s: String) -> String:
	var o := ""
	for c in s:
		if c.unicode_at(0) >= 32 and c.unicode_at(0) != 127: o += c
	return o.strip_edges().left(16)
static func pick(from: Array, names: Array) -> Array:
	var o: Array = []
	for k in from:
		if k in names and not k in o and o.size() < FIGHT: o.append(k)
	return o


# ---- the hand edit. Each of these gives back a new recipe and leaves the old one alone.

## After a change: a part whose animal left goes to one that is still in.
static func _mend(r: Dictionary) -> Dictionary:
	if not r.lead in r.names: r.lead = r.names[0]
	if not r.face in r.names: r.face = r.lead
	var d := parts_for(r.names, r.lead, r.face)
	for p: String in PARTS:
		if p in ["body", "face"] or r[p] == null or r[p] in r.names: continue
		r[p] = null if p in OFF and p != "ears" else d[p]
	r.fight = pick(r.fight, r.names); return r


## Put `k` in place number `i` (one past the end adds it), or take that animal out with "".
static func swap(old: Dictionary, i: int, k: String) -> Dictionary:
	var r := old.duplicate(true); var names: Array = r.names; var was: String = names[i] if i < names.size() else ""
	if k == "":
		if was == "" or names.size() <= MIN: return old
		names.remove_at(i); return _mend(r)
	if k in names or not animals().has(k) or was == "" and names.size() >= MAX: return old
	if was != "": names[i] = k
	else: names.append(k)
	if not shaped(names): r.v = 1
	if was != "":
		for p: String in PARTS: if who(r, p) == was and k in gives(p): _put(r, p, k)
	for p: String in ["wings", "horns", "back", "arms"]: if r[p] == null and k in gives(p): r[p] = k
	if r.v < V and jobs(r, k).is_empty(): r[best(["eyes", "ears", "tail"].filter(func(q: String) -> bool: return k in gives(q)), func(q: String) -> float: return animals()[k].loud[q])] = k
	return _mend(r)


## Give a part to an animal ("" = go without). An animal from outside joins the pet, if there's room.
static func give(old: Dictionary, part: String, k: String) -> Dictionary:
	var r := old.duplicate(true)
	if k == "":
		if not part in OFF: return old
		r[part] = null; return r
	if not k in gives(part): return old
	if not k in r.names:
		if r.names.size() >= MAX: return old
		r.names.append(k)
		if not shaped(r.names): r.v = 1
	_put(r, part, k); return r


## What can have a color of its own on this pet: all of it, then each part you can see that isn't just coat.
static func targets(r: Dictionary) -> Array:
	return Maker.TARGETS.filter(func(t: String) -> bool: return t in ["all", "face", "tail", "eyes"] or r[t] != null and not r[t] in PLAIN.get(t, []))
static func slots(t: String) -> int: return 1 if t == "eyes" else 3
## Main, second or markings (0, 1, 2) of one target. "" goes back to matching.
static func paint(old: Dictionary, t: String, slot: int, color: String) -> Dictionary:
	if not t in Maker.TARGETS or slot < 0 or slot >= slots(t) or color != "" and not Maker.COLORS.has(color): return old
	var r := old.duplicate(true); var q: Array = r.colors.get(t, []).duplicate(); q.resize(slots(t))
	for i in q.size(): if q[i] == null: q[i] = ""
	q[slot] = color
	if q.all(func(v: String) -> bool: return v == ""): r.colors.erase(t)
	else: r.colors[t] = q
	return r
static func match_again(old: Dictionary, t: String) -> Dictionary:
	var r := old.duplicate(true); r.colors.erase(t); return r
## The same pet to grow, whatever its colors, name or moves.
static func body_of(r: Dictionary) -> int:
	var b := r.duplicate(); for k in ["colors", "name", "fight"]: b.erase(k)
	return b.hash()


# ---- moves

## The three animals whose moves this pet fights with. Up to three animals: all of them. More: the ones the player picked, then the first ones in.
static func fighters(r: Dictionary) -> Array:
	var o: Array = r.names.duplicate() if r.names.size() <= FIGHT else pick(r.fight, r.names)
	for k in r.names: if o.size() < FIGHT and not k in o: o.append(k)
	return o
## Tap a move: in or out. Three at most.
static func toggle(old: Dictionary, k: String) -> Dictionary:
	if old.names.size() <= FIGHT or not k in old.names: return old
	var r := old.duplicate(true); var f := fighters(old) if old.fight.is_empty() else pick(old.fight, old.names)
	if k in f: f.erase(k)
	elif f.size() < FIGHT: f.append(k)
	r.fight = f; return r
static func move(r: Dictionary, k: String) -> Dictionary:
	var a: Dictionary = animals()[k]; return {"name": a.move, "does": a.low if animals()[r.lead].nums.f.lg < 0.3 and k != r.lead else a.does}


# ---- words
const THING := {"horns": {"deer": "antlers", "boar": "tusks", "elephant": "tusks", "walrus": "tusks", "rhino": "horn", "beetle": "horn", "giraffe": "knobs", "cassowary": "crest", "moth": "feelers", "butterfly": "feelers", "mantis": "feelers", "centipede": "feelers", "bee": "feelers"}, "wings": {"penguin": "flippers", "manta": "fins"},
	"back": {"porcupine": "quills", "zebra": "mane", "shark": "fin", "orca": "fin", "lionfish": "spines", "croc": "ridge", "turtle": "shell", "frilled": "frill", "thorny": "spikes", "beetle": "wing case"}, "arms": {"octopus": "arms", "shrimp": "clubs", "mantis": "arms", "scorpion": "claws", "spider": "legs", "centipede": "legs"}}
static func word(part: String, k: String) -> String: return Maker.data.feet.get(k, "feet") if part == "feet" else THING.get(part, {}).get(k, part)
static func label(part: String, k: Variant) -> String:
	if k == null: return "Its own" if part == "feet" else "None"
	var n: String = animals()[k].name; return {"beetle": "Beetle", "spider": "Spider", "moth": "Moth"}.get(k, n) + " " + word(part, k) if part in GROWN + ["feet"] else n
static func listed(a: Array) -> String: return a[0] if a.size() == 1 else ("" if a.is_empty() else ", ".join(a.slice(0, -1)) + " and " + a[-1])


# ---- saving. The pet has a file of its own, so starting or losing a fight never touches it.
## A pet has a mark that's its alone, written with it in the same step. A new name, colors or moves are the same pet and keep the mark; another animal or
## part is another pet and gets a new one, also when it's put together just like one you had before. So does one out of a new interview (`another`),
## whatever it's made of: the one you had makes room for it. A pet kept before there were marks has none, "".
static func store(r: Dictionary, path := PATH, another := false) -> bool:
	var s: Node = SaveFile.new(); s.path = path; var was: Dictionary = clean(s.read()); var mark := mark_of(path); var d := r.duplicate(true)
	if another or was.is_empty() or code(was) != code(r): mark = "%d-%d" % [Time.get_unix_time_from_system() * 1000.0, randi()]
	if mark != "": d.mark = mark
	var ok: bool = s.write(d); s.free(); return ok
static func mark_of(path := PATH) -> String:
	var s: Node = SaveFile.new(); s.path = path; var d: Dictionary = s.read(); s.free(); return d.mark if d.get("mark") is String else ""
static func kept(path := PATH) -> Dictionary:
	var s: Node = SaveFile.new(); s.path = path; var d: Dictionary = s.read() if s.exists() else {}; s.free(); return clean(d)
