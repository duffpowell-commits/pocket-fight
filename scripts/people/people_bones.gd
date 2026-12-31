extends Resource
## The joints all four builds share, and where each build has them.

@export var names: PackedStringArray
@export var parents: PackedInt32Array
@export var at: Array[PackedVector3Array] = []
@export var scale: PackedFloat32Array
@export var sizes: Array[PackedVector3Array] = []        # for each body size after the slim one: how far every joint moves
@export var hairlines := {}                     # hairstyle -> how high the hair starts, all the way round the head, 65 steps
