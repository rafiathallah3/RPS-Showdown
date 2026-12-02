class_name LootChest
extends Interactable
## Peti loot yang melempar item ke lantai ruangan saat dibuka, dengan status tersimpan di GameState.

const SCENE_WORLD_ITEM: PackedScene = preload("res://src/overworld/interactables/world_item.tscn")

@export var chest_id: String = "chest_1"
@export var use_random_rarity_loot: bool = true
@export var drop_count_min: int = 2
@export var drop_count_max: int = 3
@export var loot: Array[ItemData] = []
@export var scatter_radius_min: float = 42.0
@export var scatter_radius_max: float = 74.0

var _sudahTerbuka: bool = false
var _kunciLengkap: String = ""
var _lampuPeti: PointLight2D = null

## Sprite pixel art peti (26x28 per frame): "idle" = goyang + bercahaya, "open" = tutup terbuka.
const SHEET_IDLE: Texture2D = preload("res://assets/sprites/chest/chest_idle_sheet.png")
const SHEET_BUKA: Texture2D = preload("res://assets/sprites/chest/chest_open_sheet.png")
const UKURAN_FRAME_PETI := Vector2(26, 28)
const DURASI_IDLE: Array[float] = [0.26, 0.22, 0.22, 0.22, 0.08, 0.08, 0.09, 0.22, 0.11, 0.11, 0.4]
const DURASI_BUKA: Array[float] = [0.07, 0.12, 0.1]

@onready var _badan: Node2D = $Body
@onready var _sprite: AnimatedSprite2D = $Body/Sprite


func _ready() -> void:
	prompt_text = "Open Chest"
	super._ready()
	_sprite.sprite_frames = _buatFrames()
	_sprite.play("idle")
	_sprite.frame = randi() % DURASI_IDLE.size()   # supaya peti-peti di satu ruangan tidak goyang bersamaan
	var idRuang := _ambilIdRuang()
	_kunciLengkap = "%s:%s" % [idRuang, chest_id]

	if GameState.is_chest_opened(_kunciLengkap):
		_aturVisualTerbuka()
		call_deferred("_pulihkanLootBelumDiambil")
	else:
		_tambahLampuPeti()


func _tambahLampuPeti() -> void:
	_lampuPeti = PointLight2D.new()
	_lampuPeti.name = "ChestGlint"
	_lampuPeti.texture = SquareRoomBase._buatTeksturCahayaRadial(112)
	_lampuPeti.color = Color(0.95, 0.74, 0.32, 1.0)
	_lampuPeti.energy = 0.55
	_lampuPeti.texture_scale = 0.75
	_lampuPeti.blend_mode = Light2D.BLEND_MODE_ADD
	add_child(_lampuPeti)


func _ambilIdRuang() -> String:
	var nodeSaatIni: Node = get_parent()
	while nodeSaatIni != null:
		if "room_id" in nodeSaatIni:
			return str(nodeSaatIni.room_id)
		nodeSaatIni = nodeSaatIni.get_parent()
	return "default_room"


func _buatFrames() -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for data in [["idle", SHEET_IDLE, DURASI_IDLE, true], ["open", SHEET_BUKA, DURASI_BUKA, false]]:
		var nama: String = data[0]
		sf.add_animation(nama)
		sf.set_animation_speed(nama, 10.0)   # durasi frame = detik * 10
		sf.set_animation_loop(nama, data[3])
		var durasi: Array[float] = data[2]
		for i in durasi.size():
			var atlas := AtlasTexture.new()
			atlas.atlas = data[1]
			atlas.region = Rect2(Vector2(i * UKURAN_FRAME_PETI.x, 0), UKURAN_FRAME_PETI)
			sf.add_frame(nama, atlas, durasi[i] * 10.0)
	return sf


## animasi = true saat dibuka sekarang; false saat peti sudah terbuka dari sebelumnya.
func _aturVisualTerbuka(animasi: bool = false) -> void:
	_sudahTerbuka = true
	is_interactable = false
	set_highlighted(false)
	_sprite.play("open")
	if not animasi:
		_sprite.frame = DURASI_BUKA.size() - 1
	if _lampuPeti != null and is_instance_valid(_lampuPeti):
		if animasi:
			var tw := create_tween()
			tw.tween_property(_lampuPeti, "energy", 0.0, 0.35)
			tw.tween_callback(_lampuPeti.queue_free)
		else:
			_lampuPeti.queue_free()
		_lampuPeti = null


func _pulihkanLootBelumDiambil() -> void:
	var daftarLoot: Array[ItemData] = GameState.get_chest_rolled_loot(_kunciLengkap)
	if daftarLoot.is_empty():
		daftarLoot = loot
	var jumlah := daftarLoot.size()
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
		itemDunia.item_data = daftarLoot[i]
		itemDunia.persistence_key = kunciItem
		wadahInduk.add_child(itemDunia)
		itemDunia.global_position = posisiTarget


func interact(_player: Node2D, room: Node) -> void:
	if _sudahTerbuka or not is_interactable:
		return

	_aturVisualTerbuka(true)
	GameState.mark_chest_opened(_kunciLengkap)

	# Animasi pop singkat pada badan peti saat dibuka
	var tweenPop := create_tween()
	tweenPop.tween_property(_badan, "scale", Vector2(1.18, 0.84), 0.07)
	tweenPop.tween_property(_badan, "scale", Vector2(0.95, 1.08), 0.08)
	tweenPop.tween_property(_badan, "scale", Vector2.ONE, 0.08)

	var daftarLoot: Array[ItemData] = []
	if use_random_rarity_loot:
		var jumlahAcak := randi_range(mini(drop_count_min, drop_count_max), maxi(drop_count_min, drop_count_max))
		daftarLoot = GameState.roll_rarity_loot(jumlahAcak)
		GameState.set_chest_rolled_loot(_kunciLengkap, daftarLoot)
	else:
		daftarLoot = loot

	if daftarLoot.is_empty():
		if room != null and room.has_method("show_toast"):
			room.show_toast("The chest is empty.")
		return

	var jumlah := daftarLoot.size()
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
		itemDunia.item_data = daftarLoot[i]
		itemDunia.persistence_key = kunciItem
		wadahInduk.add_child(itemDunia)
		itemDunia.launch_from_chest(global_position + Vector2(0, -6), posisiTarget, tinggiLengkung, durasi)


func _batasiDalamRuang(pos: Vector2) -> Vector2:
	# Pastikan loot tetap di dalam area lantai 480x480 (margin dinding = 44px)
	return Vector2(clampf(pos.x, 44.0, 436.0), clampf(pos.y, 44.0, 436.0))
