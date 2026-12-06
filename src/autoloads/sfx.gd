extends Node
## Pemutar SFX global (autoload "Sfx").
## Pemakaian: Sfx.mainkan("duel_shoot") atau Sfx.mainkan("duel_ronde_kalah", 0.25) untuk menunda 0,25 detik.
##
## Otomatis tanpa mengubah script lain:
## - hover & klik semua tombol (BaseButton) -> ui_hover / ui_klik / ui_konfirmasi / ui_batal
## - langkah kaki pemain (player.gd) -> langkah_1..3
## - tas dibuka / ditutup (inventory_ui.gd) -> tas_buka / tas_tutup
## - isi tas berubah saat tas terbuka -> tas_pasang_item
## - item dibuang dari tas ke lantai (sinyal item_dropped di inventory_ui) -> item_jatuh
## - karakter baru terbuka (GameState.karakter_terbuka) -> notif_karakter_baru
## - tombol yang dipilih lewat keyboard (panah / Tab) -> ui_hover; slider digeser -> ui_hover; bahasa diganti -> ui_klik
## - Esc untuk kembali dari panel setting / kredit / konfirmasi (main menu & pause) -> ui_batal
## - menu pause (autoload PauseMenu) dibuka / ditutup -> pause_buka / pause_tutup
## - menu pilih karakter (autoload KarakterMenu): pindah kartu / pilih / kartu terkunci -> pilih_geser / pilih_kunci / pilih_terkunci
## - item dipakai di duel (efek item_use_fx.gd muncul) -> duel_pakai_item

const FOLDER := "res://assets/audio/sfx/"
const JUMLAH_PEMUTAR := 12
const JARAK_LANGKAH := 46.0   # piksel dunia per langkah
## Volume dasar per SFX (dB). Yang tidak tercantum memakai 0 dB.
const VOLUME := {
	"ui_hover": -12.0, "ui_klik": -3.0, "ui_konfirmasi": -4.0, "ui_batal": -1.0,
	"langkah_1": -11.0, "langkah_2": -11.0, "langkah_3": -11.0,
	"duel_hitung_tik": -5.0, "tas_pasang_item": -4.0, "tas_tutup": -9.0,
	"item_jatuh": 3.0, "peta_pilih_node": 3.0, "duel_ronde_menang": 3.0, "kristal_retak": 3.0,
	"peti_buka": 4.0, "pintu_keluar": 3.0, "kristal_pecah": 4.0, "peta_lensa_recon": 4.0, "notif_karakter_baru": 4.0,
	"duel_pilih_tangan": 2.0, "duel_reveal": 4.0, "duel_kena_damage": 4.0,
	"pilih_geser": -4.0, "pilih_kunci": -2.0, "pilih_terkunci": -1.0,
	"pause_buka": -1.0, "pause_tutup": -2.0, "duel_pakai_item": 2.0,
}
## Kata di nama/teks tombol untuk memilih bunyi klik khusus.
const KATA_BATAL := ["back", "close", "cancel", "kembali", "tutup", "batal", "keluar", "exit", "quit", "resume", "lanjut"]
const KATA_KONFIRMASI := ["play", "start", "mulai", "confirm", "accept", "ok", "yes", "ya", "rematch", "again", "return to world"]

var _aliran: Dictionary = {}          # nama -> AudioStream
var _pemutar: Array[AudioStreamPlayer] = []
var _giliran := 0
var _frame_bunyi_khusus := -1         # frame terakhir ada SFX khusus (klik umum dilewati)
var _pemain: CharacterBody2D = null
var _jarak_jalan := 0.0
var _urutan_langkah := 0
var _inventory_terbuka := 0           # jumlah inventory_ui yang sedang tampil
var _frame_jatuh := -1                # frame terakhir item dibuang ke lantai (bunyi tas_pasang_item dilewati)
var _frame_navigasi := -10            # frame terakhir tombol arah / Tab ditekan (fokus pindah karena keyboard)
var _waktu_ui := 0                    # msec bunyi ui_ terakhir
var _waktu_slider := 0
# keadaan menu pilih karakter (dipantau, script KarakterMenu tidak diubah)
var _km_terlihat := false
var _km_pilihan: Variant = -1
var _km_menutup := false
var _km_goyang: Variant = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_physics_process(false)
	for i in JUMLAH_PEMUTAR:
		var p := AudioStreamPlayer.new()
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(p)
		_pemutar.append(p)
	var dir := DirAccess.open(FOLDER)
	if dir != null:
		for f in dir.get_files():
			var bersih := f.trim_suffix(".import").trim_suffix(".remap")
			if bersih.ends_with(".wav") and not _aliran.has(bersih.get_basename()):
				var s := load(FOLDER + bersih)
				if s is AudioStream:
					_aliran[bersih.get_basename()] = s
	get_tree().node_added.connect(_saat_node_ditambah)
	# autoload yang dimuat sebelum Sfx (PauseMenu, KarakterMenu, ...) sudah ada di tree: kaitkan tombolnya juga
	_kaitkan_yang_sudah_ada(get_tree().root)
	_kaitkan_pause()
	if Bahasa.has_signal("bahasa_berganti"):
		Bahasa.bahasa_berganti.connect(_saat_bahasa_berganti)
	if GameState.has_signal("karakter_terbuka"):
		GameState.karakter_terbuka.connect(func(_id: String) -> void: mainkan("notif_karakter_baru", 0.15))
	if GameState.has_signal("inventory_berubah"):
		GameState.inventory_berubah.connect(_saat_inventory_berubah)


## Putar SFX berdasarkan nama file (tanpa .wav). tunda dalam detik.
func mainkan(nama: String, tunda: float = 0.0, geser_nada: float = 0.0) -> void:
	if not _aliran.has(nama):
		push_warning("Sfx: tidak ada bunyi '%s'" % nama)
		return
	if not nama.begins_with("ui_"):
		_frame_bunyi_khusus = Engine.get_process_frames()
	else:
		_waktu_ui = Time.get_ticks_msec()
	if tunda > 0.0:
		await get_tree().create_timer(tunda, true, false, true).timeout
	var p := _pemutar[_giliran]
	_giliran = (_giliran + 1) % _pemutar.size()
	p.stream = _aliran[nama]
	p.volume_db = VOLUME.get(nama, 0.0)
	p.pitch_scale = 1.0 + (randf_range(-geser_nada, geser_nada) if geser_nada > 0.0 else 0.0)
	p.play()


# ---------------------------------------------------------------- otomatis

func _kaitkan_yang_sudah_ada(n: Node) -> void:
	for anak in n.get_children():
		if anak != self:
			_saat_node_ditambah(anak)
			_kaitkan_yang_sudah_ada(anak)


func _saat_node_ditambah(n: Node) -> void:
	if n is BaseButton:
		if n.has_meta("_sfx_bound"):
			return
		n.set_meta("_sfx_bound", true)
		var b := n as BaseButton
		b.mouse_entered.connect(_saat_tombol_dihover.bind(b))
		b.focus_entered.connect(_saat_tombol_difokus.bind(b))
		b.pressed.connect(_saat_tombol_ditekan.bind(b))
		return
	if n is Slider:
		if not n.has_meta("_sfx_bound"):
			n.set_meta("_sfx_bound", true)
			(n as Slider).value_changed.connect(_saat_slider_digeser.bind(n))
		return
	if n is CharacterBody2D:
		var skrip: Script = n.get_script()
		if skrip != null and skrip.resource_path.ends_with("overworld/player.gd"):
			_pemain = n
			_jarak_jalan = JARAK_LANGKAH * 0.6
			set_physics_process(true)
	elif n is TextureRect and n.get_script() != null and (n.get_script() as Script).resource_path.ends_with("combat/item_use_fx.gd"):
		mainkan("duel_pakai_item", 0.0, 0.04)
	elif n is InventoryUI:
		if n.has_meta("_sfx_inv_bound"):
			return
		n.set_meta("_sfx_inv_bound", true)
		n.set_meta("sfx_terbuka", false)
		(n as CanvasItem).visibility_changed.connect(_saat_tas_tampil_berubah.bind(n))
		if n.has_signal("item_dropped"):
			n.connect("item_dropped", _saat_item_dijatuhkan)


func _saat_tombol_dihover(b: BaseButton) -> void:
	if b.disabled or not b.is_visible_in_tree():
		return
	mainkan("ui_hover", 0.0, 0.04)


## Fokus pindah karena tombol arah / Tab (bukan karena mouse atau grab_focus dari script).
func _saat_tombol_difokus(b: BaseButton) -> void:
	if Engine.get_process_frames() - _frame_navigasi > 2:
		return
	if b.disabled or not b.is_visible_in_tree():
		return
	mainkan("ui_hover", 0.0, 0.04)


func _saat_slider_digeser(_nilai: float, s: Slider) -> void:
	if not s.has_focus():   # nilai diatur script (mis. saat panel dibuka), bukan digeser pemain
		return
	var sekarang := Time.get_ticks_msec()
	if sekarang - _waktu_slider < 70:
		return
	_waktu_slider = sekarang
	mainkan("ui_hover", 0.0, 0.03)


## Bahasa bisa diganti dengan klik (sudah berbunyi ui_klik) atau panah kiri/kanan (belum).
func _saat_bahasa_berganti(_kode: String) -> void:
	var mulai := Time.get_ticks_msec()
	await get_tree().process_frame
	await get_tree().process_frame
	if _waktu_ui < mulai:
		mainkan("ui_klik", 0.0, 0.05)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down") or event.is_action_pressed("ui_left") \
			or event.is_action_pressed("ui_right") or event.is_action_pressed("ui_focus_next") or event.is_action_pressed("ui_focus_prev"):
		_frame_navigasi = Engine.get_process_frames()
	var toggle_pause: bool = (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_P) \
		or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START)
	if event.is_action_pressed("ui_cancel") or toggle_pause:
		_saat_tombol_kembali(toggle_pause)


## Esc dari panel kedua (setting / kredit / konfirmasi) kembali ke panel utama.
## P / Start hanya berlaku di menu pause.
func _saat_tombol_kembali(toggle_pause: bool) -> void:
	var pm := get_node_or_null("/root/PauseMenu")
	if pm != null:
		var isi: CanvasItem = pm.get("isi")
		var ps: CanvasItem = pm.get("panel_setting")
		var py: CanvasItem = pm.get("panel_yakin")
		if isi != null and isi.visible:
			if not pm.get("_keluar_ke_menu") and ((ps != null and ps.visible) or (py != null and py.visible)):
				mainkan("ui_batal")
			return
	var scene := get_tree().current_scene
	if not toggle_pause and scene != null and scene.scene_file_path.ends_with("ui/main_menu.tscn"):
		for nama in ["panel_setting", "panel_kredit"]:
			var p: CanvasItem = scene.get(nama)
			if p != null and p.visible:
				mainkan("ui_batal")
				return


# ---------------------------------------------------------------- pause

func _kaitkan_pause() -> void:
	var pm := get_node_or_null("/root/PauseMenu")
	if pm == null:
		return
	var isi: CanvasItem = pm.get("isi")
	if isi != null:
		isi.visibility_changed.connect(_saat_pause_berubah.bind(isi))


func _saat_pause_berubah(isi: CanvasItem) -> void:
	if isi.visible:
		mainkan("pause_buka")
	elif not Transisi.sedang_transisi:   # keluar ke main menu: menu pause hilang di balik transisi, tanpa bunyi
		mainkan("pause_tutup")


# ---------------------------------------------------------------- pilih karakter

func _process(_delta: float) -> void:
	_pantau_karakter_menu()


func _pantau_karakter_menu() -> void:
	var km := get_node_or_null("/root/KarakterMenu")
	if km == null:
		return
	var menu: Control = km.get("_menu")
	if menu == null:
		return
	var terlihat := menu.visible
	var pilihan: Variant = km.get("_pilihan")
	var menutup: bool = km.get("_menutup") == true
	var goyang: Variant = km.get("_tween_goyang")
	if terlihat and _km_terlihat:
		if goyang != null and goyang != _km_goyang:
			mainkan("pilih_terkunci")
		elif menutup and not _km_menutup:
			mainkan("pilih_kunci")
		elif pilihan != _km_pilihan:
			mainkan("pilih_geser", 0.0, 0.05)
	_km_terlihat = terlihat
	_km_pilihan = pilihan
	_km_menutup = menutup
	_km_goyang = goyang

func _saat_tombol_ditekan(b: BaseButton) -> void:
	if not is_instance_valid(b):
		return
	var teks: String = (str(b.name) + " " + (b.text if b is Button else "")).to_lower()
	var frame := Engine.get_process_frames()
	await get_tree().process_frame
	if _frame_bunyi_khusus >= frame:   
		return
	for k in KATA_BATAL:
		if k in teks:
			mainkan("ui_batal"); return
	for k in KATA_KONFIRMASI:
		if teks.split(" ").has(k) or (" " in k and k in teks):
			mainkan("ui_konfirmasi"); return
	mainkan("ui_klik", 0.0, 0.05)

func _saat_tas_tampil_berubah(n: CanvasItem) -> void:
	var tadinya_terbuka: bool = n.get_meta("sfx_terbuka", false)
	if n.visible == tadinya_terbuka:
		return
	n.set_meta("sfx_terbuka", n.visible)
	if n.visible:
		_inventory_terbuka += 1
		mainkan("tas_buka")
	else:
		_inventory_terbuka = maxi(0, _inventory_terbuka - 1)
		mainkan("tas_tutup")


func _saat_inventory_berubah(_item: Variant) -> void:
	if _inventory_terbuka <= 0:
		return
	var frame := Engine.get_process_frames()
	await get_tree().process_frame
	if _frame_jatuh >= frame:   # item dibuang ke lantai: yang terdengar bunyi jatuh, bukan masuk tas
		return
	mainkan("tas_pasang_item", 0.0, 0.05)


func _saat_item_dijatuhkan(_item: Variant) -> void:
	_frame_jatuh = Engine.get_process_frames()
	mainkan("item_jatuh", 0.04, 0.06)


func _physics_process(delta: float) -> void:
	if _pemain == null or not is_instance_valid(_pemain) or not _pemain.is_inside_tree():
		_pemain = null
		set_physics_process(false)
		return
	var laju := _pemain.velocity.length()
	if laju < 1.0 or get_tree().paused:
		_jarak_jalan = JARAK_LANGKAH * 0.6   # langkah pertama cepat terdengar
		return
	_jarak_jalan += laju * delta
	if _jarak_jalan >= JARAK_LANGKAH:
		_jarak_jalan = 0.0
		_urutan_langkah = (_urutan_langkah + 1 + randi() % 2) % 3
		mainkan("langkah_%d" % (_urutan_langkah + 1), 0.0, 0.06)
