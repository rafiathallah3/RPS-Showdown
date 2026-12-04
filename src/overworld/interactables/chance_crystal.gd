extends "res://src/overworld/interactables/lucky_block.gd"
## Kristal di ruang Chance. Logika event memakai lucky_block.gd milik Farrell (file itu tidak diubah):
## tekan E -> kristal retak & pecah -> satu event acak dari daftar lucky block
## (kick / kembali ke peta / ambush battle), ditambah satu event "item": kristal menjatuhkan item acak.
## Kalung Malik hanya bisa keluar lewat event item, lewat GameState.undi_kalung_malik() (langka, maks sekali per run).

const SCENE_WORLD_ITEM: PackedScene = preload("res://src/overworld/interactables/world_item.tscn")
const SHEET_IDLE: Texture2D = preload("res://assets/sprites/chance/kristal_idle_sheet.png")
const SHEET_PECAH: Texture2D = preload("res://assets/sprites/chance/kristal_pecah_sheet.png")
const ALAS: Texture2D = preload("res://assets/sprites/chance/alas.png")
const DIR_ITEM: String = "res://data/items/"
const SKALA: float = 2.0
const DURASI_IDLE: Array[float] = [0.16, 0.16, 0.16, 0.16, 0.16, 0.16, 0.16, 0.16]
const DURASI_PECAH: Array[float] = [0.12, 0.12, 0.14, 0.06, 0.07, 0.07, 0.08, 0.09, 0.1]
## Bobot event "item" (sama seperti "chance" di lucky_block.gd).
const PELUANG_ITEM: float = 33.3

var _visual: Node2D
var _kristal: AnimatedSprite2D


func _ready() -> void:
	var kotak_lama := get_node_or_null("ColorRect")   # blok pink placeholder lama
	if kotak_lama:
		kotak_lama.visible = false
	_buat_visual()
	# event berjalan tepat setelah animasi pecah selesai
	var total_pecah: float = 0.0
	for d in DURASI_PECAH:
		total_pecah += d
	event_delay = total_pecah
	super()


## Daftar event lucky block + event item milik kristal.
func _ambil_daftar_event() -> Array[Dictionary]:
	var daftar: Array[Dictionary] = super()
	daftar.append({
		"id": "item",
		"label": "The crystal drops an item!",
		"chance": PELUANG_ITEM,
	})
	return daftar


func picu_lucky_block() -> void:
	if sudah_terpicu:
		return
	_kristal.play("pecah")
	Sfx.mainkan("kristal_retak")
	super()


func _jalankan_event(id_event: String) -> void:
	_kristal.visible = false
	Sfx.mainkan("kristal_pecah")
	if id_event == "item":
		_jatuhkan_item()
	else:
		super(id_event)


func _jatuhkan_item() -> void:
	# lucky block membekukan pemain saat event dipicu; untuk item pemain harus bisa berjalan mengambilnya
	if is_instance_valid(_badan_pemain) and "boleh_bergerak" in _badan_pemain:
		_badan_pemain.set("boleh_bergerak", true)
	var item := _pilih_item()
	if item == null:
		await get_tree().create_timer(1.0, false).timeout
		GameState.selesai_kejadian()
		return
	var item_dunia: WorldItem = SCENE_WORLD_ITEM.instantiate()
	item_dunia.item_data = item
	get_parent().add_child(item_dunia)
	var tujuan := global_position + Vector2(randf_range(-50, 50), 56)
	item_dunia.luncurkan_dari_peti(global_position + Vector2(0, -60), tujuan, 48.0, 0.45)
	await GameState.inventory_berubah
	await get_tree().create_timer(0.9, false).timeout
	GameState.selesai_kejadian()


## Item acak dari data/items. Kalung Malik hanya lewat undian khusus (langka, sekali per run).
func _pilih_item() -> ItemData:
	var kalung := GameState.undi_kalung_malik()
	if kalung != null:
		return kalung
	var biasa: Array[ItemData] = []
	for f in DirAccess.get_files_at(DIR_ITEM):
		f = f.trim_suffix(".remap")
		if not f.ends_with(".tres"):
			continue
		var r := load(DIR_ITEM + f)
		if r is ItemData and r.id != GameState.ID_KALUNG:
			biasa.append(r)
	return biasa.pick_random() if not biasa.is_empty() else null


func _buat_visual() -> void:
	# node ini di-scale di scene; visual dibuat di skala dunia supaya piksel tetap 2x2
	_visual = Node2D.new()
	_visual.scale = Vector2(1.0 / scale.x, 1.0 / scale.y)
	add_child(_visual)
	var alas := Sprite2D.new()
	alas.texture = ALAS
	alas.centered = false
	alas.scale = Vector2(SKALA, SKALA)
	alas.position = Vector2(-18, -14) * SKALA
	alas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_visual.add_child(alas)
	var badan := StaticBody2D.new()          # alas padat, pemain tidak bisa menembus
	var bentuk := CollisionShape2D.new()
	var kotak := RectangleShape2D.new()
	kotak.size = Vector2(32, 10) * SKALA
	bentuk.shape = kotak
	bentuk.position = Vector2(0, -2) * SKALA
	badan.add_child(bentuk)
	_visual.add_child(badan)

	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for d in [["idle", SHEET_IDLE, Vector2(32, 44), DURASI_IDLE, true], ["pecah", SHEET_PECAH, Vector2(48, 48), DURASI_PECAH, false]]:
		sf.add_animation(d[0])
		sf.set_animation_speed(d[0], 10.0)
		sf.set_animation_loop(d[0], d[4])
		var ukuran: Vector2 = d[2]
		var durasi: Array[float] = d[3]
		for i in durasi.size():
			var potong := AtlasTexture.new()
			potong.atlas = d[1]
			potong.region = Rect2(Vector2(i * ukuran.x, 0), ukuran)
			sf.add_frame(d[0], potong, durasi[i] * 10.0)
	_kristal = AnimatedSprite2D.new()
	_kristal.sprite_frames = sf
	_kristal.scale = Vector2(SKALA, SKALA)
	_kristal.position = Vector2(0, -30) * SKALA    # pusat kristal di atas alas
	_kristal.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_visual.add_child(_kristal)
	_kristal.play("idle")
