extends RefCounted
## What the narrator says in the Forest, and when. He's making a nature show about your pet. He never says its name: here it's "the specimen".
## No drawing: forest_sim.gd owns this and steps it, narrator.gd writes the words on the screen, the save remembers what has been said.
## Scope doc: almost no words. Every line is said once. He's silent in a fight, and if you watch Old Moss make his rounds he stops talking.
## Nobody ever mentions that his camera has no lens cap, or the marks on the treehouse. Keep it that way.

## what happened -> the first time, the second time... After the last one he has nothing to add.
const SAYS := {
	"wake": ["The specimen wakes up and looks straight at the crew. We pretend to be trees."],
	"hide": ["The specimen is now invisible. This is bad for the show."],
	"stream": ["The specimen has found the stream. Nobody warned the stream."],
	"otter": ["The otter. He owns this water, and he isn’t taking questions."],
	"boar_seen": ["A wild boar. Four hundred pounds, and all of it in a bad mood."],
	"lost_you": ["The boar has decided it imagined the whole thing."],
	"won": ["The specimen has eaten a boar. We did not think it could do that. Neither did the boar.", "Another boar. Word is getting around."],
	"lost": ["The specimen lost. Its person carried it home. We turned the camera off for that part.", "We cut that part. Nobody asked us to."],
	"slept": ["It sleeps facing the door. They all do, the first week."],
	"day3": ["Day three. It checks that its person is still there. Then it goes."],
	"night": ["Night. Everything out here can see in the dark except the crew."],
	"bat": ["A bat. It can hear a moth land. It can definitely hear us."],
	"near": ["Something big lives back here. The crew will be behind this tree."],
	"rounds": ["Here we see the ruler of the Forest doing what every ruler"],        # he stops there
	"ran": ["The specimen has remembered something it left at home."],
	"home": ["No notes today."],
	"ruled": ["The Forest has a new ruler. The old one went straight back to his treehouse. Nobody knows why."],
	"ruled_watched": ["He pushes that ladder up every night. Somebody must have asked him to."],
	"river": ["They say the river went quiet the first time it came down to drink."],
	"moved": ["The otter moved over this morning. He has never moved over."],
}
const PACE := 26.0               # letters a second, as they're written
const BREATH := 7.0              # and at least this long before he speaks again
const KEEPS := 45.0              # an event he couldn't comment on by then is old news

var said := {}                   # what happened -> how many times he's talked about it
var hush := false                # you both saw Old Moss make his rounds: not a word until you're home
var owed := ""                   # what he still has to say, saved too: about last night, once it's morning, or that the Forest is yours
var near := {}                   # who -> how far off, in metres: the otter and the bat (forest.gd knows)
var _quiet := 3.0                # seconds until he may speak
var _wait := []                  # [what happened, seconds it's still news]
var _hid := 0.0


## How long a line is up: written out, and read.
static func secs(line: String) -> float:
	return line.length() / PACE + 1.8 + line.length() * 0.022


func left(what: String) -> bool:
	return int(said.get(what, 0)) < SAYS[what].size()


## Something happened that he'll want to talk about.
func hear(kind: String, sim: Node) -> void:
	match kind:
		"over":
			if sim.over == "won" and sim.boar == sim.moss:      # nothing older matters now
				owed = "ruled_watched" if sim.moss_watched else "ruled"        # kept with the win, so quitting on the card doesn't lose it
				hush = false
				_wait.clear()
			elif sim.over == "won":
				if sim.boar == sim.hog:
					_soon("won")
			elif not owed.begins_with("ruled"):
				owed = "lost"
		"morning":
			if owed == "":
				owed = "slept" if left("slept") else "day3" if sim.day == 3 else ""
		"lost_you":
			_soon("lost_you")
		"ruler_calm":
			_soon("ran")
		"watched":
			hush = true
			_wait.clear()


func _soon(what: String) -> void:
	if left(what):
		_wait.append([what, KEEPS])


## What he says now, or "". Call it once a step.
func step(sim: Node, dt: float) -> String:
	_quiet -= dt
	_hid = _hid + dt if sim.hidden else 0.0
	for w: Array in _wait.duplicate():
		w[1] -= dt
		if w[1] <= 0.0:
			_wait.erase(w)
	if sim.fighting() or sim.over != "" or sim.moss_mood in ["guard", "down"]:
		return ""
	if hush:
		if not sim.Map.at_home(sim.pet.at):
			return ""
		hush = false
		_quiet = 0.0
		return _say("home")
	if _quiet <= BREATH and left("rounds") and _now("rounds", sim):        # this one can't wait: in a moment he'll have nothing to say
		return _say("rounds")
	if sim.watching():                       # nor does he talk over it
		return ""
	if _quiet > 0.0:
		return ""
	if owed != "" and (not owed.begins_with("ruled") or sim.holds_forest()):
		var what := owed
		owed = ""
		return _say(what)
	if not _wait.is_empty():
		return _say(_wait.pop_front()[0])
	for what: String in ["wake", "river", "moved", "near", "boar_seen", "hide", "stream", "bat", "night", "otter"]:
		if left(what) and _now(what, sim):
			return _say(what)
	return ""


func _now(what: String, sim: Node) -> bool:
	var at: Vector3 = sim.pet.at
	match what:
		"wake":
			return sim.day == 1 and sim.hour < 8.5 and sim.Map.at_home(at)
		"hide":
			return _hid > 1.0
		"stream":
			return sim.Map.wet(at)
		"otter":
			return near.get("otter", INF) < 7.5
		"bat":
			return sim.night() and near.get("bat", INF) < 9.0
		"night":
			return sim.night()
		"near":
			return not sim.mine and at.distance_to(sim.Map.TREE) < 16.0
		"boar_seen":
			return sim.boar_mood in ["graze", "look"] and at.distance_to(sim.hog.at) < 11.0
		"river":
			return sim.holds_forest() and sim.Map.wet(at)
		"moved":
			return sim.holds_forest() and sim.hour < 12.0 and near.get("otter", INF) < 4.0
		"rounds":
			return sim.watching() and sim.moss_soon()
	return false


func _say(what: String) -> String:
	if not left(what):
		return ""
	var line: String = SAYS[what][int(said.get(what, 0))]
	said[what] = int(said.get(what, 0)) + 1
	_quiet = secs(line) + BREATH
	return line


func to_dict() -> Dictionary:
	return {"said": said.duplicate(), "hush": hush, "owed": owed}


## An older save has no story in it: he starts from the beginning.
func from_dict(d: Variant) -> void:
	said = {}
	hush = false
	owed = ""
	if not d is Dictionary:
		return
	if d.get("said") is Dictionary:
		for what: String in SAYS:
			var n: Variant = d["said"].get(what)
			if typeof(n) in [TYPE_FLOAT, TYPE_INT] and is_finite(n):
				said[what] = clampi(int(n), 0, SAYS[what].size())
	hush = d.get("hush") is bool and d["hush"]
	owed = d["owed"] if d.get("owed") is String and SAYS.has(d["owed"]) else ""
