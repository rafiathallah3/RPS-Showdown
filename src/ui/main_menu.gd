extends Control
## Main menu: PLAY -> overworld, SETTINGS / CREDITS -> panels, QUIT -> close the game.

@onready var judul: TextureRect = $Center/Menu/TitleHolder/Title
@onready var tombolMain: AnimatedMenuButton = $Center/Menu/Buttons/PlayButton
@onready var tombolSetting: AnimatedMenuButton = $Center/Menu/Buttons/SettingsButton
@onready var tombolKredit: AnimatedMenuButton = $Center/Menu/Buttons/CreditsButton
@onready var tombolKeluar: AnimatedMenuButton = $Center/Menu/Buttons/QuitButton
@onready var panelSetting: TextureRect = $SettingsPanel
@onready var panelKredit: TextureRect = $CreditsPanel
@onready var sliderVolume: HSlider = $SettingsPanel/Margin/VBox/VolumeRow/VolumeSlider
@onready var cekFullscreen: CheckButton = $SettingsPanel/Margin/VBox/FullscreenRow/FullscreenCheck
@onready var tombolBahasa: Button = $SettingsPanel/Margin/VBox/LanguageRow/LanguageButton
@onready var kembaliSetting: AnimatedMenuButton = $SettingsPanel/Margin/VBox/BackButton
@onready var kembaliKredit: AnimatedMenuButton = $CreditsPanel/Margin/VBox/BackButton

var _waktu: float = 0.0
var _tombolAsal: Control = null  # menu button that opened the current panel, gets focus back


func _ready() -> void:
	tombolMain.activated.connect(_onMain)
	tombolSetting.activated.connect(_onSetting)
	tombolKredit.activated.connect(_onKredit)
	tombolKeluar.activated.connect(_onKeluar)
	kembaliSetting.activated.connect(_tutupPanel)
	kembaliKredit.activated.connect(_tutupPanel)
	sliderVolume.value = db_to_linear(AudioServer.get_bus_volume_db(0))
	sliderVolume.value_changed.connect(_onVolumeBerubah)
	cekFullscreen.button_pressed = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	cekFullscreen.toggled.connect(_onFullscreen)
	tombolBahasa.pressed.connect(Bahasa.berikutnya)
	tombolBahasa.gui_input.connect(_onInputBahasa)
	Bahasa.bahasa_berganti.connect(_perbaruiBahasa)
	_perbaruiBahasa()
	panelSetting.hide()
	panelKredit.hide()


func _process(delta: float) -> void:
	_waktu += delta
	# title bobs gently, snapped to whole pixels
	judul.position.y = round(sin(_waktu * 2.0) * 3.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and (panelSetting.visible or panelKredit.visible):
		_tutupPanel()
		get_viewport().set_input_as_handled()
		return
	# first arrow/stick press with nothing focused picks PLAY, so the menu works without a mouse
	if get_viewport().gui_get_focus_owner() == null and (event.is_action_pressed("ui_down") or event.is_action_pressed("ui_up")):
		if not panelSetting.visible and not panelKredit.visible:
			tombolMain.grab_focus()
			get_viewport().set_input_as_handled()


func _onMain() -> void:
	if Transisi.sedangTransisi:
		return
	GameState.resetSemuaData()
	GameState.pindahDenganLoading(GameState.SCENE_CUTSCENE)  # loading -> cutscene lore -> peta


func _onSetting() -> void:
	_bukaPanel(panelSetting, tombolSetting)
	sliderVolume.grab_focus()


func _onKredit() -> void:
	_bukaPanel(panelKredit, tombolKredit)
	kembaliKredit.grab_focus()


func _onKeluar() -> void:
	get_tree().quit()


func _bukaPanel(panel: TextureRect, asal: Control) -> void:
	_tombolAsal = asal
	$Center.hide()
	panel.show()
	# small pop so the panel doesn't just blink in
	panel.scale = Vector2(0.85, 0.85)
	panel.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "modulate:a", 1.0, 0.1)


func _tutupPanel() -> void:
	panelSetting.hide()
	panelKredit.hide()
	$Center.show()
	(_tombolAsal if _tombolAsal else tombolMain).grab_focus()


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
