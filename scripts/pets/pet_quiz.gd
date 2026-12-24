extends RefCounted
## The narrator's interview: ten questions that pick the animals. Rules only, no screen (new_pet.gd draws it).
## Answers move the player along eight traits; every animal is a point in the same eight. The closest leads. The next two cover
## what the lead misses, never two from one group. A log is [[question, answer], ...], both counted from 0.
## The numbers in `tuned` keep any animal from coming up too often. Change animals or traits and they need tuning again
## (project files: wildmade/quiz/source/v3, tune.js, refine.js, refine2.js, then proof.js).

const Recipe = preload("res://scripts/pets/pet_recipe.gd")
const TOTAL := 10
const THIRD := 0.22
const SHARE := 0.55
static var book: Dictionary      # assets/pets/pet_quiz.json
static var asks: Array = []      # fixed, then the bank, then the gate
static var _move: Array = []     # question -> answer -> how far each trait moves
static var _at := {}             # animal -> its point


static func load_book() -> void:
	if not asks.is_empty(): return
	book = JSON.parse_string(FileAccess.get_file_as_string("res://assets/pets/pet_quiz.json")); var ax: Array = book.traits; var list: Array = book.fixed + book.bank + [book.gate]
	for q in list:
		var vs: Array = []; var mean := PackedFloat64Array(); mean.resize(ax.size())
		for o in q.answers:
			var v := PackedFloat64Array()
			for i in ax.size(): v.append(float(o.traits.get(ax[i], 0.0))); mean[i] += v[i] / q.answers.size()
			vs.append(v)
		var out: Array = []
		for v: PackedFloat64Array in vs:
			for i in ax.size(): v[i] = (v[i] - mean[i]) / float(book.tuned.sd[i])
			out.append(v)
		_move.append(out)
	var a := Recipe.animals(); var ids := Recipe.order(); var mean := PackedFloat64Array(); mean.resize(ax.size())
	for k: String in ids:
		for i in ax.size(): mean[i] += float(a[k].traits[i]) / ids.size()
	for k: String in ids:
		var v := PackedFloat64Array(); var l := 0.0; var nu: Variant = book.tuned.nudge.get(k)
		for i in ax.size(): v.append(float(a[k].traits[i]) - mean[i] + (float(nu[i]) if nu != null and nu[i] != null else 0.0)); l += v[i] * v[i]
		for i in ax.size(): v[i] /= sqrt(l)
		_at[k] = v
	asks = list


static func _dot(a: PackedFloat64Array, b: PackedFloat64Array) -> float:
	var s := 0.0
	for i in a.size(): s += a[i] * b[i]
	return s
static func _sum(log: Array) -> PackedFloat64Array:
	var u := PackedFloat64Array(); u.resize(book.traits.size())
	for l in log:
		for i in u.size(): u[i] += _move[l[0]][l[1]][i]
	return u


static func scores(log: Array) -> Dictionary:
	load_book(); var u := _sum(log); var s := {}; var w := sqrt(float(log.size()) / TOTAL)
	for k: String in Recipe.order(): s[k] = _dot(u, _at[k]) + float(book.tuned.bias[k]) * w
	return s


## The next question: the fixed ones, then the two that best tell the six closest animals apart, then the gate.
static func next(log: Array) -> int:
	load_book(); var n := log.size(); var fixed: int = book.fixed.size()
	if n < fixed: return n
	if n >= TOTAL - 1: return asks.size() - 1
	var s := scores(log); var left := Recipe.order().duplicate(); var top: Array = []; var used := log.map(func(l: Array) -> int: return int(l[0])); var best := -1; var most := -1.0
	for i in 6: var k: Variant = Recipe.best(left, func(q: String) -> float: return s[q]); top.append(k); left.erase(k)
	for i in book.bank.size():
		if fixed + i in used: continue
		var v := 0.0
		for m: PackedFloat64Array in _move[fixed + i]:
			var d := top.map(func(k: String) -> float: return _dot(m, _at[k])); var mean := 0.0
			for x: float in d: mean += x / 6.0
			for x: float in d: v += (x - mean) * (x - mean)
		if v > most: most = v; best = fixed + i
	return best


## The finished interview as a pet (pet_recipe.gd).
static func pet(log: Array) -> Dictionary:
	var a := Recipe.animals(); var ids := Recipe.order(); var s := scores(log); var raw := {}; var w := sqrt(float(log.size()) / TOTAL); var t: Dictionary = book.tuned
	for k: String in ids: raw[k] = s[k] - float(t.bias[k]) * w
	var lead: String = Recipe.best(ids, func(k: String) -> float: return s[k]); var names := [lead]; var left := raw.duplicate(); var last := lead
	while names.size() < 3:
		var take: float = SHARE * left[last]
		for k: String in ids: left[k] -= take * _dot(_at[last], _at[k])
		var groups := names.map(func(k: String) -> String: return a[k].group); var nxt: String = Recipe.best(ids.filter(func(k: String) -> bool: return not a[k].group in groups), func(k: String) -> float: return left[k] + float(t.side[k]))
		if names.size() == 2 and left[nxt] < raw[lead] * THIRD: break
		names.append(nxt); last = nxt
	var seen := log.filter(func(l: Array) -> bool: return asks[l[0]].seen); var face: String = Recipe.best(names, func(k: String) -> float: return _dot(_sum(seen), _at[k])); return Recipe.fresh(names, lead, face)


## Why each animal is in: the answer that pulled hardest toward it, never the same answer twice.
static func reasons(log: Array, names: Array) -> Dictionary:
	load_book(); var pull: Array = []
	for k: String in names:
		var p: Array = []
		for i in log.size(): p.append([i, _dot(_move[log[i][0]][log[i][1]], _at[k])])
		p.sort_custom(func(x: Array, y: Array) -> bool: return x[1] > y[1] if x[1] != y[1] else x[0] < y[0]); pull.append(p.slice(0, 6))
	var best := {"v": -INF, "pick": []}; _fit(pull, 0, [], 0.0, best); var out := {}
	for i in names.size(): var l: Array = log[best.pick[i]]; out[names[i]] = asks[l[0]].answers[l[1]].because
	return out
static func _fit(pull: Array, i: int, picked: Array, v: float, best: Dictionary) -> void:
	if i == pull.size():
		if v > best.v: best.v = v; best.pick = picked
		return
	for x: Array in pull[i]: if not x[0] in picked: _fit(pull, i + 1, picked + [x[0]], v + x[1], best)


## Three lines from the narrator's notebook: the traits this player leaned on hardest.
static func notes(log: Array) -> Array:
	load_book(); var u := _sum(log); var left := range(u.size()); var out: Array = []
	for n in 3: var i: int = Recipe.best(left, func(q: int) -> float: return absf(u[q])); left.erase(i); out.append(book.notes[book.traits[i]][0 if u[i] > 0 else 1])
	return out
