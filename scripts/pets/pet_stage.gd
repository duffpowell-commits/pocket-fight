extends Node3D
## A meadow with one grown pet in it, for the interview's end and the hand edit. Grows off the main thread: a quick rough body
## first, then the real one, and only ever for the newest wish.

const Maker = preload("res://scripts/pets/pet_maker.gd")
const Recipe = preload("res://scripts/pets/pet_recipe.gd")
const Made = preload("res://scripts/pets/made_pet.gd")
const Pet = preload("res://scripts/pet_3d.gd")
const Meadow = preload("res://scripts/meadow.gd")
static var bare := false         # tests that only read the words around it: no body is grown
signal grew(real: bool)          # a body is on screen: false = the rough one, the real one follows

var pet: Pet
var cam := Camera3D.new()
var yaw := 0.72                  # where you look from, around the pet; 0 is nose on
var spin := 0.0
var shift := 0.0                 # how far the pet sits left of the middle, in screen halves
var walk := false
var full := false                # what's on screen is the real body, not the quick rough one
var shown := 0                   # which body that is (Recipe.body_of)
var sliced := not OS.has_feature("threads")      # no spare thread (a browser): a pet grows a slice at a time between frames
var _wish := {}
var _busy := false
var _thread: Thread
var _out := {}
var _box := AABB(Vector3(-0.4, 0, -0.8), Vector3(0.8, 1.0, 1.6))
var _look := Vector3(0, 0.5, 0)
var _far := 4.5
var _out_to := 0.9                  # how far it reaches from the middle, whichever way: claws, arms, tail and all
const BESIDE := 0.475             # the shift that gives it the left half, with the menu on the right
const ALIVE := 1.16              # walking, breathing and looking about it reaches further than standing stiff, and there's some air round it


func _ready() -> void:
	var s := get_node_or_null("/root/Settings"); Meadow.build(self, s != null and s.get_value("low_graphics")); cam.fov = 26.0; cam.near = 0.05; cam.far = 120.0; add_child(cam); _frame(1.0)


func _exit_tree() -> void:
	if _thread != null and _thread.is_started(): _thread.wait_to_finish()


## Is the body on screen this very animal, grown in full? Only then may the game keep it.
func has(recipe: Dictionary) -> bool:
	return pet != null and full and shown == Recipe.body_of(recipe)


func show_pet(recipe: Dictionary) -> void:
	var same: bool = not _wish.is_empty() and Recipe.body_of(_wish) == Recipe.body_of(recipe); _wish = recipe.duplicate(true)
	if same: # only its colors changed: no need to grow it again
		if pet != null: Made.color(pet.body, Maker.colors_of(_wish))
		return
	full = false
	if not _busy and not bare: _next(1.55 if pet != null else 1.0)


func _next(coarse: float) -> void:
	var want := _wish; _busy = true
	if not sliced:
		_thread = Thread.new(); _thread.start(func() -> Dictionary: return Maker.whole(want) if coarse == 1.0 else Maker.build(want, coarse))
		while _thread.is_alive():
			await get_tree().process_frame
			if not is_inside_tree(): return
		_out = _thread.wait_to_finish()
	else: # a browser has no spare thread: let the screen draw once, then grow
		await get_tree().process_frame; await get_tree().process_frame
		if Maker.by_hand(want): _out = await Maker._hand().slowly(want, coarse, get_tree(), _wanted.bind(Recipe.body_of(want)))
		else: _out = Maker.whole(want) if coarse == 1.0 else Maker.build(want, coarse)
		if not is_inside_tree(): return
		if _out.is_empty(): _next(1.55); return      # another animal was picked while this one grew
	_busy = false
	if Recipe.body_of(_wish) != Recipe.body_of(want): _next(1.55); return
	_out.colors = Maker.colors_of(_wish); var d := Made.data(_out); var p := Pet.new(); p.made = d; p.treadmill = walk; p.mark = 1.0; add_child(p)
	if pet != null: p._t = pet._t; p._phase = pet._phase; p._pace = pet._pace; pet.queue_free()
	pet = p; pet.spread(true); pet.set_wing(1.0); _box = room_for(d); _out_to = reach(d, _box.get_center().z); full = coarse == 1.0; shown = Recipe.body_of(want); grew.emit(full)
	if coarse > 1.0: _next(1.0)


## Is anybody still waiting for this body? Not when the screen has gone, or another animal was picked.
func _wanted(body: int) -> bool: return is_inside_tree() and Recipe.body_of(_wish) == body


func _process(dt: float) -> void:
	yaw += spin; spin *= 0.90
	if pet != null: pet.treadmill = walk
	_frame(1.0 - exp(-dt * 6.0))


## All of it: the size it's given leaves out what sticks out, like a scorpion's claws or an octopus's arms.
static func room_for(d: Resource) -> AABB: return (d.get_meta("made").size as AABB).merge(d.mesh.get_aabb())
## The furthest any of it is from the upright line it turns about.
static func reach(d: Resource, mid: float) -> float:
	var far := 0.0
	for i in d.mesh.get_surface_count():
		var P: PackedVector3Array = d.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
		for j in range(0, P.size(), 3): far = maxf(far, P[j].x * P[j].x + (P[j].z - mid) * (P[j].z - mid))
	return sqrt(far)


## Far enough back that it stays in its own part of the picture whichever way it's turned. What comes closer also swings out, away from the middle of the
## whole picture, so the outer edge is the one to mind: at the worst turn that's `sqrt(1 + wide * wide)` of its reach.
func _frame(k: float) -> void:
	var view := get_viewport().get_visible_rect().size; var asp := maxf(0.5, view.x / view.y); var tall := tan(deg_to_rad(cam.fov * 0.5)); var wide := tall * asp
	var out := _out_to * ALIVE; var h := maxf(_box.size.y * 1.42 + out * 2.0 * tall, out * sqrt(1.0 + wide * wide) / (wide * maxf(0.35, 1.0 - absf(shift))) * 2.0 * tall)
	_look = _look.lerp(Vector3(0, _box.size.y * 0.48, _box.get_center().z), k); _far = lerpf(_far, h * 0.5 / tan(deg_to_rad(cam.fov * 0.5)), k)
	cam.position = _look + Vector3(-sin(yaw) * 0.98, 0.19, -cos(yaw) * 0.98) * _far; cam.look_at(_look); cam.h_offset = shift * _far * tan(deg_to_rad(cam.fov * 0.5)) * asp


func turn(by: float) -> void: spin = by * 0.005
