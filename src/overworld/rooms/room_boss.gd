extends SquareRoomBase
## Ruangan boss: dibuka dari node boss / mini-boss di peta (GameState.masukRuangBos).
## Boss berdiri di tengah ruangan. Dekati dan tekan E -> dialog -> duel.
## Tidak ada pintu keluar: duel boss wajib.

## Tampilan ruangan per boss: judul, warna lantai, dinding, aksen, karpet.
const TEMA: Dictionary = {
	"valentine": {"judul": "Valentine's Chapel", "lantai": Color(0.17, 0.12, 0.14), "dinding": Color(0.09, 0.06, 0.08),
		"aksen": Color(0.78, 0.16, 0.24), "karpet": Color(0.38, 0.08, 0.12)},
	"cataclysm": {"judul": "Cataclysm's Den", "lantai": Color(0.14, 0.13, 0.10), "dinding": Color(0.07, 0.07, 0.06),
		"aksen": Color(0.66, 0.60, 0.48), "karpet": Color(0.24, 0.19, 0.13)},
	"deus": {"judul": "Deus' Tower", "lantai": Color(0.13, 0.12, 0.17), "dinding": Color(0.07, 0.06, 0.10),
		"aksen": Color(0.86, 0.66, 0.20), "karpet": Color(0.27, 0.14, 0.36)},
}

## Dialog sebelum duel. "b" = boss bicara, "p" = pemain bicara. Teks = key terjemahan (teks.csv).
const DIALOG: Dictionary = {
	"valentine": [
		["b", "Another wanderer, walking into my chapel without knocking."],
		["p", "I'm heading for the tower. You're standing in the way."],
		["b", "They all said that. I kept every letter they wrote. Never sent a single one."],
		["b", "Show me your hand, stranger. Win, and I'll walk the rest of the way with you."],
	],
	"cataclysm": [
		["b", "...You smell like ash and old paper."],
		["b", "Before the Wish, I ended cities. Now I am chained to a children's game."],
		["p", "Then play it like it still matters."],
		["b", "Heh. Lose, and I keep your bones. Win, and these claws are yours."],
	],
	"deus": [
		["b", "So. The little hand that climbed my tower."],
		["b", "I heard that child's wish. I rewrote this world. Every duel, every rule... is mine."],
		["p", "Then you can lose by your own rules."],
		["b", "Bold. Come, then. Rock, paper, scissors. Let us decide whose world this is."],
	],
}
## Baris tambahan kalau pemain memakai karakter yang sama dengan boss.
const DIALOG_CERMIN: String = "...A copy of me? How flattering. Let's see which one is real."

var _idBos: String = ""
var _npc: BossNpc
var _dialog: KotakDialog
var _sedangBicara: bool = false


func _ready() -> void:
	_idBos = GameState.bosAktif()
	if not TEMA.has(_idBos):
		_idBos = "valentine"                        # cadangan kalau scene dibuka langsung
	var tema: Dictionary = TEMA[_idBos]
	room_id = "boss_" + _idBos
	room_title = tema["judul"]
	floor_color = tema["lantai"]
	wall_color = tema["dinding"]
	accent_color = tema["aksen"]
	super._ready()

	var keluar := get_node_or_null("Interactables/RoomExit")
	if keluar:
		keluar.queue_free()
	_buatDekorasi(tema)

	_npc = BossNpc.new()
	_npc.idBos = _idBos
	_npc.position = Vector2(240, 190)
	$Interactables.add_child(_npc)

	_dialog = KotakDialog.new()
	add_child(_dialog)


## Dekorasi pixel art per boss (assets/sprites/boss_rooms/<boss>/), skala 2 seperti sprite karakter.
const DIR_DEKOR: String = "res://assets/sprites/boss_rooms/"
const SKALA: float = 2.0
const POS_PANGGUNG := Vector2(160, 132)     # panggung 80x44 px -> 160x88 unit, boss berdiri di atasnya


func _buatDekorasi(_tema: Dictionary) -> void:
	var dekor: Node2D = $Decor
	var dir := DIR_DEKOR + _idBos + "/"
	if _idBos == "deus":
		_gambar(dekor, dir + "sigil.png", Vector2(128, 250))
	# karpet dari pintu ke panggung (tile diulang ke bawah)
	var karpet := TextureRect.new()
	karpet.texture = load(dir + "karpet_tile.png")
	karpet.stretch_mode = TextureRect.STRETCH_TILE
	karpet.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	karpet.size = Vector2(24, (UKURAN_RUANG - 24.0 - 210.0) / SKALA)
	karpet.scale = Vector2(SKALA, SKALA)
	karpet.position = Vector2(216, 210)
	karpet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dekor.add_child(karpet)
	_gambar(dekor, dir + "panggung.png", POS_PANGGUNG)
	match _idBos:
		"valentine":
			for x in [118.0, 326.0]:
				_animasi(dekor, dir + "kandil_sheet.png", Vector2(18, 40), [0.11, 0.11, 0.11, 0.11], Vector2(x, 112), true)
			for d in [[Vector2(84, 300), 0], [Vector2(352, 268), 1], [Vector2(128, 392), 2], [Vector2(330, 400), 0], [Vector2(60, 160), 1]]:
				_gambar(dekor, dir + "surat_%d.png" % d[1], d[0])
		"cataclysm":
			for x in [112.0, 320.0]:
				_animasi(dekor, dir + "totem_sheet.png", Vector2(24, 44), [0.4, 0.15, 0.5, 0.15], Vector2(x, 100), true)
			for x in [48.0, 396.0]:
				_animasi(dekor, dir + "obor_sheet.png", Vector2(18, 28), [0.11, 0.11, 0.11, 0.11], Vector2(x, 56), true)
			_gambar(dekor, dir + "tulang.png", Vector2(40, 380))
			_gambar(dekor, dir + "tulang.png", Vector2(370, 330))
			for p in [Vector2(96, 260), Vector2(350, 420), Vector2(300, 250)]:
				_gambar(dekor, dir + "cakar.png", p)
		"deus":
			for x in [112.0, 328.0]:
				_animasi(dekor, dir + "anglo_sheet.png", Vector2(20, 36), [0.11, 0.11, 0.11, 0.11], Vector2(x, 112), true)


func _gambar(induk: Node, path: String, pos: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(path)
	s.centered = false
	s.scale = Vector2(SKALA, SKALA)
	s.position = pos
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	induk.add_child(s)
	return s


## Sprite beranimasi dari sheet horizontal. padat = beri tabrakan di kaki supaya tidak bisa ditembus.
func _animasi(induk: Node, path: String, ukuranFrame: Vector2, durasi: Array, pos: Vector2, padat: bool) -> void:
	var sheet: Texture2D = load(path)
	var frames := SpriteFrames.new()
	frames.set_animation_speed("default", 1.0)
	for i in durasi.size():
		var potong := AtlasTexture.new()
		potong.atlas = sheet
		potong.region = Rect2(i * ukuranFrame.x, 0, ukuranFrame.x, ukuranFrame.y)
		frames.add_frame("default", potong, durasi[i])
	var a := AnimatedSprite2D.new()
	a.sprite_frames = frames
	a.centered = false
	a.scale = Vector2(SKALA, SKALA)
	a.position = pos
	a.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	induk.add_child(a)
	a.play("default")
	a.frame = randi() % durasi.size()
	if padat:
		var badan := StaticBody2D.new()
		var bentuk := CollisionShape2D.new()
		var kotak := RectangleShape2D.new()
		kotak.size = Vector2(ukuranFrame.x * SKALA * 0.6, 14)
		bentuk.shape = kotak
		bentuk.position = pos + Vector2(ukuranFrame.x * SKALA / 2.0, ukuranFrame.y * SKALA - 8)
		badan.add_child(bentuk)
		induk.add_child(badan)


func _physics_process(delta: float) -> void:
	if _sedangBicara:
		_aturTargetAktif(null)
		return
	super._physics_process(delta)


## Dipanggil BossNpc saat pemain menekan E di dekatnya.
func mulaiBicara() -> void:
	if _sedangBicara:
		return
	_sedangBicara = true
	_pemain.bolehBergerak = false
	_dialog.mulai(_susunBaris())
	await _dialog.selesai
	_npc.tantang()
	await get_tree().create_timer(0.6, false).timeout   # ikut berhenti saat game di-pause
	GameState.mulaiPertarunganDariPeta(GameState.nodeBosAktif)


func _susunBaris() -> Array:
	var namaBos: String = GameState.DATA_BOS[_idBos]["nama"]
	var portraitBos := GameState.portraitKarakter(_idBos)
	var idPemain: String = GameState.karakterAktif
	var namaPemain: String = GameState.DATA_KARAKTER.get(idPemain, {}).get("nama", "You")
	var portraitPemain := GameState.portraitKarakter(idPemain)
	var hasil: Array = []
	for b in DIALOG[_idBos]:
		var bos: bool = b[0] == "b"
		hasil.append({"nama": namaBos if bos else namaPemain, "portrait": portraitBos if bos else portraitPemain,
			"teks": b[1], "kanan": not bos})
	if idPemain == _idBos:
		hasil.insert(1, {"nama": namaBos, "portrait": portraitBos, "teks": DIALOG_CERMIN, "kanan": false})
	return hasil
