class_name LootChest
extends Interactable
## Peti loot yang melempar item ke lantai ruangan saat dibuka, dengan status tersimpan di GameState.

const SCENE_WORLD_ITEM: PackedScene = preload("res://src/overworld/interactables/world_item.tscn")

@export var chest_id: String = "chest_1"
@export var loot: Array[ItemData] = []
@export var scatter_radius_min: float = 42.0
@export var scatter_radius_max: float = 74.0

var _sudahTerbuka: bool = false
var _kunciLengkap: String = ""

@onready var _tutupTertutup: ColorRect = $Body/LidClosed
@onready var _tutupTerbuka: ColorRect = $Body/LidOpen
@onready var _pengait: ColorRect = $Body/Latch
@onready var _badan: Node2D = $Body


func _ready() -> void:
	prompt_text = "Open Chest"
	super._ready()
	var idRuang := _ambilIdRuang()
	_kunciLengkap = "%s:%s" % [idRuang, chest_id]

	if GameState.is_chest_opened(_kunciLengkap):
		_aturVisualTerbuka()
		call_deferred("_pulihkanLootBelumDiambil")


func _ambilIdRuang() -> String:
	var nodeSaatIni: Node = get_parent()
	while nodeSaatIni != null:
		if "room_id" in nodeSaatIni:
			return str(nodeSaatIni.room_id)
		nodeSaatIni = nodeSaatIni.get_parent()
	return "default_room"


func _aturVisualTerbuka() -> void:
	_sudahTerbuka = true
	is_interactable = false
	set_highlighted(false)
	_tutupTertutup.visible = false
	_pengait.visible = false
	_tutupTerbuka.visible = true


func _pulihkanLootBelumDiambil() -> void:
	var jumlah := loot.size()
	if jumlah == 0:
		return
	var wadahInduk := get_parent()
	for i in range(jumlah):
		var kunciItem := "%s:item_%d" % [_kunciLengkap, i]
		if GameState.is_item_collected(kunciItem):
			continue
		var sudut := (TAU * float(i) / float(jumlah)) - PI * 0.5
		var jarak := (scatter_radius_min + scatter_radius_max) * 0.5
		var posisiTarget := _batasiDalamRuang(global_position + Vector2.from_angle(sudut) * jarak)
		var itemDunia: WorldItem = SCENE_WORLD_ITEM.instantiate()
		itemDunia.item_data = loot[i]
		itemDunia.persistence_key = kunciItem
		wadahInduk.add_child(itemDunia)
		itemDunia.global_position = posisiTarget


func interact(_player: Node2D, room: Node) -> void:
	if _sudahTerbuka or not is_interactable:
		return

	_aturVisualTerbuka()
	GameState.mark_chest_opened(_kunciLengkap)

	# Animasi pop singkat pada badan peti saat dibuka
	var tweenPop := create_tween()
	tweenPop.tween_property(_badan, "scale", Vector2(1.18, 0.84), 0.07)
	tweenPop.tween_property(_badan, "scale", Vector2(0.95, 1.08), 0.08)
	tweenPop.tween_property(_badan, "scale", Vector2.ONE, 0.08)

	if loot.is_empty():
		if room != null and room.has_method("show_toast"):
			room.show_toast("The chest is empty.")
		return

	var jumlah := loot.size()
	var sudutAwal := randf_range(0.0, TAU)
	var wadahInduk := get_parent()

	for i in range(jumlah):
		var kunciItem := "%s:item_%d" % [_kunciLengkap, i]
		if GameState.is_item_collected(kunciItem):
			continue
		var sudut := sudutAwal + (TAU * float(i) / float(jumlah)) + randf_range(-0.22, 0.22)
		var jarak := randf_range(scatter_radius_min, scatter_radius_max)
		var posisiTarget := _batasiDalamRuang(global_position + Vector2.from_angle(sudut) * jarak)
		var tinggiLengkung := randf_range(36.0, 56.0)
		var durasi := randf_range(0.36, 0.48)

		var itemDunia: WorldItem = SCENE_WORLD_ITEM.instantiate()
		itemDunia.item_data = loot[i]
		itemDunia.persistence_key = kunciItem
		wadahInduk.add_child(itemDunia)
		itemDunia.launch_from_chest(global_position + Vector2(0, -6), posisiTarget, tinggiLengkung, durasi)


func _batasiDalamRuang(pos: Vector2) -> Vector2:
	# Pastikan loot tetap di dalam area lantai 480x480 (margin dinding = 44px)
	return Vector2(clampf(pos.x, 44.0, 436.0), clampf(pos.y, 44.0, 436.0))
