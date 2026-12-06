extends Control 

@export var all_items: Array[ItemData] = []
@export var max_chance: float = 0.95

@onready var tier_option: OptionButton = $TargetTierRow/TargetTierOption
@onready var wheel: Control = $UpgradeWheel
@onready var power_label: Label = $InfoPanel/PowerLabel
@onready var pool_label: Label = $InfoPanel/ScrollContainer/PoolLabel
@onready var spin_button: Button = $InfoPanel/SpinButton
@onready var result_label: Label = $InfoPanel/ResultLabel
@onready var inventory_box: HBoxContainer = $InventoryScroll/InventoryBox
@onready var add_common_button: Button = $TestControls/AddCommonButton
@onready var add_rare_button: Button = $TestControls/AddRareButton
@onready var reset_button: Button = $TestControls/ResetButton

var inventory: Array[ItemData]:
	get: return GameState.inventory
var upgradeable_tiers: Array[TierData] = []
var target_tier: TierData
var selected_indices: Array[int] = []
var pending_won: bool = false
var pending_reward: ItemData = null
var pending_roll: float = 0.0
var pending_chance: float = 0.0
var _sedang_transaksi: bool = false

func _ready() -> void:
	# Uses your existing .tres items automatically if All Items is left empty in the Inspector
	if all_items.is_empty():
		_load_items("res://data/items/")
		
	_setup_tiers()
	# Hanya isi starter test item jika dijalankan standalone (F6) dan belum ada item
	if get_tree().current_scene == self and _hitung_item_valid() == 0:
		_reset_inventory()
	tier_option.item_selected.connect(_on_tier_selected)
	spin_button.pressed.connect(_on_spin_pressed)
	wheel.spin_finished.connect(_on_spin_finished)
	add_common_button.pressed.connect(_on_add_common_pressed)
	add_rare_button.pressed.connect(_on_add_rare_pressed)
	reset_button.pressed.connect(_on_reset_pressed)
	if not GameState.inventory_berubah.is_connected(_on_game_inventory_changed):
		GameState.inventory_berubah.connect(_on_game_inventory_changed)
	_refresh_ui()


func _exit_tree() -> void:
	if GameState.inventory_berubah.is_connected(_on_game_inventory_changed):
		GameState.inventory_berubah.disconnect(_on_game_inventory_changed)


func _is_valid_inventory_item(item: ItemData) -> bool:
	return item != null and item.tier != null and not item.is_map_only() and not InventoryState.adalah_item_reveal(item)


func _hitung_item_valid() -> int:
	var jumlah := 0
	for item in inventory:
		if _is_valid_inventory_item(item):
			jumlah += 1
	return jumlah


func _on_game_inventory_changed(_item: ItemData) -> void:
	if _sedang_transaksi or wheel.is_spin:
		return
	selected_indices.clear()
	_refresh_ui()
	
func _load_items(folder_path: String) -> void: 
	var dir := DirAccess.open(folder_path)
	if dir == null:
		push_warning("Could not open folder: " + folder_path)
		return
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "": 
		if not dir.current_is_dir():
			var clean_name := file_name.trim_suffix(".remap")
			if clean_name.ends_with(".tres") or clean_name.ends_with(".res"): 
				var res := load(folder_path.path_join(clean_name))
				if res is ItemData: 
					all_items.append(res)
		file_name = dir.get_next()
	dir.list_dir_end()	 
	
func _setup_tiers() -> void:
	var seen: Dictionary = {}
	var tiers: Array[TierData] = []
	for item in all_items:
		if item != null and item.tier != null and item.tier.id != "" and not seen.has(item.tier.id):
			seen[item.tier.id] = true
			tiers.append(item.tier)
	tiers.sort_custom(func(a: TierData, b: TierData) -> bool: return a.rank < b.rank)
	upgradeable_tiers.clear()
	for tier in tiers:
		if tier.upgrade_cost > 0.0:
			upgradeable_tiers.append(tier)
	tier_option.clear()
	for tier in upgradeable_tiers:
		tier_option.add_item("%s (Cost: %.0f)" % [tier.display_name, tier.upgrade_cost])
	if not upgradeable_tiers.is_empty():
		target_tier = upgradeable_tiers[0]

func _reset_inventory() -> void:
	_sedang_transaksi = true
	for i in range(inventory.size() - 1, -1, -1):
		if _is_valid_inventory_item(inventory[i]):
			GameState.hapus_item_di(i)
	selected_indices.clear()
	var commons := _get_items_by_rank(_get_lowest_rank())
	if not commons.is_empty():
		for i in range(4):
			GameState.tambah_item(commons[i % commons.size()])
	_sedang_transaksi = false
	result_label.text = "Select lower-tier items below, then spin!"

func _get_lowest_rank() -> int:
	var lowest := 999999
	for item in all_items:
		if item != null and item.tier != null and item.tier.rank < lowest:
			lowest = item.tier.rank
	return lowest

func _get_items_by_rank(rank: int) -> Array[ItemData]:
	var result: Array[ItemData] = []
	for item in all_items:
		if item != null and item.tier != null and item.tier.rank == rank:
			result.append(item)
	return result

func _get_items_by_tier(tier: TierData) -> Array[ItemData]:
	var result: Array[ItemData] = []
	if tier == null:
		return result
	for item in all_items:
		if item != null and item.tier != null and item.tier.id == tier.id:
			result.append(item)
	return result

func _refresh_ui() -> void:
	for child in inventory_box.get_children():
		child.queue_free()
	var ada_item := false
	for i in range(inventory.size()):
		var item := inventory[i]
		if not _is_valid_inventory_item(item):
			continue
		ada_item = true
		var is_eligible := (target_tier != null) and (item.get_tier_rank() < target_tier.rank)
		var is_selected := i in selected_indices
		var slot := VBoxContainer.new()
		slot.custom_minimum_size = Vector2(130, 140)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(88, 88)
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		btn.toggle_mode = true
		btn.button_pressed = is_selected
		btn.disabled = (not is_eligible) or wheel.is_spin
		btn.icon = item.icon
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.expand_icon = true
		if is_selected:
			btn.modulate = Color(0.55, 1.0, 0.65, 1.0)
		btn.toggled.connect(_on_item_toggled.bind(i))
		var name_lbl := Label.new()
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.text = item.display_name
		var meta_lbl := Label.new()
		meta_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		meta_lbl.text = "[SACRIFICE] +%.0f" % item.get_upgrade_price() if is_selected else "%s (%.0f)" % [item.get_tier_name(), item.get_upgrade_price()]
		slot.add_child(btn)
		slot.add_child(name_lbl)
		slot.add_child(meta_lbl)
		inventory_box.add_child(slot)
	if not ada_item:
		var kosong_lbl := Label.new()
		kosong_lbl.text = "No items in your bag to upgrade."
		kosong_lbl.add_theme_font_size_override("font_size", 16)
		kosong_lbl.add_theme_color_override("font_color", Color(0.75, 0.78, 0.85, 1))
		inventory_box.add_child(kosong_lbl)
	_update_chance_and_info()

func _update_chance_and_info() -> void:
	if target_tier == null:
		wheel.win_chance = 0.0
		spin_button.disabled = true
		return
	var total_power := 0.0
	for idx in selected_indices:
		if idx < inventory.size():
			total_power += inventory[idx].get_upgrade_price()
	var chance := 0.0
	if target_tier.upgrade_cost > 0.0 and total_power > 0.0:
		chance = clampf(total_power / target_tier.upgrade_cost, 0.0, max_chance)
	wheel.win_chance = chance
	power_label.text = "Sacrifice Power: %.0f / %.0f" % [total_power, target_tier.upgrade_cost]
	var pool := _get_items_by_tier(target_tier)
	var lines := PackedStringArray(["Possible %s Rewards:" % target_tier.display_name])
	for reward in pool:
		lines.append("- " + reward.display_name)
	pool_label.text = "\n".join(lines)
	spin_button.disabled = selected_indices.is_empty() or wheel.is_spin or pool.is_empty()

func _on_tier_selected(index: int) -> void:
	target_tier = upgradeable_tiers[index]
	selected_indices.clear()
	_refresh_ui()

func _on_item_toggled(pressed: bool, idx: int) -> void:
	if wheel.is_spin:
		return
	if pressed and idx not in selected_indices:
		selected_indices.append(idx)
	elif not pressed:
		selected_indices.erase(idx)
	_refresh_ui()

func _on_spin_pressed() -> void:
	if selected_indices.is_empty() or wheel.is_spin or target_tier == null:
		return
	var pool := _get_items_by_tier(target_tier)
	if pool.is_empty():
		return
	pending_chance = wheel.win_chance
	pending_roll = randf()
	pending_won = pending_roll < pending_chance
	pending_reward = pool.pick_random() if pending_won else null
	# Remove sacrificed items back-to-front from GameState inventory
	_sedang_transaksi = true
	selected_indices.sort()
	selected_indices.reverse()
	for idx in selected_indices:
		GameState.hapus_item_di(idx)
	selected_indices.clear()
	_sedang_transaksi = false
	# Lock controls while spinning
	spin_button.disabled = true
	tier_option.disabled = true
	add_common_button.disabled = true
	add_rare_button.disabled = true
	reset_button.disabled = true
	for slot in inventory_box.get_children():
		for child in slot.get_children():
			if child is Button:
				child.disabled = true
	result_label.text = "Spinning..."
	wheel.spin_result(pending_roll, pending_won)

func _on_spin_finished() -> void:
	if pending_won and pending_reward != null:
		_sedang_transaksi = true
		GameState.tambah_item(pending_reward)
		_sedang_transaksi = false
		result_label.text = "SUCCESS! Got [%s] %s!\n(Rolled %.1f%% vs %.1f%%)" % [
			pending_reward.get_tier_name(), pending_reward.display_name,
			pending_roll * 100.0, pending_chance * 100.0
		]
	else:
		result_label.text = "FAILED! Sacrificed items lost...\n(Rolled %.1f%% vs %.1f%%)" % [
			pending_roll * 100.0, pending_chance * 100.0
		]
	tier_option.disabled = false
	add_common_button.disabled = false
	add_rare_button.disabled = false
	reset_button.disabled = false
	_refresh_ui()

func _on_add_common_pressed() -> void:
	var commons := _get_items_by_rank(_get_lowest_rank())
	if not commons.is_empty():
		GameState.tambah_item(commons.pick_random())

func _on_add_rare_pressed() -> void:
	if not upgradeable_tiers.is_empty():
		var pool := _get_items_by_tier(upgradeable_tiers[0])
		if not pool.is_empty():
			GameState.tambah_item(pool.pick_random())

func _on_reset_pressed() -> void:
	_reset_inventory()
	_refresh_ui()
