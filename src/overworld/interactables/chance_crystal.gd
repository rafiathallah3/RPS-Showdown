extends Area2D
## Crystal in the Chance room (standalone: lucky_block.gd is no longer needed).
## Press E -> shows "Something Happenss..." dialog for 1.5s -> crystal cracks & shatters ->
## ONE event happens based on "chance" weights (or forced via DEBUG_FORCE_EVENT_ID).

const SCENE_WORLD_ITEM: PackedScene = preload("res://src/overworld/interactables/world_item.tscn")
const SHEET_IDLE: Texture2D = preload("res://assets/sprites/chance/kristal_idle_sheet.png")
const SHEET_PECAH: Texture2D = preload("res://assets/sprites/chance/kristal_pecah_sheet.png")
const ALAS: Texture2D = preload("res://assets/sprites/chance/alas.png")
const PIXEL_FONT: FontFile = preload("res://assets/ui/main_menu/pixel_font_x3.fnt")

## Ganti path ini ke file .jpg jumpscare dan .ogg audio jumpscare kamu.
const JUMPSCARE_JPG_PATH: String = "res://assets/ui/WOMBAT.jpg"
const JUMPSCARE_OGG_PATH: String = "res://assets/ui/placeHolder.ogg"
const JUMPSCARE_DURATION: float = 1.8
const DIALOG_DURATION: float = 1.5
const ITEM_PICKUP_FALLBACK_DELAY: float = 6.0

## Jumlah item yang dijatuhkan saat event "item" terpicu & peluang super kecil untuk legendary.
const DROP_COUNT: int = 5
const LEGENDARY_DROP_CHANCE: float = 0.02

## Sesuaikan dengan nilai rarity di resource ItemData kamu (string atau angka enum).
const EXCLUDED_RARITIES: Array = ["common", 0]
const LEGENDARY_RARITIES: Array = ["legendary", 4]

## Set ke "" untuk RNG normal pakai "chance".
## Untuk testing/debugging satu event tertentu: isi "kick", "back_to_map", "battle", atau "item".
const DEBUG_FORCE_EVENT_ID: String = ""

const DIR_ITEM: String = "res://data/items/"
const SKALA: float = 2.0
const DURASI_IDLE: Array[float] = [0.16, 0.16, 0.16, 0.16, 0.16, 0.16, 0.16, 0.16]
const DURASI_PECAH: Array[float] = [0.12, 0.12, 0.14, 0.06, 0.07, 0.07, 0.08, 0.09, 0.1]

const FALLBACK_EVENT_ID: String = "back_to_map"
const PRINT_CHANCES_ON_READY: bool = true

var prompt: InteractPrompt = null
var pemain_di_area: bool = false
var _badan_pemain: Node2D = null
var sudah_terpicu: bool = false

var _durasi_pecah: float = 0.0
var _visual: Node2D
var _kristal: AnimatedSprite2D
var _dialog_layer: CanvasLayer = null
var _dialog_label: Label = null
var _dialog_token: int = 0


## Bobot peluang tiap event (pakai angka persentase/bobot sesungguhnya).
func _ambil_daftar_event() -> Array[Dictionary]:
	return [
		{
			"id": "kick",
			"label": "JUMPSCARE!",
			"chance": 10.0,
		},
		{
			"id": "back_to_map",
			"label": "Returned to the world map.",
			"chance": 25.0,
		},
		{
			"id": "battle",
			"label": "AMBUSH! Turns into a battle!",
			"chance": 25.0,
		},
		{
			"id": "item",
			"label": "The crystal drops items!",
			"chance": 25.0,
		},
	]


func _ready() -> void:
	for nama in ["ColorRect", "InteractPrompt"]:
		var lama := get_node_or_null(nama) as CanvasItem
		if lama != null:
			lama.visible = false

	_buat_visual()
	_siapkan_dialog_event()

	for d in DURASI_PECAH:
		_durasi_pecah += d

	prompt = InteractPrompt.new()
	prompt.target = self
	add_child(prompt)

	body_entered.connect(_saat_badan_masuk)
	body_exited.connect(_saat_badan_keluar)

	if PRINT_CHANCES_ON_READY:
		_cetak_semua_peluang()


func _cetak_semua_peluang() -> void:
	var daftar := _ambil_daftar_event()
	var total: float = 0.0
	for ev in daftar:
		total += maxf(float(ev.get("chance", 0.0)), 0.0)

	print("[ChanceCrystal] Force ID: '%s' | Total weight: %.1f" % [DEBUG_FORCE_EVENT_ID, total])
	for ev in daftar:
		var bobot: float = maxf(float(ev.get("chance", 0.0)), 0.0)
		var persen: float = (bobot / total * 100.0) if total > 0.0 else (100.0 / maxf(float(daftar.size()), 1.0))
		print("  - %s: weight %.1f (%.1f%%) | %s" % [
			str(ev.get("id", "")),
			bobot,
			persen,
			str(ev.get("label", "")),
		])


func _ambil_pemain() -> Node2D:
	if is_instance_valid(_badan_pemain):
		return _badan_pemain
	var di_group := get_tree().get_first_node_in_group("player")
	if di_group is Node2D:
		_badan_pemain = di_group
		return _badan_pemain
	if get_parent() != null:
		var pemain_parent := get_parent().find_child("*player*", true, false)
		if pemain_parent is Node2D:
			_badan_pemain = pemain_parent
			return _badan_pemain
	return null


func _set_gerakan_pemain(bisa_jalan: bool) -> void:
	var pemain := _ambil_pemain()
	if pemain == null:
		return
	if "boleh_bergerak" in pemain:
		pemain.set("boleh_bergerak", bisa_jalan)
	if "can_move" in pemain:
		pemain.set("can_move", bisa_jalan)


func _siapkan_dialog_event() -> void:
	_dialog_layer = CanvasLayer.new()
	_dialog_layer.name = "ChanceDialogLayer"
	_dialog_layer.layer = 25
	_dialog_layer.visible = false
	add_child(_dialog_layer)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_left = -220.0
	panel.offset_right = 220.0
	panel.offset_top = -110.0
	panel.offset_bottom = -48.0

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#261f1b")
	sb.border_color = Color("#c4b392")
	sb.set_border_width_all(2)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", sb)

	_dialog_label = Label.new()
	_dialog_label.add_theme_font_override("font", PIXEL_FONT)
	_dialog_label.add_theme_font_size_override("font_size", 16)
	_dialog_label.add_theme_color_override("font_color", Color("#f2e6cf"))
	_dialog_label.add_theme_color_override("font_shadow_color", Color("#0f0d0c"))
	_dialog_label.add_theme_constant_override("shadow_offset_x", 2)
	_dialog_label.add_theme_constant_override("shadow_offset_y", 2)
	_dialog_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dialog_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(_dialog_label)

	_dialog_layer.add_child(panel)


func _tampilkan_dialog_sementara(teks: String, durasi: float = DIALOG_DURATION) -> void:
	if _dialog_layer == null or _dialog_label == null:
		return
	_dialog_token += 1
	var token_aktif: int = _dialog_token
	_dialog_label.text = teks
	_dialog_layer.visible = true

	await get_tree().create_timer(durasi, false).timeout
	if is_inside_tree() and _dialog_token == token_aktif and _dialog_layer != null:
		_dialog_layer.visible = false


func _sembunyikan_dialog() -> void:
	_dialog_token += 1
	if _dialog_layer != null:
		_dialog_layer.visible = false


func _saat_badan_masuk(badan: Node2D) -> void:
	if sudah_terpicu:
		return
	if badan.is_in_group("player"):
		pemain_di_area = true
		_badan_pemain = badan
		if prompt != null:
			prompt.tampilkan("Interact")


func _saat_badan_keluar(badan: Node2D) -> void:
	if badan == _badan_pemain:
		pemain_di_area = false
		_badan_pemain = null
		if prompt != null:
			prompt.sembunyikan()


func _unhandled_input(event: InputEvent) -> void:
	if not sudah_terpicu and pemain_di_area and event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		picu_lucky_block()


func picu_lucky_block() -> void:
	if sudah_terpicu:
		return
	sudah_terpicu = true
	pemain_di_area = false
	if prompt != null:
		prompt.sembunyikan()
	set_deferred("monitoring", false)
	_set_gerakan_pemain(false)

	_tampilkan_dialog_sementara("Something Happenss...", DIALOG_DURATION)

	_kristal.play("pecah")
	Sfx.mainkan("kristal_retak")

	var terpilih: Dictionary = _pilih_event_acak()
	var id_terpilih: String = str(terpilih.get("id", FALLBACK_EVENT_ID))
	print("[ChanceCrystal] Result '%s': %s" % [id_terpilih, str(terpilih.get("label", ""))])

	await get_tree().create_timer(_durasi_pecah, false).timeout
	if not is_inside_tree():
		return

	_jalankan_event(id_terpilih)


## Memilih event berdasarkan "chance" (atau paksa lewat DEBUG_FORCE_EVENT_ID saat debug).
func _pilih_event_acak() -> Dictionary:
	var daftar_event: Array[Dictionary] = _ambil_daftar_event()
	if daftar_event.is_empty():
		return {"id": FALLBACK_EVENT_ID, "label": "Nothing special happens.", "chance": 0.0}

	if DEBUG_FORCE_EVENT_ID != "":
		for ev in daftar_event:
			if str(ev.get("id", "")) == DEBUG_FORCE_EVENT_ID:
				return ev

	var total_bobot: float = 0.0
	for ev in daftar_event:
		total_bobot += maxf(float(ev.get("chance", 0.0)), 0.0)

	if total_bobot <= 0.0:
		return daftar_event.pick_random()

	var roll: float = randf() * total_bobot
	var kumulatif: float = 0.0
	for ev in daftar_event:
		var bobot: float = maxf(float(ev.get("chance", 0.0)), 0.0)
		if bobot <= 0.0:
			continue
		kumulatif += bobot
		if roll <= kumulatif:
			return ev

	return daftar_event[daftar_event.size() - 1]


func _jalankan_event(id_event: String) -> void:
	_kristal.visible = false
	Sfx.mainkan("kristal_pecah")

	match id_event:
		"kick":
			_tampilkan_jumpscare_lalu_ke_peta()

		"back_to_map":
			_set_gerakan_pemain(true)
			_sembunyikan_dialog()
			GameState.selesai_kejadian()

		"battle":
			_sembunyikan_dialog()
			var id_pertarungan: String = GameState.id_lawan_aktif
			if id_pertarungan == "":
				id_pertarungan = "node_%d" % GameState.node_saat_ini
			var pemain := _ambil_pemain()
			var pos_kembali: Vector2 = pemain.global_position if pemain != null else Vector2.ZERO
			GameState.mulai_pertarungan(id_pertarungan, "Lucky Block Ambush", pos_kembali)

		"item":
			_jatuhkan_item()

		_:
			_set_gerakan_pemain(true)
			_sembunyikan_dialog()
			GameState.selesai_kejadian()


func _muat_audio_ogg(path_ogg: String) -> AudioStream:
	if path_ogg == "":
		return null
	if ResourceLoader.exists(path_ogg):
		var res := load(path_ogg)
		if res is AudioStream:
			return res
	var global_path := ProjectSettings.globalize_path(path_ogg)
	if FileAccess.file_exists(global_path):
		return AudioStreamOggVorbis.load_from_file(global_path)
	return null


func _tampilkan_jumpscare_lalu_ke_peta() -> void:
	_sembunyikan_dialog()
	var layer := CanvasLayer.new()
	layer.layer = 100
	get_tree().root.add_child(layer)

	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)

	if ResourceLoader.exists(JUMPSCARE_JPG_PATH):
		var tex: Texture2D = load(JUMPSCARE_JPG_PATH)
		if tex != null:
			var img_rect := TextureRect.new()
			img_rect.texture = tex
			img_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			img_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			img_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
			layer.add_child(img_rect)
	else:
		push_warning("[ChanceCrystal] Jumpscare image not found: " + JUMPSCARE_JPG_PATH)

	var audio_stream := _muat_audio_ogg(JUMPSCARE_OGG_PATH)
	var player_sfx: AudioStreamPlayer = null
	if audio_stream != null:
		player_sfx = AudioStreamPlayer.new()
		player_sfx.stream = audio_stream
		layer.add_child(player_sfx)
		player_sfx.play()
	else:
		push_warning("[ChanceCrystal] Jumpscare OGG sound not found: " + JUMPSCARE_OGG_PATH)

	await get_tree().create_timer(JUMPSCARE_DURATION, true).timeout
	if is_instance_valid(player_sfx):
		player_sfx.stop()
	if is_instance_valid(layer):
		layer.queue_free()
	if is_inside_tree():
		_set_gerakan_pemain(true)
		GameState.selesai_kejadian()


func _is_common_item(item: ItemData) -> bool:
	if item == null:
		return true
	var rarity: Variant = item.get("rarity")
	if rarity == null:
		return false
	if rarity is String:
		return rarity.to_lower() in ["common", "biasa"]
	return rarity in EXCLUDED_RARITIES


func _is_legendary_item(item: ItemData) -> bool:
	if item == null:
		return false
	var rarity: Variant = item.get("rarity")
	if rarity == null:
		return false
	if rarity is String:
		return rarity.to_lower() in ["legendary", "legendaris"]
	return rarity in LEGENDARY_RARITIES


func _ambil_kandidat_item() -> Dictionary:
	var non_legendary: Array[ItemData] = []
	var legendary: Array[ItemData] = []

	for f in DirAccess.get_files_at(DIR_ITEM):
		f = f.trim_suffix(".remap")
		if not f.ends_with(".tres"):
			continue
		var r := load(DIR_ITEM + f)
		if r is ItemData and r.id != GameState.ID_KALUNG:
			if _is_common_item(r):
				continue
			if _is_legendary_item(r):
				legendary.append(r)
			else:
				non_legendary.append(r)

	return {
		"non_legendary": non_legendary,
		"legendary": legendary,
	}


func _pilih_item(kandidat: Dictionary, allow_malik: bool = true) -> ItemData:
	if allow_malik:
		var kalung: ItemData = GameState.undi_kalung_malik()
		if kalung != null and not _is_common_item(kalung):
			return kalung

	var legendary: Array = kandidat.get("legendary", [])
	var non_legendary: Array = kandidat.get("non_legendary", [])

	if not legendary.is_empty() and randf() < LEGENDARY_DROP_CHANCE:
		return legendary.pick_random()

	if not non_legendary.is_empty():
		return non_legendary.pick_random()

	if not legendary.is_empty():
		return legendary.pick_random()

	return null


func _jatuhkan_item() -> void:
	_set_gerakan_pemain(true)

	var kandidat := _ambil_kandidat_item()
	var items_terpilih: Array[ItemData] = []
	var malik_used: bool = false

	for i in DROP_COUNT:
		var picked := _pilih_item(kandidat, not malik_used)
		if picked != null:
			if picked.id == GameState.ID_KALUNG:
				malik_used = true
			items_terpilih.append(picked)

	if items_terpilih.is_empty():
		await get_tree().create_timer(0.8, false).timeout
		if is_inside_tree():
			_set_gerakan_pemain(true)
			GameState.selesai_kejadian()
		return

	var spawned_items: Array[WorldItem] = []
	for i in items_terpilih.size():
		if not is_inside_tree():
			return
		var item_dunia: WorldItem = SCENE_WORLD_ITEM.instantiate()
		item_dunia.item_data = items_terpilih[i]
		get_parent().add_child(item_dunia)
		spawned_items.append(item_dunia)

		var spread_x := lerpf(-75.0, 75.0, float(i) / maxf(float(items_terpilih.size() - 1), 1.0)) + randf_range(-10.0, 10.0)
		var offset_y := randf_range(38.0, 68.0)
		var tujuan := global_position + Vector2(spread_x, offset_y)
		var arc_height := randf_range(44.0, 62.0)
		item_dunia.luncurkan_dari_peti(global_position + Vector2(0, -60), tujuan, arc_height, 0.45)

		if i < items_terpilih.size() - 1:
			await get_tree().create_timer(0.08, false).timeout

	var waktu_tunggu: float = 0.0
	while is_inside_tree() and waktu_tunggu < ITEM_PICKUP_FALLBACK_DELAY:
		_set_gerakan_pemain(true)
		var ada_sisa_di_dunia := false
		for w in spawned_items:
			if is_instance_valid(w):
				ada_sisa_di_dunia = true
				break
		if not ada_sisa_di_dunia:
			break

		var dt: float = get_process_delta_time()
		await get_tree().process_frame
		waktu_tunggu += dt

	if is_inside_tree():
		await get_tree().create_timer(0.6, false).timeout
	_set_gerakan_pemain(true)
	if is_inside_tree():
		GameState.selesai_kejadian()


func _buat_visual() -> void:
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
	var badan := StaticBody2D.new()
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
	_kristal.position = Vector2(0, -30) * SKALA
	_kristal.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_visual.add_child(_kristal)
	_kristal.play("idle")
