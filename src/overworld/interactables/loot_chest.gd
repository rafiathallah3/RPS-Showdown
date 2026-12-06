class_name LootChest
extends Interactable
## Peti loot yang melempar item ke lantai ruangan saat dibuka, dengan status tersimpan di GameState.

const SCENE_WORLD_ITEM: PackedScene = preload("res://src/overworld/interactables/world_item.tscn")

const DEFAULT_LOOT_TABLE: ItemPoolConfig = preload("res://data/config/chest_loot_normal.tres")
const DEFAULT_LATE_LOOT_TABLE: ItemPoolConfig = preload("res://data/config/chest_loot_normal_late.tres")

@export var chest_id: String = "chest_1"
@export var randomize_position: bool = true
@export var use_random_rarity_loot: bool = true
@export var loot_table: ItemPoolConfig = DEFAULT_LOOT_TABLE
@export var late_loot_table: ItemPoolConfig = DEFAULT_LATE_LOOT_TABLE
@export var drop_count_min: int = 2
@export var drop_count_max: int = 3
@export var loot: Array[ItemData] = []
@export var scatter_radius_min: float = 42.0
@export var scatter_radius_max: float = 74.0

var _sudah_terbuka: bool = false
var _kunci_lengkap: String = ""
var _lampu_peti: PointLight2D = null

## Sprite pixel art peti (26x28 per frame): "idle" = goyang + bercahaya, "open" = tutup terbuka.
const SHEET_IDLE: Texture2D = preload("res://assets/sprites/chest/chest_idle_sheet.png")
const SHEET_BUKA: Texture2D = preload("res://assets/sprites/chest/chest_open_sheet.png")
const UKURAN_FRAME_PETI := Vector2(26, 28)
const DURASI_IDLE: Array[float] = [0.26, 0.22, 0.22, 0.22, 0.08, 0.08, 0.09, 0.22, 0.11, 0.11, 0.4]
const DURASI_BUKA: Array[float] = [0.07, 0.12, 0.1]
static var _cache_frames: SpriteFrames = null

@onready var _badan: Node2D = $Body
@onready var _sprite: AnimatedSprite2D = $Body/Sprite


func _ready() -> void:
	prompt_text = "Open Chest"
	super._ready()
	_sprite.sprite_frames = _buat_frames()
	_sprite.play("idle")
	_sprite.frame = randi() % DURASI_IDLE.size()  # supaya peti-peti di satu ruangan tidak goyang bersamaan
	_kunci_lengkap = "%s:%s" % [ambil_id_ruang(), chest_id]

	if GameState.apakah_peti_terbuka(_kunci_lengkap):
		_atur_visual_terbuka()
		_pulihkan_loot_belum_diambil.call_deferred()
	else:
		_tambah_lampu_peti()


func _tambah_lampu_peti() -> void:
	var ruang := get_tree().current_scene
	if ruang == null or not bool(ruang.get("is_dark_room")):
		return
	_lampu_peti = PointLight2D.new()
	_lampu_peti.name = "ChestGlint"
	_lampu_peti.texture = OverworldUtil.buat_tekstur_cahaya_radial(112)
	_lampu_peti.color = Color(0.95, 0.74, 0.32, 1.0)
	_lampu_peti.energy = 0.55
	_lampu_peti.texture_scale = 0.75
	_lampu_peti.blend_mode = Light2D.BLEND_MODE_ADD
	add_child(_lampu_peti)


func _buat_frames() -> SpriteFrames:
	if _cache_frames != null:
		return _cache_frames
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for data in [["idle", SHEET_IDLE, DURASI_IDLE, true], ["open", SHEET_BUKA, DURASI_BUKA, false]]:
		var nama: String = data[0]
		sf.add_animation(nama)
		sf.set_animation_speed(nama, 10.0)  # durasi frame = detik * 10
		sf.set_animation_loop(nama, data[3])
		var durasi: Array[float] = data[2]
		for i in durasi.size():
			var atlas := AtlasTexture.new()
			atlas.atlas = data[1]
			atlas.region = Rect2(Vector2(i * UKURAN_FRAME_PETI.x, 0), UKURAN_FRAME_PETI)
			sf.add_frame(nama, atlas, durasi[i] * 10.0)
	_cache_frames = sf
	return sf


## animasi = true saat dibuka sekarang; false saat peti sudah terbuka dari sebelumnya.
func _atur_visual_terbuka(animasi: bool = false) -> void:
	_sudah_terbuka = true
	is_interactable = false
	set_highlighted(false)
	_sprite.play("open")
	if not animasi:
		_sprite.frame = DURASI_BUKA.size() - 1
	if _lampu_peti != null and is_instance_valid(_lampu_peti):
		if animasi:
			var tw := create_tween()
			tw.tween_property(_lampu_peti, "energy", 0.0, 0.35)
			tw.tween_callback(_lampu_peti.queue_free)
		else:
			_lampu_peti.queue_free()
		_lampu_peti = null


func _pulihkan_loot_belum_diambil() -> void:
	var daftar_loot: Array[ItemData] = GameState.ambil_loot_peti(_kunci_lengkap)
	if daftar_loot.is_empty():
		daftar_loot = loot
	var jumlah := daftar_loot.size()
	var wadah_induk := get_parent()
	if jumlah == 0 or wadah_induk == null:
		return
	for i in range(jumlah):
		var kunci_item := "%s:item_%d" % [_kunci_lengkap, i]
		if GameState.apakah_item_terambil(kunci_item):
			continue
		var sudut := (TAU * float(i) / float(jumlah)) - PI * 0.5
		var jarak := (scatter_radius_min + scatter_radius_max) * 0.5
		var posisi_target := _batasi_dalam_ruang(global_position + Vector2.from_angle(sudut) * jarak)
		var item_dunia: WorldItem = SCENE_WORLD_ITEM.instantiate()
		item_dunia.item_data = daftar_loot[i]
		item_dunia.persistence_key = kunci_item
		wadah_induk.add_child(item_dunia)
		item_dunia.global_position = posisi_target


func interact(_player: Node2D, room: Node) -> void:
	if _sudah_terbuka or not is_interactable:
		return

	_atur_visual_terbuka(true)
	Sfx.mainkan("peti_buka")
	GameState.tandai_peti_terbuka(_kunci_lengkap)

	# Animasi pop singkat pada badan peti saat dibuka
	var tween_pop := create_tween()
	tween_pop.tween_property(_badan, "scale", Vector2(1.18, 0.84), 0.07)
	tween_pop.tween_property(_badan, "scale", Vector2(0.95, 1.08), 0.08)
	tween_pop.tween_property(_badan, "scale", Vector2.ONE, 0.08)

	var daftar_loot: Array[ItemData] = []
	if use_random_rarity_loot:
		var jumlah_acak := randi_range(mini(drop_count_min, drop_count_max), maxi(drop_count_min, drop_count_max))
		var telur_emas: ItemData = GameState.punya_pasif_effect(ItemEffect.EffectType.GREED_EGG)
		if telur_emas != null and telur_emas.effect != null and randf() < telur_emas.effect.secondary_value:
			jumlah_acak += 1
			if room != null and room.has_method("tampilkan_toast"):
				room.tampilkan_toast(tr("Golden Goose Egg! +1 Bonus Loot!"))
		var tabel_aktif: ItemPoolConfig = loot_table
		if GameState.sudah_kalahkan_miniboss() and loot_table == DEFAULT_LOOT_TABLE and late_loot_table != null:
			tabel_aktif = late_loot_table
		daftar_loot = GameState.gulung_loot_dengan_config(jumlah_acak, tabel_aktif)
		GameState.atur_loot_peti(_kunci_lengkap, daftar_loot)
	else:
		daftar_loot = loot

	if daftar_loot.is_empty():
		if room != null and room.has_method("tampilkan_toast"):
			room.tampilkan_toast(tr("The chest is empty."))
		return

	var jumlah := daftar_loot.size()
	var sudut_awal := randf_range(0.0, TAU)
	var wadah_induk := get_parent()
	if wadah_induk == null:
		return

	for i in range(jumlah):
		var kunci_item := "%s:item_%d" % [_kunci_lengkap, i]
		if GameState.apakah_item_terambil(kunci_item):
			continue
		var sudut := sudut_awal + (TAU * float(i) / float(jumlah)) + randf_range(-0.22, 0.22)
		var jarak := randf_range(scatter_radius_min, scatter_radius_max)
		var posisi_target := _batasi_dalam_ruang(global_position + Vector2.from_angle(sudut) * jarak)
		var tinggi_lengkung := randf_range(36.0, 56.0)
		var durasi := randf_range(0.36, 0.48)

		var item_dunia: WorldItem = SCENE_WORLD_ITEM.instantiate()
		item_dunia.item_data = daftar_loot[i]
		item_dunia.persistence_key = kunci_item
		wadah_induk.add_child(item_dunia)
		item_dunia.luncurkan_dari_peti(global_position + Vector2(0, -6), posisi_target, tinggi_lengkung, durasi)


func _batasi_dalam_ruang(pos: Vector2) -> Vector2:
	return OverworldUtil.batasi_dalam_ruang(pos)
