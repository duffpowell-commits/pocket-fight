extends Resource
## A part that hangs on one bone and can come off or be swapped: wings today, horns later. Made by tools/build_part.gd.
## Points are measured from that bone, so the same part fits any pet with the same bone.

@export var bone := "chest"
@export var meshes: Array[ArrayMesh] = []      # left, right: each side can break on its own
@export var texture: Texture2D
@export var sheet := ""                       # the pet's own sheet it's painted on; "" = <part>_color.png
@export var room := Rect2(0, 0, 1, 1)          # where on that sheet, 0..1 (tools/part_on_sheet.py picks a free spot)
