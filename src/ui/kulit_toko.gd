extends Node
## "Kulit" pixel art untuk Barter Shop (sandbox/barter_shop.gd).
## Tidak mengubah script / scene toko: hanya memasang tampilan (StyleBoxTexture, font pixel, warna)
## saat toko muncul, dan pada setiap slot item yang dibuat ulang oleh toko. Dibuat oleh musik.gd.

const SKRIP_TOKO := "res://sandbox/barter_shop.gd"
const DIR := "res://assets/ui/shop/"
const FONT: FontFile = preload("res://assets/ui/main_menu/pixel_font_x3.fnt")

const W_JUDUL := Color(0.95, 0.72, 0.24)
const W_TULANG := Color(0.91, 0.85, 0.71)
const W_REDUP := Color(0.55, 0.50, 0.46)
const W_HIJAU := Color(0.45, 0.84, 0.48)
const W_LATAR := Color(0.075, 0.063, 0.052)

var _gaya := {}


func _ready() -> void:
	get_tree().node_added.connect(_saat_node_ditambah)


func _saat_node_ditambah(n: Node) -> void:
	var s: Script = n.get_script()
	if s != null and s.resource_path == SKRIP_TOKO and n is Control:
		_pasang.call_deferred(n)


# ------------------------------------------------------------------ bantuan
func _sb(nama: String, margin: Vector4, isi: Vector4 = Vector4(-1, -1, -1, -1)) -> StyleBoxTexture:
	## margin / isi = kiri, atas, kanan, bawah (px di game)
	var kunci := nama + str(margin) + str(isi)
	if _gaya.has(kunci):
		return _gaya[kunci]
	var sb := StyleBoxTexture.new()
	sb.texture = load(DIR + nama + ".png")
	sb.texture_margin_left = margin.x
	sb.texture_margin_top = margin.y
	sb.texture_margin_right = margin.z
	sb.texture_margin_bottom = margin.w
	var c := margin if isi.x < 0 else isi
	sb.content_margin_left = c.x
	sb.content_margin_top = c.y
	sb.content_margin_right = c.z
	sb.content_margin_bottom = c.w
	_gaya[kunci] = sb
	return sb


func _m(v: float) -> Vector4:
	return Vector4(v, v, v, v)


func _font(l: Control, ukuran: int, warna: Color = Color(0, 0, 0, 0)) -> void:
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", ukuran)
	if warna.a > 0.0:
		l.add_theme_color_override("font_color", warna)
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.05, 0.05))
	l.add_theme_constant_override("outline_size", 4)


func _gaya_panel(p: Node, nama: String, margin: float) -> void:
	if p is Panel:
		(p as Panel).add_theme_stylebox_override("panel", _sb(nama, _m(margin)))


func _gaya_tombol(b: Button, awalan: String, margin: float, ada_mati: bool) -> void:
	b.add_theme_stylebox_override("normal", _sb(awalan + "_biasa_9", _m(margin)))
	b.add_theme_stylebox_override("hover", _sb(awalan + "_hover_9", _m(margin)))
	b.add_theme_stylebox_override("pressed", _sb(awalan + "_tekan_9", _m(margin)))
	b.add_theme_stylebox_override("hover_pressed", _sb(awalan + "_tekan_9", _m(margin)))
	b.add_theme_stylebox_override("disabled", _sb((awalan + "_mati_9") if ada_mati else (awalan + "_biasa_9"), _m(margin)))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", W_TULANG)
	b.add_theme_color_override("font_hover_color", Color(1, 0.95, 0.8))
	b.add_theme_color_override("font_pressed_color", W_TULANG)
	b.add_theme_color_override("font_disabled_color", W_REDUP)
	b.add_theme_font_override("font", FONT)


# ------------------------------------------------------------------ pasang ke toko
func _pasang(toko: Control) -> void:
	if not is_instance_valid(toko) or toko.has_meta("_kulit_toko"):
		return
	toko.set_meta("_kulit_toko", true)
	var latar := toko.get_node_or_null("Background")
	if latar is ColorRect:
		(latar as ColorRect).color = W_LATAR
	# dinding papan kayu di belakang semua panel
	var dinding := TextureRect.new()
	dinding.name = "KulitDinding"
	dinding.texture = load(DIR + "latar_dinding.png")
	dinding.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	dinding.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dinding.position = Vector2.ZERO
	dinding.size = Vector2(1155, 648)
	dinding.modulate = Color(1, 1, 1, 1)
	toko.add_child(dinding)
	toko.move_child(dinding, (latar.get_index() + 1) if latar != null else 0)
	toko.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_gaya_panel(toko.get_node_or_null("ShelfBg"), "panel_toko_9", 15)
	_gaya_panel(toko.get_node_or_null("ShopkeeperBg"), "panel_rak_9", 12)
	_gaya_panel(toko.get_node_or_null("InventoryBg"), "panel_rak_9", 12)
	_gaya_panel(toko.get_node_or_null("TestControlsBg"), "panel_rak_9", 12)

	var judul := toko.get_node_or_null("TitleLabel") as Label
	if judul != null:
		judul.offset_left = 1155.0 / 2.0 - 230.0
		judul.offset_right = 1155.0 / 2.0 + 230.0
		judul.offset_top = 6.0
		judul.offset_bottom = 52.0
		judul.add_theme_stylebox_override("normal", _sb("papan_judul_9", Vector4(24, 15, 24, 15), Vector4(24, 4, 24, 4)))
		_font(judul, 21, W_JUDUL)
	for nama in ["ShelfHeader", "InventoryHeader"]:
		var k := toko.get_node_or_null(nama) as Label
		if k != null:
			k.add_theme_stylebox_override("normal", _sb("pita_kepala_9", Vector4(12, 6, 12, 12), Vector4(10, 2, 10, 6)))
			_font(k, 12, W_TULANG)
			k.clip_text = true
			k.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var ct := toko.get_node_or_null("TestControls/ControlsTitle") as Label
	if ct != null:
		_font(ct, 14, W_JUDUL)

	var nama_penjual := toko.get_node_or_null("ShopkeeperPanel/ShopkeeperName") as Label
	if nama_penjual != null:
		_font(nama_penjual, 18, W_JUDUL)
	var dialog := toko.get_node_or_null("ShopkeeperPanel/DialogLabel") as Label
	if dialog != null:
		dialog.add_theme_stylebox_override("normal", _sb("gelembung_penjual_9", Vector4(39, 27, 18, 12), Vector4(18, 26, 16, 12)))
		_font(dialog, 12, W_TULANG)
	var desc_scroll := toko.get_node_or_null("ShopkeeperPanel/ItemDescScroll") as ScrollContainer
	if desc_scroll != null:
		_gaya_gulir(desc_scroll.get_v_scroll_bar())
	var desc_label := toko.get_node_or_null("ShopkeeperPanel/ItemDescScroll/ItemDescLabel") as Label
	if desc_label != null:
		_font(desc_label, 12, W_TULANG)
	var status := toko.get_node_or_null("ShopkeeperPanel/OfferStatusLabel") as Label
	if status != null:
		_font(status, 12, W_REDUP)
	var vb := toko.get_node_or_null("ShopkeeperPanel") as BoxContainer
	if vb != null:
		vb.add_theme_constant_override("separation", 6)
	var trade := toko.get_node_or_null("ShopkeeperPanel/TradeButton") as Button
	if trade != null:
		_gaya_tombol(trade, "tombol_trade", 12, true)
		trade.add_theme_font_size_override("font_size", 18)
		trade.icon = load(DIR + "ikon_tukar.png")
		trade.expand_icon = false
	for b in toko.find_children("*", "Button", true, false):
		if b.get_parent() != null and b.get_parent().name == "TestControls":
			_gaya_tombol(b, "tombol_kecil", 12, false)
			b.add_theme_font_size_override("font_size", 14)

	# tombol Close dari Store Room (dibuat setelah toko, di frame yang sama)
	_gaya_tombol_tutup.call_deferred(toko)

	# slot item dibuat ulang setiap kali toko di-refresh
	for nama in ["ShelfGrid", "InventoryScroll/InventoryBox"]:
		var wadah := toko.get_node_or_null(nama)
		if wadah != null:
			wadah.child_entered_tree.connect(_saat_slot_masuk.bind(toko))
			for anak in wadah.get_children():
				_saat_slot_masuk(anak, toko)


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


func _gaya_tombol_tutup(toko: Control) -> void:
	if not is_instance_valid(toko) or toko.get_parent() == null:
		return
	var tutup := toko.get_parent().get_node_or_null("CloseStationButton") as Button
	if tutup != null:
		_gaya_tombol(tutup, "tombol_kecil", 12, false)
		tutup.add_theme_font_size_override("font_size", 12)


func _saat_slot_masuk(slot: Node, toko: Control) -> void:
	if slot is Label:   # "No tradeable items in your bag."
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
	var di_inventory := slot.get_parent() != null and slot.get_parent().name == "InventoryBox"
	var m := tombol.modulate
	var dipilih := m.g < 0.97 and m.r > 0.97              # kuning: item rak yang dipilih
	var ditawarkan := m.r < 0.7 and m.g > 0.97            # hijau: item inventory yang ditawarkan
	var terjual := m.a < 0.9                              # abu-abu transparan: sudah terjual
	tombol.modulate = Color(0.45, 0.45, 0.45, 0.75) if terjual else Color.WHITE

	var biasa := _sb("slot_item_biasa", _m(9), _m(12))
	var normal := biasa
	if dipilih:
		normal = _sb("slot_item_pilih", _m(9), _m(12))
	elif ditawarkan or (di_inventory and tombol.button_pressed):
		normal = _sb("slot_item_ditawarkan", _m(9), _m(12))
	var mati := biasa
	if di_inventory and int(toko.get("selected_shelf_idx")) >= 0:
		mati = _sb("slot_item_tidak_cocok", _m(9), _m(12))
	tombol.add_theme_stylebox_override("normal", normal)
	tombol.add_theme_stylebox_override("hover", normal if (dipilih or ditawarkan) else _sb("slot_item_hover", _m(9), _m(12)))
	tombol.add_theme_stylebox_override("pressed", normal if not di_inventory else _sb("slot_item_ditawarkan", _m(9), _m(12)))
	tombol.add_theme_stylebox_override("hover_pressed", tombol.get_theme_stylebox("pressed"))
	tombol.add_theme_stylebox_override("disabled", mati)
	tombol.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	tombol.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if di_inventory and tombol.disabled and int(toko.get("selected_shelf_idx")) >= 0:
		tombol.self_modulate = Color(0.6, 0.6, 0.6, 1.0)

	for i in label.size():
		var l := label[i]
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		if i == 0:
			_font(l, 12, W_REDUP if terjual else W_TULANG)
		else:
			var warna_tier := l.get_theme_color("font_color") if l.has_theme_color_override("font_color") else W_REDUP
			if l.text == "[OFFERED]":
				warna_tier = W_HIJAU
			_font(l, 12, warna_tier)
