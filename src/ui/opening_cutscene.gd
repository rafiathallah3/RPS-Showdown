extends Control
## Cutscene lore pembuka: gambar diam + satu baris subtitle per panel (diputar setelah loading screen).
## SPACE / E / ENTER / klik = lanjut (atau tampilkan teks penuh kalau masih mengetik), ESC = lewati semua.

const PANEL: Array[Texture2D] = [
	preload("res://assets/ui/cutscene/panel_1.png"),
	preload("res://assets/ui/cutscene/panel_2.png"),
	preload("res://assets/ui/cutscene/panel_3.png"),
	preload("res://assets/ui/cutscene/panel_4.png"),
	preload("res://assets/ui/cutscene/panel_5.png"),
	preload("res://assets/ui/cutscene/panel_6.png"),
]
const TEKS: Array[String] = [
	"Once, the world settled every quarrel with fire and steel.",
	"In the ashes, a child made one wish: let no one die fighting again.",
	"Something far beyond the stars heard it.",
	"And it answered. The world was rewritten.",
	"Guns, blades, bombs... they all still exist. None of them work.",
	"Now every feud, every fight, every war is decided by a single hand.",
]
const UKURAN_GAMBAR := Vector2(192, 108)
const DETIK_PER_HURUF: float = 0.035
const JEDA_SETELAH_TEKS: float = 2.6
const FADE: float = 0.5

var _indeks: int = -1
var _mengetik: bool = false
var _tunggu_lanjut: float = 0.0
var _berganti: bool = false
var _selesai: bool = false
var _tween_ketik: Tween = null
var _tween_fade: Tween = null

@onready var _gambar: TextureRect = $Gambar
@onready var _subtitle: Label = $Subtitle
@onready var _hint: Label = $Hint


func _ready() -> void:
	get_viewport().size_changed.connect(_atur_ukuran)
	_atur_ukuran()
	_gambar.modulate.a = 0.0
	_subtitle.text = ""
	_lanjut()


func _atur_ukuran() -> void:
	# Skala bilangan bulat supaya piksel tetap tajam
	var layar := get_viewport_rect().size
	var k: float = maxf(1.0, floorf(minf(layar.x / UKURAN_GAMBAR.x, layar.y / UKURAN_GAMBAR.y)))
	_gambar.size = UKURAN_GAMBAR * k
	_gambar.position = ((layar - _gambar.size) * 0.5).floor()


func _process(delta: float) -> void:
	if _berganti or _selesai or _mengetik:
		return
	_tunggu_lanjut -= delta
	if _tunggu_lanjut <= 0.0:
		_lanjut()


func _unhandled_input(event: InputEvent) -> void:
	if _selesai or Transisi.sedang_transisi:
		return   # tombol yang di-spam saat transisi dari loading screen tidak ikut diproses
	var tekan: bool = event is InputEventKey and event.pressed and not event.echo
	if tekan and event.keycode == KEY_ESCAPE:
		_akhiri()
	elif (tekan and event.keycode in [KEY_SPACE, KEY_E, KEY_ENTER, KEY_KP_ENTER]) \
			or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		if _mengetik:
			_selesai_ketik()
		elif not _berganti:
			_lanjut()
	else:
		return
	get_viewport().set_input_as_handled()


func _lanjut() -> void:
	if _indeks + 1 >= PANEL.size():
		_akhiri()
		return
	_berganti = true
	if _tween_fade != null and _tween_fade.is_running():
		_tween_fade.kill()
	_tween_fade = create_tween()
	if _indeks >= 0:
		_tween_fade.tween_property(_gambar, "modulate:a", 0.0, FADE)
		_tween_fade.parallel().tween_property(_subtitle, "modulate:a", 0.0, FADE)
	_tween_fade.tween_callback(func() -> void:
		_indeks += 1
		_gambar.texture = PANEL[_indeks]
		_subtitle.text = TEKS[_indeks]
		_subtitle.visible_ratio = 0.0
		_subtitle.modulate.a = 1.0)
	_tween_fade.tween_property(_gambar, "modulate:a", 1.0, FADE)
	_tween_fade.tween_callback(_mulai_ketik)


func _mulai_ketik() -> void:
	_berganti = false
	_mengetik = true
	var jumlah_huruf: int = maxi(_subtitle.get_total_character_count(), 1)
	_tween_ketik = create_tween()
	_tween_ketik.tween_property(_subtitle, "visible_ratio", 1.0, jumlah_huruf * DETIK_PER_HURUF)
	_tween_ketik.tween_callback(_selesai_ketik)


func _selesai_ketik() -> void:
	if _tween_ketik != null and _tween_ketik.is_valid():
		_tween_ketik.kill()
	_subtitle.visible_ratio = 1.0
	_mengetik = false
	_tunggu_lanjut = JEDA_SETELAH_TEKS


func _akhiri() -> void:
	if _selesai:
		return
	_selesai = true
	if _tween_fade != null and _tween_fade.is_valid():
		_tween_fade.kill()
	if _tween_ketik != null and _tween_ketik.is_valid():
		_tween_ketik.kill()
	_hint.visible = false
	Transisi.pindah_ke_file(GameState.SCENE_PETA)
