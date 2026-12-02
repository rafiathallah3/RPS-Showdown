extends CanvasLayer
## Menu pause global (autoload "PauseMenu"). Esc / P / tombol Start membuka dan menutupnya.
## Otomatis berlaku di semua scene gameplay, kecuali yang ada di TANPA_PAUSE.

const SCENE_MENU: String = "res://src/ui/main_menu.tscn"
const TANPA_PAUSE: Array[String] = [
	"res://src/ui/intro.tscn",
	"res://src/ui/main_menu.tscn",
	"res://src/ui/loading_screen.tscn",
	"res://src/ui/opening_cutscene.tscn",
]

@onready var isi: Control = $Root
@onready var panelPause: TextureRect = $Root/PausePanel
@onready var panelSetting: TextureRect = $Root/SettingsPanel
@onready var panelYakin: TextureRect = $Root/ConfirmPanel
@onready var tombolLanjut: AnimatedMenuButton = $Root/PausePanel/ResumeButton
@onready var tombolSetting: AnimatedMenuButton = $Root/PausePanel/SettingsButton
@onready var tombolMenu: AnimatedMenuButton = $Root/PausePanel/MenuButton
@onready var tombolKembali: AnimatedMenuButton = $Root/SettingsPanel/BackButton
@onready var tombolYa: AnimatedMenuButton = $Root/ConfirmPanel/YesButton
@onready var tombolTidak: AnimatedMenuButton = $Root/ConfirmPanel/NoButton
@onready var sliderVolume: HSlider = $Root/SettingsPanel/VolumeSlider
@onready var cekFullscreen: CheckButton = $Root/SettingsPanel/FullscreenCheck
@onready var tombolBahasa: Button = $Root/SettingsPanel/LanguageButton

var _fokusSebelumnya: Control = null   # fokus milik gameplay, dikembalikan saat lanjut
var _keluarKeMenu: bool = false


func _ready() -> void:
	isi.hide()
	tombolLanjut.activated.connect(_jikaPanel.bind(panelPause, lanjutkan))
	tombolSetting.activated.connect(_jikaPanel.bind(panelPause, _bukaSetting))
	tombolMenu.activated.connect(_jikaPanel.bind(panelPause, _bukaYakin))
	tombolKembali.activated.connect(_jikaPanel.bind(panelSetting, _kePanelUtama.bind(tombolSetting)))
	tombolYa.activated.connect(_jikaPanel.bind(panelYakin, _keMainMenu))
	tombolTidak.activated.connect(_jikaPanel.bind(panelYakin, _kePanelUtama.bind(tombolMenu)))
	sliderVolume.value_changed.connect(_onVolumeBerubah)
	cekFullscreen.toggled.connect(_onFullscreen)
	tombolBahasa.pressed.connect(Bahasa.berikutnya)
	tombolBahasa.gui_input.connect(_onInputBahasa)
	Bahasa.bahasa_berganti.connect(_perbaruiBahasa)
	_perbaruiBahasa()
	get_tree().scene_changed.connect(_onSceneBerganti)


func bolehPause() -> bool:
	var scene := get_tree().current_scene
	return scene != null and not Transisi.sedangTransisi and not scene.scene_file_path in TANPA_PAUSE


func pause() -> void:
	if isi.visible or not bolehPause():
		return
	_fokusSebelumnya = get_viewport().gui_get_focus_owner()
	get_tree().paused = true
	isi.show()
	_kePanelUtama(tombolLanjut)


func lanjutkan() -> void:
	if not isi.visible or _keluarKeMenu:
		return
	_tutup()
	if is_instance_valid(_fokusSebelumnya) and _fokusSebelumnya.is_visible_in_tree():
		_fokusSebelumnya.grab_focus()
	_fokusSebelumnya = null


func _tutup() -> void:
	isi.hide()
	get_viewport().gui_release_focus()
	get_tree().paused = false


## Tombol menjalankan aksinya setelah animasi klik selesai. Kalau panelnya keburu ditutup
## (misalnya Esc ditekan di tengah animasi), aksinya dibatalkan.
func _jikaPanel(panel: Control, aksi: Callable) -> void:
	if panel.is_visible_in_tree() and not _keluarKeMenu:
		aksi.call()


func _tampilkan(panel: Control) -> void:
	for p: Control in [panelPause, panelSetting, panelYakin]:
		p.visible = p == panel


func _kePanelUtama(fokus: Control) -> void:
	_tampilkan(panelPause)
	fokus.grab_focus()


func _bukaSetting() -> void:
	sliderVolume.set_value_no_signal(db_to_linear(AudioServer.get_bus_volume_db(0)))
	_perbaruiCekFullscreen()
	_tampilkan(panelSetting)
	sliderVolume.grab_focus()


func _bukaYakin() -> void:
	_tampilkan(panelYakin)
	tombolTidak.grab_focus()   # default aman: run hilang kalau ke main menu


## Game tetap ter-pause sampai scene benar-benar berganti, supaya timer fight tidak jalan saat transisi.
func _keMainMenu() -> void:
	if Transisi.sedangTransisi:
		return
	_keluarKeMenu = true
	Transisi.pindahKeFile(SCENE_MENU)


func _onSceneBerganti() -> void:
	if not _keluarKeMenu:
		return
	_keluarKeMenu = false
	_fokusSebelumnya = null
	GameState.resetSemuaData()
	_tutup()


func _unhandled_input(event: InputEvent) -> void:
	var toggle: bool = (event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE, KEY_P]) \
		or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START)
	if not isi.visible:
		if toggle and bolehPause():
			get_viewport().set_input_as_handled()
			pause()
		return

	# selama pause, tidak ada tombol yang bocor ke game
	get_viewport().set_input_as_handled()
	if _keluarKeMenu:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		GameState.toggleFullscreen()   # GameState ikut ter-pause, jadi F11 diteruskan dari sini
		_perbaruiCekFullscreen()
	elif toggle or event.is_action_pressed("ui_cancel"):
		if panelSetting.visible:
			_kePanelUtama(tombolSetting)
		elif panelYakin.visible:
			_kePanelUtama(tombolMenu)
		else:
			lanjutkan()
	elif get_viewport().gui_get_focus_owner() == null and (event.is_action_pressed("ui_down") or event.is_action_pressed("ui_up")):
		# mouse keluar dari tombol melepas fokus, panah mengambilnya lagi
		if panelSetting.visible:
			sliderVolume.grab_focus()
		elif panelYakin.visible:
			tombolTidak.grab_focus()
		else:
			tombolLanjut.grab_focus()


func _perbaruiCekFullscreen() -> void:
	var mode := DisplayServer.window_get_mode()
	cekFullscreen.set_pressed_no_signal(mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)


func _onVolumeBerubah(nilai: float) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(nilai, 0.0001)))


func _onFullscreen(aktif: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if aktif else DisplayServer.WINDOW_MODE_WINDOWED)


func _perbaruiBahasa(_kode: String = "") -> void:
	tombolBahasa.text = "(  %s  )" % Bahasa.namaBahasa()


## Kiri / kanan di tombol bahasa langsung mengganti bahasa.
func _onInputBahasa(event: InputEvent) -> void:
	if event.is_action_pressed("ui_left"):
		Bahasa.berikutnya(-1)
		tombolBahasa.accept_event()
	elif event.is_action_pressed("ui_right"):
		Bahasa.berikutnya(1)
		tombolBahasa.accept_event()
