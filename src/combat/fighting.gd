extends Control
## Controller scene duel RPS (src/combat/fighting.tscn).
## Aturan & state machine ada di CombatRules; katalog item di CombatItemCatalog.

@export var max_hp: int = 5
@export var round_time: int = 5
@export var result_display_time: float = 2.0
@export var hourglass_bonus_time: int = 3
@export var item_anim_fps: float = 8.0

const IKON_BATU: Texture2D = preload("res://assets/ui/combat/icon_rock.png")
const IKON_KERTAS: Texture2D = preload("res://assets/ui/combat/icon_paper.png")
const IKON_GUNTING: Texture2D = preload("res://assets/ui/combat/icon_scissors.png")
const IKON_TIDAK_DIKETAHUI: Texture2D = preload("res://assets/ui/combat/icon_unknown.png")

const SET_LENGAN: Dictionary = {
	"iman": {
		CombatRules.Pilihan.BATU: preload("res://assets/sprites/Iman_Rock.png"),
		CombatRules.Pilihan.KERTAS: preload("res://assets/sprites/Iman_Paper.png"),
		CombatRules.Pilihan.GUNTING: preload("res://assets/sprites/Iman_Scissor.png"),
	},
	"valentine": {
		CombatRules.Pilihan.BATU: preload("res://assets/sprites/Valentine_Rock.png"),
		CombatRules.Pilihan.KERTAS: preload("res://assets/sprites/Valentine_Paper.png"),
		CombatRules.Pilihan.GUNTING: preload("res://assets/sprites/Valentine_Scissor.png"),
	},
	"cataclysm": {
		CombatRules.Pilihan.BATU: preload("res://assets/sprites/Cataclysm_Rock.png"),
		CombatRules.Pilihan.KERTAS: preload("res://assets/sprites/Cataclysm_Paper.png"),
		CombatRules.Pilihan.GUNTING: preload("res://assets/sprites/Cataclysm_Scissors.png"),
	},
}

const ItemUseFx := preload("res://src/combat/item_use_fx.gd")
const SHADER_SLOT_DISSOLVE: Shader = preload("res://shaders/slot_dissolve.gdshader")
const PIXEL_FONT: FontFile = preload("res://assets/ui/main_menu/pixel_font_x3.fnt")

# Palet warna wasteland
const WARNA_BG_SLOT := Color(0.13, 0.11, 0.135, 1.0)
const WARNA_BG_SLOT_HOVER := Color(0.20, 0.16, 0.18, 1.0)
const WARNA_BG_SLOT_AKTIF := Color(0.29, 0.12, 0.13, 1.0)
const WARNA_BG_SLOT_TERPAKAI := Color(0.07, 0.065, 0.075, 0.85)
const WARNA_TEPI_KARAT := Color(0.38, 0.25, 0.21, 1.0)
const WARNA_TEPI_TULANG := Color(0.84, 0.77, 0.61, 1.0)
const WARNA_TEPI_DARAH := Color(0.78, 0.16, 0.18, 1.0)
const WARNA_TEPI_AMBER := Color(0.86, 0.60, 0.16, 1.0)
const WARNA_TEPI_TERPAKAI := Color(0.22, 0.19, 0.22, 1.0)
const WARNA_HP_PEMAIN_ISI := Color(0.76, 0.15, 0.17, 1.0)
const WARNA_HP_LAWAN_ISI := Color(0.82, 0.56, 0.14, 1.0)
const WARNA_HP_KOSONG := Color(0.14, 0.12, 0.14, 1.0)
const WARNA_TEKS_TULANG := Color(0.91, 0.85, 0.71, 1.0)
const WARNA_TEKS_REDUP := Color(0.55, 0.50, 0.46, 1.0)
const WARNA_TEKS_DARAH := Color(0.92, 0.22, 0.22, 1.0)
const WARNA_TEKS_AMBER := Color(0.95, 0.72, 0.24, 1.0)
const WARNA_TEKS_HEAL := Color(0.45, 0.84, 0.48, 1.0)
const WARNA_LENGAN_LAWAN := Color(0.48, 0.36, 0.40, 1.0)

@onready var latar_arena: ColorRect = $ArenaBackground
@onready var layout_utama: Control = $MainLayout
@onready var label_nama_pemain: Label = $MainLayout/TopBar/TopMargin/TopHBox/PlayerPanel/PlayerHeader/PlayerNameLabel
@onready var nilai_hp_pemain: Label = $MainLayout/TopBar/TopMargin/TopHBox/PlayerPanel/PlayerHeader/PlayerHPValue
@onready var bar_hp_pemain: HBoxContainer = $MainLayout/TopBar/TopMargin/TopHBox/PlayerPanel/PlayerHPBar
@onready var label_nama_lawan: Label = $MainLayout/TopBar/TopMargin/TopHBox/EnemyPanel/EnemyHeader/EnemyNameLabel
@onready var nilai_hp_lawan: Label = $MainLayout/TopBar/TopMargin/TopHBox/EnemyPanel/EnemyHeader/EnemyHPValue
@onready var bar_hp_lawan: HBoxContainer = $MainLayout/TopBar/TopMargin/TopHBox/EnemyPanel/EnemyHPBar

@onready var panel_hitung_mundur: PanelContainer = $MainLayout/TopBar/TopMargin/TopHBox/CountdownPanel
@onready var label_ronde: Label = $MainLayout/TopBar/TopMargin/TopHBox/CountdownPanel/CountdownMargin/CountdownVBox/RoundLabel
@onready var label_hitung_mundur: Label = $MainLayout/TopBar/TopMargin/TopHBox/CountdownPanel/CountdownMargin/CountdownVBox/CountdownLabel

@onready var panggung_arena: Control = $MainLayout/ArenaStage
@onready var lengan_pemain: TextureRect = $MainLayout/ArenaStage/PlayerArm
@onready var outline_pemain: TextureRect = $MainLayout/ArenaStage/PlayerArm/PlayerOutline
@onready var lengan_lawan: TextureRect = $MainLayout/ArenaStage/EnemyArm
@onready var outline_lawan: TextureRect = $MainLayout/ArenaStage/EnemyArm/EnemyOutline
@onready var kartu_reveal_pemain: PanelContainer = $MainLayout/ArenaStage/CenterClash/RevealRow/PlayerRevealCard
@onready var ikon_reveal_pemain: TextureRect = $MainLayout/ArenaStage/CenterClash/RevealRow/PlayerRevealCard/CardMargin/CardVBox/Icon
@onready var label_reveal_pemain: Label = $MainLayout/ArenaStage/CenterClash/RevealRow/PlayerRevealCard/CardMargin/CardVBox/MoveLabel
@onready var kartu_reveal_lawan: PanelContainer = $MainLayout/ArenaStage/CenterClash/RevealRow/EnemyRevealCard
@onready var ikon_reveal_lawan: TextureRect = $MainLayout/ArenaStage/CenterClash/RevealRow/EnemyRevealCard/CardMargin/CardVBox/Icon
@onready var label_reveal_lawan: Label = $MainLayout/ArenaStage/CenterClash/RevealRow/EnemyRevealCard/CardMargin/CardVBox/MoveLabel
@onready var banner_hasil: Label = $MainLayout/ArenaStage/CenterClash/ResultBanner
@onready var label_status_item: Label = $MainLayout/ArenaStage/CenterClash/ItemStatusLabel
@onready var badge_intip: Label = $MainLayout/ArenaStage/CenterClash/PeekBadge

@onready var tombol_batu: Button = $MainLayout/BottomDock/DockMargin/DockHBox/MovesSection/MovesRow/RockButton
@onready var tombol_kertas: Button = $MainLayout/BottomDock/DockMargin/DockHBox/MovesSection/MovesRow/PaperButton
@onready var tombol_gunting: Button = $MainLayout/BottomDock/DockMargin/DockHBox/MovesSection/MovesRow/ScissorsButton
@onready var baris_inventory: HBoxContainer = $MainLayout/BottomDock/DockMargin/DockHBox/InventorySection/InventoryRow

@onready var overlay_selesai: ColorRect = $MatchOverOverlay
@onready var judul_selesai: Label = $MatchOverOverlay/CenterBox/MatchOverPanel/ModalMargin/ModalVBox/MatchOverTitle
@onready var subjudul_selesai: Label = $MatchOverOverlay/CenterBox/MatchOverPanel/ModalMargin/ModalVBox/MatchOverSub
@onready var tombol_aksi_utama: Button = $MatchOverOverlay/CenterBox/MatchOverPanel/ModalMargin/ModalVBox/PrimaryActionButton
@onready var tombol_aksi_sekunder: Button = $MatchOverOverlay/CenterBox/MatchOverPanel/ModalMargin/ModalVBox/SecondaryActionButton

@onready var timer_ronde: Timer = $RoundTimer
@onready var timer_reset: Timer = $ResetTimer

var aturan := CombatRules.new()
var slot_item: Array[Dictionary] = []
var item_beranimasi: Array[Dictionary] = []

var _waktu_berjalan: float = 0.0
var _intensitas_guncang: float = 0.0
var _peluruhan_guncang: float = 28.0
var _kilat_damage: float = 0.0
var _offset_lengan_pemain: Vector2 = Vector2.ZERO
var _offset_lengan_lawan: Vector2 = Vector2.ZERO
var _rotasi_lengan_pemain: float = 0.0
var _rotasi_lengan_lawan: float = 0.0
var _fase_ayun: float = 0.0
var _kecepatan_ayun: float = 4.5
var _amplitudo_ayun: float = 0.0
var _tween_lengan: Tween = null
var _tween_hit: Tween = null
var _generasi_match: int = 0
var _detik_terakhir: int = -1
var _posisi_dasar_lengan_pemain: Vector2 = Vector2.ZERO
var _posisi_dasar_lengan_lawan: Vector2 = Vector2.ZERO
var _lengan_siap: bool = false

var _tombol_pilihan: Array[Button] = []
var _segmen_hp_pemain: Array[Panel] = []
var _segmen_hp_lawan: Array[Panel] = []
var _set_lengan_pemain: Dictionary = SET_LENGAN["iman"]
var _set_lengan_lawan: Dictionary = SET_LENGAN["cataclysm"]

var _sb_hp_pemain_isi: StyleBoxFlat
var _sb_hp_lawan_isi: StyleBoxFlat
var _sb_hp_kosong: StyleBoxFlat
var _sb_pilihan_normal: StyleBoxFlat
var _sb_pilihan_dipilih: StyleBoxFlat


func _ready() -> void:
	_sb_hp_pemain_isi = _buat_gaya_kotak(WARNA_HP_PEMAIN_ISI, WARNA_TEPI_TULANG, 2, 1)
	_sb_hp_lawan_isi = _buat_gaya_kotak(WARNA_HP_LAWAN_ISI, WARNA_TEPI_TULANG, 2, 1)
	_sb_hp_kosong = _buat_gaya_kotak(WARNA_HP_KOSONG, WARNA_TEPI_TERPAKAI, 2, 1)
	_sb_pilihan_normal = _buat_gaya_kotak(WARNA_BG_SLOT, WARNA_TEPI_KARAT, 3, 2)
	_sb_pilihan_dipilih = _buat_gaya_kotak(WARNA_BG_SLOT_AKTIF, WARNA_TEPI_DARAH, 3, 2)

	_tombol_pilihan = [tombol_batu, tombol_kertas, tombol_gunting]
	tombol_batu.pressed.connect(_saat_pilihan_ditekan.bind(CombatRules.Pilihan.BATU))
	tombol_kertas.pressed.connect(_saat_pilihan_ditekan.bind(CombatRules.Pilihan.KERTAS))
	tombol_gunting.pressed.connect(_saat_pilihan_ditekan.bind(CombatRules.Pilihan.GUNTING))

	tombol_aksi_utama.pressed.connect(_saat_aksi_utama_ditekan)
	tombol_aksi_sekunder.pressed.connect(_saat_aksi_sekunder_ditekan)

	timer_ronde.one_shot = true
	timer_ronde.timeout.connect(_saat_timer_ronde_habis)
	timer_reset.one_shot = true
	timer_reset.timeout.connect(_saat_timer_reset_habis)

	_bangun_bar_hp()
	_atur_gaya_tombol_pilihan()

	get_viewport().size_changed.connect(_simpan_posisi_lengan)
	_simpan_posisi_lengan.call_deferred()

	mulai_pertandingan()


func _exit_tree() -> void:
	var vp := get_viewport()
	if vp != null and vp.size_changed.is_connected(_simpan_posisi_lengan):
		vp.size_changed.disconnect(_simpan_posisi_lengan)


func _simpan_posisi_lengan() -> void:
	if not is_instance_valid(lengan_pemain) or not is_instance_valid(lengan_lawan):
		return
	var ukuran_panggung: Vector2 = panggung_arena.size
	if ukuran_panggung.x <= 10.0 or ukuran_panggung.y <= 10.0:
		return
	var tinggi_lengan: float = clampf(ukuran_panggung.y * 0.58, 130.0, 210.0)
	var lebar_lengan: float = tinggi_lengan * 2.0
	lengan_pemain.size = Vector2(lebar_lengan, tinggi_lengan)
	lengan_lawan.size = Vector2(lebar_lengan, tinggi_lengan)
	lengan_pemain.pivot_offset = Vector2(0.0, tinggi_lengan * 0.55)
	lengan_lawan.pivot_offset = Vector2(lebar_lengan, tinggi_lengan * 0.55)
	var tengah_y: float = (ukuran_panggung.y - tinggi_lengan) * 0.62
	_posisi_dasar_lengan_pemain = Vector2(-lebar_lengan * 0.12, tengah_y)
	_posisi_dasar_lengan_lawan = Vector2(ukuran_panggung.x - lebar_lengan * 0.88, tengah_y)
	lengan_pemain.position = _posisi_dasar_lengan_pemain + _offset_lengan_pemain
	lengan_lawan.position = _posisi_dasar_lengan_lawan + _offset_lengan_lawan
	lengan_pemain.rotation_degrees = _rotasi_lengan_pemain
	lengan_lawan.rotation_degrees = _rotasi_lengan_lawan
	_lengan_siap = true


func _unhandled_input(event: InputEvent) -> void:
	if not aturan.bisa_terima_input():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1, KEY_KP_1:
				_saat_pilihan_ditekan(CombatRules.Pilihan.BATU)
				get_viewport().set_input_as_handled()
			KEY_2, KEY_KP_2:
				_saat_pilihan_ditekan(CombatRules.Pilihan.KERTAS)
				get_viewport().set_input_as_handled()
			KEY_3, KEY_KP_3:
				_saat_pilihan_ditekan(CombatRules.Pilihan.GUNTING)
				get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_waktu_berjalan += delta

	if aturan.fase == CombatRules.Fase.MEMILIH and not timer_ronde.is_stopped():
		var sisa: float = timer_ronde.time_left
		var detik_tampil: int = int(ceil(sisa))
		if detik_tampil != _detik_terakhir:
			_detik_terakhir = detik_tampil
			label_hitung_mundur.text = str(detik_tampil)
			if sisa > 2.0:
				label_hitung_mundur.add_theme_color_override("font_color", WARNA_TEKS_TULANG)
		if sisa <= 2.0:
			var denyut: float = 0.5 + 0.5 * sin(_waktu_berjalan * 22.0)
			label_hitung_mundur.add_theme_color_override("font_color", WARNA_TEKS_DARAH.lerp(WARNA_TEKS_TULANG, denyut * 0.35))

	_perbarui_animasi_item(delta)

	if _lengan_siap:
		var target_kecepatan: float = 2.4
		var target_amplitudo: float = 3.0
		if aturan.fase in [CombatRules.Fase.INTRO, CombatRules.Fase.MELEMPAR, CombatRules.Fase.RESET]:
			target_amplitudo = 0.0
		elif aturan.fase == CombatRules.Fase.MEMILIH and not timer_ronde.is_stopped():
			var total_waktu: float = maxf(float(round_time), 0.1)
			var progres: float = clampf(1.0 - (timer_ronde.time_left / total_waktu), 0.0, 1.0)
			var urgensi: float = pow(progres, 1.65)
			target_kecepatan = lerpf(4.5, 14.5, urgensi)
			target_amplitudo = lerpf(5.5, 10.5, urgensi)

		var campur: float = clampf(delta * 6.5, 0.0, 1.0)
		_kecepatan_ayun = lerpf(_kecepatan_ayun, target_kecepatan, campur)
		_amplitudo_ayun = lerpf(_amplitudo_ayun, target_amplitudo, clampf(delta * 8.0, 0.0, 1.0))
		_fase_ayun += delta * _kecepatan_ayun

		var ayun_y: float = sin(_fase_ayun) * _amplitudo_ayun
		var ayun_lawan_y: float = sin(_fase_ayun + 0.6) * _amplitudo_ayun
		lengan_pemain.position = _posisi_dasar_lengan_pemain + _offset_lengan_pemain + Vector2(0.0, ayun_y)
		lengan_lawan.position = _posisi_dasar_lengan_lawan + _offset_lengan_lawan + Vector2(0.0, ayun_lawan_y)
		lengan_pemain.rotation_degrees = _rotasi_lengan_pemain
		lengan_lawan.rotation_degrees = _rotasi_lengan_lawan

	if _intensitas_guncang > 0.1:
		layout_utama.position = Vector2(
			randf_range(-_intensitas_guncang, _intensitas_guncang),
			randf_range(-_intensitas_guncang, _intensitas_guncang)
		)
		_intensitas_guncang = maxf(0.0, _intensitas_guncang - _peluruhan_guncang * delta)
	elif layout_utama.position != Vector2.ZERO:
		layout_utama.position = Vector2.ZERO

	if _kilat_damage > 0.001:
		_kilat_damage = maxf(0.0, _kilat_damage - delta * 2.4)
		var mat := latar_arena.material as ShaderMaterial
		if mat != null:
			mat.set_shader_parameter("damage_flash", _kilat_damage)


func _buat_gaya_kotak(bg: Color, tepi: Color, tebal_tepi: int = 3, radius: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = tepi
	sb.set_border_width_all(tebal_tepi)
	sb.set_corner_radius_all(radius)
	return sb


func _bangun_bar_hp() -> void:
	for anak in bar_hp_pemain.get_children():
		anak.queue_free()
	for anak in bar_hp_lawan.get_children():
		anak.queue_free()
	_segmen_hp_pemain.clear()
	_segmen_hp_lawan.clear()

	for i in range(max_hp):
		var seg_p := Panel.new()
		seg_p.custom_minimum_size = Vector2(36, 18)
		seg_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar_hp_pemain.add_child(seg_p)
		_segmen_hp_pemain.append(seg_p)

		var seg_l := Panel.new()
		seg_l.custom_minimum_size = Vector2(36, 18)
		seg_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar_hp_lawan.add_child(seg_l)
		_segmen_hp_lawan.append(seg_l)


func _perbarui_ui_hp() -> void:
	label_nama_pemain.text = tr("YOU")
	nilai_hp_pemain.text = "%d / %d" % [aturan.hp_pemain, max_hp]
	var nama_lawan: String = GameState.nama_lawan_aktif.to_upper() if GameState.nama_lawan_aktif != "" else tr("ENEMY")
	label_nama_lawan.text = nama_lawan
	nilai_hp_lawan.text = "%d / %d" % [aturan.hp_lawan, max_hp]

	for i in range(_segmen_hp_pemain.size()):
		var terisi: bool = i < aturan.hp_pemain
		_segmen_hp_pemain[i].add_theme_stylebox_override("panel", _sb_hp_pemain_isi if terisi else _sb_hp_kosong)

	for i in range(_segmen_hp_lawan.size()):
		var terisi: bool = (_segmen_hp_lawan.size() - 1 - i) < aturan.hp_lawan
		_segmen_hp_lawan[i].add_theme_stylebox_override("panel", _sb_hp_lawan_isi if terisi else _sb_hp_kosong)


func _atur_gaya_tombol_pilihan() -> void:
	var hover_sb := _buat_gaya_kotak(WARNA_BG_SLOT_HOVER, WARNA_TEPI_TULANG, 3, 2)
	var pressed_sb := _buat_gaya_kotak(WARNA_BG_SLOT_AKTIF, WARNA_TEPI_DARAH, 3, 2)
	var disabled_sb := _buat_gaya_kotak(WARNA_BG_SLOT_TERPAKAI, WARNA_TEPI_TERPAKAI, 2, 2)

	for btn in _tombol_pilihan:
		btn.add_theme_stylebox_override("normal", _sb_pilihan_normal)
		btn.add_theme_stylebox_override("hover", hover_sb)
		btn.add_theme_stylebox_override("pressed", pressed_sb)
		btn.add_theme_stylebox_override("disabled", disabled_sb)
		btn.add_theme_stylebox_override("focus", hover_sb)
		btn.add_theme_color_override("font_color", WARNA_TEKS_TULANG)
		btn.add_theme_color_override("font_hover_color", Color.WHITE)
		btn.add_theme_color_override("font_disabled_color", WARNA_TEKS_REDUP)


func _sorot_pilihan_terpilih(terpilih: int) -> void:
	for i in range(_tombol_pilihan.size()):
		_tombol_pilihan[i].add_theme_stylebox_override("normal", _sb_pilihan_dipilih if i == terpilih else _sb_pilihan_normal)


func _bangun_slot_inventory() -> void:
	for anak in baris_inventory.get_children():
		anak.queue_free()
	slot_item.clear()
	item_beranimasi.clear()

	var daftar_def: Array[Dictionary] = CombatItemCatalog.ambil_definisi_item_duel(
		GameState.ambil_item_equip(),
		GameState.id_lawan_aktif == "",
		hourglass_bonus_time
	)
	var normal_sb := _buat_gaya_kotak(WARNA_BG_SLOT, WARNA_TEPI_KARAT, 2, 2)
	var hover_sb := _buat_gaya_kotak(WARNA_BG_SLOT_HOVER, WARNA_TEPI_AMBER, 2, 2)
	var pressed_sb := _buat_gaya_kotak(WARNA_BG_SLOT_AKTIF, WARNA_TEPI_DARAH, 2, 2)
	var disabled_sb := _buat_gaya_kotak(WARNA_BG_SLOT_TERPAKAI, WARNA_TEPI_TERPAKAI, 2, 2)

	baris_inventory.alignment = BoxContainer.ALIGNMENT_BEGIN
	baris_inventory.add_theme_constant_override("separation", 12)

	if daftar_def.is_empty():
		_cek_baris_item_kosong()
		return

	for idx in range(daftar_def.size()):
		var def: Dictionary = daftar_def[idx]
		var kotak_slot := VBoxContainer.new()
		kotak_slot.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		kotak_slot.custom_minimum_size = Vector2(80, 0)
		kotak_slot.alignment = BoxContainer.ALIGNMENT_CENTER
		kotak_slot.add_theme_constant_override("separation", 4)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(72, 72)
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		btn.icon = def["icon"]
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.expand_icon = true
		btn.tooltip_text = def["tooltip"]
		btn.add_theme_stylebox_override("normal", normal_sb)
		btn.add_theme_stylebox_override("hover", hover_sb)
		btn.add_theme_stylebox_override("pressed", pressed_sb)
		btn.add_theme_stylebox_override("disabled", disabled_sb)
		btn.add_theme_stylebox_override("focus", hover_sb)
		btn.pressed.connect(_saat_slot_item_ditekan.bind(idx))

		var lbl := Label.new()
		lbl.text = def["short"]
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_override("font", PIXEL_FONT)
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", WARNA_TEKS_TULANG)

		kotak_slot.add_child(btn)
		kotak_slot.add_child(lbl)
		baris_inventory.add_child(kotak_slot)

		if def["sheet"] != null and def["frames"] > 1:
			_pasang_animasi_item(btn, def["sheet"], def["frames"])

		slot_item.append({
			"def": def,
			"slot_box": kotak_slot,
			"button": btn,
			"label": lbl,
			"item_data": def.get("item_data", null),
			"used": false,
		})


func _pasang_animasi_item(btn: Button, sheet: Texture2D, jumlah_frame: int) -> void:
	var lebar_frame: float = sheet.get_width() / float(jumlah_frame)
	var tinggi_frame: float = sheet.get_height()
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = Rect2(0.0, 0.0, lebar_frame, tinggi_frame)
	btn.icon = atlas
	item_beranimasi.append({
		"button": btn,
		"atlas": atlas,
		"frame_count": jumlah_frame,
		"frame_w": lebar_frame,
		"frame_h": tinggi_frame,
		"frame": 0,
		"timer": 0.0,
	})


func _perbarui_animasi_item(delta: float) -> void:
	if item_anim_fps <= 0.0:
		return
	var durasi_frame: float = 1.0 / item_anim_fps
	for i in range(item_beranimasi.size() - 1, -1, -1):
		var data: Dictionary = item_beranimasi[i]
		if not is_instance_valid(data["button"]):
			item_beranimasi.remove_at(i)
			continue
		var btn: Button = data["button"]
		var atlas: AtlasTexture = data["atlas"]
		if btn.disabled:
			if data["frame"] != 0:
				data["frame"] = 0
				data["timer"] = 0.0
				atlas.region = Rect2(0.0, 0.0, data["frame_w"], data["frame_h"])
			continue
		data["timer"] += delta
		if data["timer"] >= durasi_frame:
			data["timer"] -= durasi_frame
			data["frame"] = (data["frame"] + 1) % data["frame_count"]
			atlas.region = Rect2(data["frame"] * data["frame_w"], 0.0, data["frame_w"], data["frame_h"])


func _atur_tombol_item_aktif(aktif: bool) -> void:
	for slot in slot_item:
		if not is_instance_valid(slot["button"]):
			continue
		var btn: Button = slot["button"]
		btn.disabled = (not aktif) or slot["used"]


func _reset_label_item() -> void:
	for slot in slot_item:
		if slot["used"] or not is_instance_valid(slot["label"]):
			continue
		var lbl: Label = slot["label"]
		lbl.text = slot["def"]["short"]
		lbl.add_theme_color_override("font_color", WARNA_TEKS_TULANG)


func _tentukan_set_lengan() -> void:
	_set_lengan_pemain = SET_LENGAN.get(GameState.karakter_aktif, SET_LENGAN["iman"])
	_set_lengan_lawan = SET_LENGAN.get(GameState.karakter_lawan_aktif, SET_LENGAN["cataclysm"])


func mulai_pertandingan() -> void:
	_generasi_match += 1
	timer_ronde.stop()
	timer_reset.stop()
	_reset_tween_lengan()
	if _tween_hit != null and _tween_hit.is_running():
		_tween_hit.kill()
	_tween_hit = null
	_intensitas_guncang = 0.0
	_kilat_damage = 0.0
	_detik_terakhir = -1
	layout_utama.position = Vector2.ZERO
	var mat := latar_arena.material as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("damage_flash", 0.0)
	var fx_lama: Node = panggung_arena.get_node_or_null(ItemUseFx.NAMA_NODE)
	if fx_lama != null:
		fx_lama.queue_free()

	_tentukan_set_lengan()
	aturan.reset_pertandingan(max_hp)
	_fase_ayun = 0.0
	_kecepatan_ayun = 4.5
	_amplitudo_ayun = 0.0
	banner_hasil.modulate.a = 1.0
	label_status_item.modulate.a = 1.0
	overlay_selesai.visible = false

	_bangun_slot_inventory()
	_perbarui_ui_hp()
	_reset_label_item()
	mulai_ronde(true)


func mulai_ronde(putar_intro: bool = false) -> void:
	_reset_tween_lengan()
	aturan.mulai_ronde_baru()
	_detik_terakhir = -1
	_offset_lengan_pemain = Vector2.ZERO
	_offset_lengan_lawan = Vector2.ZERO
	_rotasi_lengan_pemain = 0.0
	_rotasi_lengan_lawan = 0.0

	_reset_hud_ronde()

	if aturan.proses_bleed_awal_ronde():
		_perbarui_ui_hp()
		label_status_item.text = tr("BLEED TICKS! ENEMY -1 HP")
		label_status_item.add_theme_color_override("font_color", WARNA_TEKS_DARAH)
		_picu_efek_hit(false, 8.0)
		if aturan.hp_lawan <= 0:
			_akhiri_pertandingan(true)
			return

	label_hitung_mundur.text = str(round_time)
	label_hitung_mundur.add_theme_color_override("font_color", WARNA_TEKS_TULANG)

	if putar_intro:
		for btn in _tombol_pilihan:
			btn.disabled = true
		_atur_tombol_item_aktif(false)
		_putar_intro_duel()
	else:
		_mulai_hitung_mundur_ronde()


func _reset_hud_ronde() -> void:
	lengan_pemain.texture = _pilihan_ke_tekstur_lengan(CombatRules.Pilihan.BATU, true)
	lengan_lawan.texture = _pilihan_ke_tekstur_lengan(CombatRules.Pilihan.BATU, false)
	lengan_pemain.self_modulate = Color.WHITE
	lengan_lawan.self_modulate = WARNA_LENGAN_LAWAN
	outline_pemain.visible = false
	outline_lawan.visible = false

	label_ronde.text = tr("ROUND %d") % aturan.nomor_ronde
	ikon_reveal_pemain.texture = IKON_TIDAK_DIKETAHUI
	label_reveal_pemain.text = tr("READY")
	ikon_reveal_lawan.texture = IKON_TIDAK_DIKETAHUI
	label_reveal_lawan.text = "???"
	banner_hasil.text = ""
	banner_hasil.modulate.a = 1.0
	label_status_item.text = ""
	label_status_item.modulate.a = 1.0
	badge_intip.text = ""
	badge_intip.visible = false

	_sorot_pilihan_terpilih(-1)
	_reset_label_item()


func _mulai_hitung_mundur_ronde() -> void:
	if aturan.fase == CombatRules.Fase.SELESAI:
		return
	aturan.fase = CombatRules.Fase.MEMILIH
	for btn in _tombol_pilihan:
		btn.disabled = false
	_atur_tombol_item_aktif(true)
	timer_ronde.wait_time = round_time
	timer_ronde.start()
	_detik_terakhir = round_time
	label_hitung_mundur.text = str(round_time)


func _saat_pilihan_ditekan(pilihan: int) -> void:
	if not aturan.bisa_terima_input():
		return
	aturan.pilihan_pemain = pilihan
	ikon_reveal_pemain.texture = _pilihan_ke_ikon(pilihan)
	label_reveal_pemain.text = CombatRules.pilihan_ke_nama(pilihan)
	outline_pemain.texture = _pilihan_ke_tekstur_lengan(pilihan, true)
	outline_pemain.visible = true
	_sorot_pilihan_terpilih(pilihan)
	_pop_kontrol(kartu_reveal_pemain)


func _saat_slot_item_ditekan(idx: int) -> void:
	if idx < 0 or idx >= slot_item.size():
		return
	var slot: Dictionary = slot_item[idx]
	if slot["used"] or not aturan.bisa_terima_input():
		return

	var jenis: String = slot["def"]["kind"]
	match jenis:
		"bat", "generic_dmg":
			slot["used"] = true
			aturan.damage_ganda_aktif = true
			slot["button"].disabled = true
			slot["label"].text = "ARMED!"
			slot["label"].add_theme_color_override("font_color", WARNA_TEKS_DARAH)
			label_status_item.text = tr("2X DAMAGE ARMED! WIN THIS CLASH!")
			label_status_item.add_theme_color_override("font_color", WARNA_TEKS_DARAH)
			lengan_pemain.self_modulate = Color(1.25, 0.78, 0.78, 1.0)
		"hourglass":
			slot["used"] = true
			slot["button"].disabled = true
			timer_ronde.start(timer_ronde.time_left + hourglass_bonus_time)
			slot["label"].text = tr("+%dS!") % hourglass_bonus_time
			slot["label"].add_theme_color_override("font_color", WARNA_TEKS_AMBER)
			label_status_item.text = tr("TIME WARPED! +%d SECONDS") % hourglass_bonus_time
			label_status_item.add_theme_color_override("font_color", WARNA_TEKS_AMBER)
			_pop_kontrol(panel_hitung_mundur)
		"esteh":
			if aturan.hp_pemain >= max_hp:
				label_status_item.text = tr("HP IS ALREADY FULL!")
				label_status_item.add_theme_color_override("font_color", WARNA_TEKS_REDUP)
				return
			slot["used"] = true
			slot["button"].disabled = true
			aturan.hp_pemain = mini(aturan.hp_pemain + 1, max_hp)
			_perbarui_ui_hp()
			slot["label"].text = "+1 HP!"
			slot["label"].add_theme_color_override("font_color", WARNA_TEKS_HEAL)
			label_status_item.text = tr("ES TEH MANIS! +1 HP RESTORED")
			label_status_item.add_theme_color_override("font_color", WARNA_TEKS_HEAL)
			_pop_kontrol(bar_hp_pemain)
		"letter":
			slot["used"] = true
			slot["button"].disabled = true
			var persen: int = randi_range(65, 95)
			var petunjuk: String = "%s (%d%%)" % [tr(CombatRules.pilihan_ke_nama(aturan.pilihan_lawan)), persen]
			slot["label"].text = "PEEKED"
			slot["label"].add_theme_color_override("font_color", WARNA_TEKS_AMBER)
			badge_intip.text = tr("PEEK: %s") % petunjuk
			badge_intip.visible = true
			outline_lawan.texture = _pilihan_ke_tekstur_lengan(aturan.pilihan_lawan, false)
			outline_lawan.visible = true
			_pop_kontrol(badge_intip)
			label_status_item.text = tr("ENEMY DISTRACTED! LIKELY %s") % petunjuk
			label_status_item.add_theme_color_override("font_color", WARNA_TEKS_AMBER)
		"knife":
			slot["used"] = true
			aturan.bleed_siap = true
			slot["button"].disabled = true
			slot["label"].text = "BLEED!"
			slot["label"].add_theme_color_override("font_color", WARNA_TEKS_DARAH)
			label_status_item.text = tr("RUSTY BLADE COATED! WIN TO INFLICT BLEED")
			label_status_item.add_theme_color_override("font_color", WARNA_TEKS_DARAH)
			lengan_pemain.self_modulate = Color(1.15, 0.82, 0.72, 1.0)

	if slot["used"]:
		var res_item: ItemData = slot.get("item_data", null)
		if res_item != null:
			GameState.pakai_item_equip(res_item)
		_putar_fx_pakai_item(slot["def"]["name"])
		_animasi_hapus_slot(slot)


func _animasi_hapus_slot(slot: Dictionary) -> void:
	var kotak_slot: Control = slot.get("slot_box", null)
	var btn: Button = slot.get("button", null)
	var lbl: Label = slot.get("label", null)
	if not is_instance_valid(kotak_slot) or not is_instance_valid(btn):
		return

	var gen_saat_ini := _generasi_match
	btn.disabled = true
	btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kotak_slot.pivot_offset = kotak_slot.size * 0.5
	btn.pivot_offset = btn.size * 0.5

	var warna_bakar := WARNA_TEKS_AMBER
	var res_item: ItemData = slot.get("item_data", null)
	if res_item != null and res_item.tier != null:
		warna_bakar = res_item.tier.color.lightened(0.25)

	var mat := ShaderMaterial.new()
	mat.shader = SHADER_SLOT_DISSOLVE
	mat.set_shader_parameter("dissolve", 0.0)
	mat.set_shader_parameter("edge_color", warna_bakar)
	btn.material = mat

	var lebar_awal := maxf(kotak_slot.size.x, 72.0)
	kotak_slot.custom_minimum_size.x = lebar_awal
	var pos_x_dasar := btn.position.x

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(btn, "modulate", Color(1.65, 1.35, 0.78, 1.0), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(btn, "scale", Vector2(1.18, 1.18), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_method(
		func(t: float) -> void:
			if is_instance_valid(btn):
				btn.position.x = pos_x_dasar + sin(t * TAU * 4.0) * 4.0 * (1.0 - t),
		0.0, 1.0, 0.14
	)

	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(btn):
			_munculkan_percikan_slot(btn.global_position + btn.size * 0.5, warna_bakar)
	)
	tw.set_parallel(true)
	tw.tween_property(mat, "shader_parameter/dissolve", 1.0, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(btn, "scale", Vector2(0.75, 0.75), 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if is_instance_valid(lbl):
		tw.tween_property(lbl, "modulate:a", 0.0, 0.20)

	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(kotak_slot):
			kotak_slot.clip_contents = true
		if is_instance_valid(btn):
			btn.custom_minimum_size.x = 0.0
	)
	tw.chain().set_parallel(true)
	tw.tween_property(kotak_slot, "custom_minimum_size:x", 0.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(kotak_slot, "modulate:a", 0.0, 0.16)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(kotak_slot):
			kotak_slot.queue_free()
		if gen_saat_ini == _generasi_match:
			_cek_baris_item_kosong()
	)


func _munculkan_percikan_slot(pusat_global: Vector2, warna_bara: Color) -> void:
	var fx := CPUParticles2D.new()
	fx.global_position = pusat_global
	fx.z_index = 50
	fx.one_shot = true
	fx.explosiveness = 0.88
	fx.amount = 24
	fx.lifetime = 0.55
	fx.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	fx.emission_rect_extents = Vector2(24.0, 24.0)
	fx.direction = Vector2(0.0, -1.0)
	fx.spread = 180.0
	fx.gravity = Vector2(0.0, -45.0)
	fx.initial_velocity_min = 45.0
	fx.initial_velocity_max = 130.0
	fx.scale_amount_min = 3.0
	fx.scale_amount_max = 6.0
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.96, 0.80, 1.0),
		Color(warna_bara.r, warna_bara.g, warna_bara.b, 0.95),
		Color(0.25, 0.12, 0.10, 0.0),
	])
	fx.color_ramp = grad
	add_child(fx)
	fx.finished.connect(fx.queue_free)
	fx.emitting = true


func _cek_baris_item_kosong() -> void:
	for s in slot_item:
		if not s["used"]:
			return
	if baris_inventory.get_node_or_null("EmptyItemsLabel") != null:
		return
	var lbl_kosong := Label.new()
	lbl_kosong.name = "EmptyItemsLabel"
	lbl_kosong.text = tr("NO ITEMS LEFT")
	lbl_kosong.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_kosong.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_kosong.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_kosong.add_theme_font_override("font", PIXEL_FONT)
	lbl_kosong.add_theme_font_size_override("font_size", 14)
	lbl_kosong.add_theme_color_override("font_color", WARNA_TEKS_REDUP)
	lbl_kosong.modulate.a = 0.0
	baris_inventory.add_child(lbl_kosong)
	create_tween().tween_property(lbl_kosong, "modulate:a", 1.0, 0.25)


func _putar_fx_pakai_item(nama_item: String) -> void:
	var sheet: Texture2D = ItemUseFx.cari_sheet(nama_item)
	if sheet == null:
		return
	var sebelumnya: Node = panggung_arena.get_node_or_null(ItemUseFx.NAMA_NODE)
	if sebelumnya != null:
		panggung_arena.remove_child(sebelumnya)
		sebelumnya.queue_free()
	var fx := ItemUseFx.new()
	panggung_arena.add_child(fx)
	fx.putar(sheet, panggung_arena.size * Vector2(0.5, 0.64))


func _saat_timer_ronde_habis() -> void:
	_detik_terakhir = 0
	label_hitung_mundur.text = "0"
	label_hitung_mundur.add_theme_color_override("font_color", WARNA_TEKS_REDUP)

	for btn in _tombol_pilihan:
		btn.disabled = true
	_atur_tombol_item_aktif(false)

	outline_pemain.visible = false
	outline_lawan.visible = false

	_putar_lempar_dan_selesaikan()


func _selesaikan_hasil_ronde() -> void:
	var res := aturan.hitung_hasil_ronde()
	banner_hasil.text = tr(res["teks"])
	match res["warna"]:
		"darah":
			banner_hasil.add_theme_color_override("font_color", WARNA_TEKS_DARAH)
		"amber":
			banner_hasil.add_theme_color_override("font_color", WARNA_TEKS_AMBER)
		_:
			banner_hasil.add_theme_color_override("font_color", WARNA_TEKS_HEAL)

	if res["hasil"] == "seri":
		_intensitas_guncang = float(res["guncang"])
	else:
		_picu_efek_hit(bool(res["kena_pemain"]), float(res["guncang"]))

	_pop_kontrol(banner_hasil)
	_perbarui_ui_hp()

	if aturan.hp_lawan <= 0:
		_akhiri_pertandingan(true)
	elif aturan.hp_pemain <= 0:
		_akhiri_pertandingan(false)
	else:
		aturan.fase = CombatRules.Fase.HASIL
		aturan.nomor_ronde += 1
		timer_reset.wait_time = result_display_time
		timer_reset.start()


func _akhiri_pertandingan(menang: bool) -> void:
	aturan.fase = CombatRules.Fase.SELESAI
	aturan.pemain_menang = menang
	overlay_selesai.visible = true
	if menang:
		judul_selesai.text = tr("VICTORY")
		judul_selesai.add_theme_color_override("font_color", WARNA_TEKS_AMBER)
		subjudul_selesai.text = tr("THE WASTELAND CLAIMS ANOTHER.")
		tombol_aksi_utama.text = tr("RETURN TO WORLD") if GameState.id_lawan_aktif != "" else tr("PLAY AGAIN")
		tombol_aksi_sekunder.visible = false
	else:
		judul_selesai.text = tr("DEFEAT")
		judul_selesai.add_theme_color_override("font_color", WARNA_TEKS_DARAH)
		subjudul_selesai.text = tr("YOUR BONES STAY IN THE ALLEY.")
		# Dalam run: kalah = run selesai (tidak ada rematch), kembali ke menu utama
		tombol_aksi_utama.text = tr("MAIN MENU") if GameState.id_lawan_aktif != "" else tr("REMATCH")
		tombol_aksi_sekunder.visible = false


func _saat_timer_reset_habis() -> void:
	if aturan.fase != CombatRules.Fase.SELESAI:
		_putar_transisi_reset_ronde()


func _putar_transisi_reset_ronde() -> void:
	_reset_tween_lengan()
	aturan.fase = CombatRules.Fase.RESET

	_tween_lengan = create_tween()
	_tween_lengan.tween_property(self, "_rotasi_lengan_pemain", -16.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween_lengan.parallel().tween_property(self, "_offset_lengan_pemain", Vector2(-22.0, -8.0), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween_lengan.parallel().tween_property(self, "_rotasi_lengan_lawan", 16.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween_lengan.parallel().tween_property(self, "_offset_lengan_lawan", Vector2(22.0, -8.0), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween_lengan.parallel().tween_property(banner_hasil, "modulate:a", 0.0, 0.16)
	_tween_lengan.parallel().tween_property(label_status_item, "modulate:a", 0.0, 0.16)

	_tween_lengan.tween_callback(func() -> void:
		_reset_hud_ronde()
		label_hitung_mundur.text = str(round_time)
		label_hitung_mundur.add_theme_color_override("font_color", WARNA_TEKS_TULANG)
	)

	_tween_lengan.tween_property(self, "_rotasi_lengan_pemain", 0.0, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween_lengan.parallel().tween_property(self, "_offset_lengan_pemain", Vector2.ZERO, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween_lengan.parallel().tween_property(self, "_rotasi_lengan_lawan", 0.0, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween_lengan.parallel().tween_property(self, "_offset_lengan_lawan", Vector2.ZERO, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	_tween_lengan.tween_callback(func() -> void:
		if aturan.fase != CombatRules.Fase.SELESAI:
			mulai_ronde(false)
	)


func _saat_aksi_utama_ditekan() -> void:
	if aturan.pemain_menang and GameState.id_lawan_aktif != "":
		GameState.kembali_ke_dunia(true)
	elif GameState.id_lawan_aktif != "":
		GameState.kalah_total()
	else:
		mulai_pertandingan()


func _saat_aksi_sekunder_ditekan() -> void:
	GameState.kalah_total()


func _reset_tween_lengan() -> void:
	if _tween_lengan != null and _tween_lengan.is_running():
		_tween_lengan.kill()
	_tween_lengan = null


func _putar_intro_duel() -> void:
	_reset_tween_lengan()
	aturan.fase = CombatRules.Fase.INTRO
	_rotasi_lengan_pemain = -72.0
	_rotasi_lengan_lawan = 72.0
	_offset_lengan_pemain = Vector2(-28.0, -10.0)
	_offset_lengan_lawan = Vector2(28.0, -10.0)

	_tween_lengan = create_tween()
	_tween_lengan.tween_interval(0.18)
	_tween_lengan.tween_property(self, "_rotasi_lengan_pemain", 0.0, 0.48).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween_lengan.parallel().tween_property(self, "_rotasi_lengan_lawan", 0.0, 0.48).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween_lengan.parallel().tween_property(self, "_offset_lengan_pemain", Vector2.ZERO, 0.48).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween_lengan.parallel().tween_property(self, "_offset_lengan_lawan", Vector2.ZERO, 0.48).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween_lengan.tween_callback(_mulai_hitung_mundur_ronde)


func _putar_lempar_dan_selesaikan() -> void:
	_reset_tween_lengan()
	aturan.fase = CombatRules.Fase.MELEMPAR
	var pemain_memilih: bool = (aturan.pilihan_pemain != -1)
	if not pemain_memilih:
		lengan_pemain.texture = _pilihan_ke_tekstur_lengan(CombatRules.Pilihan.BATU, true)
		lengan_pemain.self_modulate = Color(0.55, 0.5, 0.5, 0.85)

	_tween_lengan = create_tween()

	if pemain_memilih:
		_tween_lengan.tween_property(self, "_rotasi_lengan_pemain", -22.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_tween_lengan.parallel().tween_property(self, "_offset_lengan_pemain", Vector2(-18.0, -24.0), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_tween_lengan.parallel().tween_property(self, "_rotasi_lengan_lawan", 22.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_tween_lengan.parallel().tween_property(self, "_offset_lengan_lawan", Vector2(18.0, -24.0), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		_tween_lengan.tween_property(self, "_rotasi_lengan_lawan", 22.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_tween_lengan.parallel().tween_property(self, "_offset_lengan_lawan", Vector2(18.0, -24.0), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	_tween_lengan.tween_callback(func() -> void:
		if pemain_memilih:
			lengan_pemain.texture = _pilihan_ke_tekstur_lengan(aturan.pilihan_pemain, true)
		lengan_lawan.texture = _pilihan_ke_tekstur_lengan(aturan.pilihan_lawan, false)
		ikon_reveal_lawan.texture = _pilihan_ke_ikon(aturan.pilihan_lawan)
		label_reveal_lawan.text = CombatRules.pilihan_ke_nama(aturan.pilihan_lawan)
		_pop_kontrol(kartu_reveal_lawan)
	)

	if pemain_memilih:
		_tween_lengan.tween_property(self, "_rotasi_lengan_pemain", 8.0, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tween_lengan.parallel().tween_property(self, "_offset_lengan_pemain", Vector2(56.0, 14.0), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tween_lengan.parallel().tween_property(self, "_rotasi_lengan_lawan", -8.0, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tween_lengan.parallel().tween_property(self, "_offset_lengan_lawan", Vector2(-56.0, 14.0), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_tween_lengan.tween_property(self, "_rotasi_lengan_lawan", -8.0, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tween_lengan.parallel().tween_property(self, "_offset_lengan_lawan", Vector2(-56.0, 14.0), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	_tween_lengan.tween_callback(_selesaikan_hasil_ronde)

	if pemain_memilih:
		_tween_lengan.tween_property(self, "_rotasi_lengan_pemain", 0.0, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		_tween_lengan.parallel().tween_property(self, "_offset_lengan_pemain", Vector2.ZERO, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		_tween_lengan.parallel().tween_property(self, "_rotasi_lengan_lawan", 0.0, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		_tween_lengan.parallel().tween_property(self, "_offset_lengan_lawan", Vector2.ZERO, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	else:
		_tween_lengan.tween_property(self, "_rotasi_lengan_lawan", 0.0, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		_tween_lengan.parallel().tween_property(self, "_offset_lengan_lawan", Vector2.ZERO, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


func _picu_efek_hit(kena_pemain: bool, guncang: float) -> void:
	_intensitas_guncang = maxf(_intensitas_guncang, guncang)
	if _tween_hit != null and _tween_hit.is_running():
		_tween_hit.kill()
	_tween_hit = create_tween()
	if kena_pemain:
		_kilat_damage = 1.0
		_tween_hit.tween_property(lengan_pemain, "self_modulate", Color(1.5, 0.35, 0.35, 1.0), 0.06)
		_tween_hit.tween_property(lengan_pemain, "self_modulate", Color.WHITE, 0.22)
	else:
		_tween_hit.tween_property(lengan_lawan, "self_modulate", Color(1.5, 0.45, 0.35, 1.0), 0.06)
		_tween_hit.tween_property(lengan_lawan, "self_modulate", WARNA_LENGAN_LAWAN, 0.22)


func _pop_kontrol(ctrl: Control) -> void:
	ctrl.pivot_offset = ctrl.size * 0.5
	ctrl.scale = Vector2(1.16, 1.16)
	var tw := create_tween()
	tw.tween_property(ctrl, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _pilihan_ke_ikon(pilihan: int) -> Texture2D:
	match pilihan:
		CombatRules.Pilihan.BATU:
			return IKON_BATU
		CombatRules.Pilihan.KERTAS:
			return IKON_KERTAS
		CombatRules.Pilihan.GUNTING:
			return IKON_GUNTING
	return IKON_TIDAK_DIKETAHUI


func _pilihan_ke_tekstur_lengan(pilihan: int, adalah_pemain: bool = true) -> Texture2D:
	var set_lengan: Dictionary = _set_lengan_pemain if adalah_pemain else _set_lengan_lawan
	return set_lengan.get(pilihan, set_lengan[CombatRules.Pilihan.BATU])
