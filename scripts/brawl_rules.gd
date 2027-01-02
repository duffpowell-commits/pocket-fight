extends RefCounted
## The boar fight's rules with no bodies and no drawing: health, parts, and what a broken part changes.
## Locked in the scope doc: "Break a part and its move stops, on either side", and every pet has a bite that
## can't be broken. brawl_sim.gd moves the bodies and asks this what a blow did.

## move -> the part it needs. "" = nothing can stop it.
const PET := {"bite": "", "pounce": "legs", "strike": "neck", "dive": "claws"}
const BOAR := {"shove": "", "hook": "tusks", "charge": "legs", "fling": "snout"}
## Old Moss, the Forest's ruler (scope doc, section 6): antlers, front legs and throat to break.
const MOSS := {"shove": "", "gore": "antlers", "slam": "legs", "bellow": "throat"}
## Who each of your moves goes for, as the buttons say it.
const OTTER := {"shove": "", "charge": "legs", "strike": "neck", "splash": "snout"}
const BAT := {"shove": "", "swoop": "wings"}
const GOES_FOR := {"bat": {"pounce": "", "strike": "", "dive": "wings"},
	"otter": {"pounce": "legs", "strike": "neck", "dive": "snout"},
	"boar": {"pounce": "legs", "strike": "tusks", "dive": "snout"}, "moss": {"pounce": "legs", "strike": "throat", "dive": "antlers"}}
const NAMES := {"bat": "BAT", "otter": "RIVER OTTER", "boar": "WILD BOAR", "moss": "OLD MOSS"}
const WORDS := {"wings": "WINGS", "antlers": "ANTLERS", "throat": "THROAT", "legs": "LEGS", "neck": "NECK", "claws": "CLAWS", "tusks": "TUSKS", "snout": "SNOUT"}
const MOVE_WORDS := {"swoop": "SWOOP", "splash": "SPLASH", "bite": "BITE", "pounce": "POUNCE", "strike": "STRIKE", "dive": "DIVE", "dodge": "DODGE",
	"gore": "TOSS", "slam": "SLAM", "bellow": "BELLOW", "shove": "SHOVE", "hook": "HOOK", "charge": "CHARGE", "fling": "MUD"}


class Fighter:
	var who := ""
	var moves := {}
	var hp := 1.0
	var max_hp := 1.0
	var parts := {}              # part -> health left
	var part_max := 1.0
	var wait := {}               # move -> seconds until it's ready again

	func _init(name: String, move_table: Dictionary, health: float, part_health: float) -> void:
		who = name
		moves = move_table
		hp = health
		max_hp = health
		part_max = part_health
		for m: String in moves:
			if moves[m] != "":
				parts[moves[m]] = part_health

	func broken(part: String) -> bool:
		return parts.has(part) and parts[part] <= 0.0

	## Can this move start at all? A move whose part broke is gone for the whole fight.
	func has_move(move: String) -> bool:
		return moves.has(move) and not broken(moves[move])

	func ready(move: String) -> bool:
		return has_move(move) and wait.get(move, 0.0) <= 0.0 and hp > 0.0

	func tick(dt: float) -> void:
		for m: String in wait:
			wait[m] = maxf(0.0, wait[m] - dt)

	## To the thousandth: many small blows leave crumbs, and a boar with an empty bar must be down.
	func lose(dmg: float) -> void:
		hp = snappedf(maxf(0.0, hp - dmg), 0.001)

	## Take a blow. Returns the part that just broke, or "". A broken part takes nothing more; the body still does.
	func take(dmg: float, part: String, part_dmg: float) -> String:
		lose(dmg)
		if not parts.has(part) or parts[part] <= 0.0:
			return ""
		parts[part] = maxf(0.0, parts[part] - part_dmg)
		return part if parts[part] <= 0.0 else ""

	func move_of(part: String) -> String:
		for m: String in moves:
			if moves[m] == part:
				return m
		return ""

	func broken_parts() -> Array:
		return parts.keys().filter(broken)


static func pet(t: Node) -> Fighter:
	return Fighter.new("pet", PET, t.pet_hp, t.pet_part_hp)


static func boar(t: Node) -> Fighter:
	return Fighter.new("boar", BOAR, t.boar_hp, t.boar_part_hp)


static func bat(t: Node) -> Fighter:
	return Fighter.new("bat", BAT, t.bat_hp, t.bat_part_hp)


static func otter(t: Node) -> Fighter:
	return Fighter.new("otter", OTTER, t.otter_hp, t.otter_part_hp)


## A rush along the stream, a spray across it, teeth in close. An injured swimmer can always shove.
static func otter_choice(f: Fighter, dist: float, ahead: float, along: bool, last: String) -> String:
	if ahead < 0.65:
		return ""
	var order := ["charge", "splash"] if along else ["splash"]
	if dist <= 2.2:
		order = ["strike", "shove", "splash"]
	elif dist > 4.2:
		return ""
	for m: String in order:
		if f.ready(m) and m != last:
			return m
	return last if last in order and f.ready(last) else ""


static func moss(t: Node) -> Fighter:
	return Fighter.new("moss", MOSS, t.moss_hp, t.moss_part_hp)


## What Old Moss does next: up close he tosses and stamps, further off he bellows. Never what he has just done, if there's anything else.
static func moss_choice(f: Fighter, dist: float, ahead: float, roll: float, last: String) -> String:
	if ahead < 0.45:
		return ""
	var bag: Array[String] = []
	var odds := {"bellow": 0 if dist > 5.6 else (3 if dist > 3.2 else 1), "slam": 4 if dist < 3.6 else 0, "gore": 4 if dist < 3.2 else 0, "shove": 1 if dist < 2.6 else 0}
	for m: String in odds:
		if f.ready(m) and m != last:
			for i in int(odds[m]):
				bag.append(m)
	if bag.is_empty() and last != "" and f.ready(last) and odds[last] > 0:
		return last
	return "" if bag.is_empty() else bag[mini(int(roll * bag.size()), bag.size() - 1)]


## What a break changed, in words a player can repeat back: "TUSKS BROKEN: no more HOOK".
static func said(f: Fighter, part: String) -> String:
	return "%s %s: no more %s" % [WORDS[part], "HURT" if f.who == "pet" else "BROKEN", MOVE_WORDS[f.move_of(part)]]


## The result card's lines: what you broke, what it broke, and what that stopped.
static func story(you: Fighter, it: Fighter) -> Array[String]:
	var out: Array[String] = []
	for pair: Array in [[it, "You broke its"], [you, "It broke your"]]:
		var f: Fighter = pair[0]
		for p: String in f.broken_parts():
			out.append("%s %s, so no more %s." % [pair[1], WORDS[p].to_lower(), MOVE_WORDS[f.move_of(p)]])
	if out.is_empty():
		out.append("Nothing broke on either side.")
	return out


## What the boar does next. `roll` is 0..1. "" = keep walking. Only moves whose part still works are picked.
static func boar_choice(f: Fighter, dist: float, ahead: float, roll: float) -> String:
	var bag: Array[String] = []
	var odds := {"charge": 3 if dist > 3.0 else 2, "fling": 0 if dist > 4.8 else (2 if dist > 2.7 else 1),
		"hook": 3 if dist < 2.6 else 0, "shove": 2 if dist < 2.4 else 0}
	if ahead < 0.55:                      # you're beside or behind it: it has to turn round first
		return ""
	for m: String in odds:
		if f.ready(m):
			for i in int(odds[m]):
				bag.append(m)
	return "" if bag.is_empty() else bag[mini(int(roll * bag.size()), bag.size() - 1)]
