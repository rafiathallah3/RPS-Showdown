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
var _tungguLanjut: float = 0.0
var _berganti: bool = false
var _selesai: bool = false
var _tweenKetik: Tween

@onready var _gambar: TextureRect = $Gambar
@onready var _subtitle: Label = $Subtitle
@onready var _hint: Label = $Hint


func _ready() -> void:
	get_viewport().size_changed.connect(_aturUkuran)
	_aturUkuran()
	_gambar.modulate.a = 0.0
	_subtitle.text = ""
	_lanjut()


func _aturUkuran() -> void:
	# skala bilangan bulat supaya pikselnya tetap tajam
	var layar := get_viewport_rect().size
	var k: float = maxf(1.0, floorf(minf(layar.x / UKURAN_GAMBAR.x, layar.y / UKURAN_GAMBAR.y)))
	_gambar.size = UKURAN_GAMBAR * k
	_gambar.position = ((layar - _gambar.size) * 0.5).floor()


func _process(delta: float) -> void:
	if _berganti or _selesai or _mengetik:
		return
	_tungguLanjut -= delta
	if _tungguLanjut <= 0.0:
		_lanjut()


func _unhandled_input(event: InputEvent) -> void:
	if _selesai:
		return
	var tekan: bool = event is InputEventKey and event.pressed and not event.echo
	if tekan and event.keycode == KEY_ESCAPE:
		_akhiri()
	elif (tekan and event.keycode in [KEY_SPACE, KEY_E, KEY_ENTER, KEY_KP_ENTER]) \
			or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		if _mengetik:
			_selesaiKetik()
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
	var t := create_tween()
	if _indeks >= 0:
		t.tween_property(_gambar, "modulate:a", 0.0, FADE)
		t.parallel().tween_property(_subtitle, "modulate:a", 0.0, FADE)
	t.tween_callback(func() -> void:
		_indeks += 1
		_gambar.texture = PANEL[_indeks]
		_subtitle.text = TEKS[_indeks]
		_subtitle.visible_ratio = 0.0
		_subtitle.modulate.a = 1.0)
	t.tween_property(_gambar, "modulate:a", 1.0, FADE)
	t.tween_callback(_mulaiKetik)


func _mulaiKetik() -> void:
	_berganti = false
	_mengetik = true
	_tweenKetik = create_tween()
	_tweenKetik.tween_property(_subtitle, "visible_ratio", 1.0, TEKS[_indeks].length() * DETIK_PER_HURUF)
	_tweenKetik.tween_callback(_selesaiKetik)


func _selesaiKetik() -> void:
	if _tweenKetik != null and _tweenKetik.is_valid():
		_tweenKetik.kill()
	_subtitle.visible_ratio = 1.0
	_mengetik = false
	_tungguLanjut = JEDA_SETELAH_TEKS


func _akhiri() -> void:
	if _selesai:
		return
	_selesai = true
	_hint.visible = false
	Transisi.pindahKeFile(GameState.SCENE_DUNIA)
