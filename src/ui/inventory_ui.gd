class_name InventoryUI
extends Control
## Stash / Terraria-style inventory overlay for rest rooms.
## Built to match the Roshambo: Duels! wasteland pixel-art UI design system.

signal closed
signal item_dropped(item: ItemData)
signal use_item_requested(section: String, index: int, item: ItemData)
signal status_message(message: String)

const PIXEL_FONT: FontFile = preload("res://assets/ui/main_menu/pixel_font_x3.fnt")

# Canonical palette (rps-ui-design)
const COL_DIM_OVERLAY := Color(0.03, 0.025, 0.03, 0.78)
const COL_PANEL_FILL := Color(0.095, 0.082, 0.105, 0.96)
const COL_PANEL_WARM := Color(0.14, 0.12, 0.11, 1.0)
const COL_BORDER_RUST := Color(0.38, 0.25, 0.21, 1.0)
const COL_BORDER_SUBTLE := Color(0.27, 0.22, 0.19, 1.0)
const COL_GOLD := Color(0.95, 0.78, 0.28, 1.0)
const COL_AMBER := Color(0.86, 0.60, 0.16, 1.0)
const COL_TEXT_PARCHMENT := Color(0.91, 0.85, 0.71, 1.0)
const COL_TEXT_MUTED := Color(0.55, 0.50, 0.46, 1.0)
const COL_DANGER := Color(0.62, 0.08, 0.10, 1.0)

const COL_SLOT_STASH := Color(0.115, 0.10, 0.125, 1.0)
const COL_SLOT_EQUIPPED := Color(0.155, 0.125, 0.115, 1.0)
const COL_SLOT_PASSIVE := Color(0.12, 0.115, 0.145, 1.0)
const COL_SLOT_HOVER := Color(0.21, 0.17, 0.18, 1.0)
const COL_SLOT_EQUIP_HIGHLIGHT := Color(0.24, 0.17, 0.11, 1.0)
const COL_SLOT_PASSIVE_HIGHLIGHT := Color(0.22, 0.19, 0.11, 1.0)

const SLOT_SIZE := Vector2(48, 48)

var is_open: bool = false
var allow_drop: bool = true
var map_mode: bool = false

var _held_section: String = ""
var _held_index: int = -1
var _held_item: ItemData = null

var _selected_section: String = ""
var _selected_index: int = -1
var _hovered_item: ItemData = null

var _previous_focus: Control = null
var _slot_buttons: Dictionary = {}  # "section:index" -> Button
var _slot_icons: Dictionary = {}    # "section:index" -> TextureRect
var _style_cache: Dictionary = {}
var _pop_tween: Tween = null

# UI node references
var _backdrop: ColorRect
var _center_wrap: CenterContainer
var _root_hbox: HBoxContainer
var _title_label: Label
var _close_hint_label: Label
var _stash_header: Label
var _equipped_header: Label
var _passive_header: Label
var _drop_button: Button
var _use_button: Button

var _preview_frame: PanelContainer
var _preview_icon: TextureRect
var _item_name_label: Label
var _tier_badge: PanelContainer
var _tier_label: Label
var _type_badge: PanelContainer
var _type_label: Label
var _desc_label: Label
var _hints_label: Label

var _cursor_icon: TextureRect
var _slot_heals: Dictionary = {}
var _slot_pips: Dictionary = {}


func _ready() -> void:
	visible = false
	set_process(false)
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	GameState.inventory_berubah.connect(_on_inventory_changed)
	if Bahasa.has_signal("bahasa_berganti"):
		Bahasa.bahasa_berganti.connect(_on_language_changed)


func _exit_tree() -> void:
	if GameState.inventory_berubah.is_connected(_on_inventory_changed):
		GameState.inventory_berubah.disconnect(_on_inventory_changed)
	if Bahasa.has_signal("bahasa_berganti") and Bahasa.bahasa_berganti.is_connected(_on_language_changed):
		Bahasa.bahasa_berganti.disconnect(_on_language_changed)


func _process(_delta: float) -> void:
	if is_open and _cursor_icon.visible:
		var pos := get_local_mouse_position() - _cursor_icon.size * 0.5
		_cursor_icon.position = Vector2(round(pos.x), round(pos.y))


func _input(event: InputEvent) -> void:
	if not is_open:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		if key.keycode == KEY_ESCAPE:
			if _held_item != null:
				_clear_held()
				_refresh_all_slots()
				_refresh_inspector()
			else:
				close_inventory()
			get_viewport().set_input_as_handled()
		elif key.keycode in [KEY_TAB, KEY_I]:
			close_inventory()
			get_viewport().set_input_as_handled()


func open_inventory() -> void:
	if is_open:
		return
	is_open = true
	_previous_focus = get_viewport().gui_get_focus_owner()
	_clear_held()
	_hovered_item = null
	_selected_section = ""
	_selected_index = -1
	visible = true
	set_process(true)
	_refresh_all_slots()
	_refresh_inspector()
	_play_pop_in.call_deferred()

	var first_btn: Button = _slot_buttons.get("stash:0", null)
	if first_btn != null:
		first_btn.grab_focus()


func close_inventory() -> void:
	if not is_open:
		return
	_clear_held()
	is_open = false
	visible = false
	set_process(false)
	if _previous_focus != null and is_instance_valid(_previous_focus):
		_previous_focus.grab_focus()
	_previous_focus = null
	closed.emit()


func _play_pop_in() -> void:
	if _pop_tween != null and _pop_tween.is_running():
		_pop_tween.kill()
	_root_hbox.pivot_offset = _root_hbox.size * 0.5
	_root_hbox.scale = Vector2(0.85, 0.85)
	modulate.a = 0.0
	_pop_tween = create_tween().set_parallel(true)
	_pop_tween.tween_property(_root_hbox, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pop_tween.tween_property(self, "modulate:a", 1.0, 0.10)


func _build_ui() -> void:
	_backdrop = ColorRect.new()
	_backdrop.color = COL_DIM_OVERLAY
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.gui_input.connect(_on_backdrop_gui_input)
	add_child(_backdrop)

	_center_wrap = CenterContainer.new()
	_center_wrap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_center_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_center_wrap)

	_root_hbox = HBoxContainer.new()
	_root_hbox.add_theme_constant_override("separation", 14)
	_center_wrap.add_child(_root_hbox)

	# --- LEFT PANEL: Stash (4x4) + Equipped (4) + Passive (4) + Drop ---
	var left_panel := PanelContainer.new()
	left_panel.add_theme_stylebox_override("panel", _make_panel_style(COL_PANEL_FILL, COL_BORDER_RUST, 3, 6, 12))
	_root_hbox.add_child(left_panel)

	var left_vbox := VBoxContainer.new()
	left_vbox.add_theme_constant_override("separation", 7)
	left_panel.add_child(left_vbox)

	# Header
	var header_row := HBoxContainer.new()
	left_vbox.add_child(header_row)

	_title_label = Label.new()
	_title_label.add_theme_font_override("font", PIXEL_FONT)
	_title_label.add_theme_font_size_override("font_size", 18)
	_title_label.add_theme_color_override("font_color", COL_GOLD)
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_row.add_child(_title_label)

	_close_hint_label = Label.new()
	_close_hint_label.add_theme_font_override("font", PIXEL_FONT)
	_close_hint_label.add_theme_font_size_override("font_size", 11)
	_close_hint_label.add_theme_color_override("font_color", COL_TEXT_MUTED)
	_close_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header_row.add_child(_close_hint_label)

	left_vbox.add_child(_make_divider())

	# Stash 4x4
	_stash_header = _make_section_label(COL_TEXT_PARCHMENT)
	left_vbox.add_child(_stash_header)

	var stash_grid := GridContainer.new()
	stash_grid.columns = 4
	stash_grid.add_theme_constant_override("h_separation", 5)
	stash_grid.add_theme_constant_override("v_separation", 5)
	left_vbox.add_child(stash_grid)

	for i in range(GameState.STASH_SIZE):
		var btn := _create_slot_button("stash", i)
		stash_grid.add_child(btn)

	left_vbox.add_child(_make_divider())

	# Equipped 4
	_equipped_header = _make_section_label(COL_AMBER)
	left_vbox.add_child(_equipped_header)

	var equipped_row := HBoxContainer.new()
	equipped_row.add_theme_constant_override("separation", 5)
	left_vbox.add_child(equipped_row)

	for i in range(GameState.EQUIPPED_SIZE):
		var btn := _create_slot_button("equipped", i)
		equipped_row.add_child(btn)

	left_vbox.add_child(_make_divider())

	# Passive 4
	_passive_header = _make_section_label(COL_GOLD)
	left_vbox.add_child(_passive_header)

	var passive_row := HBoxContainer.new()
	passive_row.add_theme_constant_override("separation", 5)
	left_vbox.add_child(passive_row)

	for i in range(GameState.PASSIVE_SIZE):
		var btn := _create_slot_button("passive", i)
		passive_row.add_child(btn)

	# Drop-to-floor button
	_drop_button = Button.new()
	_drop_button.custom_minimum_size = Vector2(0, 28)
	_drop_button.focus_mode = Control.FOCUS_ALL
	_drop_button.add_theme_font_override("font", PIXEL_FONT)
	_drop_button.add_theme_font_size_override("font_size", 12)
	_drop_button.add_theme_color_override("font_color", COL_TEXT_MUTED)
	_drop_button.add_theme_color_override("font_hover_color", COL_TEXT_PARCHMENT)
	_drop_button.pressed.connect(_on_drop_button_pressed)
	_style_drop_button(false)
	_drop_button.visible = allow_drop
	left_vbox.add_child(_drop_button)

	# --- RIGHT PANEL: Item Description Inspector ---
	var right_panel := PanelContainer.new()
	right_panel.custom_minimum_size = Vector2(260, 0)
	right_panel.add_theme_stylebox_override("panel", _make_panel_style(COL_PANEL_FILL, COL_BORDER_RUST, 3, 6, 12))
	_root_hbox.add_child(right_panel)

	var right_vbox := VBoxContainer.new()
	right_vbox.add_theme_constant_override("separation", 8)
	right_panel.add_child(right_vbox)

	# Preview box
	var preview_center := CenterContainer.new()
	right_vbox.add_child(preview_center)

	_preview_frame = PanelContainer.new()
	_preview_frame.custom_minimum_size = Vector2(96, 96)
	_preview_frame.add_theme_stylebox_override("panel", _make_panel_style(COL_PANEL_WARM, COL_BORDER_RUST, 3, 3, 8))
	preview_center.add_child(_preview_frame)

	_preview_icon = TextureRect.new()
	_preview_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_preview_frame.add_child(_preview_icon)

	# Item Name
	_item_name_label = Label.new()
	_item_name_label.add_theme_font_override("font", PIXEL_FONT)
	_item_name_label.add_theme_font_size_override("font_size", 16)
	_item_name_label.add_theme_color_override("font_color", COL_GOLD)
	_item_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_item_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_vbox.add_child(_item_name_label)

	# Tier + Type badges
	var badge_row := HBoxContainer.new()
	badge_row.alignment = BoxContainer.ALIGNMENT_CENTER
	badge_row.add_theme_constant_override("separation", 6)
	right_vbox.add_child(badge_row)

	_tier_badge = PanelContainer.new()
	_tier_badge.add_theme_stylebox_override("panel", _make_panel_style(COL_PANEL_WARM, COL_BORDER_SUBTLE, 2, 2, 3))
	badge_row.add_child(_tier_badge)

	_tier_label = Label.new()
	_tier_label.add_theme_font_override("font", PIXEL_FONT)
	_tier_label.add_theme_font_size_override("font_size", 10)
	_tier_badge.add_child(_tier_label)

	_type_badge = PanelContainer.new()
	_type_badge.add_theme_stylebox_override("panel", _make_panel_style(COL_PANEL_WARM, COL_BORDER_SUBTLE, 2, 2, 3))
	badge_row.add_child(_type_badge)

	_type_label = Label.new()
	_type_label.add_theme_font_override("font", PIXEL_FONT)
	_type_label.add_theme_font_size_override("font_size", 10)
	_type_badge.add_child(_type_label)

	right_vbox.add_child(_make_divider())

	# Description inside ScrollContainer
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_vbox.add_child(scroll)

	_desc_label = Label.new()
	_desc_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_desc_label.add_theme_font_override("font", PIXEL_FONT)
	_desc_label.add_theme_font_size_override("font_size", 12)
	_desc_label.add_theme_constant_override("line_spacing", 5)
	_desc_label.add_theme_color_override("font_color", COL_TEXT_PARCHMENT)
	_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scroll.add_child(_desc_label)

	# Use Item button (Map mode only, e.g. Recon Lens)
	_use_button = Button.new()
	_use_button.custom_minimum_size = Vector2(0, 32)
	_use_button.focus_mode = Control.FOCUS_ALL
	_use_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_use_button.add_theme_font_override("font", PIXEL_FONT)
	_use_button.add_theme_font_size_override("font_size", 12)
	_use_button.visible = false
	_use_button.pressed.connect(_on_use_button_pressed)
	var use_sb := _make_panel_style(Color(0.24, 0.17, 0.08, 1.0), COL_AMBER, 3, 3, 4)
	var use_hover := _make_panel_style(Color(0.32, 0.23, 0.10, 1.0), COL_GOLD, 3, 3, 4)
	_use_button.add_theme_stylebox_override("normal", use_sb)
	_use_button.add_theme_stylebox_override("hover", use_hover)
	_use_button.add_theme_stylebox_override("pressed", use_hover)
	_use_button.add_theme_color_override("font_color", COL_GOLD)
	right_vbox.add_child(_use_button)

	right_vbox.add_child(_make_divider())

	# Control Hints
	_hints_label = Label.new()
	_hints_label.add_theme_font_override("font", PIXEL_FONT)
	_hints_label.add_theme_font_size_override("font_size", 10)
	_hints_label.add_theme_color_override("font_color", COL_TEXT_MUTED)
	_hints_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hints_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_vbox.add_child(_hints_label)

	# Floating cursor icon (Terraria-style)
	_cursor_icon = TextureRect.new()
	_cursor_icon.visible = false
	_cursor_icon.size = Vector2(36, 36)
	_cursor_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cursor_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_cursor_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cursor_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cursor_icon.z_index = 100
	add_child(_cursor_icon)

	_update_static_texts()


func _create_slot_button(section: String, index: int) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = SLOT_SIZE
	btn.focus_mode = Control.FOCUS_ALL
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.clip_contents = true

	var icon_rect := TextureRect.new()
	icon_rect.name = "ItemIcon"
	icon_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon_rect.offset_left = 5
	icon_rect.offset_top = 5
	icon_rect.offset_right = -5
	icon_rect.offset_bottom = -5
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(icon_rect)

	var heal_badge := Label.new()
	heal_badge.name = "HealBadge"
	heal_badge.text = "+"
	heal_badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	heal_badge.offset_left = -18
	heal_badge.offset_top = 1
	heal_badge.offset_right = -3
	heal_badge.offset_bottom = 17
	heal_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	heal_badge.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	heal_badge.add_theme_font_size_override("font_size", 15)
	heal_badge.add_theme_color_override("font_color", Color("#5ed47a"))
	heal_badge.add_theme_color_override("font_outline_color", Color("#0a0a0a"))
	heal_badge.add_theme_constant_override("outline_size", 4)
	heal_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heal_badge.visible = false
	btn.add_child(heal_badge)

	var dur_pips := HBoxContainer.new()
	dur_pips.name = "DurabilityPips"
	dur_pips.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	dur_pips.offset_left = 6
	dur_pips.offset_right = -6
	dur_pips.offset_top = -8
	dur_pips.offset_bottom = -4
	dur_pips.alignment = BoxContainer.ALIGNMENT_CENTER
	dur_pips.add_theme_constant_override("separation", 2)
	dur_pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dur_pips.visible = false
	btn.add_child(dur_pips)

	btn.gui_input.connect(_on_slot_gui_input.bind(section, index))
	btn.mouse_entered.connect(_on_slot_hovered.bind(section, index))
	btn.mouse_exited.connect(_on_slot_unhovered)
	btn.focus_entered.connect(_on_slot_hovered.bind(section, index))

	var key := "%s:%d" % [section, index]
	_slot_buttons[key] = btn
	_slot_icons[key] = icon_rect
	_slot_heals[key] = heal_badge
	_slot_pips[key] = dur_pips
	return btn


func _on_slot_gui_input(event: InputEvent, section: String, index: int) -> void:
	if event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.double_click and _held_item == null:
				_handle_quick_equip(section, index)
			else:
				_handle_left_click(section, index)
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			if _held_item != null:
				_clear_held()
				_refresh_all_slots()
				_refresh_inspector()
			else:
				_handle_quick_equip(section, index)
			accept_event()
	elif event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		if key.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			_handle_left_click(section, index)
			accept_event()


func _handle_left_click(section: String, index: int) -> void:
	var clicked_item := GameState.ambil_item_slot(section, index)
	_selected_section = section
	_selected_index = index

	if _held_item == null:
		if clicked_item != null:
			_held_section = section
			_held_index = index
			_held_item = clicked_item
			_cursor_icon.texture = clicked_item.icon
			_cursor_icon.visible = true
			_style_drop_button(true)
	else:
		if _held_section == section and _held_index == index:
			_clear_held()
		else:
			if GameState.tukar_slot(_held_section, _held_index, section, index):
				_clear_held()
			else:
				status_message.emit(tr("INCOMPATIBLE SLOT"))

	_refresh_all_slots()
	_refresh_inspector()


func _handle_quick_equip(section: String, index: int) -> void:
	var item := GameState.ambil_item_slot(section, index)
	if item == null:
		return
	if not GameState.cepat_toggle_equip(section, index):
		var msg := tr("STASH FULL")
		if section == "stash":
			msg = tr("PASSIVE SLOTS FULL") if item.is_passive() else tr("EQUIPPED SLOTS FULL")
		status_message.emit(msg)
	_refresh_all_slots()
	_refresh_inspector()


func _on_drop_button_pressed() -> void:
	if not allow_drop:
		return
	_drop_held_item()


func _on_use_button_pressed() -> void:
	if not map_mode:
		return
	var sec := _held_section if _held_item != null else _selected_section
	var idx := _held_index if _held_item != null else _selected_index
	if sec == "" or idx < 0:
		return
	var item := GameState.ambil_item_slot(sec, idx)
	if item == null or not GameState.adalah_item_reveal(item):
		return
	_clear_held()
	close_inventory()
	use_item_requested.emit(sec, idx, item)


func _on_backdrop_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and _held_item != null:
			if allow_drop:
				_drop_held_item()
			else:
				_clear_held()
				_refresh_all_slots()
				_refresh_inspector()
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_RIGHT and _held_item != null:
			_clear_held()
			_refresh_all_slots()
			_refresh_inspector()
			accept_event()


func _drop_held_item() -> void:
	if not allow_drop or _held_item == null:
		return
	var dropped := GameState.hapus_item_slot(_held_section, _held_index)
	_clear_held()
	_refresh_all_slots()
	_refresh_inspector()
	if dropped != null:
		item_dropped.emit(dropped)


func _clear_held() -> void:
	_held_section = ""
	_held_index = -1
	_held_item = null
	if _cursor_icon != null:
		_cursor_icon.visible = false
		_cursor_icon.texture = null
	if _drop_button != null:
		_style_drop_button(false)


func _on_slot_hovered(section: String, index: int) -> void:
	_hovered_item = GameState.ambil_item_slot(section, index)
	_refresh_inspector()


func _on_slot_unhovered() -> void:
	_hovered_item = null
	_refresh_inspector()


func _on_inventory_changed(_item: ItemData) -> void:
	if is_open:
		_refresh_all_slots()
		_refresh_inspector()


func _on_language_changed(_locale: String = "") -> void:
	_update_static_texts()
	if is_open:
		_refresh_inspector()


func _update_static_texts() -> void:
	_title_label.text = tr("INVENTORY")
	_close_hint_label.text = tr("TAB / ESC")
	_stash_header.text = tr("STASH (4x4)")
	_equipped_header.text = tr("EQUIPPED")
	_passive_header.text = tr("PASSIVE")
	_drop_button.text = tr("DROP ITEM TO FLOOR")
	_use_button.text = tr("USE ITEM")
	_hints_label.text = "%s\n%s" % [tr("LMB: MOVE / SWAP"), tr("RMB: EQUIP")]


func _refresh_all_slots() -> void:
	var holding_map := _held_item != null and (_held_item.is_map_only() or GameState.adalah_item_reveal(_held_item))
	var holding_active := _held_item != null and not holding_map and not _held_item.is_passive()
	var holding_passive := _held_item != null and not holding_map and _held_item.is_passive()

	_stash_header.add_theme_color_override("font_color", COL_GOLD if holding_map else COL_TEXT_PARCHMENT)
	_equipped_header.add_theme_color_override("font_color", COL_GOLD if holding_active else (COL_TEXT_MUTED if (holding_passive or holding_map) else COL_AMBER))
	_passive_header.add_theme_color_override("font_color", COL_GOLD if holding_passive else (COL_TEXT_MUTED if (holding_active or holding_map) else COL_GOLD.darkened(0.15)))

	_refresh_section("stash", GameState.STASH_SIZE, COL_SLOT_STASH, false, false)
	_refresh_section("equipped", GameState.EQUIPPED_SIZE, COL_SLOT_EQUIPPED, holding_active, holding_passive or holding_map)
	_refresh_section("passive", GameState.PASSIVE_SIZE, COL_SLOT_PASSIVE, holding_passive, holding_active or holding_map)


func _refresh_section(section: String, count: int, base_bg: Color, highlight_target: bool = false, dim_incompatible: bool = false) -> void:
	for i in range(count):
		var key := "%s:%d" % [section, i]
		var btn: Button = _slot_buttons.get(key, null)
		if btn == null:
			continue
		var item := GameState.ambil_item_slot(section, i)
		var icon_rect: TextureRect = _slot_icons.get(key, null)
		if icon_rect == null:
			icon_rect = btn.get_node("ItemIcon")
			_slot_icons[key] = icon_rect
		var is_held_source := (_held_item != null and _held_section == section and _held_index == i)

		if item != null:
			icon_rect.texture = item.icon
			icon_rect.modulate = Color(1, 1, 1, 0.35) if is_held_source else Color.WHITE
		else:
			icon_rect.texture = null

		var heal_badge: Label = _slot_heals.get(key, null)
		if heal_badge != null:
			heal_badge.visible = (item != null and item.is_healing_item())

		var dur_pips: HBoxContainer = _slot_pips.get(key, null)
		if dur_pips != null:
			var tampil_dur: bool = item != null and not item.is_map_only() and not GameState.adalah_item_reveal(item)
			dur_pips.visible = tampil_dur
			if tampil_dur:
				var maks: int = maxi(1, item.max_durability)
				var sisa: int = item.get_durability()
				var warna_isi: Color = Color("#5ed47a") if sisa >= 3 else (Color("#e8b84b") if sisa == 2 else Color("#e05252"))
				var warna_kosong := Color(0.16, 0.14, 0.14, 0.78)
				while dur_pips.get_child_count() < maks:
					var pip := ColorRect.new()
					pip.custom_minimum_size = Vector2(8.0, 4.0)
					pip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
					dur_pips.add_child(pip)
				for p in range(dur_pips.get_child_count()):
					var pip := dur_pips.get_child(p) as ColorRect
					if p < maks:
						pip.visible = true
						pip.color = warna_isi if p < sisa else warna_kosong
					else:
						pip.visible = false

		btn.modulate = Color(1, 1, 1, 0.45) if dim_incompatible else Color.WHITE

		var bg_col := base_bg
		var border_col := COL_BORDER_SUBTLE
		if is_held_source:
			border_col = COL_GOLD
		elif highlight_target:
			bg_col = COL_SLOT_EQUIP_HIGHLIGHT if section == "equipped" else COL_SLOT_PASSIVE_HIGHLIGHT
			border_col = COL_AMBER if section == "equipped" else COL_GOLD
		elif item != null and item.tier != null:
			border_col = item.tier.color.darkened(0.15)
		elif section == "equipped":
			border_col = COL_BORDER_RUST

		var normal_sb := _make_panel_style(bg_col, border_col, 3, 3, 0)
		var hover_sb := _make_panel_style(COL_SLOT_HOVER, COL_GOLD if highlight_target else COL_AMBER, 3, 3, 0)
		btn.add_theme_stylebox_override("normal", normal_sb)
		btn.add_theme_stylebox_override("hover", hover_sb)
		btn.add_theme_stylebox_override("pressed", hover_sb)
		btn.add_theme_stylebox_override("focus", hover_sb)


func _refresh_inspector() -> void:
	var item: ItemData = _hovered_item
	if item == null:
		item = _held_item
	if item == null and _selected_section != "":
		item = GameState.ambil_item_slot(_selected_section, _selected_index)

	if _drop_button != null:
		_drop_button.visible = allow_drop

	if item == null:
		_preview_icon.texture = null
		_preview_frame.add_theme_stylebox_override("panel", _make_panel_style(COL_PANEL_WARM, COL_BORDER_SUBTLE, 4, 4, 10))
		_item_name_label.text = tr("NO ITEM SELECTED")
		_item_name_label.add_theme_color_override("font_color", COL_TEXT_MUTED)
		_tier_badge.visible = false
		_type_badge.visible = false
		_use_button.visible = false
		_desc_label.text = tr("Hover or click an item to inspect its details.")
		_desc_label.add_theme_color_override("font_color", COL_TEXT_MUTED)
		return

	var tier_col: Color = item.tier.color if item.tier != null else COL_BORDER_RUST
	_preview_icon.texture = item.icon
	_preview_frame.add_theme_stylebox_override("panel", _make_panel_style(COL_PANEL_WARM, tier_col, 4, 4, 10))

	var disp_name := item.display_name.strip_edges()
	if disp_name == "":
		disp_name = GameState.ambil_nama_item(item)
	_item_name_label.text = disp_name.to_upper()
	_item_name_label.add_theme_color_override("font_color", COL_GOLD)

	_tier_badge.visible = true
	_tier_label.text = item.get_tier_name().to_upper()
	_tier_label.add_theme_color_override("font_color", tier_col)
	_tier_badge.add_theme_stylebox_override("panel", _make_panel_style(COL_PANEL_WARM, tier_col.darkened(0.2), 2, 2, 4))

	_type_badge.visible = true
	if item.is_map_only() or GameState.adalah_item_reveal(item):
		_type_label.text = tr("MAP ONLY")
		_type_label.add_theme_color_override("font_color", Color("#4ea8de"))
		_type_badge.add_theme_stylebox_override("panel", _make_panel_style(COL_PANEL_WARM, Color("#4ea8de").darkened(0.3), 2, 2, 4))
	elif item.is_passive():
		_type_label.text = tr("PASSIVE")
		_type_label.add_theme_color_override("font_color", COL_GOLD)
		_type_badge.add_theme_stylebox_override("panel", _make_panel_style(COL_PANEL_WARM, COL_GOLD.darkened(0.3), 2, 2, 4))
	else:
		_type_label.text = tr("ACTIVE")
		_type_label.add_theme_color_override("font_color", COL_AMBER)
		_type_badge.add_theme_stylebox_override("panel", _make_panel_style(COL_PANEL_WARM, COL_AMBER.darkened(0.3), 2, 2, 4))

	var desc_teks: String = item.description.strip_edges()
	if not item.is_map_only() and not GameState.adalah_item_reveal(item):
		var dur_info: String = tr("Durability: %d/%d fight(s)") % [item.get_durability(), maxi(1, item.max_durability)]
		if item.is_healing_item():
			dur_info = tr("One-time use") + "  •  " + tr("Healing (+)")
		desc_teks = (desc_teks + "\n\n" + dur_info) if desc_teks != "" else dur_info
	_desc_label.text = desc_teks
	_desc_label.add_theme_color_override("font_color", COL_TEXT_PARCHMENT)

	var active_sec := _held_section if _held_item != null else _selected_section
	var active_idx := _held_index if _held_item != null else _selected_index
	var selected_item := GameState.ambil_item_slot(active_sec, active_idx) if active_sec != "" else null
	_use_button.visible = map_mode and selected_item != null and GameState.adalah_item_reveal(selected_item)


func _style_drop_button(active: bool) -> void:
	if active:
		var sb := _make_panel_style(Color(0.24, 0.06, 0.07, 1.0), COL_DANGER, 3, 3, 4)
		var hover := _make_panel_style(Color(0.35, 0.08, 0.10, 1.0), Color(0.85, 0.2, 0.2, 1.0), 3, 3, 4)
		_drop_button.add_theme_stylebox_override("normal", sb)
		_drop_button.add_theme_stylebox_override("hover", hover)
		_drop_button.add_theme_stylebox_override("pressed", hover)
		_drop_button.add_theme_color_override("font_color", COL_TEXT_PARCHMENT)
	else:
		var sb := _make_panel_style(COL_PANEL_WARM, COL_BORDER_SUBTLE, 2, 2, 4)
		var hover := _make_panel_style(COL_SLOT_HOVER, COL_BORDER_RUST, 2, 2, 4)
		_drop_button.add_theme_stylebox_override("normal", sb)
		_drop_button.add_theme_stylebox_override("hover", hover)
		_drop_button.add_theme_stylebox_override("pressed", hover)
		_drop_button.add_theme_color_override("font_color", COL_TEXT_MUTED)


func _make_section_label(color: Color) -> Label:
	var lbl := Label.new()
	lbl.add_theme_font_override("font", PIXEL_FONT)
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", color)
	return lbl


func _make_divider() -> ColorRect:
	var div := ColorRect.new()
	div.custom_minimum_size = Vector2(0, 2)
	div.color = COL_BORDER_SUBTLE
	return div


func _make_panel_style(
	isi: Color = COL_PANEL_FILL,
	tepi: Color = COL_BORDER_RUST,
	lebar: int = 4,
	atas: int = 8,
	margin: int = 16
) -> StyleBoxFlat:
	var kunci := "%s|%s|%d|%d|%d" % [isi.to_html(true), tepi.to_html(true), lebar, atas, margin]
	if _style_cache.has(kunci):
		return _style_cache[kunci]
	var g := StyleBoxFlat.new()
	g.bg_color = isi
	g.border_color = tepi
	g.set_border_width_all(lebar)
	g.border_width_top = atas
	g.set_content_margin_all(margin)
	if margin > 0:
		g.shadow_color = Color(0.0, 0.0, 0.0, 0.5)
		g.shadow_offset = Vector2(6, 6)
	_style_cache[kunci] = g
	return g
