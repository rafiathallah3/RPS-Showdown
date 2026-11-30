class_name LootChest
extends Interactable

const WORLD_ITEM_SCENE: PackedScene = preload("res://src/overworld/interactables/world_item.tscn")

@export var chest_id: String = "chest_1"
@export var loot: Array[ItemData] = []
@export var scatter_radius_min: float = 42.0
@export var scatter_radius_max: float = 74.0

var _is_opened: bool = false
var _full_key: String = ""

@onready var _lid_closed: ColorRect = $Body/LidClosed
@onready var _lid_open: ColorRect = $Body/LidOpen
@onready var _latch: ColorRect = $Body/Latch
@onready var _body: Node2D = $Body

func _ready() -> void:
	prompt_text = "Open Chest"
	super._ready()
	var room_id := _get_room_id()
	_full_key = "%s:%s" % [room_id, chest_id]

	if GameState.is_chest_opened(_full_key):
		_set_opened_visual()
		call_deferred("_restore_uncollected_loot")

func _get_room_id() -> String:
	var cur: Node = get_parent()
	while cur != null:
		if "room_id" in cur:
			return str(cur.room_id)
		cur = cur.get_parent()
	return "default_room"

func _set_opened_visual() -> void:
	_is_opened = true
	is_interactable = false
	set_highlighted(false)
	_lid_closed.visible = false
	_latch.visible = false
	_lid_open.visible = true

func _restore_uncollected_loot() -> void:
	var count := loot.size()
	if count == 0:
		return
	var parent_container := get_parent()
	for i in range(count):
		var item_key := "%s:item_%d" % [_full_key, i]
		if GameState.is_item_collected(item_key):
			continue
		var angle := (TAU * float(i) / float(count)) - PI * 0.5
		var dist := (scatter_radius_min + scatter_radius_max) * 0.5
		var target := _clamp_to_room(global_position + Vector2.from_angle(angle) * dist)
		var world_item: WorldItem = WORLD_ITEM_SCENE.instantiate()
		world_item.item_data = loot[i]
		world_item.persistence_key = item_key
		parent_container.add_child(world_item)
		world_item.global_position = target

func interact(_player: Node2D, room: Node) -> void:
	if _is_opened or not is_interactable:
		return

	_set_opened_visual()
	GameState.mark_chest_opened(_full_key)

	# Punchy pop animation on the chest body
	var pop := create_tween()
	pop.tween_property(_body, "scale", Vector2(1.18, 0.84), 0.07)
	pop.tween_property(_body, "scale", Vector2(0.95, 1.08), 0.08)
	pop.tween_property(_body, "scale", Vector2.ONE, 0.08)

	if loot.is_empty():
		if room != null and room.has_method("show_toast"):
			room.show_toast("The chest is empty.")
		return

	var count := loot.size()
	var base_angle := randf_range(0.0, TAU)
	var parent_container := get_parent()

	for i in range(count):
		var item_key := "%s:item_%d" % [_full_key, i]
		if GameState.is_item_collected(item_key):
			continue
		var angle := base_angle + (TAU * float(i) / float(count)) + randf_range(-0.22, 0.22)
		var dist := randf_range(scatter_radius_min, scatter_radius_max)
		var target := _clamp_to_room(global_position + Vector2.from_angle(angle) * dist)
		var arc_h := randf_range(36.0, 56.0)
		var dur := randf_range(0.36, 0.48)

		var world_item: WorldItem = WORLD_ITEM_SCENE.instantiate()
		world_item.item_data = loot[i]
		world_item.persistence_key = item_key
		parent_container.add_child(world_item)
		world_item.launch_from_chest(global_position + Vector2(0, -6), target, arc_h, dur)

func _clamp_to_room(pos: Vector2) -> Vector2:
	# Keep scattered loot inside the 480x480 walkable interior (wall margin = 44px)
	return Vector2(clampf(pos.x, 44.0, 436.0), clampf(pos.y, 44.0, 436.0))
