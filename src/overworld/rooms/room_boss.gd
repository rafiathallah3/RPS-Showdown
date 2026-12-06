extends SquareRoomBase
## Ruangan boss: dibuka dari node boss / mini-boss di peta (GameState.masuk_ruang_bos).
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
	"hobo": {"judul": "Hobo's Camp", "lantai": Color(0.15, 0.13, 0.11), "dinding": Color(0.08, 0.07, 0.06),
		"aksen": Color(0.78, 0.42, 0.16), "karpet": Color(0.42, 0.32, 0.20)},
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
	"hobo": [
		["b", "Hey, hey! Mind the cardboard. That's my living room."],
		["p", "I'm just passing through."],
		["b", "Everybody's just passing through. Nobody ever stays for the soup."],
		["b", "Tell you what. Beat me at the hand game and keep walking. Lose, and you're washing my one good spoon."],
	],
}
## Baris tambahan kalau pemain memakai karakter yang sama dengan boss.
const DIALOG_CERMIN: String = "...A copy of me? How flattering. Let's see which one is real."

const SCENE_LOOT_CHEST: PackedScene = preload("res://src/overworld/interactables/loot_chest.tscn")
const LOOT_MINIBOSS: ItemPoolConfig = preload("res://data/config/chest_loot_miniboss.tres")
const DIR_DEKOR: String = "res://assets/sprites/boss_rooms/"
const SKALA: float = 2.0
const POS_PANGGUNG := Vector2(160, 132)  # panggung 80x44 px -> 160x88 unit, boss berdiri di atasnya

var _id_bos: String = ""
var _npc: BossNpc
var _dialog: KotakDialog
var _sedang_bicara: bool = false


func _ready() -> void:
	_id_bos = GameState.bos_aktif()
	if not TEMA.has(_id_bos):
		_id_bos = "valentine"  # cadangan kalau scene dibuka langsung
	var tema: Dictionary = TEMA[_id_bos]
	room_id = "boss_" + _id_bos
	room_title = tema["judul"]
	floor_color = tema["lantai"]
	wall_color = tema["dinding"]
	accent_color = tema["aksen"]
	super._ready()

	_buat_dekorasi(tema)

	if GameState.bos_ruang_sudah_kalah:
		# Mini-boss baru dikalahkan: boss hilang, pintu keluar tetap aktif, spawn 1 peti hadiah acak
		var peti: LootChest = SCENE_LOOT_CHEST.instantiate()
		peti.name = "BossRewardChest"
		peti.chest_id = "boss_reward_%s" % _id_bos
		peti.use_random_rarity_loot = true
		peti.randomize_position = true
		peti.loot_table = LOOT_MINIBOSS
		$Interactables.add_child(peti)
		_acak_posisi_semua_peti()
		tampilkan_toast(tr("VICTORY! LOOT THE CHEST AND REACH THE EXIT."))
		return

	var keluar := get_node_or_null("Interactables/RoomExit")
	if keluar:
		keluar.queue_free()

	_npc = BossNpc.new()
	_npc.id_bos = _id_bos
	_npc.position = Vector2(240, 190)
	$Interactables.add_child(_npc)

	_dialog = KotakDialog.new()
	add_child(_dialog)


func ambil_area_terlarang_peti() -> Array[Rect2]:
	var daftar: Array[Rect2] = super.ambil_area_terlarang_peti()
	# Hindari panggung boss & area obor/kandil di sekitarnya
	daftar.append(Rect2(104.0, 96.0, 272.0, 132.0))
	return daftar


func boleh_buka_inventory() -> bool:
	return not _sedang_bicara and super.boleh_buka_inventory()


func _buat_dekorasi(_tema: Dictionary) -> void:
	var dekor: Node2D = $Decor
	var dir := DIR_DEKOR + _id_bos + "/"
	if _id_bos == "deus":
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
	match _id_bos:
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
		"hobo":
			for x in [110.0, 330.0]:
				_animasi(dekor, dir + "tong_sheet.png", Vector2(18, 30), [0.11, 0.11, 0.11, 0.11], Vector2(x, 120), true)
			_gambar(dekor, dir + "troli.png", Vector2(44, 70))
			_gambar(dekor, dir + "sampah.png", Vector2(372, 56))
			_gambar(dekor, dir + "sampah.png", Vector2(30, 360))
			for d in [[dir + "koran.png", Vector2(90, 290)], [dir + "koran.png", Vector2(340, 380)], [dir + "koran.png", Vector2(300, 240)],
					[dir + "botol.png", Vector2(150, 400)], [dir + "botol.png", Vector2(390, 280)]]:
				_gambar(dekor, d[0], d[1])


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
func _animasi(induk: Node, path: String, ukuran_frame: Vector2, durasi: Array[float], pos: Vector2, padat: bool) -> void:
	if durasi.is_empty():
		return
	var sheet: Texture2D = load(path)
	var frames := SpriteFrames.new()
	frames.set_animation_speed("default", 1.0)
	for i in durasi.size():
		var potong := AtlasTexture.new()
		potong.atlas = sheet
		potong.region = Rect2(i * ukuran_frame.x, 0, ukuran_frame.x, ukuran_frame.y)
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
		kotak.size = Vector2(ukuran_frame.x * SKALA * 0.6, 14)
		bentuk.shape = kotak
		bentuk.position = pos + Vector2(ukuran_frame.x * SKALA / 2.0, ukuran_frame.y * SKALA - 8)
		badan.add_child(bentuk)
		induk.add_child(badan)


func _physics_process(delta: float) -> void:
	if _sedang_bicara:
		_atur_target_aktif(null)
		return
	super._physics_process(delta)


## Dipanggil BossNpc saat pemain menekan E di dekatnya.
func mulai_bicara() -> void:
	if _sedang_bicara:
		return
	_sedang_bicara = true
	_pemain.boleh_bergerak = false
	_dialog.mulai(_susun_baris())
	await _dialog.selesai
	if not is_inside_tree() or not is_instance_valid(_npc):
		return
	_npc.tantang()
	await get_tree().create_timer(0.6, false).timeout  # ikut berhenti saat game di-pause
	if not is_inside_tree():
		return
	GameState.mulai_pertarungan_dari_peta(GameState.node_bos_aktif)


func _susun_baris() -> Array[Dictionary]:
	var nama_bos: String = GameState.DATA_BOS.get(_id_bos, {}).get("nama", "Boss")
	var portrait_bos := GameState.portrait_karakter(_id_bos)
	var id_pemain: String = GameState.karakter_aktif
	var nama_pemain: String = GameState.DATA_KARAKTER.get(id_pemain, {}).get("nama", "You")
	var portrait_pemain := GameState.portrait_karakter(id_pemain)
	var hasil: Array[Dictionary] = []
	for b in DIALOG.get(_id_bos, []):
		var bos: bool = b[0] == "b"
		var id_pembicara: String = _id_bos if bos else id_pemain
		hasil.append({"nama": nama_bos if bos else nama_pemain, "portrait": portrait_bos if bos else portrait_pemain,
			"teks": b[1], "kanan": not bos, "flip_dasar": GameState.portrait_hadap_kiri(id_pembicara)})
	if id_pemain == _id_bos:
		hasil.insert(1, {"nama": nama_bos, "portrait": portrait_bos, "teks": DIALOG_CERMIN, "kanan": false,
			"flip_dasar": GameState.portrait_hadap_kiri(_id_bos)})
	return hasil
