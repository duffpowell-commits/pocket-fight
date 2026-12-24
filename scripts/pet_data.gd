extends Resource
## One baked pet: the skinned mesh and the bones it hangs on. Made by tools/build_pet.gd, read by pet_3d.gd.

@export var mesh: ArrayMesh
@export var bone_names: PackedStringArray = []
@export var bone_parents: PackedInt32Array = []
@export var bone_pos: PackedVector3Array = []
@export var look := {}                 # how its eyes and wings are drawn (scripts/look.gd). Empty = an old bake with fur and no ink sheets
