extends Node
## Pemutar musik latar / OST global (autoload "Musik").
## Lagu dipilih otomatis dari scene yang sedang aktif, tanpa mengubah script lain:
## - main menu (dan cutscene pembuka sesudahnya)  -> MainMenu
## - peta node + ruangan eksplorasi (gang, atap, tutorial, ruang bos, chance) -> MapNode
## - Abandoned Shop + toko barter (barter_shop.gd)                  -> Shop
## - duel (fighting.tscn) melawan lawan biasa / mini-boss          -> Duel
## - duel melawan Deus (bos akhir)                                  -> Deus
## - duel melawan Malik W (setelah kalung dihancurkan)             -> MalikW
## - intro logo & layar akhir run -> musik memudar hilang
## Pindah antar scene dengan lagu yang sama (mis. peta -> ruangan -> peta) tidak mengulang lagu dari awal.
## Pemakaian manual (opsional): Musik.putar("duel"), Musik.berhenti().
##
## Volume terpisah MUSIK & SFX (juga tanpa mengubah script/scene menu):
## - membuat bus audio "Musik" dan "SFX" (keduanya mengalir ke Master)
## - musik diputar di bus "Musik"; semua pemutar suara lain (autoload Sfx, jumpscare, dll.) dipindah ke bus "SFX"
## - di panel Settings main menu & pause: baris VOLUME menjadi MUSIK, dan baris SFX ditambahkan di bawahnya
## - nilai disimpan di user://audio.cfg

const FOLDER := "res://assets/audio/music/"
const LAGU := {
	"menu": "Roshambo-MainMenuOSTReviseVersion.mp3",
	"peta": "Roshambo-MapOST.mp3",
	"toko": "Roshambo-ShopOST.mp3",
	"duel": "Roshambo-DuelOST.mp3",
	"deus": "DeusBattleOST.mp3",
	"malik": "MalikBattleOST.mp3",
}
const VOLUME_DB := -7.0        # volume dasar musik (di bawah SFX)
const SENYAP_DB := -60.0
const LAMA_PUDAR := 1.0        # detik crossfade antar lagu

const TETAP := "<tetap>"       # scene peralihan: biarkan lagu yang sedang jalan
const SCENE_LAGU := {
	"res://src/ui/intro.tscn": "",
	"res://src/ui/main_menu.tscn": "menu",
	"res://src/ui/opening_cutscene.tscn": TETAP,
	"res://src/ui/loading_screen.tscn": TETAP,
	"res://src/ui/akhir_run.tscn": "",
	"res://src/overworld/city_map_nodes.tscn": "peta",
	"res://src/overworld/rooms/room_abandoned_shop.tscn": "toko",
	"res://src/overworld/rooms/room_store.tscn": "toko",
	"res://sandbox/test_shop.tscn": "toko",
}
const SKRIP_TOKO := "sandbox/barter_shop.gd"

const BUS_MUSIK := &"Musik"
const BUS_SFX := &"SFX"
const FILE_AUDIO := "user://audio.cfg"
const MENU_UTAMA := "res://src/ui/main_menu.tscn"
const TEKS := {"en": {"musik": "MUSIC", "sfx": "SFX"}, "id": {"musik": "MUSIK", "sfx": "SFX"}}

var volume_musik := 1.0     # 0..1 (linear), diatur slider MUSIK
var volume_sfx := 1.0       # 0..1 (linear), diatur slider SFX
var _slider_musik: Array[HSlider] = []
var _slider_sfx: Array[HSlider] = []
var _label_musik: Array[Label] = []
var _label_sfx: Array[Label] = []

var _pemutar: Array[AudioStreamPlayer] = []
var _aktif := 0
var _lagu_kini := ""
var _scene_kini: Node = null
var _toko_terbuka: Array[Node] = []
var _toko_tampil := false                    # ada toko barter yang sedang KELIHATAN
var _tween: Tween = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS     # musik tetap jalan saat game di-pause
	_siapkan_bus()
	_muat_volume()
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		p.bus = BUS_MUSIK
		p.volume_db = SENYAP_DB
		add_child(p)
		_pemutar.append(p)
	get_tree().node_added.connect(_saat_node_ditambah)
	_alihkan_pemutar_yang_ada(get_tree().root)
	Bahasa.bahasa_berganti.connect(func(_k: String) -> void: _perbarui_label())
	_pasang_slider_pause.call_deferred()
	add_child(preload("res://src/autoloads/suara_ketik.gd").new())   # bunyi "bo-bo-bo" subtitle
	add_child(preload("res://src/ui/kulit_toko.gd").new())          # tampilan pixel art Barter Shop
	add_child(preload("res://src/ui/kulit_upgrader.gd").new())      # tampilan pixel art Item Upgrader


func _exit_tree() -> void:
	# lepas stream saat game ditutup supaya tidak ada resource yang tertinggal
	if _tween != null and _tween.is_valid():
		_tween.kill()
	for p in _pemutar:
		p.stop()
		p.stream = null


func _process(_delta: float) -> void:
	var s := get_tree().current_scene
	if s != _scene_kini:
		_scene_kini = s
		_perbarui()
		if s != null and s.scene_file_path == MENU_UTAMA:
			_pasang_slider_menu.call_deferred(s)
	if not _toko_terbuka.is_empty():
		# toko bisa disembunyikan tanpa dihapus (Store Room menyimpan overlay-nya)
		var sisa: Array[Node] = []
		var tampil := false
		for n in _toko_terbuka:
			if is_instance_valid(n) and n.is_inside_tree():
				sisa.append(n)
				if (n as CanvasItem).is_visible_in_tree():
					tampil = true
		_toko_terbuka = sisa
		if tampil != _toko_tampil:
			_toko_tampil = tampil
			_perbarui()
	elif _toko_tampil:
		_toko_tampil = false
		_perbarui()


## Lagu untuk keadaan sekarang ("" = senyap, TETAP = jangan ganti).
func lagu_saat_ini() -> String:
	if _toko_tampil:
		return "toko"
	if _scene_kini == null:
		return TETAP
	var jalur := _scene_kini.scene_file_path
	if jalur == GameState.SCENE_BERTARUNG:
		return _lagu_duel()
	if SCENE_LAGU.has(jalur):
		return SCENE_LAGU[jalur]
	if jalur.begins_with("res://src/overworld/"):
		return "peta"
	return TETAP


func _lagu_duel() -> String:
	if GameState.id_lawan_aktif == GameState.ID_DUEL_MALIK or GameState.tipe_lawan_aktif == "malik":
		return "malik"
	if GameState.karakter_lawan_aktif == "deus" or GameState.tipe_lawan_aktif == "final_boss":
		return "deus"
	return "duel"


func _perbarui() -> void:
	var nama := lagu_saat_ini()
	if nama == TETAP:
		return
	if nama == "":
		berhenti()
	else:
		putar(nama)


func putar(nama: String) -> void:
	if nama == _lagu_kini or not LAGU.has(nama):
		return
	var stream := load(FOLDER + str(LAGU[nama])) as AudioStream
	if stream == null:
		push_warning("Musik: file tidak ditemukan untuk '%s'" % nama)
		return
	if "loop" in stream:
		stream.set("loop", true)
	_lagu_kini = nama
	var lama := _pemutar[_aktif]
	_aktif = 1 - _aktif
	var baru := _pemutar[_aktif]
	baru.stop()
	baru.stream = stream
	baru.volume_db = SENYAP_DB
	baru.play()
	_pudar(lama, baru)


func berhenti() -> void:
	if _lagu_kini == "":
		return
	_lagu_kini = ""
	_pudar(_pemutar[_aktif], null)


func _pudar(keluar: AudioStreamPlayer, masuk: AudioStreamPlayer) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	for p in _pemutar:                      # sisa crossfade sebelumnya yang terpotong
		if p != keluar and p != masuk:
			p.stop()
	_tween = create_tween().set_parallel(true)
	if keluar != null and keluar.playing:
		_tween.tween_property(keluar, "volume_db", SENYAP_DB, LAMA_PUDAR)
	if masuk != null:
		_tween.tween_property(masuk, "volume_db", VOLUME_DB, LAMA_PUDAR * 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	_tween.chain().tween_callback(func() -> void:
		if keluar != null and keluar != _pemutar[_aktif]:
			keluar.stop()
		elif keluar != null and masuk == null:
			keluar.stop())


func _saat_node_ditambah(n: Node) -> void:
	if n is AudioStreamPlayer or n is AudioStreamPlayer2D or n is AudioStreamPlayer3D:
		_alihkan_ke_sfx.call_deferred(n)       # tunggu sampai bus-nya diatur pemiliknya
		return
	if not (n is Control):
		return
	var skrip: Script = n.get_script()
	if skrip != null and skrip.resource_path.ends_with(SKRIP_TOKO) and not _toko_terbuka.has(n):
		_toko_terbuka.append(n)       # dicek di _process (perlu tahu kelihatan atau tidak)


# ---------------------------------------------------------------- volume MUSIK & SFX

func _siapkan_bus() -> void:
	for nama in [BUS_MUSIK, BUS_SFX]:
		if AudioServer.get_bus_index(nama) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, nama)
			AudioServer.set_bus_send(i, &"Master")


## Semua pemutar suara selain milik Musik yang masih di bus Master dipindah ke bus SFX.
func _alihkan_ke_sfx(n: Node) -> void:
	if not is_instance_valid(n) or n.get_parent() == self:
		return
	if StringName(n.get("bus")) == &"Master":
		n.set("bus", BUS_SFX)


func _alihkan_pemutar_yang_ada(n: Node) -> void:
	for anak in n.get_children():
		if anak is AudioStreamPlayer or anak is AudioStreamPlayer2D or anak is AudioStreamPlayer3D:
			_alihkan_ke_sfx(anak)
		_alihkan_pemutar_yang_ada(anak)


func atur_volume_musik(nilai: float, simpan: bool = true) -> void:
	volume_musik = clampf(nilai, 0.0, 1.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BUS_MUSIK), linear_to_db(maxf(volume_musik, 0.0001)))
	AudioServer.set_bus_mute(AudioServer.get_bus_index(BUS_MUSIK), volume_musik <= 0.001)
	_samakan_slider()
	if simpan:
		_simpan_volume()


func atur_volume_sfx(nilai: float, simpan: bool = true) -> void:
	volume_sfx = clampf(nilai, 0.0, 1.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BUS_SFX), linear_to_db(maxf(volume_sfx, 0.0001)))
	AudioServer.set_bus_mute(AudioServer.get_bus_index(BUS_SFX), volume_sfx <= 0.001)
	_samakan_slider()
	if simpan:
		_simpan_volume()


func _muat_volume() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(FILE_AUDIO) == OK:
		volume_musik = float(cfg.get_value("volume", "musik", 1.0))
		volume_sfx = float(cfg.get_value("volume", "sfx", 1.0))
	atur_volume_musik(volume_musik, false)
	atur_volume_sfx(volume_sfx, false)


func _simpan_volume() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("volume", "musik", volume_musik)
	cfg.set_value("volume", "sfx", volume_sfx)
	cfg.save(FILE_AUDIO)


func _samakan_slider() -> void:
	for s in _slider_musik:
		if is_instance_valid(s) and not is_equal_approx(s.value, volume_musik):
			s.set_value_no_signal(volume_musik)
	for s in _slider_sfx:
		if is_instance_valid(s) and not is_equal_approx(s.value, volume_sfx):
			s.set_value_no_signal(volume_sfx)


func _perbarui_label() -> void:
	var t: Dictionary = TEKS.get(Bahasa.kode, TEKS["en"])
	for l in _label_musik:
		if is_instance_valid(l):
			l.text = t["musik"]
	for l in _label_sfx:
		if is_instance_valid(l):
			l.text = t["sfx"]


## Slider VOLUME bawaan diambil alih jadi slider MUSIK: sambungan lama (yang mengatur bus Master) dilepas.
func _ambil_alih_slider(slider: HSlider, label: Label, pemilik: Object) -> void:
	for c in slider.value_changed.get_connections():
		var cb: Callable = c["callable"]
		if cb.get_object() == pemilik:
			slider.value_changed.disconnect(cb)
	AudioServer.set_bus_volume_db(0, 0.0)                  # Master kembali normal; volume diatur per bus
	slider.value_changed.connect(atur_volume_musik)
	slider.set_value_no_signal(volume_musik)
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_slider_musik.append(slider)
	_label_musik.append(label)


## Salinan node ikut membawa metadata penanda dari autoload Sfx; dibuang supaya salinan tetap diberi suara.
func _bersihkan_penanda(n: Node) -> void:
	for m in ["_sfx_bound", "_sfx_terkait"]:
		if n.has_meta(m):
			n.remove_meta(m)
	for anak in n.get_children():
		_bersihkan_penanda(anak)


func _daftarkan_slider_sfx(slider: HSlider, label: Label) -> void:
	for c in slider.value_changed.get_connections():         # salinan tidak boleh membawa sambungan lama
		var cb: Callable = c["callable"]
		var o := cb.get_object()
		if o != null and o != Sfx:
			slider.value_changed.disconnect(cb)
	slider.value_changed.connect(atur_volume_sfx)
	slider.set_value_no_signal(volume_sfx)
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_slider_sfx.append(slider)
	_label_sfx.append(label)


## Main menu: baris dalam VBox; baris SFX = salinan baris VOLUME, jarak antarbaris dirapatkan supaya muat di panel.
func _pasang_slider_menu(menu: Node) -> void:
	if not is_instance_valid(menu):
		return
	var vbox := menu.get_node_or_null("SettingsPanel/Margin/VBox") as VBoxContainer
	var baris := menu.get_node_or_null("SettingsPanel/Margin/VBox/VolumeRow") as HBoxContainer
	if vbox == null or baris == null or vbox.has_node("SfxRow"):
		return
	var slider := baris.get_node("VolumeSlider") as HSlider
	_ambil_alih_slider(slider, baris.get_node("VolumeLabel") as Label, menu)
	var baru := baris.duplicate(Node.DUPLICATE_GROUPS | Node.DUPLICATE_SCRIPTS) as HBoxContainer
	baru.name = "SfxRow"
	_bersihkan_penanda(baru)
	vbox.add_child(baru)
	vbox.move_child(baru, baris.get_index() + 1)
	vbox.add_theme_constant_override("separation", 6)
	_daftarkan_slider_sfx(baru.get_node("VolumeSlider") as HSlider, baru.get_node("VolumeLabel") as Label)
	_perbarui_label()


## Pause menu: posisi absolut; baris setelah VOLUME digeser turun supaya ada tempat untuk SFX.
func _pasang_slider_pause() -> void:
	var pm := get_node_or_null("/root/PauseMenu")
	if pm == null:
		return
	var panel := pm.get_node_or_null("Root/SettingsPanel") as Control
	if panel == null or panel.has_node("SfxSlider"):
		return
	var slider := panel.get_node("VolumeSlider") as HSlider
	var label := panel.get_node("VolumeLabel") as Label
	_ambil_alih_slider(slider, label, pm)
	var s_baru := slider.duplicate(Node.DUPLICATE_GROUPS | Node.DUPLICATE_SCRIPTS) as HSlider
	var l_baru := label.duplicate(Node.DUPLICATE_GROUPS | Node.DUPLICATE_SCRIPTS) as Label
	s_baru.name = "SfxSlider"
	l_baru.name = "SfxLabel"
	_bersihkan_penanda(s_baru)
	panel.add_child(l_baru)
	panel.add_child(s_baru)
	panel.move_child(l_baru, label.get_index() + 1)
	panel.move_child(s_baru, l_baru.get_index() + 1)
	var jarak := 48.0
	for n in [l_baru, s_baru]:
		n.position.y += jarak
	var geser := {"Fullscreen": jarak * 0.75, "Language": jarak * 0.5, "Tutorial": jarak * 0.25}
	for awalan in geser:
		for akhiran in ["Label", "Check", "Button"]:
			var n := panel.get_node_or_null(awalan + akhiran) as Control
			if n != null:
				n.position.y += geser[awalan]
	_daftarkan_slider_sfx(s_baru, l_baru)
	# pause_menu.gd mengisi ulang slider VOLUME dari bus Master tiap panel dibuka -> kembalikan ke nilai musik
	panel.visibility_changed.connect(func() -> void: _samakan_slider.call_deferred())
	_perbarui_label()
