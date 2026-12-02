extends CanvasLayer
## Transisi layar global kotak 1:1 membesar & mengecil (autoload "Transisi").
## pindahKeFile / pindahKePacked: kotak membesar dari atas ke bawah -> ganti scene -> kotak mengecil untuk membuka scene.
## Selama transisi berjalan, overlay menahan klik mouse agar tidak ada input ganda.

const WARNA := Color(0.051, 0.043, 0.078, 1.0)       # warna gelap sama dengan background loading screen
const WARNA_TEPI := Color(0.18, 0.14, 0.28, 1.0)     # highlight tipis di tepi kotak saat animasi berjalan
const PATH_SHADER_KOTAK := "res://shaders/transisi_kotak.gdshader"
const JUMLAH_KOLOM: float = 16.0
const DURASI_TUTUP: float = 0.50
const DURASI_BUKA: float = 0.48

var sedangTransisi: bool = false

var _tirai: ColorRect
var _shaderKotak: Shader


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	if ResourceLoader.exists(PATH_SHADER_KOTAK):
		_shaderKotak = load(PATH_SHADER_KOTAK)

	_tirai = ColorRect.new()
	_tirai.color = WARNA
	_tirai.visible = false
	_tirai.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tirai.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_tirai)


func pindahKeFile(pathScene: String) -> void:
	if sedangTransisi:
		return
	await _jalankanTransisi(func() -> void:
		get_tree().change_scene_to_file(pathScene)
	)


func pindahKePacked(scene: PackedScene) -> void:
	if sedangTransisi:
		return
	await _jalankanTransisi(func() -> void:
		get_tree().change_scene_to_packed(scene)
	)


func _jalankanTransisi(tukarScene: Callable) -> void:
	sedangTransisi = true
	_tirai.mouse_filter = Control.MOUSE_FILTER_STOP
	_tirai.visible = true

	if _shaderKotak != null:
		await _transisiKotak(tukarScene)
	else:
		await _transisiFadeCadangan(tukarScene)

	_tirai.material = null
	_tirai.modulate.a = 1.0
	_tirai.visible = false
	_tirai.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sedangTransisi = false

	cekJumpscare()  # transisi selesai & scene baru sudah terlihat


## Mainkan jumpscare SEKALI, begitu scene tujuan (bukan loading screen) sudah terlihat.
## Aktif hanya kalau GameState.jumpscareTertunda = true (di-set dari main menu).
func cekJumpscare() -> void:
	if not GameState.jumpscareTertunda:
		return
	var sceneSekarang: Node = get_tree().current_scene
	if sceneSekarang == null or sceneSekarang.scene_file_path == GameState.SCENE_LOADING:
		return  # masih di loading screen, tunggu scene aslinya
	GameState.jumpscareTertunda = true
	GameState.mainkanJumpscare()


func _transisiKotak(tukarScene: Callable) -> void:
	var bahan := ShaderMaterial.new()
	bahan.shader = _shaderKotak
	bahan.set_shader_parameter("warna", WARNA)
	bahan.set_shader_parameter("warna_tepi", WARNA_TEPI)
	_perbaruiGrid(bahan)
	bahan.set_shader_parameter("membalik", false)
	bahan.set_shader_parameter("progress", 0.0)
	_tirai.modulate.a = 1.0
	_tirai.material = bahan

	var tweenTutup := create_tween()
	tweenTutup.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tweenTutup.tween_method(func(nilai: float) -> void: bahan.set_shader_parameter("progress", nilai), 0.0, 1.0, DURASI_TUTUP)
	await tweenTutup.finished

	tukarScene.call()
	await _tungguSceneSiap()

	_perbaruiGrid(bahan)
	bahan.set_shader_parameter("membalik", true)
	bahan.set_shader_parameter("progress", 0.0)
	var tweenBuka := create_tween()
	tweenBuka.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tweenBuka.tween_method(func(nilai: float) -> void: bahan.set_shader_parameter("progress", nilai), 0.0, 1.0, DURASI_BUKA)
	await tweenBuka.finished


func _transisiFadeCadangan(tukarScene: Callable) -> void:
	_tirai.material = null
	_tirai.modulate.a = 0.0
	var twKeluar := create_tween()
	twKeluar.tween_property(_tirai, "modulate:a", 1.0, 0.35)
	await twKeluar.finished

	tukarScene.call()
	await _tungguSceneSiap()

	var twMasuk := create_tween()
	twMasuk.tween_property(_tirai, "modulate:a", 0.0, 0.35)
	await twMasuk.finished


func _perbaruiGrid(bahan: ShaderMaterial) -> void:
	var ukuranLayar: Vector2 = get_viewport().get_visible_rect().size
	var jumlahBaris: float = maxf(1.0, round(JUMLAH_KOLOM * ukuranLayar.y / maxf(ukuranLayar.x, 1.0)))
	bahan.set_shader_parameter("cols", JUMLAH_KOLOM)
	bahan.set_shader_parameter("rows", jumlahBaris)


func _tungguSceneSiap() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
