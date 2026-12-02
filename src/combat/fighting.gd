extends Control

enum Choice { ROCK, PAPER, SCISSORS }

@export var max_hp: int = 5
@export var round_time: int = 5
@export var result_display_time: float = 2.0
@export var hourglass_bonus_time: int = 3
@export var item_anim_fps: float = 8.0

const ICON_ROCK: Texture2D = preload("res://assets/ui/combat/icon_rock.png")
const ICON_PAPER: Texture2D = preload("res://assets/ui/combat/icon_paper.png")
const ICON_SCISSORS: Texture2D = preload("res://assets/ui/combat/icon_scissors.png")
const ICON_UNKNOWN: Texture2D = preload("res://assets/ui/combat/icon_unknown.png")

const ARM_SETS: Dictionary = {
	"iman": {
		Choice.ROCK: preload("res://assets/sprites/Iman_Rock.png"),
		Choice.PAPER: preload("res://assets/sprites/Iman_Paper.png"),
		Choice.SCISSORS: preload("res://assets/sprites/Iman_Scissor.png"),
	},
	"valentine": {
		Choice.ROCK: preload("res://assets/sprites/Valentine_Rock.png"),
		Choice.PAPER: preload("res://assets/sprites/Valentine_Paper.png"),
		Choice.SCISSORS: preload("res://assets/sprites/Valentine_Scissor.png"),
	},
	"cataclysm": {
		Choice.ROCK: preload("res://assets/sprites/Cataclysm_Rock.png"),
		Choice.PAPER: preload("res://assets/sprites/Cataclysm_Paper.png"),
		Choice.SCISSORS: preload("res://assets/sprites/Cataclysm_Scissors.png"),
	},
}

const TEX_BAT: Texture2D = preload("res://assets/sprites/items/baseball_bat.png")
const TEX_HOURGLASS: Texture2D = preload("res://assets/sprites/items/broken_hourglass.png")
const TEX_ESTEH: Texture2D = preload("res://assets/sprites/items/es_teh_manis.png")
const TEX_LETTER: Texture2D = preload("res://assets/sprites/items/expired_love_letter.png")
const TEX_KNIFE: Texture2D = preload("res://assets/sprites/items/rusted_knife.png")

const SHEET_BAT: Texture2D = preload("res://assets/sprites/items/baseball_bat_idle_sheet.png")
const SHEET_HOURGLASS: Texture2D = preload("res://assets/sprites/items/broken_hourglass_idle_sheet.png")
const SHEET_KNIFE: Texture2D = preload("res://assets/sprites/items/rusted_knife_sheet.png")

const ItemUseFx := preload("res://src/combat/item_use_fx.gd")
const SHADER_SLOT_DISSOLVE: Shader = preload("res://shaders/slot_dissolve.gdshader")

const PIXEL_FONT: FontFile = preload("res://assets/ui/main_menu/pixel_font_x3.fnt")

# Palette (Isaac / Mewgenics dark post-apocalyptic wasteland)
const COL_BG_IRON := Color(0.095, 0.082, 0.105, 0.96)
const COL_BG_SLOT := Color(0.13, 0.11, 0.135, 1.0)
const COL_BG_SLOT_HOVER := Color(0.20, 0.16, 0.18, 1.0)
const COL_BG_SLOT_ACTIVE := Color(0.29, 0.12, 0.13, 1.0)
const COL_BG_SLOT_USED := Color(0.07, 0.065, 0.075, 0.85)
const COL_BORDER_RUST := Color(0.38, 0.25, 0.21, 1.0)
const COL_BORDER_BONE := Color(0.84, 0.77, 0.61, 1.0)
const COL_BORDER_BLOOD := Color(0.78, 0.16, 0.18, 1.0)
const COL_BORDER_AMBER := Color(0.86, 0.60, 0.16, 1.0)
const COL_BORDER_USED := Color(0.22, 0.19, 0.22, 1.0)
const COL_HP_PLAYER_FULL := Color(0.76, 0.15, 0.17, 1.0)
const COL_HP_ENEMY_FULL := Color(0.82, 0.56, 0.14, 1.0)
const COL_HP_EMPTY := Color(0.14, 0.12, 0.14, 1.0)
const COL_TEXT_BONE := Color(0.91, 0.85, 0.71, 1.0)
const COL_TEXT_MUTED := Color(0.55, 0.50, 0.46, 1.0)
const COL_TEXT_BLOOD := Color(0.92, 0.22, 0.22, 1.0)
const COL_TEXT_AMBER := Color(0.95, 0.72, 0.24, 1.0)
const COL_TEXT_HEAL := Color(0.45, 0.84, 0.48, 1.0)
const COL_ARM_ENEMY := Color(0.48, 0.36, 0.40, 1.0)

@onready var arena_bg: ColorRect = $ArenaBackground
@onready var main_layout: Control = $MainLayout
@onready var player_name_label: Label = $MainLayout/TopBar/TopMargin/TopHBox/PlayerPanel/PlayerHeader/PlayerNameLabel
@onready var player_hp_value: Label = $MainLayout/TopBar/TopMargin/TopHBox/PlayerPanel/PlayerHeader/PlayerHPValue
@onready var player_hp_bar: HBoxContainer = $MainLayout/TopBar/TopMargin/TopHBox/PlayerPanel/PlayerHPBar
@onready var enemy_name_label: Label = $MainLayout/TopBar/TopMargin/TopHBox/EnemyPanel/EnemyHeader/EnemyNameLabel
@onready var enemy_hp_value: Label = $MainLayout/TopBar/TopMargin/TopHBox/EnemyPanel/EnemyHeader/EnemyHPValue
@onready var enemy_hp_bar: HBoxContainer = $MainLayout/TopBar/TopMargin/TopHBox/EnemyPanel/EnemyHPBar

@onready var countdown_panel: PanelContainer = $MainLayout/TopBar/TopMargin/TopHBox/CountdownPanel
@onready var round_label: Label = $MainLayout/TopBar/TopMargin/TopHBox/CountdownPanel/CountdownMargin/CountdownVBox/RoundLabel
@onready var countdown_label: Label = $MainLayout/TopBar/TopMargin/TopHBox/CountdownPanel/CountdownMargin/CountdownVBox/CountdownLabel

@onready var arena_stage: Control = $MainLayout/ArenaStage
@onready var player_arm: TextureRect = $MainLayout/ArenaStage/PlayerArm
@onready var player_outline: TextureRect = $MainLayout/ArenaStage/PlayerArm/PlayerOutline
@onready var enemy_arm: TextureRect = $MainLayout/ArenaStage/EnemyArm
@onready var enemy_outline: TextureRect = $MainLayout/ArenaStage/EnemyArm/EnemyOutline
@onready var player_reveal_card: PanelContainer = $MainLayout/ArenaStage/CenterClash/RevealRow/PlayerRevealCard
@onready var player_reveal_icon: TextureRect = $MainLayout/ArenaStage/CenterClash/RevealRow/PlayerRevealCard/CardMargin/CardVBox/Icon
@onready var player_reveal_label: Label = $MainLayout/ArenaStage/CenterClash/RevealRow/PlayerRevealCard/CardMargin/CardVBox/MoveLabel
@onready var enemy_reveal_card: PanelContainer = $MainLayout/ArenaStage/CenterClash/RevealRow/EnemyRevealCard
@onready var enemy_reveal_icon: TextureRect = $MainLayout/ArenaStage/CenterClash/RevealRow/EnemyRevealCard/CardMargin/CardVBox/Icon
@onready var enemy_reveal_label: Label = $MainLayout/ArenaStage/CenterClash/RevealRow/EnemyRevealCard/CardMargin/CardVBox/MoveLabel
@onready var result_banner: Label = $MainLayout/ArenaStage/CenterClash/ResultBanner
@onready var item_status_label: Label = $MainLayout/ArenaStage/CenterClash/ItemStatusLabel
@onready var peek_badge: Label = $MainLayout/ArenaStage/CenterClash/PeekBadge

@onready var rock_button: Button = $MainLayout/BottomDock/DockMargin/DockHBox/MovesSection/MovesRow/RockButton
@onready var paper_button: Button = $MainLayout/BottomDock/DockMargin/DockHBox/MovesSection/MovesRow/PaperButton
@onready var scissors_button: Button = $MainLayout/BottomDock/DockMargin/DockHBox/MovesSection/MovesRow/ScissorsButton
@onready var inventory_row: HBoxContainer = $MainLayout/BottomDock/DockMargin/DockHBox/InventorySection/InventoryRow

@onready var match_over_overlay: ColorRect = $MatchOverOverlay
@onready var match_over_title: Label = $MatchOverOverlay/CenterBox/MatchOverPanel/ModalMargin/ModalVBox/MatchOverTitle
@onready var match_over_sub: Label = $MatchOverOverlay/CenterBox/MatchOverPanel/ModalMargin/ModalVBox/MatchOverSub
@onready var primary_action_btn: Button = $MatchOverOverlay/CenterBox/MatchOverPanel/ModalMargin/ModalVBox/PrimaryActionButton
@onready var secondary_action_btn: Button = $MatchOverOverlay/CenterBox/MatchOverPanel/ModalMargin/ModalVBox/SecondaryActionButton

@onready var round_timer: Timer = $RoundTimer
@onready var reset_timer: Timer = $ResetTimer

var player_hp: int = 5
var enemy_hp: int = 5
var round_number: int = 1
var player_choice: int = -1
var enemy_choice: int = -1
var double_damage_active: bool = false
var bleed_armed: bool = false
var enemy_bleed_stacks: int = 0
var match_finished: bool = false
var player_won: bool = false

var item_slots: Array[Dictionary] = []
var animated_items: Array[Dictionary] = []

var _elapsed: float = 0.0
var _shake_intensity: float = 0.0
var _shake_decay: float = 28.0
var _damage_flash: float = 0.0
var _player_arm_offset: Vector2 = Vector2.ZERO
var _enemy_arm_offset: Vector2 = Vector2.ZERO
var _player_arm_rot_deg: float = 0.0
var _enemy_arm_rot_deg: float = 0.0
var _bob_phase: float = 0.0
var _current_bob_speed: float = 4.5
var _current_bob_amp: float = 0.0
var _intro_playing: bool = false
var _throw_playing: bool = false
var _round_transitioning: bool = false
var _arm_tween: Tween = null
var _player_arm_base_pos: Vector2 = Vector2.ZERO
var _enemy_arm_base_pos: Vector2 = Vector2.ZERO
var _arms_initialized: bool = false

var _choice_buttons: Array[Button] = []
var _player_hp_segments: Array[Panel] = []
var _enemy_hp_segments: Array[Panel] = []
var _player_arm_set: Dictionary = ARM_SETS["iman"]
var _enemy_arm_set: Dictionary = ARM_SETS["cataclysm"]


func _ready() -> void:
	_choice_buttons = [rock_button, paper_button, scissors_button]
	rock_button.pressed.connect(_on_choice_pressed.bind(Choice.ROCK))
	paper_button.pressed.connect(_on_choice_pressed.bind(Choice.PAPER))
	scissors_button.pressed.connect(_on_choice_pressed.bind(Choice.SCISSORS))

	primary_action_btn.pressed.connect(_on_primary_action_pressed)
	secondary_action_btn.pressed.connect(_on_secondary_action_pressed)

	round_timer.one_shot = true
	round_timer.timeout.connect(_on_round_timer_timeout)
	reset_timer.one_shot = true
	reset_timer.timeout.connect(_on_reset_timer_timeout)

	_build_hp_bars()
	_style_choice_buttons()
	_build_inventory_slots()

	get_viewport().size_changed.connect(_cache_arm_positions)
	call_deferred("_cache_arm_positions")

	start_match()


func _cache_arm_positions() -> void:
	if not is_instance_valid(player_arm) or not is_instance_valid(enemy_arm):
		return
	var stage_size: Vector2 = arena_stage.size
	if stage_size.x <= 10.0 or stage_size.y <= 10.0:
		return
	var arm_h: float = clampf(stage_size.y * 0.58, 130.0, 210.0)
	var arm_w: float = arm_h * 2.0
	player_arm.size = Vector2(arm_w, arm_h)
	enemy_arm.size = Vector2(arm_w, arm_h)
	player_arm.pivot_offset = Vector2(0.0, arm_h * 0.55)
	enemy_arm.pivot_offset = Vector2(arm_w, arm_h * 0.55)
	var center_y: float = (stage_size.y - arm_h) * 0.62
	_player_arm_base_pos = Vector2(-arm_w * 0.12, center_y)
	_enemy_arm_base_pos = Vector2(stage_size.x - arm_w * 0.88, center_y)
	player_arm.position = _player_arm_base_pos + _player_arm_offset
	enemy_arm.position = _enemy_arm_base_pos + _enemy_arm_offset
	player_arm.rotation_degrees = _player_arm_rot_deg
	enemy_arm.rotation_degrees = _enemy_arm_rot_deg
	_arms_initialized = true


func _unhandled_input(event: InputEvent) -> void:
	if match_finished or _intro_playing or _throw_playing or _round_transitioning or round_timer.is_stopped():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1, KEY_KP_1:
				_on_choice_pressed(Choice.ROCK)
				get_viewport().set_input_as_handled()
			KEY_2, KEY_KP_2:
				_on_choice_pressed(Choice.PAPER)
				get_viewport().set_input_as_handled()
			KEY_3, KEY_KP_3:
				_on_choice_pressed(Choice.SCISSORS)
				get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_elapsed += delta

	# Update countdown readout & urgency styling
	if not round_timer.is_stopped():
		var left: float = round_timer.time_left
		countdown_label.text = str(int(ceil(left)))
		if left <= 2.0:
			var pulse: float = 0.5 + 0.5 * sin(_elapsed * 22.0)
			countdown_label.add_theme_color_override("font_color", COL_TEXT_BLOOD.lerp(COL_TEXT_BONE, pulse * 0.35))
		else:
			countdown_label.add_theme_color_override("font_color", COL_TEXT_BONE)

	# Animate item icon sheets
	_update_item_animations(delta)

	# Animate duel arms (smoothly accelerating countdown bobbing + intro/throw/reset tweens)
	if _arms_initialized:
		var target_bob_speed: float = 2.4
		var target_bob_amp: float = 3.0
		if _intro_playing or _throw_playing or _round_transitioning:
			target_bob_amp = 0.0
		elif not round_timer.is_stopped():
			var total_time: float = maxf(float(round_time), 0.1)
			var progress: float = clampf(1.0 - (round_timer.time_left / total_time), 0.0, 1.0)
			var urgency: float = pow(progress, 1.65)
			target_bob_speed = lerpf(4.5, 14.5, urgency)
			target_bob_amp = lerpf(5.5, 10.5, urgency)

		var blend: float = clampf(delta * 6.5, 0.0, 1.0)
		_current_bob_speed = lerpf(_current_bob_speed, target_bob_speed, blend)
		_current_bob_amp = lerpf(_current_bob_amp, target_bob_amp, clampf(delta * 8.0, 0.0, 1.0))
		_bob_phase += delta * _current_bob_speed

		var bob_y: float = sin(_bob_phase) * _current_bob_amp
		var enemy_bob_y: float = sin(_bob_phase + 0.6) * _current_bob_amp
		player_arm.position = _player_arm_base_pos + _player_arm_offset + Vector2(0.0, bob_y)
		enemy_arm.position = _enemy_arm_base_pos + _enemy_arm_offset + Vector2(0.0, enemy_bob_y)
		player_arm.rotation_degrees = _player_arm_rot_deg
		enemy_arm.rotation_degrees = _enemy_arm_rot_deg

	# Screen shake decay
	if _shake_intensity > 0.1:
		main_layout.position = Vector2(
			randf_range(-_shake_intensity, _shake_intensity),
			randf_range(-_shake_intensity, _shake_intensity)
		)
		_shake_intensity = maxf(0.0, _shake_intensity - _shake_decay * delta)
	elif main_layout.position != Vector2.ZERO:
		main_layout.position = Vector2.ZERO

	# Blood vignette shader decay
	if _damage_flash > 0.001:
		_damage_flash = maxf(0.0, _damage_flash - delta * 2.4)
		var mat := arena_bg.material as ShaderMaterial
		if mat != null:
			mat.set_shader_parameter("damage_flash", _damage_flash)


func _make_box_style(bg: Color, border: Color, border_w: int = 3, radius: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	return sb


func _build_hp_bars() -> void:
	for child in player_hp_bar.get_children():
		child.queue_free()
	for child in enemy_hp_bar.get_children():
		child.queue_free()
	_player_hp_segments.clear()
	_enemy_hp_segments.clear()

	for i in range(max_hp):
		var p_seg := Panel.new()
		p_seg.custom_minimum_size = Vector2(36, 18)
		p_seg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		player_hp_bar.add_child(p_seg)
		_player_hp_segments.append(p_seg)

		var e_seg := Panel.new()
		e_seg.custom_minimum_size = Vector2(36, 18)
		e_seg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		enemy_hp_bar.add_child(e_seg)
		_enemy_hp_segments.append(e_seg)


func _update_hp_ui() -> void:
	player_name_label.text = "YOU"
	player_hp_value.text = "%d / %d" % [player_hp, max_hp]
	var enemy_name: String = GameState.namaLawanAktif.to_upper() if GameState.namaLawanAktif != "" else "ENEMY"
	enemy_name_label.text = enemy_name
	enemy_hp_value.text = "%d / %d" % [enemy_hp, max_hp]

	for i in range(_player_hp_segments.size()):
		var filled: bool = i < player_hp
		var bg: Color = COL_HP_PLAYER_FULL if filled else COL_HP_EMPTY
		var border: Color = COL_BORDER_BONE if filled else COL_BORDER_USED
		_player_hp_segments[i].add_theme_stylebox_override("panel", _make_box_style(bg, border, 2, 1))

	for i in range(_enemy_hp_segments.size()):
		# Fill from right to left for symmetrical duel tension
		var filled: bool = (_enemy_hp_segments.size() - 1 - i) < enemy_hp
		var bg: Color = COL_HP_ENEMY_FULL if filled else COL_HP_EMPTY
		var border: Color = COL_BORDER_BONE if filled else COL_BORDER_USED
		_enemy_hp_segments[i].add_theme_stylebox_override("panel", _make_box_style(bg, border, 2, 1))


func _style_choice_buttons() -> void:
	var normal_sb := _make_box_style(COL_BG_SLOT, COL_BORDER_RUST, 3, 2)
	var hover_sb := _make_box_style(COL_BG_SLOT_HOVER, COL_BORDER_BONE, 3, 2)
	var pressed_sb := _make_box_style(COL_BG_SLOT_ACTIVE, COL_BORDER_BLOOD, 3, 2)
	var disabled_sb := _make_box_style(COL_BG_SLOT_USED, COL_BORDER_USED, 2, 2)

	for btn in _choice_buttons:
		btn.add_theme_stylebox_override("normal", normal_sb)
		btn.add_theme_stylebox_override("hover", hover_sb)
		btn.add_theme_stylebox_override("pressed", pressed_sb)
		btn.add_theme_stylebox_override("disabled", disabled_sb)
		btn.add_theme_stylebox_override("focus", hover_sb)
		btn.add_theme_color_override("font_color", COL_TEXT_BONE)
		btn.add_theme_color_override("font_hover_color", Color.WHITE)
		btn.add_theme_color_override("font_disabled_color", COL_TEXT_MUTED)


func _highlight_selected_choice(selected: int) -> void:
	var normal_sb := _make_box_style(COL_BG_SLOT, COL_BORDER_RUST, 3, 2)
	var selected_sb := _make_box_style(COL_BG_SLOT_ACTIVE, COL_BORDER_BLOOD, 3, 2)
	for i in range(_choice_buttons.size()):
		_choice_buttons[i].add_theme_stylebox_override("normal", selected_sb if i == selected else normal_sb)


func _get_combat_item_defs() -> Array[Dictionary]:
	var defs: Array[Dictionary] = []
	var equipped: Array[ItemData] = GameState.get_equipped_items()
	if not equipped.is_empty():
		for item: ItemData in equipped:
			if item == null:
				continue
			var d := _item_data_to_def(item)
			d["item_data"] = item
			defs.append(d)
	if defs.is_empty():
		# Fallback default loadout for standalone scene testing
		defs = [
			{
				"kind": "bat",
				"name": "BASEBALL BAT",
				"short": "2X DMG",
				"tooltip": "Baseball Bat: Deal 2x damage if you win this round.",
				"icon": TEX_BAT,
				"sheet": SHEET_BAT,
				"frames": 8,
			},
			{
				"kind": "hourglass",
				"name": "HOURGLASS",
				"short": tr("+%dS TIME") % hourglass_bonus_time,
				"tooltip": tr("Broken Hourglass: Add +%d seconds to the round timer.") % hourglass_bonus_time,
				"icon": TEX_HOURGLASS,
				"sheet": SHEET_HOURGLASS,
				"frames": 8,
			},
			{
				"kind": "esteh",
				"name": "ES TEH MANIS",
				"short": "+1 HP",
				"tooltip": "Es Teh Manis: Heal +1 HP immediately.",
				"icon": TEX_ESTEH,
				"sheet": null,
				"frames": 1,
			},
			{
				"kind": "letter",
				"name": "LOVE LETTER",
				"short": "PEEK",
				"tooltip": "Expired Love Letter: Distract the enemy to peek their move.",
				"icon": TEX_LETTER,
				"sheet": null,
				"frames": 1,
			},
		]
	return defs


func _item_data_to_def(item: ItemData) -> Dictionary:
	var id_low: String = item.id.to_lower()
	var name_low: String = item.display_name.to_lower()
	if id_low == "001" or "bat" in name_low:
		return {
			"kind": "bat",
			"name": "BASEBALL BAT",
			"short": "2X DMG",
			"tooltip": "Baseball Bat: Deal 2x damage if you win this round.",
			"icon": item.icon if item.icon != null else TEX_BAT,
			"sheet": SHEET_BAT,
			"frames": 8,
		}
	elif id_low == "002" or "hourglass" in name_low:
		return {
			"kind": "hourglass",
			"name": "HOURGLASS",
			"short": tr("+%dS TIME") % hourglass_bonus_time,
			"tooltip": tr("Broken Hourglass: Add +%d seconds to the round timer.") % hourglass_bonus_time,
			"icon": item.icon if item.icon != null else TEX_HOURGLASS,
			"sheet": SHEET_HOURGLASS,
			"frames": 8,
		}
	elif id_low == "004" or "teh" in name_low:
		return {
			"kind": "esteh",
			"name": "ES TEH MANIS",
			"short": "+1 HP",
			"tooltip": "Es Teh Manis: Heal +1 HP immediately.",
			"icon": item.icon if item.icon != null else TEX_ESTEH,
			"sheet": null,
			"frames": 1,
		}
	elif id_low == "003" or "letter" in name_low:
		return {
			"kind": "letter",
			"name": "LOVE LETTER",
			"short": "PEEK",
			"tooltip": "Expired Love Letter: Distract the enemy to peek their move.",
			"icon": item.icon if item.icon != null else TEX_LETTER,
			"sheet": null,
			"frames": 1,
		}
	elif id_low == "rknife" or "knife" in name_low:
		return {
			"kind": "knife",
			"name": "RUSTY KNIFE",
			"short": "BLEED +1",
			"tooltip": "Rusty Knife: Winning this round inflicts Bleed (-1 HP next round).",
			"icon": item.icon if item.icon != null else TEX_KNIFE,
			"sheet": SHEET_KNIFE,
			"frames": 4,
		}
	return {
		"kind": "generic_dmg",
		"name": item.display_name.to_upper() if item.display_name != "" else "RELIC",
		"short": "2X DMG",
		"tooltip": item.description if item.description != "" else "Deal 2x damage if you win this round.",
		"icon": item.icon if item.icon != null else TEX_BAT,
		"sheet": null,
		"frames": 1,
	}


func _build_inventory_slots() -> void:
	for child in inventory_row.get_children():
		child.queue_free()
	item_slots.clear()
	animated_items.clear()

	var defs: Array[Dictionary] = _get_combat_item_defs()
	var normal_sb := _make_box_style(COL_BG_SLOT, COL_BORDER_RUST, 2, 2)
	var hover_sb := _make_box_style(COL_BG_SLOT_HOVER, COL_BORDER_AMBER, 2, 2)
	var pressed_sb := _make_box_style(COL_BG_SLOT_ACTIVE, COL_BORDER_BLOOD, 2, 2)
	var disabled_sb := _make_box_style(COL_BG_SLOT_USED, COL_BORDER_USED, 2, 2)

	inventory_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	inventory_row.add_theme_constant_override("separation", 12)

	for idx in range(defs.size()):
		var def: Dictionary = defs[idx]
		var slot_box := VBoxContainer.new()
		slot_box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		slot_box.custom_minimum_size = Vector2(80, 0)
		slot_box.alignment = BoxContainer.ALIGNMENT_CENTER
		slot_box.add_theme_constant_override("separation", 4)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(72, 72)
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		btn.icon = def["icon"]
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.expand_icon = true
		btn.tooltip_text = def["tooltip"]
		btn.add_theme_stylebox_override("normal", normal_sb)
		btn.add_theme_stylebox_override("hover", hover_sb)
		btn.add_theme_stylebox_override("pressed", pressed_sb)
		btn.add_theme_stylebox_override("disabled", disabled_sb)
		btn.add_theme_stylebox_override("focus", hover_sb)
		btn.pressed.connect(_on_item_slot_pressed.bind(idx))

		var lbl := Label.new()
		lbl.text = def["short"]
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_override("font", PIXEL_FONT)
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", COL_TEXT_BONE)

		slot_box.add_child(btn)
		slot_box.add_child(lbl)
		inventory_row.add_child(slot_box)

		if def["sheet"] != null and def["frames"] > 1:
			_attach_item_animation(btn, def["sheet"], def["frames"])

		item_slots.append({
			"def": def,
			"slot_box": slot_box,
			"button": btn,
			"label": lbl,
			"item_data": def.get("item_data", null),
			"used": false,
		})


func _attach_item_animation(btn: Button, sheet: Texture2D, frame_count: int) -> void:
	var frame_w: float = sheet.get_width() / float(frame_count)
	var frame_h: float = sheet.get_height()
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = Rect2(0.0, 0.0, frame_w, frame_h)
	btn.icon = atlas
	animated_items.append({
		"button": btn,
		"atlas": atlas,
		"frame_count": frame_count,
		"frame_w": frame_w,
		"frame_h": frame_h,
		"frame": 0,
		"timer": 0.0,
	})


func _update_item_animations(delta: float) -> void:
	if item_anim_fps <= 0.0:
		return
	var frame_dur: float = 1.0 / item_anim_fps
	for i in range(animated_items.size() - 1, -1, -1):
		var data: Dictionary = animated_items[i]
		if not is_instance_valid(data["button"]):
			animated_items.remove_at(i)
			continue
		var btn: Button = data["button"]
		var atlas: AtlasTexture = data["atlas"]
		if btn.disabled:
			if data["frame"] != 0:
				data["frame"] = 0
				data["timer"] = 0.0
				atlas.region = Rect2(0.0, 0.0, data["frame_w"], data["frame_h"])
			continue
		data["timer"] += delta
		if data["timer"] >= frame_dur:
			data["timer"] -= frame_dur
			data["frame"] = (data["frame"] + 1) % data["frame_count"]
			atlas.region = Rect2(data["frame"] * data["frame_w"], 0.0, data["frame_w"], data["frame_h"])


func _set_item_buttons_enabled(enabled: bool) -> void:
	for slot in item_slots:
		if not is_instance_valid(slot["button"]):
			continue
		var btn: Button = slot["button"]
		btn.disabled = (not enabled) or slot["used"]


func _reset_item_labels() -> void:
	for slot in item_slots:
		if slot["used"] or not is_instance_valid(slot["label"]):
			continue
		var lbl: Label = slot["label"]
		lbl.text = slot["def"]["short"]
		lbl.add_theme_color_override("font_color", COL_TEXT_BONE)


func _resolve_arm_sets() -> void:
	var player_id: String = GameState.karakterAktif
	_player_arm_set = ARM_SETS.get(player_id, ARM_SETS["iman"])
	var enemy_id: String = GameState.karakterLawanAktif
	_enemy_arm_set = ARM_SETS.get(enemy_id, ARM_SETS["cataclysm"])


func start_match() -> void:
	_resolve_arm_sets()
	_reset_arm_tween()
	_intro_playing = false
	_throw_playing = false
	_round_transitioning = false
	_bob_phase = 0.0
	_current_bob_speed = 4.5
	_current_bob_amp = 0.0
	result_banner.modulate.a = 1.0
	item_status_label.modulate.a = 1.0
	player_hp = max_hp
	enemy_hp = max_hp
	round_number = 1
	match_finished = false
	player_won = false
	enemy_bleed_stacks = 0

	for slot in item_slots:
		slot["used"] = false

	match_over_overlay.visible = false
	_update_hp_ui()
	_reset_item_labels()
	start_round(true)


func start_round(play_intro: bool = false) -> void:
	_reset_arm_tween()
	_throw_playing = false
	_round_transitioning = false
	player_choice = -1
	enemy_choice = randi() % 3
	double_damage_active = false
	bleed_armed = false
	_player_arm_offset = Vector2.ZERO
	_enemy_arm_offset = Vector2.ZERO
	_player_arm_rot_deg = 0.0
	_enemy_arm_rot_deg = 0.0

	player_arm.texture = _choice_to_arm_texture(Choice.ROCK, true)
	enemy_arm.texture = _choice_to_arm_texture(Choice.ROCK, false)
	player_arm.self_modulate = Color.WHITE
	enemy_arm.self_modulate = COL_ARM_ENEMY
	player_outline.visible = false
	enemy_outline.visible = false

	round_label.text = tr("ROUND %d") % round_number
	player_reveal_icon.texture = ICON_UNKNOWN
	player_reveal_label.text = "READY"
	enemy_reveal_icon.texture = ICON_UNKNOWN
	enemy_reveal_label.text = "???"
	result_banner.text = ""
	result_banner.modulate.a = 1.0
	item_status_label.text = ""
	item_status_label.modulate.a = 1.0
	peek_badge.text = ""
	peek_badge.visible = false

	_highlight_selected_choice(-1)
	_reset_item_labels()

	# Process active bleed from Rusty Knife at start of round
	if enemy_bleed_stacks > 0:
		enemy_bleed_stacks -= 1
		enemy_hp = max(0, enemy_hp - 1)
		_update_hp_ui()
		item_status_label.text = "BLEED TICKS! ENEMY -1 HP"
		item_status_label.add_theme_color_override("font_color", COL_TEXT_BLOOD)
		_trigger_hit_fx(false, 8.0)
		if enemy_hp <= 0:
			_finish_match(true)
			return

	countdown_label.text = str(round_time)
	countdown_label.add_theme_color_override("font_color", COL_TEXT_BONE)

	if play_intro:
		for btn in _choice_buttons:
			btn.disabled = true
		_set_item_buttons_enabled(false)
		_play_battle_intro()
	else:
		_begin_round_countdown()


func _begin_round_countdown() -> void:
	if match_finished:
		return
	for btn in _choice_buttons:
		btn.disabled = false
	_set_item_buttons_enabled(true)
	round_timer.wait_time = round_time
	round_timer.start()
	countdown_label.text = str(round_time)


func _on_choice_pressed(choice: int) -> void:
	if match_finished or _intro_playing or _throw_playing or _round_transitioning or round_timer.is_stopped():
		return
	player_choice = choice
	player_reveal_icon.texture = _choice_to_icon(choice)
	player_reveal_label.text = _choice_to_name(choice)
	player_outline.texture = _choice_to_arm_texture(choice, true)
	player_outline.visible = true
	_highlight_selected_choice(choice)
	_pop_control(player_reveal_card)


func _on_item_slot_pressed(idx: int) -> void:
	if idx < 0 or idx >= item_slots.size():
		return
	var slot: Dictionary = item_slots[idx]
	if slot["used"] or _intro_playing or _throw_playing or _round_transitioning or round_timer.is_stopped() or match_finished:
		return

	var kind: String = slot["def"]["kind"]
	match kind:
		"bat", "generic_dmg":
			slot["used"] = true
			double_damage_active = true
			slot["button"].disabled = true
			slot["label"].text = "ARMED!"
			slot["label"].add_theme_color_override("font_color", COL_TEXT_BLOOD)
			item_status_label.text = "2X DAMAGE ARMED! WIN THIS CLASH!"
			item_status_label.add_theme_color_override("font_color", COL_TEXT_BLOOD)
			player_arm.self_modulate = Color(1.25, 0.78, 0.78, 1.0)
		"hourglass":
			slot["used"] = true
			slot["button"].disabled = true
			round_timer.start(round_timer.time_left + hourglass_bonus_time)
			slot["label"].text = tr("+%dS!") % hourglass_bonus_time
			slot["label"].add_theme_color_override("font_color", COL_TEXT_AMBER)
			item_status_label.text = tr("TIME WARPED! +%d SECONDS") % hourglass_bonus_time
			item_status_label.add_theme_color_override("font_color", COL_TEXT_AMBER)
			_pop_control(countdown_panel)
		"esteh":
			if player_hp >= max_hp:
				item_status_label.text = "HP IS ALREADY FULL!"
				item_status_label.add_theme_color_override("font_color", COL_TEXT_MUTED)
				return
			slot["used"] = true
			slot["button"].disabled = true
			player_hp = min(player_hp + 1, max_hp)
			_update_hp_ui()
			slot["label"].text = "+1 HP!"
			slot["label"].add_theme_color_override("font_color", COL_TEXT_HEAL)
			item_status_label.text = "ES TEH MANIS! +1 HP RESTORED"
			item_status_label.add_theme_color_override("font_color", COL_TEXT_HEAL)
			_pop_control(player_hp_bar)
		"letter":
			slot["used"] = true
			slot["button"].disabled = true
			var pct: int = randi_range(65, 95)
			var hint: String = "%s (%d%%)" % [tr(_choice_to_name(enemy_choice)), pct]
			slot["label"].text = "PEEKED"
			slot["label"].add_theme_color_override("font_color", COL_TEXT_AMBER)
			peek_badge.text = tr("PEEK: %s") % hint
			peek_badge.visible = true
			enemy_outline.texture = _choice_to_arm_texture(enemy_choice, false)
			enemy_outline.visible = true
			_pop_control(peek_badge)
			item_status_label.text = tr("ENEMY DISTRACTED! LIKELY %s") % hint
			item_status_label.add_theme_color_override("font_color", COL_TEXT_AMBER)
		"knife":
			slot["used"] = true
			bleed_armed = true
			slot["button"].disabled = true
			slot["label"].text = "BLEED!"
			slot["label"].add_theme_color_override("font_color", COL_TEXT_BLOOD)
			item_status_label.text = "RUSTY BLADE COATED! WIN TO INFLICT BLEED"
			item_status_label.add_theme_color_override("font_color", COL_TEXT_BLOOD)
			player_arm.self_modulate = Color(1.15, 0.82, 0.72, 1.0)

	if slot["used"]:
		var item_res: ItemData = slot.get("item_data", null)
		if item_res != null:
			GameState.consume_equipped_item(item_res)
		_play_item_use_fx(slot["def"]["name"])
		_animate_and_remove_slot(slot)


func _animate_and_remove_slot(slot: Dictionary) -> void:
	var slot_box: Control = slot.get("slot_box", null)
	var btn: Button = slot.get("button", null)
	var lbl: Label = slot.get("label", null)
	if not is_instance_valid(slot_box) or not is_instance_valid(btn):
		return

	btn.disabled = true
	btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot_box.pivot_offset = slot_box.size * 0.5
	btn.pivot_offset = btn.size * 0.5

	var burn_color := COL_TEXT_AMBER
	var item_res: ItemData = slot.get("item_data", null)
	if item_res != null and item_res.tier != null:
		burn_color = item_res.tier.color.lightened(0.25)

	var mat := ShaderMaterial.new()
	mat.shader = SHADER_SLOT_DISSOLVE
	mat.set_shader_parameter("dissolve", 0.0)
	mat.set_shader_parameter("edge_color", burn_color)
	btn.material = mat

	var start_width := maxf(slot_box.size.x, 72.0)
	slot_box.custom_minimum_size.x = start_width
	var base_btn_x := btn.position.x

	# Stage 1: Hot golden flash + punch-up + micro-shake
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(btn, "modulate", Color(1.65, 1.35, 0.78, 1.0), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(btn, "scale", Vector2(1.18, 1.18), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_method(
		func(t: float) -> void:
			if is_instance_valid(btn):
				btn.position.x = base_btn_x + sin(t * TAU * 4.0) * 4.0 * (1.0 - t),
		0.0, 1.0, 0.14
	)

	# Stage 2: Pixel-dissolve burn + ember burst + label fade
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(btn):
			_spawn_slot_ember_burst(btn.global_position + btn.size * 0.5, burn_color)
	)
	tw.set_parallel(true)
	tw.tween_method(
		func(v: float) -> void:
			if is_instance_valid(mat):
				mat.set_shader_parameter("dissolve", v),
		0.0, 1.0, 0.30
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(btn, "scale", Vector2(0.75, 0.75), 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if is_instance_valid(lbl):
		tw.tween_property(lbl, "modulate:a", 0.0, 0.20)

	# Stage 3: Smooth horizontal collapse so remaining slots slide together
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(slot_box):
			slot_box.clip_contents = true
		if is_instance_valid(btn):
			btn.custom_minimum_size.x = 0.0
	)
	tw.chain().set_parallel(true)
	tw.tween_property(slot_box, "custom_minimum_size:x", 0.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(slot_box, "modulate:a", 0.0, 0.16)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(slot_box):
			slot_box.queue_free()
		_check_empty_scavenged_row()
	)


func _spawn_slot_ember_burst(global_center: Vector2, ember_color: Color) -> void:
	var fx := CPUParticles2D.new()
	fx.global_position = global_center
	fx.z_index = 50
	fx.one_shot = true
	fx.explosiveness = 0.88
	fx.amount = 24
	fx.lifetime = 0.55
	fx.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	fx.emission_rect_extents = Vector2(24.0, 24.0)
	fx.direction = Vector2(0.0, -1.0)
	fx.spread = 180.0
	fx.gravity = Vector2(0.0, -45.0)
	fx.initial_velocity_min = 45.0
	fx.initial_velocity_max = 130.0
	fx.scale_amount_min = 3.0
	fx.scale_amount_max = 6.0
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.96, 0.80, 1.0),
		Color(ember_color.r, ember_color.g, ember_color.b, 0.95),
		Color(0.25, 0.12, 0.10, 0.0),
	])
	fx.color_ramp = grad
	add_child(fx)
	fx.emitting = true
	get_tree().create_timer(0.7).timeout.connect(func() -> void:
		if is_instance_valid(fx):
			fx.queue_free()
	)


func _check_empty_scavenged_row() -> void:
	for s in item_slots:
		if not s["used"]:
			return
	if inventory_row.get_node_or_null("EmptyItemsLabel") != null:
		return
	var empty_lbl := Label.new()
	empty_lbl.name = "EmptyItemsLabel"
	empty_lbl.text = tr("NO ITEMS LEFT")
	empty_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	empty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	empty_lbl.add_theme_font_override("font", PIXEL_FONT)
	empty_lbl.add_theme_font_size_override("font_size", 14)
	empty_lbl.add_theme_color_override("font_color", COL_TEXT_MUTED)
	empty_lbl.modulate.a = 0.0
	inventory_row.add_child(empty_lbl)
	create_tween().tween_property(empty_lbl, "modulate:a", 1.0, 0.25)


func _play_item_use_fx(item_name: String) -> void:
	var sheet: Texture2D = ItemUseFx.cari_sheet(item_name)
	if sheet == null:
		return
	var previous: Node = arena_stage.get_node_or_null(ItemUseFx.NAMA_NODE)
	if previous != null:
		arena_stage.remove_child(previous)
		previous.queue_free()
	var fx := ItemUseFx.new()
	arena_stage.add_child(fx)
	fx.putar(sheet, arena_stage.size * Vector2(0.5, 0.64))


func _on_round_timer_timeout() -> void:
	countdown_label.text = "0"
	countdown_label.add_theme_color_override("font_color", COL_TEXT_MUTED)

	for btn in _choice_buttons:
		btn.disabled = true
	_set_item_buttons_enabled(false)

	# Hide countdown preview outlines as soon as countdown ends
	player_outline.visible = false
	enemy_outline.visible = false

	_play_throw_and_resolve()


func _resolve_round_outcome() -> void:
	if player_choice == -1:
		player_hp = max(0, player_hp - 1)
		result_banner.text = "TOO SLOW! -1 HP"
		result_banner.add_theme_color_override("font_color", COL_TEXT_BLOOD)
		_trigger_hit_fx(true, 10.0)
	elif player_choice == enemy_choice:
		result_banner.text = "DRAW!"
		result_banner.add_theme_color_override("font_color", COL_TEXT_AMBER)
		_shake_intensity = 4.0
	elif _is_player_win(player_choice, enemy_choice):
		var dmg: int = 2 if double_damage_active else 1
		enemy_hp = max(0, enemy_hp - dmg)
		if bleed_armed:
			enemy_bleed_stacks += 1
		if double_damage_active:
			result_banner.text = "SMASH! -2 HP"
			result_banner.add_theme_color_override("font_color", COL_TEXT_AMBER)
			_trigger_hit_fx(false, 18.0)
		elif bleed_armed:
			result_banner.text = "SLASH! -1 HP + BLEED"
			result_banner.add_theme_color_override("font_color", COL_TEXT_BLOOD)
			_trigger_hit_fx(false, 13.0)
		else:
			result_banner.text = "HIT! -1 HP"
			result_banner.add_theme_color_override("font_color", COL_TEXT_HEAL)
			_trigger_hit_fx(false, 11.0)
	else:
		player_hp = max(0, player_hp - 1)
		result_banner.text = "CRUSHED! -1 HP"
		result_banner.add_theme_color_override("font_color", COL_TEXT_BLOOD)
		_trigger_hit_fx(true, 12.0)

	_pop_control(result_banner)
	_update_hp_ui()

	if enemy_hp <= 0:
		_finish_match(true)
	elif player_hp <= 0:
		_finish_match(false)
	else:
		round_number += 1
		reset_timer.wait_time = result_display_time
		reset_timer.start()


func _finish_match(won: bool) -> void:
	match_finished = true
	player_won = won
	match_over_overlay.visible = true
	if won:
		match_over_title.text = "VICTORY"
		match_over_title.add_theme_color_override("font_color", COL_TEXT_AMBER)
		match_over_sub.text = "THE WASTELAND CLAIMS ANOTHER."
		primary_action_btn.text = "RETURN TO WORLD" if GameState.idLawanAktif != "" else "PLAY AGAIN"
		secondary_action_btn.visible = false
	else:
		match_over_title.text = "DEFEAT"
		match_over_title.add_theme_color_override("font_color", COL_TEXT_BLOOD)
		match_over_sub.text = "YOUR BONES STAY IN THE ALLEY."
		primary_action_btn.text = "REMATCH"
		secondary_action_btn.visible = GameState.idLawanAktif != ""
		secondary_action_btn.text = "RETURN TO WORLD"


func _on_reset_timer_timeout() -> void:
	if not match_finished:
		_play_round_reset_transition()


func _play_round_reset_transition() -> void:
	_reset_arm_tween()
	_round_transitioning = true

	_arm_tween = create_tween()

	# Phase 1: Pull arms slightly back & up while fading out previous round's banners
	_arm_tween.tween_property(self, "_player_arm_rot_deg", -16.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_arm_tween.parallel().tween_property(self, "_player_arm_offset", Vector2(-22.0, -8.0), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_arm_tween.parallel().tween_property(self, "_enemy_arm_rot_deg", 16.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_arm_tween.parallel().tween_property(self, "_enemy_arm_offset", Vector2(22.0, -8.0), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_arm_tween.parallel().tween_property(result_banner, "modulate:a", 0.0, 0.16)
	_arm_tween.parallel().tween_property(item_status_label, "modulate:a", 0.0, 0.16)

	# Midpoint: swap both arms back to Rock fist and refresh round HUD
	_arm_tween.tween_callback(func() -> void:
		player_arm.texture = _choice_to_arm_texture(Choice.ROCK, true)
		enemy_arm.texture = _choice_to_arm_texture(Choice.ROCK, false)
		player_arm.self_modulate = Color.WHITE
		enemy_arm.self_modulate = COL_ARM_ENEMY
		player_outline.visible = false
		enemy_outline.visible = false
		round_label.text = tr("ROUND %d") % round_number
		countdown_label.text = str(round_time)
		countdown_label.add_theme_color_override("font_color", COL_TEXT_BONE)
		player_reveal_icon.texture = ICON_UNKNOWN
		player_reveal_label.text = "READY"
		enemy_reveal_icon.texture = ICON_UNKNOWN
		enemy_reveal_label.text = "???"
		result_banner.text = ""
		result_banner.modulate.a = 1.0
		item_status_label.text = ""
		item_status_label.modulate.a = 1.0
		peek_badge.text = ""
		peek_badge.visible = false
		_highlight_selected_choice(-1)
		_reset_item_labels()
	)

	# Phase 2: Ease arms smoothly forward into neutral ready stance
	_arm_tween.tween_property(self, "_player_arm_rot_deg", 0.0, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_arm_tween.parallel().tween_property(self, "_player_arm_offset", Vector2.ZERO, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_arm_tween.parallel().tween_property(self, "_enemy_arm_rot_deg", 0.0, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_arm_tween.parallel().tween_property(self, "_enemy_arm_offset", Vector2.ZERO, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	_arm_tween.tween_callback(func() -> void:
		_round_transitioning = false
		if not match_finished:
			start_round(false)
	)


func _on_primary_action_pressed() -> void:
	if player_won and GameState.idLawanAktif != "":
		GameState.kembaliKeDunia(true)
	else:
		start_match()


func _on_secondary_action_pressed() -> void:
	GameState.kalahTotal()


func _reset_arm_tween() -> void:
	if _arm_tween != null and _arm_tween.is_running():
		_arm_tween.kill()
	_arm_tween = null


func _play_battle_intro() -> void:
	_reset_arm_tween()
	_intro_playing = true
	# Start both hands aimed upward and slightly tucked back
	_player_arm_rot_deg = -72.0
	_enemy_arm_rot_deg = 72.0
	_player_arm_offset = Vector2(-28.0, -10.0)
	_enemy_arm_offset = Vector2(28.0, -10.0)

	_arm_tween = create_tween()
	_arm_tween.tween_interval(0.18)
	_arm_tween.tween_property(self, "_player_arm_rot_deg", 0.0, 0.48).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_arm_tween.parallel().tween_property(self, "_enemy_arm_rot_deg", 0.0, 0.48).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_arm_tween.parallel().tween_property(self, "_player_arm_offset", Vector2.ZERO, 0.48).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_arm_tween.parallel().tween_property(self, "_enemy_arm_offset", Vector2.ZERO, 0.48).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_arm_tween.tween_callback(func() -> void:
		_intro_playing = false
		_begin_round_countdown()
	)


func _play_throw_and_resolve() -> void:
	_reset_arm_tween()
	_throw_playing = true
	var player_acted: bool = (player_choice != -1)
	if not player_acted:
		player_arm.texture = _choice_to_arm_texture(Choice.ROCK, true)
		player_arm.self_modulate = Color(0.55, 0.5, 0.5, 0.85)

	_arm_tween = create_tween()

	# Phase 1: Wind-up (arm goes slightly up & back)
	if player_acted:
		_arm_tween.tween_property(self, "_player_arm_rot_deg", -22.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_arm_tween.parallel().tween_property(self, "_player_arm_offset", Vector2(-18.0, -24.0), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_arm_tween.parallel().tween_property(self, "_enemy_arm_rot_deg", 22.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_arm_tween.parallel().tween_property(self, "_enemy_arm_offset", Vector2(18.0, -24.0), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		_arm_tween.tween_property(self, "_enemy_arm_rot_deg", 22.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_arm_tween.parallel().tween_property(self, "_enemy_arm_offset", Vector2(18.0, -24.0), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Swap textures to chosen hands as the downward/forward throw begins
	_arm_tween.tween_callback(func() -> void:
		if player_acted:
			player_arm.texture = _choice_to_arm_texture(player_choice, true)
		enemy_arm.texture = _choice_to_arm_texture(enemy_choice, false)
		enemy_reveal_icon.texture = _choice_to_icon(enemy_choice)
		enemy_reveal_label.text = _choice_to_name(enemy_choice)
		_pop_control(enemy_reveal_card)
	)

	# Phase 2: Move down and forward into the clash
	if player_acted:
		_arm_tween.tween_property(self, "_player_arm_rot_deg", 8.0, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_arm_tween.parallel().tween_property(self, "_player_arm_offset", Vector2(56.0, 14.0), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_arm_tween.parallel().tween_property(self, "_enemy_arm_rot_deg", -8.0, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_arm_tween.parallel().tween_property(self, "_enemy_arm_offset", Vector2(-56.0, 14.0), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_arm_tween.tween_property(self, "_enemy_arm_rot_deg", -8.0, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_arm_tween.parallel().tween_property(self, "_enemy_arm_offset", Vector2(-56.0, 14.0), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# Resolve damage & hit FX right on clash impact
	_arm_tween.tween_callback(_resolve_round_outcome)

	# Phase 3: Settle smoothly back to horizontal stance
	if player_acted:
		_arm_tween.tween_property(self, "_player_arm_rot_deg", 0.0, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		_arm_tween.parallel().tween_property(self, "_player_arm_offset", Vector2.ZERO, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		_arm_tween.parallel().tween_property(self, "_enemy_arm_rot_deg", 0.0, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		_arm_tween.parallel().tween_property(self, "_enemy_arm_offset", Vector2.ZERO, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	else:
		_arm_tween.tween_property(self, "_enemy_arm_rot_deg", 0.0, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		_arm_tween.parallel().tween_property(self, "_enemy_arm_offset", Vector2.ZERO, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)

	_arm_tween.tween_callback(func() -> void:
		_throw_playing = false
	)


func _trigger_hit_fx(hit_player: bool, shake: float) -> void:
	_shake_intensity = maxf(_shake_intensity, shake)
	if hit_player:
		_damage_flash = 1.0
		var tw := create_tween()
		tw.tween_property(player_arm, "self_modulate", Color(1.5, 0.35, 0.35, 1.0), 0.06)
		tw.tween_property(player_arm, "self_modulate", Color.WHITE, 0.22)
	else:
		var tw := create_tween()
		tw.tween_property(enemy_arm, "self_modulate", Color(1.5, 0.45, 0.35, 1.0), 0.06)
		tw.tween_property(enemy_arm, "self_modulate", COL_ARM_ENEMY, 0.22)


func _pop_control(ctrl: Control) -> void:
	ctrl.pivot_offset = ctrl.size * 0.5
	ctrl.scale = Vector2(1.16, 1.16)
	var tw := create_tween()
	tw.tween_property(ctrl, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _choice_to_name(choice: int) -> String:
	match choice:
		Choice.ROCK:
			return "ROCK"
		Choice.PAPER:
			return "PAPER"
		Choice.SCISSORS:
			return "SCISSORS"
	return "???"


func _choice_to_icon(choice: int) -> Texture2D:
	match choice:
		Choice.ROCK:
			return ICON_ROCK
		Choice.PAPER:
			return ICON_PAPER
		Choice.SCISSORS:
			return ICON_SCISSORS
	return ICON_UNKNOWN


func _choice_to_arm_texture(choice: int, is_player: bool = true) -> Texture2D:
	var arm_set: Dictionary = _player_arm_set if is_player else _enemy_arm_set
	return arm_set.get(choice, arm_set[Choice.ROCK])


func _is_player_win(p: int, e: int) -> bool:
	return (
		(p == Choice.ROCK and e == Choice.SCISSORS) or
		(p == Choice.SCISSORS and e == Choice.PAPER) or
		(p == Choice.PAPER and e == Choice.ROCK)
	)
