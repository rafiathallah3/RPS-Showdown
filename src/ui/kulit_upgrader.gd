extends "res://src/ui/kulit_toko.gd"
## "Kulit" pixel art untuk Item Upgrader (sandbox/item_upgrade_test.gd + src/upgrader/upgrade_wheel.gd).
## Sama seperti kulit_toko.gd: tidak mengubah script / scene upgrader, hanya memasang tampilan
## saat upgrader muncul. Memakai kit UI shop + roda/jarum khusus. Dibuat oleh musik.gd.

const SKRIP_UPGRADER := "res://sandbox/item_upgrade_test.gd"
const DIR_UPG := "res://assets/ui/roda_upgrader/"

const W_MENANG := Color(0.30, 0.60, 0.34)
const W_KALAH := Color(0.55, 0.13, 0.14)
const W_PINGGIR := Color(0.06, 0.05, 0.05)


func _saat_node_ditambah(n: Node) -> void:
	var s: Script = n.get_script()
	if s != null and s.resource_path == SKRIP_UPGRADER and n is Control:
		_pasang_upgrader.call_deferred(n)


func _pasang_upgrader(upg: Control) -> void:
	if not is_instance_valid(upg) or upg.has_meta("_kulit_upgrader"):
		return
	upg.set_meta("_kulit_upgrader", true)
	upg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var latar := upg.get_node_or_null("Background")
	if latar is ColorRect:
		(latar as ColorRect).color = W_LATAR
	var dinding := TextureRect.new()
	dinding.name = "KulitDinding"
	dinding.texture = load(DIR + "latar_dinding.png")
	dinding.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dinding.size = Vector2(1155, 648)
	upg.add_child(dinding)
	upg.move_child(dinding, (latar.get_index() + 1) if latar != null else 0)

	_gaya_panel(upg.get_node_or_null("WheelBg"), "panel_toko_9", 15)
	_gaya_panel(upg.get_node_or_null("InfoPanelBg"), "panel_rak_9", 12)
	_gaya_panel(upg.get_node_or_null("InventoryBg"), "panel_rak_9", 12)
	_gaya_panel(upg.get_node_or_null("TestControlsBg"), "panel_rak_9", 12)

	var judul := upg.get_node_or_null("TitleLabel") as Label
	if judul != null:
		judul.offset_left = 1155.0 / 2.0 - 230.0
		judul.offset_right = 1155.0 / 2.0 + 230.0
		judul.offset_top = 6.0
		judul.offset_bottom = 52.0
		judul.add_theme_stylebox_override("normal", _sb("papan_judul_9", Vector4(24, 15, 24, 15), Vector4(24, 4, 24, 4)))
		_font(judul, 21, W_JUDUL)
	var kepala := upg.get_node_or_null("InventoryHeader") as Label
	if kepala != null:
		kepala.add_theme_stylebox_override("normal", _sb("pita_kepala_9", Vector4(12, 6, 12, 12), Vector4(10, 2, 10, 6)))
		_font(kepala, 12, W_TULANG)
		kepala.clip_text = true
		kepala.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var ct := upg.get_node_or_null("TestControls/ControlsTitle") as Label
	if ct != null:
		_font(ct, 14, W_JUDUL)
	for b in upg.find_children("*", "Button", true, false):
		if b.get_parent() != null and b.get_parent().name == "TestControls":
			_gaya_tombol(b, "tombol_kecil", 12, false)
			b.add_theme_font_size_override("font_size", 14)

	# baris pilihan tier
	var lt := upg.get_node_or_null("TargetTierRow/TargetTierLabel") as Label
	if lt != null:
		_font(lt, 14, W_TULANG)
	var opsi := upg.get_node_or_null("TargetTierRow/TargetTierOption") as OptionButton
	if opsi != null:
		_gaya_tombol(opsi, "tombol_kecil", 12, false)
		opsi.add_theme_font_size_override("font_size", 14)
		opsi.add_theme_icon_override("arrow", load(DIR_UPG + "panah_dropdown.png"))
		var pop := opsi.get_popup()
		pop.add_theme_stylebox_override("panel", _sb("panel_rak_9", _m(12), _m(8)))
		pop.add_theme_stylebox_override("hover", _sb("slot_item_hover", _m(9), _m(4)))
		pop.add_theme_font_override("font", FONT)
		pop.add_theme_font_size_override("font_size", 14)
		pop.add_theme_color_override("font_color", W_TULANG)
		pop.add_theme_color_override("font_hover_color", W_JUDUL)

	# roda
	var roda := upg.get_node_or_null("UpgradeWheel") as Control
	if roda != null:
		roda.set("win_col", W_MENANG)
		roda.set("lose_col", W_KALAH)
		roda.set("rim_col", W_PINGGIR)
		roda.queue_redraw()
		var cincin := TextureRect.new()
		cincin.name = "KulitBingkaiRoda"
		cincin.texture = load(DIR_UPG + "bingkai_roda.png")
		cincin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cincin.position = roda.size * 0.5 - Vector2(150, 150)
		cincin.size = Vector2(300, 300)
		roda.add_child(cincin)
		roda.move_child(cincin, 0)      # di atas gambar roda, di bawah jarum & persentase
		var panah := roda.get_node_or_null("PointerPivot/Arrow") as CanvasItem
		if panah != null:
			panah.visible = false
			var jarum := TextureRect.new()
			jarum.name = "KulitJarum"
			jarum.texture = load(DIR_UPG + "jarum_roda.png")
			jarum.mouse_filter = Control.MOUSE_FILTER_IGNORE
			jarum.position = Vector2(-13.5, -148)
			jarum.size = Vector2(27, 36)
			panah.get_parent().add_child(jarum)
		var persen := roda.get_node_or_null("ChanceLabel") as Label
		if persen != null:
			_font(persen, 14, W_TULANG)

	# panel info
	var power := upg.get_node_or_null("InfoPanel/PowerLabel") as Label
	if power != null:
		_font(power, 14, W_JUDUL)
	var spin := upg.get_node_or_null("InfoPanel/SpinButton") as Button
	if spin != null:
		_gaya_tombol(spin, "tombol_trade", 12, true)
		spin.add_theme_font_size_override("font_size", 18)
	var hasil := upg.get_node_or_null("InfoPanel/ResultLabel") as Label
	if hasil != null:
		_font(hasil, 12, W_JUDUL)
	var pool := upg.get_node_or_null("InfoPanel/ScrollContainer/PoolLabel") as Label
	if pool != null:
		_font(pool, 12, W_REDUP)
	var gulir := upg.get_node_or_null("InfoPanel/ScrollContainer") as ScrollContainer
	if gulir != null:
		_gaya_gulir(gulir.get_v_scroll_bar())

	_gaya_tombol_tutup.call_deferred(upg)

	var wadah := upg.get_node_or_null("InventoryScroll/InventoryBox")
	if wadah != null:
		wadah.child_entered_tree.connect(_saat_slot_upgrader_masuk)
		for anak in wadah.get_children():
			_saat_slot_upgrader_masuk(anak)


func _gaya_gulir(bar: ScrollBar) -> void:
	if bar == null:
		return
	var jalur := StyleBoxFlat.new()
	jalur.bg_color = Color(0.06, 0.05, 0.05)
	jalur.content_margin_left = 4
	jalur.content_margin_right = 4
	var pegangan := StyleBoxFlat.new()
	pegangan.bg_color = Color(0.38, 0.25, 0.21)
	pegangan.border_color = Color(0.06, 0.05, 0.05)
	pegangan.set_border_width_all(2)
	var pegangan_hi := pegangan.duplicate() as StyleBoxFlat
	pegangan_hi.bg_color = Color(0.54, 0.42, 0.16)
	bar.add_theme_stylebox_override("scroll", jalur)
	bar.add_theme_stylebox_override("grabber", pegangan)
	bar.add_theme_stylebox_override("grabber_highlight", pegangan_hi)
	bar.add_theme_stylebox_override("grabber_pressed", pegangan_hi)


func _saat_slot_upgrader_masuk(slot: Node) -> void:
	if slot is Label:
		_font(slot, 14, W_REDUP)
		return
	if not (slot is Container):
		return
	var tombol: Button = null
	var label: Array[Label] = []
	for anak in slot.get_children():
		if anak is Button and tombol == null:
			tombol = anak
		elif anak is Label:
			label.append(anak)
	if tombol == null:
		return
	var dipilih := tombol.button_pressed
	tombol.modulate = Color.WHITE
	var biasa := _sb("slot_item_biasa", _m(9), _m(12))
	var tawar := _sb("slot_item_ditawarkan", _m(9), _m(12))
	tombol.add_theme_stylebox_override("normal", tawar if dipilih else biasa)
	tombol.add_theme_stylebox_override("hover", tawar if dipilih else _sb("slot_item_hover", _m(9), _m(12)))
	tombol.add_theme_stylebox_override("pressed", tawar)
	tombol.add_theme_stylebox_override("hover_pressed", tawar)
	tombol.add_theme_stylebox_override("disabled", tawar if dipilih else _sb("slot_item_tidak_cocok", _m(9), _m(12)))
	tombol.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	if tombol.disabled and not dipilih:
		tombol.self_modulate = Color(0.6, 0.6, 0.6, 1.0)
	for i in label.size():
		var l := label[i]
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		if i == 0:
			_font(l, 12, W_TULANG)
		else:
			_font(l, 12, W_HIJAU if l.text.begins_with("[SACRIFICE]") else W_REDUP)
