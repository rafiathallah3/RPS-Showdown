extends TextureRect
## Memutar animasi on-use sebuah item sekali, lalu menghapus dirinya sendiri.
## Sheet dicari dari nama item: assets/sprites/items/<nama_item>_use_sheet.png (10 frame, 64x64).
## Jika sheet belum ada, putar_fallback_ikon() memutar efek pop + kilat ikon di arena.

const FOLDER: String = "res://assets/sprites/items/"
const UKURAN_FRAME: int = 64
const SKALA: int = 3
const DETIK_PER_FRAME: float = 0.08
const NAMA_NODE: String = "ItemUseFx"
## Nama tampilan di fight yang berbeda dari nama file gambarnya.
const ALIAS: Dictionary = {
	"hourglass": "broken_hourglass",
	"love_letter": "expired_love_letter",
	"expire_love_letter": "expired_love_letter",
	"rusty_knife": "rusted_knife",
	"ordals_phone": "ordals_phones",
}

var _jumlah_frame: int = 0
var _waktu: float = 0.0
var _mode_fallback: bool = false
var _tween_fallback: Tween = null


func _exit_tree() -> void:
	if _tween_fallback != null and _tween_fallback.is_running():
		_tween_fallback.kill()
	_tween_fallback = null


static func nama_node_sisi(is_pemain: bool) -> String:
	return "%s_%s" % [NAMA_NODE, "Player" if is_pemain else "Enemy"]


static var _cache_sheet: Dictionary = {}


static func cari_sheet(nama_item: String) -> Texture2D:
	var id: String = nama_item.to_lower().replace("'", "").replace("’", "").replace(" ", "_")
	if _cache_sheet.has(id):
		return _cache_sheet[id]
	var path: String = FOLDER + str(ALIAS.get(id, id)) + "_use_sheet.png"
	var tex: Texture2D = load(path) if ResourceLoader.exists(path) else null
	_cache_sheet[id] = tex
	return tex


## pusat = titik tengah animasi di dalam induk.
func putar(sheet: Texture2D, pusat: Vector2, is_pemain: bool = true) -> void:
	name = nama_node_sisi(is_pemain)
	_mode_fallback = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	size = Vector2.ONE * UKURAN_FRAME * SKALA
	position = (pusat - size * 0.5).round()
	flip_h = not is_pemain
	_jumlah_frame = floori(sheet.get_width() / float(UKURAN_FRAME))
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = Rect2(0, 0, UKURAN_FRAME, UKURAN_FRAME)
	texture = atlas


## Efek fallback saat item belum memiliki _use_sheet.png: pop ikon + kilat + naik & pudar.
func putar_fallback_ikon(ikon: Texture2D, pusat: Vector2, warna_aksen: Color, is_pemain: bool = true) -> void:
	name = nama_node_sisi(is_pemain)
	_mode_fallback = true
	set_process(false)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	texture = ikon
	size = Vector2(72.0, 72.0)
	position = (pusat - size * 0.5).round()
	pivot_offset = size * 0.5
	scale = Vector2(0.55, 0.55)
	modulate = warna_aksen.lightened(0.35)
	modulate.a = 0.0

	_tween_fallback = create_tween()
	_tween_fallback.set_parallel(true)
	_tween_fallback.tween_property(self, "scale", Vector2(1.22, 1.22), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween_fallback.tween_property(self, "modulate:a", 1.0, 0.08)
	_tween_fallback.tween_property(self, "position:y", position.y - 16.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween_fallback.chain().set_parallel(true)
	_tween_fallback.tween_property(self, "scale", Vector2(0.95, 0.95), 0.24)
	_tween_fallback.tween_property(self, "modulate:a", 0.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween_fallback.chain().tween_callback(queue_free)


func _process(delta: float) -> void:
	if _mode_fallback:
		return
	_waktu += delta
	var frame: int = floori(_waktu / DETIK_PER_FRAME)
	if frame >= _jumlah_frame or not (texture is AtlasTexture):
		queue_free()
		return
	(texture as AtlasTexture).region.position.x = frame * UKURAN_FRAME
