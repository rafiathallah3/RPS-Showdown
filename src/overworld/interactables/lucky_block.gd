extends Area2D

@onready var label_prompt: Label = get_node_or_null("InteractPrompt")

@export var event_delay: float = 1.0
@export var print_chances_on_ready: bool = true

var prompt: InteractPrompt = null
var pemain_di_area: bool = false
var _badan_pemain: Node2D = null
var sudah_terpicu: bool = false


# Daftar event Lucky Block (bobot otomatis dikonversi ke persentase)
func _ambil_daftar_event() -> Array[Dictionary]:
	return [
		{
			"id": "kick",
			"label": "KICKED FROM THE GAME!",
			# DEBUG: bobot sementara untuk pengujian battle
			"chance": 0,
		},
		{
			"id": "back_to_map",
			"label": "Returned to the world map.",
			# DEBUG: bobot sementara untuk pengujian battle
			"chance": 0,
		},
		{
			"id": "battle",
			"label": "AMBUSH! Turns into a battle!",
			# DEBUG: bobot sementara untuk pengujian battle
			"chance": 100,
		},
	]


func _ready() -> void:
	if label_prompt != null:
		label_prompt.visible = false  # label lama diganti prompt piksel

	prompt = InteractPrompt.new()
	prompt.target = self
	add_child(prompt)

	body_entered.connect(_saat_badan_masuk)
	body_exited.connect(_saat_badan_keluar)

	if print_chances_on_ready:
		_cetak_semua_peluang()


## Mengembalikan persentase (0..100) untuk satu event berdasarkan total bobot.
func hitung_persen_event(ev: Dictionary) -> float:
	var daftar_event: Array[Dictionary] = _ambil_daftar_event()
	var total: float = 0.0
	for item in daftar_event:
		total += maxf(float(item.get("chance", 0.0)), 0.0)

	var saat_ini: float = maxf(float(ev.get("chance", 0.0)), 0.0)
	if total <= 0.0:
		return 100.0 / float(maxi(daftar_event.size(), 1))
	return (saat_ini / total) * 100.0


func _cetak_semua_peluang() -> void:
	var daftar_event: Array[Dictionary] = _ambil_daftar_event()
	print("[LuckyBlock] Persentase per event:")
	for ev in daftar_event:
		print("  - %s: %.1f%% (chance=%.1f) | %s" % [
			str(ev.get("id", "")),
			hitung_persen_event(ev),
			float(ev.get("chance", 0.0)),
			str(ev.get("label", "")),
		])


func _saat_badan_masuk(badan: Node2D) -> void:
	if sudah_terpicu:
		return
	if badan.is_in_group("player"):
		pemain_di_area = true
		_badan_pemain = badan
		if prompt != null:
			prompt.tampilkan("Interact")


func _saat_badan_keluar(badan: Node2D) -> void:
	if badan == _badan_pemain:
		pemain_di_area = false
		_badan_pemain = null
		if prompt != null:
			prompt.sembunyikan()


func _unhandled_input(event: InputEvent) -> void:
	if not sudah_terpicu and pemain_di_area and event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		picu_lucky_block()


func picu_lucky_block() -> void:
	if sudah_terpicu:
		return
	sudah_terpicu = true
	pemain_di_area = false
	if prompt != null:
		prompt.sembunyikan()
	set_deferred("monitoring", false)
	if is_instance_valid(_badan_pemain) and "boleh_bergerak" in _badan_pemain:
		_badan_pemain.set("boleh_bergerak", false)

	var terpilih: Dictionary = _pilih_event_acak()
	var id_terpilih: String = str(terpilih.get("id", "back_to_map"))
	var persen: float = hitung_persen_event(terpilih)

	print("[LuckyBlock] Hasil '%s' (%.1f%%): %s" % [
		id_terpilih,
		persen,
		str(terpilih.get("label", "")),
	])

	if event_delay > 0.0:
		await get_tree().create_timer(event_delay, false).timeout
		if not is_inside_tree():
			return

	_jalankan_event(id_terpilih)


func _pilih_event_acak() -> Dictionary:
	var daftar_event: Array[Dictionary] = _ambil_daftar_event()
	if daftar_event.is_empty():
		return {"id": "back_to_map", "label": "Returned to the world map.", "chance": 100.0}

	var total: float = 0.0
	for ev in daftar_event:
		total += maxf(float(ev.get("chance", 0.0)), 0.0)

	if total <= 0.0:
		return daftar_event[randi() % daftar_event.size()]

	var lempar: float = randf_range(0.0, total)
	var akumulasi: float = 0.0
	for ev in daftar_event:
		akumulasi += maxf(float(ev.get("chance", 0.0)), 0.0)
		if lempar <= akumulasi:
			return ev

	return daftar_event[daftar_event.size() - 1]


func _jalankan_event(id_event: String) -> void:
	match id_event:
		"kick":
			get_tree().quit()

		"back_to_map":
			GameState.selesai_kejadian()

		"battle":
			var id_pertarungan: String = GameState.id_lawan_aktif
			if id_pertarungan == "":
				id_pertarungan = "node_%d" % GameState.node_saat_ini
			var pos_kembali: Vector2 = _badan_pemain.global_position if is_instance_valid(_badan_pemain) else Vector2.ZERO
			GameState.mulai_pertarungan(id_pertarungan, "Lucky Block Ambush", pos_kembali)

		_:
			GameState.selesai_kejadian()
