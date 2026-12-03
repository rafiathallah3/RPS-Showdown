extends TextureRect
## Memutar animasi on-use sebuah item sekali, lalu menghapus dirinya sendiri.
## Sheet dicari dari nama item: assets/sprites/items/<nama_item>_use_sheet.png (10 frame, 64x64).
## Item tanpa sheet dilewati, jadi item baru cukup ditambah gambarnya saja.

const FOLDER: String = "res://assets/sprites/items/"
const UKURAN_FRAME: int = 64
const SKALA: int = 3
const DETIK_PER_FRAME: float = 0.08
const NAMA_NODE: String = "ItemUseFx"
## Nama tampilan di fight yang berbeda dari nama file gambarnya.
const ALIAS: Dictionary = {
	"hourglass": "broken_hourglass",
	"love_letter": "expired_love_letter",
	"rusty_knife": "rusted_knife",
}

var _jumlah_frame: int = 0
var _waktu: float = 0.0


static func cari_sheet(nama_item: String) -> Texture2D:
	var id: String = nama_item.to_lower().replace("'", "").replace("’", "").replace(" ", "_")
	var path: String = FOLDER + str(ALIAS.get(id, id)) + "_use_sheet.png"
	return load(path) if ResourceLoader.exists(path) else null


## pusat = titik tengah animasi di dalam induk.
func putar(sheet: Texture2D, pusat: Vector2) -> void:
	name = NAMA_NODE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	size = Vector2.ONE * UKURAN_FRAME * SKALA
	position = (pusat - size * 0.5).round()
	_jumlah_frame = floori(sheet.get_width() / float(UKURAN_FRAME))
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = Rect2(0, 0, UKURAN_FRAME, UKURAN_FRAME)
	texture = atlas


func _process(delta: float) -> void:
	_waktu += delta
	var frame: int = floori(_waktu / DETIK_PER_FRAME)
	if frame >= _jumlah_frame or not (texture is AtlasTexture):
		queue_free()
		return
	(texture as AtlasTexture).region.position.x = frame * UKURAN_FRAME
