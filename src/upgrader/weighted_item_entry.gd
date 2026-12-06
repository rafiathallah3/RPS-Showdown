@tool
class_name WeightedItemEntry
extends Resource
## Entri item berbobot yang bisa dikonfigurasi langsung dari Godot Inspector.

@export var item: ItemData = null
@export_range(0.0, 1000.0, 0.5) var weight: float = 10.0
@export var enabled: bool = true
