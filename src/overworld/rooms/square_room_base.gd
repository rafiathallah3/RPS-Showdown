class_name SquareRoomBase
extends Node2D
## Base scene untuk ruangan eksplorasi berbentuk kotak (480x480).
## Mengatur kamera auto-fit, deteksi interactable terdekat, modal lore, dan toast HUD.

@export var room_id: String = "square_room"
@export var room_title: String = "Square Room"
@export var floor_color: Color = Color(0.18, 0.2, 0.24, 1.0)
@export var wall_color: Color = Color(0.1, 0.11, 0.14, 1.0)
@export var accent_color: Color = Color(0.79, 0.48, 0.17, 1.0)
@export var is_dark_room: bool = false
@export var ambient_darkness: Color = Color(0.14, 0.13, 0.16, 1.0)
@export var player_light_energy: float = 1.18
@export var player_light_scale: float = 1.85
@export var randomize_chest_positions: bool = true

var _target_aktif: Interactable = null
var _lore_terbuka: bool = false
var _inventory_terbuka: bool = false
var _inventory_ui: InventoryUI = null
var _tombol_tas: BagPouchButton = null
var _tween_toast: Tween = null
var _lampu_pemain: PointLight2D = null
var _waktu_flicker: float = 0.0

const SCENE_WORLD_ITEM: PackedScene = preload("res://src/overworld/interactables/world_item.tscn")
const UKURAN_RUANG: float = 480.0
## Seni pixel per ruangan (aspeirte/ruang_pixel): assets/sprites/rooms/<room_id>/dekor.png & dinding.png.
## 1 piksel seni = 2 unit dunia. Kalau gambar ada, ColorRect placeholder di Decor / WallVisuals disembunyikan.
const FOLDER_SENI_RUANG: String = "res://assets/sprites/rooms/"
const SKALA_SENI_RUANG: float = 2.0
## Perabot padat (meja, rak, mesin, dll.) per ruangan, dalam unit dunia: [x, y, lebar, tinggi].
const PERABOT_PADAT: Dictionary = {
	"abandoned_shop": [[90, 62, 300, 38], [34, 110, 34, 72], [410, 210, 36, 94]],
	"chance_room": [[380, 32, 52, 60]],
	"rooftop_courtyard": [[356, 42, 78, 44], [44, 44, 50, 46]],
	"back_alley": [[380, 376, 66, 54]],
}
const MARGIN_ATAS_HUD: float = 44.0

@onready var _pemain: CharacterBody2D = $Player
@onready var _sensor: Area2D = $Player/InteractionSensor
@onready var _kamera: Camera2D = $RoomCamera
@onready var _lantai_rect: ColorRect = $Floor
@onready var _visual_dinding: Node2D = $WallVisuals
@onready var _label_judul: Label = $HUD/TopBar/TitleLabel
@onready var _hint_kontrol: Label = $HUD/TopBar/ControlsHint
@onready var _panel_toast: PanelContainer = $HUD/ToastPanel
@onready var _label_toast: Label = $HUD/ToastPanel/ToastLabel
@onready var _overlay_lore: Control = $HUD/LoreOverlay
@onready var _label_judul_lore: Label = $HUD/LoreOverlay/Panel/VBox/LoreTitle
@onready var _label_isi_lore: Label = $HUD/LoreOverlay/Panel/VBox/LoreBody


func _ready() -> void:
	_terapkan_warna_tema()
	_pasang_seni_ruang()
	_label_judul.text = room_title.to_upper()
	if _hint_kontrol != null:
		_hint_kontrol.text = tr("WASD: MOVE   //   E / SPACE: INTERACT   //   TAB / I: BAG")
	_siapkan_tombol_tas()
	_siapkan_inventory_ui()
	_siapkan_pencahayaan()
	set_process(is_dark_room)
	_panel_toast.modulate.a = 0.0
	_overlay_lore.visible = false
	_sesuaikan_kamera_ke_ruang()
	get_viewport().size_changed.connect(_sesuaikan_kamera_ke_ruang)
	if randomize_chest_positions:
		_acak_posisi_semua_peti()
	if GameState.sedang_eksplorasi_pasca_duel and not GameState.bos_ruang_sudah_kalah:
		tampilkan_toast(tr("VICTORY! EXPLORE AND REACH THE EXIT."))


func _exit_tree() -> void:
	var vp := get_viewport()
	if vp != null and vp.size_changed.is_connected(_sesuaikan_kamera_ke_ruang):
		vp.size_changed.disconnect(_sesuaikan_kamera_ke_ruang)


func boleh_buka_inventory() -> bool:
	return not _lore_terbuka


## Area terlarang untuk penempatan peti acak (bisa di-override subclass seperti RoomBoss).
func ambil_area_terlarang_peti() -> Array[Rect2]:
	var daftar: Array[Rect2] = []
	if PERABOT_PADAT.has(room_id):
		for r in PERABOT_PADAT[room_id]:
			daftar.append(Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3])))
	return daftar


## Menempatkan semua LootChest di ruangan ke posisi lantai aman secara acak tiap kali masuk ruangan.
func _acak_posisi_semua_peti() -> void:
	var wadah := get_node_or_null("Interactables")
	if wadah == null:
		return
	var daftar_peti: Array[Node2D] = []
	var titik_hindar: Array[Vector2] = []
	if _pemain != null:
		titik_hindar.append(_pemain.position)
	for anak in wadah.get_children():
		if anak is LootChest and bool(anak.randomize_position):
			daftar_peti.append(anak)
		elif anak is Node2D:
			titik_hindar.append(anak.position)
	if daftar_peti.is_empty():
		return

	var area_terlarang: Array[Rect2] = ambil_area_terlarang_peti()
	var posisi_terpakai: Array[Vector2] = []
	for peti in daftar_peti:
		var pos_baru: Vector2 = _cari_posisi_peti_aman(area_terlarang, titik_hindar, posisi_terpakai)
		peti.position = pos_baru.round()
		posisi_terpakai.append(peti.position)


func _cari_posisi_peti_aman(
	area_terlarang: Array[Rect2],
	titik_hindar: Array[Vector2],
	posisi_terpakai: Array[Vector2]
) -> Vector2:
	const MARGIN_DINDING: float = 64.0
	const BATAS_BAWAH: float = 388.0
	const PADDING_PERABOT: float = 24.0
	const JARAK_HINDAR_MIN: float = 68.0
	const JARAK_PETI_MIN: float = 72.0

	var kandidat_terbaik := Vector2(240.0, 240.0)
	var skor_terbaik: float = -1.0

	for _coba in range(80):
		var p := Vector2(
			randf_range(MARGIN_DINDING, UKURAN_RUANG - MARGIN_DINDING),
			randf_range(MARGIN_DINDING, BATAS_BAWAH)
		)
		var kena_perabot: bool = false
		for rect: Rect2 in area_terlarang:
			if rect.grow(PADDING_PERABOT).has_point(p):
				kena_perabot = true
				break
		if kena_perabot:
			continue

		var jarak_min: float = INF
		for t: Vector2 in titik_hindar:
			jarak_min = minf(jarak_min, p.distance_to(t))
		for t2: Vector2 in posisi_terpakai:
			jarak_min = minf(jarak_min, p.distance_to(t2))

		if jarak_min > skor_terbaik:
			skor_terbaik = jarak_min
			kandidat_terbaik = p

		var aman_semua: bool = true
		for t: Vector2 in titik_hindar:
			if p.distance_to(t) < JARAK_HINDAR_MIN:
				aman_semua = false
				break
		if aman_semua:
			for t2: Vector2 in posisi_terpakai:
				if p.distance_to(t2) < JARAK_PETI_MIN:
					aman_semua = false
					break
		if aman_semua:
			return p

	return kandidat_terbaik


func _sesuaikan_kamera_ke_ruang() -> void:
	if _kamera == null:
		return
	var ukuran_viewport := get_viewport_rect().size
	var lebar_tersedia := maxf(ukuran_viewport.x - 16.0, 64.0)
	var tinggi_tersedia := maxf(ukuran_viewport.y - MARGIN_ATAS_HUD - 12.0, 64.0)
	var zoom_pas := minf(lebar_tersedia / UKURAN_RUANG, tinggi_tersedia / UKURAN_RUANG)
	_kamera.zoom = Vector2(zoom_pas, zoom_pas)
	# Geser kamera sedikit ke atas supaya kotak ruangan pas di bawah top HUD bar
	var offset_hud_world := (MARGIN_ATAS_HUD * 0.5) / maxf(zoom_pas, 0.01)
	_kamera.position = Vector2(UKURAN_RUANG * 0.5, UKURAN_RUANG * 0.5 - offset_hud_world)


func _terapkan_warna_tema() -> void:
	if _lantai_rect != null:
		_lantai_rect.color = floor_color
		if _lantai_rect.material is ShaderMaterial:
			var mat := (_lantai_rect.material as ShaderMaterial).duplicate() as ShaderMaterial
			mat.set_shader_parameter("base_color", floor_color)
			_lantai_rect.material = mat
			_pasang_atau_bake_lantai(mat)
	if _visual_dinding != null:
		for nama in ["NorthWall", "SouthWall", "WestWall", "EastWall"]:
			var dinding := _visual_dinding.get_node_or_null(nama)
			if dinding is ColorRect:
				dinding.color = wall_color
		var trim := _visual_dinding.get_node_or_null("InnerTrim")
		if trim != null:
			var warna_trim := wall_color.lightened(0.16)
			for anak in trim.get_children():
				if anak is ColorRect:
					anak.color = warna_trim
	var strip_aksen := get_node_or_null("HUD/TopBar/AccentStripe")
	if strip_aksen is ColorRect:
		strip_aksen.color = accent_color


func _pasang_atau_bake_lantai(mat: ShaderMaterial) -> void:
	var kunci := "%s|%.2f|%.3f|%.3f" % [
		floor_color.to_html(true),
		float(mat.get_shader_parameter("tile_count")),
		float(mat.get_shader_parameter("grime_strength")),
		float(mat.get_shader_parameter("crack_strength")),
	]
	var tex_cache := OverworldUtil.ambil_lantai_baked(kunci)
	if tex_cache != null:
		_terapkan_tekstur_lantai_baked(tex_cache)
		return
	_bake_lantai_async.call_deferred(kunci, mat)


func _bake_lantai_async(kunci: String, mat: ShaderMaterial) -> void:
	if not is_inside_tree() or not is_instance_valid(_lantai_rect):
		return
	var vp := SubViewport.new()
	vp.size = Vector2i(240, 240)
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var rect := ColorRect.new()
	rect.size = Vector2(240, 240)
	rect.color = floor_color
	rect.material = mat
	vp.add_child(rect)
	add_child(vp)
	await RenderingServer.frame_post_draw
	if not is_inside_tree():
		vp.queue_free()
		return
	var img := vp.get_texture().get_image()
	vp.queue_free()
	if img != null and not img.is_empty():
		var tex := ImageTexture.create_from_image(img)
		OverworldUtil.simpan_lantai_baked(kunci, tex)
		_terapkan_tekstur_lantai_baked(tex)


func _terapkan_tekstur_lantai_baked(tex: ImageTexture) -> void:
	if not is_instance_valid(_lantai_rect):
		return
	var sprite_lantai := get_node_or_null("BakedFloor") as Sprite2D
	if sprite_lantai == null:
		sprite_lantai = Sprite2D.new()
		sprite_lantai.name = "BakedFloor"
		sprite_lantai.centered = false
		sprite_lantai.scale = Vector2(UKURAN_RUANG / float(tex.get_width()), UKURAN_RUANG / float(tex.get_height()))
		sprite_lantai.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(sprite_lantai)
		move_child(sprite_lantai, _lantai_rect.get_index())
	sprite_lantai.texture = tex
	_lantai_rect.material = null
	_lantai_rect.visible = false


func _pasang_seni_ruang() -> void:
	var folder := FOLDER_SENI_RUANG + room_id + "/"
	var dekor := get_node_or_null("Decor")
	if dekor != null and ResourceLoader.exists(folder + "dekor.png"):
		for anak in dekor.get_children():
			if anak is ColorRect:
				anak.visible = false
		var gambar_dekor := _buat_sprite_seni(folder + "dekor.png", "SeniDekor")
		dekor.add_child(gambar_dekor)
		dekor.move_child(gambar_dekor, 0)
	if _visual_dinding != null and ResourceLoader.exists(folder + "dinding.png"):
		for anak in _visual_dinding.get_children():
			if anak is CanvasItem:
				anak.visible = false
		_visual_dinding.add_child(_buat_sprite_seni(folder + "dinding.png", "SeniDinding"))
	if PERABOT_PADAT.has(room_id):
		var badan := StaticBody2D.new()
		badan.name = "PerabotPadat"
		for r in PERABOT_PADAT[room_id]:
			var bentuk := CollisionShape2D.new()
			var kotak := RectangleShape2D.new()
			kotak.size = Vector2(r[2], r[3])
			bentuk.shape = kotak
			bentuk.position = Vector2(r[0] + r[2] * 0.5, r[1] + r[3] * 0.5)
			badan.add_child(bentuk)
		add_child(badan)


func _buat_sprite_seni(path: String, nama: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.name = nama
	s.texture = load(path)
	s.centered = false
	s.scale = Vector2(SKALA_SENI_RUANG, SKALA_SENI_RUANG)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return s


func _process(delta: float) -> void:
	if _lampu_pemain != null and is_instance_valid(_lampu_pemain):
		_waktu_flicker += delta
		var flicker := sin(_waktu_flicker * 7.3) * 0.045 + sin(_waktu_flicker * 13.7) * 0.025
		_lampu_pemain.energy = player_light_energy + flicker
		_lampu_pemain.texture_scale = player_light_scale + flicker * 0.35


func _physics_process(_delta: float) -> void:
	if _lore_terbuka or _inventory_terbuka:
		_atur_target_aktif(null)
		return
	_cari_interactable_terdekat()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return

	var tombol := event as InputEventKey
	if _lore_terbuka:
		if tombol.keycode in [KEY_E, KEY_SPACE, KEY_ESCAPE]:
			tutup_modal_lore()
			get_viewport().set_input_as_handled()
		return

	if _inventory_terbuka:
		if tombol.keycode in [KEY_TAB, KEY_I, KEY_ESCAPE]:
			tutup_modal_inventory()
			get_viewport().set_input_as_handled()
		return

	if tombol.keycode in [KEY_TAB, KEY_I]:
		if boleh_buka_inventory():
			buka_modal_inventory()
			get_viewport().set_input_as_handled()
		return

	if tombol.keycode in [KEY_E, KEY_SPACE]:
		if _target_aktif != null and is_instance_valid(_target_aktif) and _target_aktif.is_interactable:
			_target_aktif.interact(_pemain, self)
			get_viewport().set_input_as_handled()


func _cari_interactable_terdekat() -> void:
	var daftar_area := _sensor.get_overlapping_areas()
	var terdekat: Interactable = null
	var jarak_terdekat := INF

	for area in daftar_area:
		if area is Interactable and area.is_interactable:
			var jarak := _pemain.global_position.distance_squared_to(area.global_position)
			if jarak < jarak_terdekat:
				jarak_terdekat = jarak
				terdekat = area

	_atur_target_aktif(terdekat)


func _atur_target_aktif(target: Interactable) -> void:
	if _target_aktif == target:
		return
	if _target_aktif != null and is_instance_valid(_target_aktif):
		_target_aktif.set_highlighted(false)
	_target_aktif = target
	if _target_aktif != null and is_instance_valid(_target_aktif):
		_target_aktif.set_highlighted(true)


func buka_modal_lore(judul: String, isi: String) -> void:
	_lore_terbuka = true
	_pemain.boleh_bergerak = false
	_label_judul_lore.text = judul.to_upper()
	_label_isi_lore.text = isi
	_overlay_lore.visible = true


func tutup_modal_lore() -> void:
	_lore_terbuka = false
	_overlay_lore.visible = false
	_pemain.boleh_bergerak = true


func tampilkan_toast(pesan: String) -> void:
	_label_toast.text = pesan
	_panel_toast.modulate.a = 1.0
	if _tween_toast != null and _tween_toast.is_running():
		_tween_toast.kill()
	_tween_toast = create_tween()
	_tween_toast.tween_interval(1.8)
	_tween_toast.tween_property(_panel_toast, "modulate:a", 0.0, 0.45)


func _siapkan_tombol_tas() -> void:
	_tombol_tas = BagPouchButton.new()
	_tombol_tas.name = "BagPouchButton"
	_tombol_tas.skala_piksel = 2
	_tombol_tas.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_tombol_tas.offset_left = -134.0
	_tombol_tas.offset_top = 48.0
	_tombol_tas.offset_right = -14.0
	_tombol_tas.offset_bottom = 116.0
	_tombol_tas.pressed.connect(_saat_tombol_tas_ditekan)
	$HUD.add_child(_tombol_tas)


func _saat_tombol_tas_ditekan() -> void:
	if not boleh_buka_inventory():
		return
	if _inventory_terbuka:
		tutup_modal_inventory()
	else:
		buka_modal_inventory()


func _siapkan_inventory_ui() -> void:
	_inventory_ui = InventoryUI.new()
	_inventory_ui.name = "InventoryOverlay"
	$HUD.add_child(_inventory_ui)
	_inventory_ui.closed.connect(_saat_inventory_tutup)
	_inventory_ui.item_dropped.connect(_jatuhkan_item_ke_lantai)
	_inventory_ui.status_message.connect(tampilkan_toast)


func _siapkan_pencahayaan() -> void:
	if not is_dark_room:
		return
	var gelap := CanvasModulate.new()
	gelap.name = "RoomDarkness"
	gelap.color = ambient_darkness
	add_child(gelap)

	if _pemain != null:
		_lampu_pemain = PointLight2D.new()
		_lampu_pemain.name = "PlayerLantern"
		_lampu_pemain.texture = OverworldUtil.buat_tekstur_cahaya_radial(192)
		_lampu_pemain.color = Color(1.0, 0.84, 0.56, 1.0)
		_lampu_pemain.energy = player_light_energy
		_lampu_pemain.texture_scale = player_light_scale
		_lampu_pemain.blend_mode = Light2D.BLEND_MODE_ADD
		_pemain.add_child(_lampu_pemain)


static func buat_tekstur_cahaya_radial(ukuran: int = 160) -> GradientTexture2D:
	return OverworldUtil.buat_tekstur_cahaya_radial(ukuran)


func buka_modal_inventory() -> void:
	if _inventory_terbuka or not boleh_buka_inventory() or _inventory_ui == null:
		return
	_inventory_terbuka = true
	_pemain.boleh_bergerak = false
	_inventory_ui.open_inventory()


func tutup_modal_inventory() -> void:
	if not _inventory_terbuka or _inventory_ui == null:
		return
	_inventory_ui.close_inventory()


func _saat_inventory_tutup() -> void:
	_inventory_terbuka = false
	if boleh_buka_inventory():
		_pemain.boleh_bergerak = true


func _jatuhkan_item_ke_lantai(item: ItemData) -> void:
	if item == null:
		return
	var wadah := get_node_or_null("Interactables")
	if wadah == null:
		wadah = self
	var sudut := randf_range(0.0, TAU)
	var offset := Vector2.from_angle(sudut) * randf_range(28.0, 44.0)
	var posisi_target := OverworldUtil.batasi_dalam_ruang(_pemain.global_position + offset)
	var item_dunia: WorldItem = SCENE_WORLD_ITEM.instantiate()
	item_dunia.item_data = item
	item_dunia.persistence_key = ""
	wadah.add_child(item_dunia)
	item_dunia.luncurkan_dari_peti(_pemain.global_position + Vector2(0, -6), posisi_target, 26.0, 0.28)
	tampilkan_toast(tr("Dropped %s") % item.display_name)
