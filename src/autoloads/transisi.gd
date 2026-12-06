extends CanvasLayer
## Transisi layar global kotak 1:1 membesar & mengecil (autoload "Transisi").
## pindah_ke_file / pindah_ke_packed: kotak membesar dari atas ke bawah -> ganti scene -> kotak mengecil untuk membuka scene.
## Selama transisi berjalan, overlay menahan klik mouse agar tidak ada input ganda.

const WARNA := Color(0.051, 0.043, 0.078, 1.0)       # warna gelap sama dengan background loading screen
const WARNA_TEPI := Color(0.18, 0.14, 0.28, 1.0)     # highlight tipis di tepi kotak saat animasi berjalan
const PATH_SHADER_KOTAK := "res://shaders/transisi_kotak.gdshader"
const JUMLAH_KOLOM: float = 16.0
const DURASI_TUTUP: float = 0.50
const DURASI_BUKA: float = 0.48

var sedang_transisi: bool = false

var _tirai: ColorRect
## true setelah scene baru dipasang (separuh "membuka" transisi). Permintaan pindah dari scene BARU
## pada saat ini disimpan & dijalankan begitu transisi selesai, bukan dibuang. Dulu dibuang, sehingga
## mis. cutscene yang di-skip (Esc) saat transisi masih membuka jadi macet selamanya.
var _scene_sudah_ditukar: bool = false
var _tertunda: Callable = Callable()
var _bahan_kotak: ShaderMaterial


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	if ResourceLoader.exists(PATH_SHADER_KOTAK):
		var shader_kotak := load(PATH_SHADER_KOTAK) as Shader
		if shader_kotak != null:
			_bahan_kotak = ShaderMaterial.new()
			_bahan_kotak.shader = shader_kotak
			_bahan_kotak.set_shader_parameter("warna", WARNA)
			_bahan_kotak.set_shader_parameter("warna_tepi", WARNA_TEPI)

	_tirai = ColorRect.new()
	_tirai.color = WARNA
	_tirai.visible = false
	_tirai.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tirai.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_tirai)


func pindah_ke_file(path_scene: String) -> void:
	if path_scene.is_empty():
		return
	if sedang_transisi:
		_tunda(pindah_ke_file.bind(path_scene))
		return
	ResourceLoader.load_threaded_request(path_scene)
	await _jalankan_transisi(func() -> void:
		var packed := ResourceLoader.load_threaded_get(path_scene) as PackedScene
		var err := get_tree().change_scene_to_packed(packed) if packed != null else get_tree().change_scene_to_file(path_scene)
		if err != OK:
			push_error("Transisi: gagal membuka scene '%s' (%d)" % [path_scene, err])
	)


func pindah_ke_packed(scene: PackedScene) -> void:
	if scene == null:
		return
	if sedang_transisi:
		_tunda(pindah_ke_packed.bind(scene))
		return
	await _jalankan_transisi(func() -> void:
		var err := get_tree().change_scene_to_packed(scene)
		if err != OK:
			push_error("Transisi: gagal membuka PackedScene (%d)" % err)
	)


## Saat menutup (scene lama masih tampil): permintaan diabaikan, mencegah klik ganda.
## Saat membuka (scene baru sudah dipasang): simpan satu permintaan terakhir, jalankan setelah selesai.
func _tunda(permintaan: Callable) -> void:
	if _scene_sudah_ditukar:
		_tertunda = permintaan


## Dipakai KarakterMenu: true kalau scene baru sudah tampil di balik kotak transisi.
func scene_sudah_ditukar() -> bool:
	return _scene_sudah_ditukar


func _jalankan_transisi(tukar_scene: Callable) -> void:
	sedang_transisi = true
	_scene_sudah_ditukar = false
	_tertunda = Callable()
	_tirai.mouse_filter = Control.MOUSE_FILTER_STOP
	_tirai.visible = true

	if _bahan_kotak != null:
		await _transisi_kotak(tukar_scene)
	else:
		await _transisi_fade_cadangan(tukar_scene)

	_tirai.material = null
	_tirai.modulate.a = 1.0
	_tirai.visible = false
	_tirai.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sedang_transisi = false
	_scene_sudah_ditukar = false
	if _tertunda.is_valid():
		var berikut := _tertunda
		_tertunda = Callable()
		berikut.call()


func _transisi_kotak(tukar_scene: Callable) -> void:
	_perbarui_grid(_bahan_kotak)
	_bahan_kotak.set_shader_parameter("membalik", false)
	_bahan_kotak.set_shader_parameter("progress", 0.0)
	_tirai.modulate.a = 1.0
	_tirai.material = _bahan_kotak

	var tween_tutup := create_tween()
	tween_tutup.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween_tutup.tween_property(_bahan_kotak, "shader_parameter/progress", 1.0, DURASI_TUTUP)
	await tween_tutup.finished

	tukar_scene.call()
	_scene_sudah_ditukar = true
	await _tunggu_scene_siap()

	_perbarui_grid(_bahan_kotak)
	_bahan_kotak.set_shader_parameter("membalik", true)
	_bahan_kotak.set_shader_parameter("progress", 0.0)
	var tween_buka := create_tween()
	tween_buka.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween_buka.tween_property(_bahan_kotak, "shader_parameter/progress", 1.0, DURASI_BUKA)
	await tween_buka.finished


func _transisi_fade_cadangan(tukar_scene: Callable) -> void:
	_tirai.material = null
	_tirai.modulate.a = 0.0
	var tw_keluar := create_tween()
	tw_keluar.tween_property(_tirai, "modulate:a", 1.0, 0.35)
	await tw_keluar.finished

	tukar_scene.call()
	_scene_sudah_ditukar = true
	await _tunggu_scene_siap()

	var tw_masuk := create_tween()
	tw_masuk.tween_property(_tirai, "modulate:a", 0.0, 0.35)
	await tw_masuk.finished


func _perbarui_grid(bahan: ShaderMaterial) -> void:
	var ukuran_layar: Vector2 = get_viewport().get_visible_rect().size
	var jumlah_baris: float = maxf(1.0, round(JUMLAH_KOLOM * ukuran_layar.y / maxf(ukuran_layar.x, 1.0)))
	bahan.set_shader_parameter("cols", JUMLAH_KOLOM)
	bahan.set_shader_parameter("rows", jumlah_baris)


func _tunggu_scene_siap() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
