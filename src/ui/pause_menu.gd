extends CanvasLayer
## Menu pause global (autoload "PauseMenu"). Esc / P / tombol Start membuka dan menutupnya.
## Otomatis berlaku di semua scene gameplay, kecuali yang ada di TANPA_PAUSE.

const SCENE_MENU: String = "res://src/ui/main_menu.tscn"
const TANPA_PAUSE: Array[String] = [
	"res://src/ui/intro.tscn",
	"res://src/ui/main_menu.tscn",
	"res://src/ui/loading_screen.tscn",
	"res://src/ui/opening_cutscene.tscn",
	"res://src/ui/akhir_run.tscn",
]

@onready var isi: Control = $Root
@onready var panel_pause: TextureRect = $Root/PausePanel
@onready var panel_setting: TextureRect = $Root/SettingsPanel
@onready var panel_yakin: TextureRect = $Root/ConfirmPanel
@onready var tombol_lanjut: AnimatedMenuButton = $Root/PausePanel/ResumeButton
@onready var tombol_setting: AnimatedMenuButton = $Root/PausePanel/SettingsButton
@onready var tombol_menu: AnimatedMenuButton = $Root/PausePanel/MenuButton
@onready var tombol_kembali: AnimatedMenuButton = $Root/SettingsPanel/BackButton
@onready var tombol_ya: AnimatedMenuButton = $Root/ConfirmPanel/YesButton
@onready var tombol_tidak: AnimatedMenuButton = $Root/ConfirmPanel/NoButton
@onready var slider_volume: HSlider = $Root/SettingsPanel/VolumeSlider
@onready var cek_fullscreen: CheckButton = $Root/SettingsPanel/FullscreenCheck
@onready var tombol_bahasa: Button = $Root/SettingsPanel/LanguageButton
@onready var cek_tutorial: CheckButton = $Root/SettingsPanel/TutorialCheck

var _fokus_sebelumnya: Control = null  # fokus milik gameplay, dikembalikan saat lanjut
var _keluar_ke_menu: bool = false


func _ready() -> void:
	isi.hide()
	tombol_lanjut.activated.connect(_jika_panel.bind(panel_pause, lanjutkan))
	tombol_setting.activated.connect(_jika_panel.bind(panel_pause, _buka_setting))
	tombol_menu.activated.connect(_jika_panel.bind(panel_pause, _buka_yakin))
	tombol_kembali.activated.connect(_jika_panel.bind(panel_setting, _ke_panel_utama.bind(tombol_setting)))
	tombol_ya.activated.connect(_jika_panel.bind(panel_yakin, _ke_main_menu))
	tombol_tidak.activated.connect(_jika_panel.bind(panel_yakin, _ke_panel_utama.bind(tombol_menu)))
	slider_volume.value_changed.connect(_saat_volume_berubah)
	cek_fullscreen.toggled.connect(_saat_fullscreen)
	tombol_bahasa.pressed.connect(Bahasa.berikutnya)
	tombol_bahasa.gui_input.connect(_saat_input_bahasa)
	cek_tutorial.toggled.connect(_saat_tutorial_diubah)
	Bahasa.bahasa_berganti.connect(_perbarui_bahasa)
	_perbarui_bahasa()
	get_tree().scene_changed.connect(_saat_scene_berganti)


func boleh_pause() -> bool:
	var scene := get_tree().current_scene
	return scene != null and not get_tree().paused and not Transisi.sedang_transisi and not scene.scene_file_path in TANPA_PAUSE


func pause() -> void:
	if isi.visible or not boleh_pause():
		return
	_fokus_sebelumnya = get_viewport().gui_get_focus_owner()
	get_tree().paused = true
	isi.show()
	_ke_panel_utama(tombol_lanjut)


func lanjutkan() -> void:
	if not isi.visible or _keluar_ke_menu:
		return
	_tutup()
	if is_instance_valid(_fokus_sebelumnya) and _fokus_sebelumnya.is_visible_in_tree():
		_fokus_sebelumnya.grab_focus()
	_fokus_sebelumnya = null


func _tutup() -> void:
	isi.hide()
	get_viewport().gui_release_focus()
	get_tree().paused = false


## Tombol menjalankan aksinya setelah animasi klik selesai. Kalau panelnya keburu ditutup, aksinya dibatalkan.
func _jika_panel(panel: Control, aksi: Callable) -> void:
	if panel.is_visible_in_tree() and not _keluar_ke_menu:
		aksi.call()


func _tampilkan(panel: Control) -> void:
	for p: Control in [panel_pause, panel_setting, panel_yakin]:
		p.visible = p == panel


func _ke_panel_utama(fokus: Control) -> void:
	_tampilkan(panel_pause)
	fokus.grab_focus()


func _buka_setting() -> void:
	slider_volume.set_value_no_signal(db_to_linear(AudioServer.get_bus_volume_db(0)))
	_perbarui_cek_fullscreen()
	cek_tutorial.set_pressed_no_signal(Tutorial.apakah_tutorial_aktif())
	_tampilkan(panel_setting)
	slider_volume.grab_focus()


func _buka_yakin() -> void:
	_tampilkan(panel_yakin)
	tombol_tidak.grab_focus()  # default aman: run hilang kalau ke main menu


## Game tetap ter-pause sampai scene benar-benar berganti, supaya timer fight tidak jalan saat transisi.
func _ke_main_menu() -> void:
	if Transisi.sedang_transisi:
		return
	_keluar_ke_menu = true
	Transisi.pindah_ke_file(SCENE_MENU)


func _saat_scene_berganti() -> void:
	if not _keluar_ke_menu:
		return
	_keluar_ke_menu = false
	_fokus_sebelumnya = null
	GameState.reset_semua_data()
	_tutup()


func _unhandled_input(event: InputEvent) -> void:
	var toggle: bool = (event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE, KEY_P]) \
		or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START)
	if not isi.visible:
		if toggle and boleh_pause():
			get_viewport().set_input_as_handled()
			pause()
		return

	# Selama pause, tidak ada tombol yang bocor ke game
	get_viewport().set_input_as_handled()
	if _keluar_ke_menu:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		GameState.toggle_fullscreen()
		_perbarui_cek_fullscreen()
	elif toggle or event.is_action_pressed("ui_cancel"):
		if panel_setting.visible:
			_ke_panel_utama(tombol_setting)
		elif panel_yakin.visible:
			_ke_panel_utama(tombol_menu)
		else:
			lanjutkan()
	elif get_viewport().gui_get_focus_owner() == null and (event.is_action_pressed("ui_down") or event.is_action_pressed("ui_up")):
		if panel_setting.visible:
			slider_volume.grab_focus()
		elif panel_yakin.visible:
			tombol_tidak.grab_focus()
		else:
			tombol_lanjut.grab_focus()


func _perbarui_cek_fullscreen() -> void:
	var mode := DisplayServer.window_get_mode()
	cek_fullscreen.set_pressed_no_signal(mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)


func _saat_volume_berubah(nilai: float) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(nilai, 0.0001)))


func _saat_fullscreen(aktif: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if aktif else DisplayServer.WINDOW_MODE_WINDOWED)


func _saat_tutorial_diubah(aktif: bool) -> void:
	Tutorial.atur_semua_tutorial_aktif(aktif)


func _perbarui_bahasa(_kode: String = "") -> void:
	tombol_bahasa.text = "(  %s  )" % Bahasa.nama_bahasa()


## Kiri / kanan di tombol bahasa langsung mengganti bahasa.
func _saat_input_bahasa(event: InputEvent) -> void:
	if event.is_action_pressed("ui_left"):
		Bahasa.berikutnya(-1)
		tombol_bahasa.accept_event()
	elif event.is_action_pressed("ui_right"):
		Bahasa.berikutnya(1)
		tombol_bahasa.accept_event()
