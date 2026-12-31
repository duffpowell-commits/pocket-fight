extends RefCounted
## A player made of rules, for the tests, the balance tool and the autoplay bot. It only sees what a person
## sees: where the boar is, which wind-up it shows, and which buttons are ready.

const DT := 1.0 / 60.0

var rng := RandomNumberGenerator.new()
var skill := "good"
var _seen := ""
var _will_dodge := false
var _react := 0.0


func _init(how: String = "good", seed_: int = 1) -> void:
	skill = how
	rng.seed = seed_


## Decide this frame's stick and taps.
func think(sim: Node, dt: float) -> void:
	var pet: Variant = sim.pet
	var boar: Variant = sim.boar
	var gap: Vector3 = boar.at - pet.at
	var d := gap.length()
	var to := Vector2(gap.x, gap.z) / maxf(d, 0.01)
	sim.stick = Vector2.ZERO
	if skill == "masher":
		sim.stick = to if d > 1.9 else Vector2.ZERO
		if d < 2.3:
			sim.press("bite")
		return
	# 1. a wind-up: get out of the way just before it lands
	var tell: String = boar.move if boar.phase == "tell" else ""
	if tell != _seen:
		_seen = tell
		_will_dodge = rng.randf() < (0.97 if skill == "good" else 0.5)
		_react = rng.randf_range(0.10, 0.2)
	if tell != "" and _will_dodge and boar.left < 0.02 + _react and d < {"charge": 9.0, "fling": 5.2, "bellow": 6.0, "slam": 3.6, "gore": 3.6}.get(tell, 2.6):
		var side := Vector2(-to.y, to.x)
		sim.stick = side if tell in ["charge", "fling", "bellow"] else (side * 0.8 - to * 0.6).normalized()
		sim.press("dodge")
		return
	if not pet.idle():
		return
	# 2. an opening: use what's ready, the part-breakers first
	var open: bool = boar.phase == "rest" and boar.move != "" or boar.move in ["stun", "hurt"] or tell == ""
	if open:
		for m: String in ["strike", "pounce", "dive"]:
			var far: float = {"dive": 3.6, "pounce": 3.4, "strike": 2.9}[m]
			if sim.pet.f.ready(m) and d < far and (skill == "ok" or not sim.boar.f.broken(sim.Rules.GOES_FOR[boar.who][m]) or d < 2.0):
				sim.press(m)
				return
		if d < 2.3:
			sim.press("bite")
			return
	sim.stick = to if d > 1.9 else Vector2.ZERO


## A whole fight at full speed.
static func play(sim: Node, how: String, seed_: int = 1, most: float = 240.0) -> Dictionary:
	var bot: RefCounted = load("res://scripts/brawl_bot.gd").new(how, seed_)
	var out := {"won": false, "secs": 0.0, "broke": [], "hits": {}, "order": [], "swings": {}}
	while sim.over == "" and sim.time < most:
		bot.think(sim, DT)
		sim.step(DT)
		for e: Dictionary in sim.events:
			if e.kind == "broke":
				out.broke.append(e.who + ":" + e.part)
			if e.kind == "hit":
				var k: String = "%s>%s" % [e.move, e.part if e.part != "" else "body"]
				out.hits[k] = out.hits.get(k, 0) + 1
			if e.kind == "tell" and e.who != "pet":
				out.swings[e.move] = out.swings.get(e.move, 0) + 1
			out.order.append(e.kind)
		sim.events.clear()
	out.won = sim.over == "won"
	out.secs = sim.time
	return out
