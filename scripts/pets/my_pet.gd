extends RefCounted
## The player's own animal, grown once and kept in memory, so every place it goes gets the same body without growing it again.
##   MyPet.body()  -> PetData to put in a pet's `made`, or null when there is no kept pet yet (then the game uses the first pet, pet_3d.gd)
##   MyPet.adopt(recipe, data) -> use this body, it's already grown
##   MyPet.warm()  -> start growing it now, off the main thread, so it's ready by the time a place opens

const Recipe = preload("res://scripts/pets/pet_recipe.gd")
const Maker = preload("res://scripts/pets/pet_maker.gd")
const MadePet = preload("res://scripts/pets/made_pet.gd")

static var path := Recipe.PATH                    # tests and tools use one of their own
static var _of := 0                               # which recipe `_body` was grown from
static var _body: Resource
static var _thread: Thread
static var _growing := 0


static func recipe() -> Dictionary:
	return Recipe.kept(path)


static func body() -> Resource:
	var r := recipe()
	if r.is_empty():
		return null
	var id := _id(r)
	if _thread != null:
		var g: Dictionary = _thread.wait_to_finish()
		_thread = null
		_put(g, _growing)
	if _body == null or _of != id:
		_put(Maker.build(r), id)
	return _body


## The body on the pet screen is the one it keeps: nothing grows twice.
static func adopt(r: Dictionary, grown: Resource) -> void:
	let_go()
	grown.get_meta("made").colors = Maker.colors_of(r)
	_body = grown
	_of = _id(r)


## Something to do before a place with your pet in it opens, or nothing when it's ready to walk in.
static func first() -> Callable:
	var r := recipe()
	return Callable() if r.is_empty() or _body != null and _of == _id(r) else func() -> void: body()


static func warm() -> void:
	if _thread != null or not OS.has_feature("threads"):
		return
	var r := recipe()
	if r.is_empty() or _body != null and _of == _id(r):
		return
	_growing = _id(r)
	_thread = Thread.new()
	_thread.start(func() -> Dictionary: return Maker.build(r))


## Before the game closes: a thread left running is a crash on some phones.
static func let_go() -> void:
	if _thread != null:
		_thread.wait_to_finish()
		_thread = null
	_body = null
	_of = 0


static func _put(g: Dictionary, id: int) -> void:
	_body = MadePet.data(g)
	_of = id


static func _id(r: Dictionary) -> int:
	return [Recipe.body_of(r), r.colors].hash()
