extends Area2D
## Kristal di ruang Chance (pengganti lucky block). Melayang di atas alas; tekan E -> kristal retak & pecah,
## lalu melempar satu item acak ke lantai. Setelah item diambil, kembali ke peta.
## Kalung Malik: lewat GameState.undi_kalung_malik() (15%, maksimal sekali per run).

const SCENE_WORLD_ITEM: PackedScene = preload("res://src/overworld/interactables/world_item.tscn")
const SHEET_IDLE: Texture2D = preload("res://assets/sprites/chance/kristal_idle_sheet.png")
const SHEET_PECAH: Texture2D = preload("res://assets/sprites/chance/kristal_pecah_sheet.png")
const ALAS: Texture2D = preload("res://assets/sprites/chance/alas.png")
const DIR_ITEM: String = "res://data/items/"
const SKALA: float = 2.0
const DURASI_IDLE: Array[float] = [0.16, 0.16, 0.16, 0.16, 0.16, 0.16, 0.16, 0.16]
const DURASI_PECAH: Array[float] = [0.12, 0.12, 0.14, 0.06, 0.07, 0.07, 0.08, 0.09, 0.1]

@onready var promptLabel: Label = $InteractPrompt

var prompt: InteractPrompt = null
var playerInRange: bool = false
var playerBody: Node2D = null
var _sudahPecah: bool = false
var _visual: Node2D
var _kristal: AnimatedSprite2D
var _cahaya: PointLight2D


func _ready() -> void:
	promptLabel.visible = false
	var kotakLama := get_node_or_null("ColorRect")   # blok pink placeholder lama
	if kotakLama:
		kotakLama.visible = false
	_buatVisual()
	prompt = InteractPrompt.new()
	prompt.target = self
	add_child(prompt)
	body_entered.connect(_onBodyEntered)
	body_exited.connect(_onBodyExited)


func _buatVisual() -> void:
	# node ini di-scale di scene; visual dibuat di skala dunia supaya piksel tetap 2x2
	_visual = Node2D.new()
	_visual.scale = Vector2(1.0 / scale.x, 1.0 / scale.y)
	add_child(_visual)
	var alas := Sprite2D.new()
	alas.texture = ALAS
	alas.centered = false
	alas.scale = Vector2(SKALA, SKALA)
	alas.position = Vector2(-18, -14) * SKALA
	alas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_visual.add_child(alas)
	var badan := StaticBody2D.new()          # alas padat, pemain tidak bisa menembus
	var bentuk := CollisionShape2D.new()
	var kotak := RectangleShape2D.new()
	kotak.size = Vector2(32, 10) * SKALA
	bentuk.shape = kotak
	bentuk.position = Vector2(0, -2) * SKALA
	badan.add_child(bentuk)
	_visual.add_child(badan)

	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for d in [["idle", SHEET_IDLE, Vector2(32, 44), DURASI_IDLE, true], ["pecah", SHEET_PECAH, Vector2(48, 48), DURASI_PECAH, false]]:
		sf.add_animation(d[0])
		sf.set_animation_speed(d[0], 10.0)
		sf.set_animation_loop(d[0], d[4])
		var ukuran: Vector2 = d[2]
		var durasi: Array[float] = d[3]
		for i in durasi.size():
			var potong := AtlasTexture.new()
			potong.atlas = d[1]
			potong.region = Rect2(Vector2(i * ukuran.x, 0), ukuran)
			sf.add_frame(d[0], potong, durasi[i] * 10.0)
	_kristal = AnimatedSprite2D.new()
	_kristal.sprite_frames = sf
	_kristal.scale = Vector2(SKALA, SKALA)
	_kristal.position = Vector2(0, -30) * SKALA    # pusat kristal di atas alas
	_kristal.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_visual.add_child(_kristal)
	_kristal.play("idle")


func _onBodyEntered(body: Node2D) -> void:
	if body.is_in_group("player") and not _sudahPecah:
		playerInRange = true
		playerBody = body
		prompt.tampilkan("Interact")


func _onBodyExited(body: Node2D) -> void:
	if body == playerBody:
		playerInRange = false
		playerBody = null
		prompt.sembunyikan()


func _unhandled_input(event: InputEvent) -> void:
	if playerInRange and not _sudahPecah and event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		pecahkan()


func pecahkan() -> void:
	_sudahPecah = true
	playerInRange = false
	prompt.sembunyikan()
	set_deferred("monitoring", false)
	_kristal.play("pecah")
	await _kristal.animation_finished
	_kristal.visible = false
	var item := _pilihItem()
	if item == null:
		await get_tree().create_timer(1.0, false).timeout
		GameState.selesai_kejadian()
		return
	var itemDunia: WorldItem = SCENE_WORLD_ITEM.instantiate()
	itemDunia.item_data = item
	get_parent().add_child(itemDunia)
	var tujuan := global_position + Vector2(randf_range(-50, 50), 56)
	itemDunia.launch_from_chest(global_position + Vector2(0, -60), tujuan, 48.0, 0.45)
	await GameState.inventory_berubah
	await get_tree().create_timer(0.9, false).timeout
	GameState.selesai_kejadian()


## Item acak dari data/items. Kalung Malik hanya 15% dan sekali per run.
func _pilihItem() -> ItemData:
	var kalung := GameState.undi_kalung_malik()
	if kalung != null:
		return kalung
	var biasa: Array[ItemData] = []
	for f in DirAccess.get_files_at(DIR_ITEM):
		f = f.trim_suffix(".remap")
		if not f.ends_with(".tres"):
			continue
		var r := load(DIR_ITEM + f)
		if r is ItemData and r.id != GameState.ID_KALUNG:
			biasa.append(r)
	return biasa.pick_random() if not biasa.is_empty() else null
