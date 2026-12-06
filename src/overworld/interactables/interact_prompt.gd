class_name InteractPrompt
extends Node2D
## Prompt interaksi bergaya piksel: tombol [E] + label dalam gelembung kecil, melayang di atas objek.
## Dipakai Interactable dan Lucky Block. Ikut posisi objeknya tapi tidak ikut efek terang (modulate) objek.

const TEX_BUBBLE: Texture2D = preload("res://assets/ui/interact/bubble.png")
const TEX_POINTER: Texture2D = preload("res://assets/ui/interact/pointer.png")
const TEX_KEY: Texture2D = preload("res://assets/ui/interact/key.png")
const TEX_KEY_DOWN: Texture2D = preload("res://assets/ui/interact/key_down.png")
const FONT_PROMPT: FontFile = preload("res://assets/ui/interact/font_5x7.fnt")

const SKALA: float = 1.0  # 1 piksel gambar = 1 unit dunia (sama dengan benda di ruangan)
const JARAK: float = 20.0  # jarak ujung panah dari titik tengah objek
## Lantai bagian dalam ruangan (dinding 24 unit di tiap sisi ruangan 480x480)
const LANTAI := Rect2(28, 28, 424, 424)

var target: Node2D = null
var _waktu: float = 0.0
var _lebar: float = 0.0
var _tombol_tertekan: bool = false
var _isi: Node2D
var _gelembung: NinePatchRect
var _kunci: TextureRect
var _label: Label
var _panah: TextureRect


func _init() -> void:
	top_level = true
	z_index = 20
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	set_process(false)
	_isi = Node2D.new()
	_isi.scale = Vector2(SKALA, SKALA)
	add_child(_isi)
	_gelembung = NinePatchRect.new()
	_gelembung.texture = TEX_BUBBLE
	_gelembung.patch_margin_left = 2
	_gelembung.patch_margin_top = 2
	_gelembung.patch_margin_right = 2
	_gelembung.patch_margin_bottom = 2
	_gelembung.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_isi.add_child(_gelembung)
	_panah = _buat_gambar(TEX_POINTER)
	_kunci = _buat_gambar(TEX_KEY)
	_label = Label.new()
	_label.add_theme_font_override("font", FONT_PROMPT)
	_label.add_theme_font_size_override("font_size", 7)
	_label.add_theme_color_override("font_color", Color("c4b392"))
	_label.add_theme_color_override("font_shadow_color", Color("0f0d0c"))
	_label.add_theme_constant_override("shadow_offset_x", 1)
	_label.add_theme_constant_override("shadow_offset_y", 1)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_isi.add_child(_label)


func _buat_gambar(tex: Texture2D) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_isi.add_child(t)
	return t


func tampilkan(teks: String) -> void:
	_label.text = tr(teks).to_upper()
	var lebar_teks: float = _label.get_theme_font("font").get_string_size(_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x - 1.0
	_lebar = 18.0 + lebar_teks + 5.0
	_gelembung.size = Vector2(_lebar, 17)
	_gelembung.position = Vector2(-floorf(_lebar / 2.0), -20)
	_kunci.position = _gelembung.position + Vector2(2, 2)
	_label.position = _gelembung.position + Vector2(18, 5)
	_label.size = Vector2(lebar_teks + 2, 8)
	_panah.position = Vector2(-3, -4)
	_panah.flip_v = false
	_waktu = 0.0
	_tombol_tertekan = false
	_kunci.texture = TEX_KEY
	visible = true
	set_process(true)
	_ikuti()


func sembunyikan() -> void:
	visible = false
	set_process(false)


func _process(delta: float) -> void:
	if not visible:
		set_process(false)
		return
	_waktu += delta
	var tekan_sekarang := fmod(_waktu, 1.2) > 1.0
	if tekan_sekarang != _tombol_tertekan:
		_tombol_tertekan = tekan_sekarang
		_kunci.texture = TEX_KEY_DOWN if tekan_sekarang else TEX_KEY
	_ikuti()


## Batas lantai untuk gelembung prompt. Ruangan yang ukurannya bukan 480x480 (mis. Store Room)
## bisa menyediakan variabel `lantai_prompt: Rect2` sendiri.
func _lantai() -> Rect2:
	var ruang := get_tree().current_scene if is_inside_tree() else null
	if ruang != null and "lantai_prompt" in ruang:
		return ruang.get("lantai_prompt")
	return LANTAI


func _ikuti() -> void:
	var lantai := _lantai()
	var dasar: Vector2 = target.global_position if is_instance_valid(target) else global_position
	var naik: float = 1.0 if fmod(_waktu, 1.0) < 0.5 else 0.0
	var tinggi: float = 20.0 * SKALA
	# kalau tidak muat di atas objek (dekat dinding atas), tampilkan di bawahnya
	var di_bawah: bool = dasar.y - JARAK - tinggi < lantai.position.y
	var pos := Vector2(dasar.x, dasar.y + JARAK + naik * SKALA) if di_bawah else Vector2(dasar.x, dasar.y - JARAK - naik * SKALA)
	_gelembung.position.y = 3.0 if di_bawah else -20.0
	_kunci.position.y = _gelembung.position.y + 2.0
	_label.position.y = _gelembung.position.y + 5.0
	_panah.flip_v = di_bawah
	_panah.position.y = 0.0 if di_bawah else -4.0
	# geser badan gelembung supaya tetap di lantai; panah tetap menunjuk objek
	var kiri: float = pos.x + (-floorf(_lebar / 2.0)) * SKALA
	var kanan: float = kiri + _lebar * SKALA
	var geser: float = 0.0
	if kiri < lantai.position.x:
		geser = lantai.position.x - kiri
	elif kanan > lantai.end.x:
		geser = lantai.end.x - kanan
	_gelembung.position.x = -floorf(_lebar / 2.0) + roundf(geser / SKALA)
	_kunci.position.x = _gelembung.position.x + 2.0
	_label.position.x = _gelembung.position.x + 18.0
	global_position = pos.round()
