extends Control
## Main menu: PLAY -> overworld, SETTINGS / CREDITS -> panel, QUIT -> keluar game.

@onready var _tengah: Control = $Center
@onready var judul: TextureRect = $Center/Menu/TitleHolder/Title
@onready var tombol_main: AnimatedMenuButton = $Center/Menu/Buttons/PlayButton
@onready var tombol_setting: AnimatedMenuButton = $Center/Menu/Buttons/SettingsButton
@onready var tombol_kredit: AnimatedMenuButton = $Center/Menu/Buttons/CreditsButton
@onready var tombol_keluar: AnimatedMenuButton = $Center/Menu/Buttons/QuitButton
@onready var panel_setting: TextureRect = $SettingsPanel
@onready var panel_kredit: TextureRect = $CreditsPanel
@onready var slider_volume: HSlider = $SettingsPanel/Margin/VBox/VolumeRow/VolumeSlider
@onready var cek_fullscreen: CheckButton = $SettingsPanel/Margin/VBox/FullscreenRow/FullscreenCheck
@onready var tombol_bahasa: Button = $SettingsPanel/Margin/VBox/LanguageRow/LanguageButton
@onready var cek_tutorial: CheckButton = $SettingsPanel/Margin/VBox/TutorialRow/TutorialCheck
@onready var kembali_setting: AnimatedMenuButton = $SettingsPanel/Margin/VBox/BackButton
@onready var kembali_kredit: AnimatedMenuButton = $CreditsPanel/Margin/VBox/BackButton

var _waktu: float = 0.0
var _tombol_asal: Control = null  # tombol menu yang membuka panel saat ini
var _tween_panel: Tween = null


func _ready() -> void:
	tombol_main.activated.connect(_saat_main)
	tombol_setting.activated.connect(_saat_setting)
	tombol_kredit.activated.connect(_saat_kredit)
	tombol_keluar.activated.connect(_saat_keluar)
	kembali_setting.activated.connect(_tutup_panel)
	kembali_kredit.activated.connect(_tutup_panel)
	slider_volume.value = db_to_linear(AudioServer.get_bus_volume_db(0))
	slider_volume.value_changed.connect(_saat_volume_berubah)
	var mode := DisplayServer.window_get_mode()
	cek_fullscreen.button_pressed = mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	cek_fullscreen.toggled.connect(_saat_fullscreen)
	tombol_bahasa.pressed.connect(Bahasa.berikutnya)
	tombol_bahasa.gui_input.connect(_saat_input_bahasa)
	cek_tutorial.button_pressed = Tutorial.apakah_tutorial_aktif()
	cek_tutorial.toggled.connect(_saat_tutorial_diubah)
	Bahasa.bahasa_berganti.connect(_perbarui_bahasa)
	_perbarui_bahasa()
	panel_setting.hide()
	panel_kredit.hide()


func _process(delta: float) -> void:
	_waktu += delta
	# Judul bergoyang halus, snapped ke piksel bulat
	judul.position.y = round(sin(_waktu * 2.0) * 3.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and (panel_setting.visible or panel_kredit.visible):
		_tutup_panel()
		get_viewport().set_input_as_handled()
		return
	# Tekan panah pertama saat belum ada fokus langsung pilih PLAY
	if get_viewport().gui_get_focus_owner() == null and (event.is_action_pressed("ui_down") or event.is_action_pressed("ui_up")):
		if not panel_setting.visible and not panel_kredit.visible:
			tombol_main.grab_focus()
			get_viewport().set_input_as_handled()


func _saat_main() -> void:
	if Transisi.sedang_transisi:
		return
	GameState.reset_semua_data()
	GameState.pindah_dengan_loading(GameState.SCENE_CUTSCENE)  # loading -> cutscene lore -> peta


func _saat_setting() -> void:
	cek_tutorial.set_pressed_no_signal(Tutorial.apakah_tutorial_aktif())
	_buka_panel(panel_setting, tombol_setting)
	slider_volume.grab_focus()


func _saat_kredit() -> void:
	_buka_panel(panel_kredit, tombol_kredit)
	kembali_kredit.grab_focus()


func _saat_keluar() -> void:
	get_tree().quit()


func _buka_panel(panel: TextureRect, asal: Control) -> void:
	_tombol_asal = asal
	_tengah.hide()
	panel.show()
	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2(0.85, 0.85)
	panel.modulate.a = 0.0
	if _tween_panel != null and _tween_panel.is_running():
		_tween_panel.kill()
	_tween_panel = create_tween().set_parallel(true)
	_tween_panel.tween_property(panel, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween_panel.tween_property(panel, "modulate:a", 1.0, 0.1)


func _tutup_panel() -> void:
	panel_setting.hide()
	panel_kredit.hide()
	_tengah.show()
	(_tombol_asal if _tombol_asal else tombol_main).grab_focus()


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
