extends Resource
## A part that hangs on one bone and can come off or be swapped: wings today, horns later. Made by tools/build_part.gd.
## Points are measured from that bone, so the same part fits any pet with the same bone.

@export var bone := "chest"
@export var meshes: Array[ArrayMesh] = []      # left, right: each side can break on its own
@export var texture: Texture2D
