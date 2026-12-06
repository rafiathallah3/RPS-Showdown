extends Control

enum OfferType {
	tier_Bulk,       #Exchange multiple lowered itmes for a higher tier one
	same_Tier,       #Equivalent tier exchange 
	specific_Item    #Asks for PC item in their inventory 
}

class ShopOffer: 
	var item: ItemData
	var offer_type: OfferType
	var required_tier: TierData = null 
	var required_item: ItemData = null 
	var required_count: int = 1 
	var dialog: String = ""
	var sold: bool = false 

@export var all_items: Array[ItemData] = []
@export var item_shelf_size: int = 6
@export var bulk_trade_count: int = 4
@export var min_epics: int = 1
@export var max_epics: int = 2
@export_range(0.0, 1.0, 0.05) var legendary_chance: float = 0.10  

@onready var shelf_grid: GridContainer = $ShelfGrid
@onready var dialog_label: Label = $ShopkeeperPanel/DialogLabel
@onready var item_desc_scroll: ScrollContainer = get_node_or_null("ShopkeeperPanel/ItemDescScroll") as ScrollContainer
@onready var item_desc_label: Label = get_node_or_null("ShopkeeperPanel/ItemDescScroll/ItemDescLabel") as Label
@onready var offer_status_label: Label = $ShopkeeperPanel/OfferStatusLabel
@onready var trade_button: Button = $ShopkeeperPanel/TradeButton
@onready var inventory_box: HBoxContainer = $InventoryScroll/InventoryBox 

#Test Control, Remove Later yaa
@onready var restock_button: Button = $TestControls/RestockButton
@onready var add_common_button: Button = $TestControls/AddCommonButton
@onready var add_rare_button: Button = $TestControls/AddRareButton
@onready var reset_button: Button = $TestControls/ResetButton

var sorted_tiers: Array[TierData] = []
var inventory: Array[ItemData]:
	get: return GameState.inventory
var shelf_offers: Array[ShopOffer] = []

var selected_shelf_idx: int = -1
var selected_inventory_indices: Array[int] = []
var greeting: String = "Howdy! Fancy any of my wares?"
var _sedang_transaksi: bool = false

func _ready() -> void: 
	if all_items.is_empty():
		_load_items_from_folder("res://data/items")
	_setup_tiers()
	# Hanya isi starter test item jika dijalankan standalone (F6) dan belum ada item tradeable
	if get_tree().current_scene == self and _hitung_item_tradeable() == 0:
		_reset_inventory()
	_restock_shelf()
	
	trade_button.pressed.connect(_on_trade_pressed)
	restock_button.pressed.connect(_on_restock_pressed)
	add_common_button.pressed.connect(_on_add_common_pressed)
	add_rare_button.pressed.connect(_on_add_rare_pressed)
	reset_button.pressed.connect(_on_reset_pressed)
	if not GameState.inventory_berubah.is_connected(_on_game_inventory_changed):
		GameState.inventory_berubah.connect(_on_game_inventory_changed)
	_refresh_all()


func _exit_tree() -> void:
	if GameState.inventory_berubah.is_connected(_on_game_inventory_changed):
		GameState.inventory_berubah.disconnect(_on_game_inventory_changed)


func _is_tradeable_item(item: ItemData) -> bool:
	return item != null and item.tier != null and not item.is_map_only() and not InventoryState.adalah_item_reveal(item)


func _hitung_item_tradeable() -> int:
	var jumlah := 0
	for item in inventory:
		if _is_tradeable_item(item):
			jumlah += 1
	return jumlah


func _on_game_inventory_changed(_item: ItemData) -> void:
	if _sedang_transaksi:
		return
	selected_inventory_indices.clear()
	_refresh_all()
	
func _load_items_from_folder(folder_path: String) -> void:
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
	
	#-- Tier & Items Stuff 
func _setup_tiers()-> void: 
	var seen: Dictionary = {}
	sorted_tiers.clear()
	for item in all_items: 
		if item != null and item.tier != null and item.tier.id != "" and not seen.has(item.tier.id):
			seen[item.tier.id] = true 
			sorted_tiers.append(item.tier)
	sorted_tiers.sort_custom(func(a: TierData, b: TierData) -> bool: 
		return a.rank < b.rank	
	)
	
func _get_lower_tier(tier: TierData) -> TierData: 
	if tier == null: 
		return null 
	for i in range(sorted_tiers.size()):
		if sorted_tiers[i].id == tier.id: 
			return sorted_tiers[i - 1] if i > 0 else null 
	return null 
	
func _get_items_by_tier(tier: TierData) -> Array[ItemData]: 
	var result: Array[ItemData] = []
	if tier == null: 
		return result 
	for item in all_items: 
		if item != null and item.tier != null and item.tier.id == tier.id: 
			result.append(item)
	return result

func _get_tier_by_id(tier_id: String) -> TierData:
	for tier in sorted_tiers:
		if tier.id == tier_id and tier.drop_weight > 0.0:
			return tier
	return null
	
func _pick_unique_from_tier(tier: TierData, used_ids: Dictionary) -> ItemData:
	var pool := _get_items_by_tier(tier)
	if pool.is_empty():
		return null
	var unused: Array[ItemData] = []
	for item in pool:
		if not used_ids.has(item.id):
			unused.append(item)
	var chosen: ItemData = unused.pick_random() if not unused.is_empty() else pool.pick_random()
	used_ids[chosen.id] = true
	return chosen
	
#-- Offer generation 
func _restock_shelf() -> void:
	shelf_offers.clear()
	selected_shelf_idx = -1
	selected_inventory_indices.clear()
	if all_items.is_empty():
		return
	var common_tier := _get_tier_by_id("common")
	var rare_tier := _get_tier_by_id("rare")
	var epic_tier := _get_tier_by_id("epic")
	var legendary_tier := _get_tier_by_id("legendary")
	var chosen_items: Array[ItemData] = []
	var used_ids: Dictionary = {}
	# 1. Occasional Legendary (0 or 1 max)
	var has_legendary := false
	if legendary_tier != null and randf() < legendary_chance:
		var leg_item := _pick_unique_from_tier(legendary_tier, used_ids)
		if leg_item != null:
			chosen_items.append(leg_item)
			has_legendary = true
	# 2. 1 to 2 Epics (cap at 1 if a Legendary rolled, so Common/Rare stays >= 4 of 6 slots)
	if epic_tier != null:
		var epic_cap := 1 if has_legendary else max_epics
		var epic_count := randi_range(mini(min_epics, epic_cap), epic_cap)
		for i in range(epic_count):
			if chosen_items.size() >= item_shelf_size:
				break
			var epic_item := _pick_unique_from_tier(epic_tier, used_ids)
			if epic_item != null:
				chosen_items.append(epic_item)
	# 3. Fill remaining majority slots (4–5 slots) with Common & Rare weighted by drop_weight
	var base_tiers: Array[TierData] = []
	if common_tier != null:
		base_tiers.append(common_tier)
	if rare_tier != null:
		base_tiers.append(rare_tier)
	while chosen_items.size() < item_shelf_size:
		var picked_tier := _pick_weighted_from_list(base_tiers)
		if picked_tier == null:
			break
		var base_item := _pick_unique_from_tier(picked_tier, used_ids)
		if base_item != null:
			chosen_items.append(base_item)
	# Shuffle so Epic/Legendary don't always appear in the same top-left slots
	chosen_items.shuffle()
	for shop_item in chosen_items:
		shelf_offers.append(_offer_for_item(shop_item))
	dialog_label.text = greeting
	
func _pick_weighted_from_list(tier_list: Array[TierData]) -> TierData:
	var valid_tiers: Array[TierData] = []
	var total_weight := 0.0
	for tier in tier_list:
		if tier != null and tier.drop_weight > 0.0 and not _get_items_by_tier(tier).is_empty():
			valid_tiers.append(tier)
			total_weight += tier.drop_weight
	if valid_tiers.is_empty():
		return null
	var roll := randf() * total_weight
	var running := 0.0
	for tier in valid_tiers:
		running += tier.drop_weight
		if roll <= running:
			return tier
	return valid_tiers.back()
	
func _offer_for_item(shop_item: ItemData) -> ShopOffer: 
	var offer := ShopOffer.new()
	offer.item = shop_item
	
	var lower_tier := _get_lower_tier(shop_item.tier)
	var matching_owned: Array[ItemData] = []
	var seen_owned_ids: Dictionary = {}
	for owned in inventory:
		if _is_tradeable_item(owned) and shop_item.tier != null:
			if seen_owned_ids.has(owned.id):
				continue
			var is_same_tier := (owned.tier.id == shop_item.tier.id and owned.id != shop_item.id)
			var is_one_tier_lower := (shop_item.tier.id == "rare" and lower_tier != null and owned.tier.id == lower_tier.id)
			if is_same_tier or is_one_tier_lower:
				seen_owned_ids[owned.id] = true
				matching_owned.append(owned)
				
	var possible_types: Array[OfferType] = [OfferType.same_Tier]
	if lower_tier != null: 
		possible_types.append(OfferType.tier_Bulk)
	if not matching_owned.is_empty():
		possible_types.append(OfferType.specific_Item)
	
	offer.offer_type = possible_types.pick_random()
	
	match offer.offer_type: 
		OfferType.tier_Bulk: 
			offer.required_count = bulk_trade_count 
			offer.required_tier = lower_tier
			offer.dialog = "\"I would like %d %s items for this one.\""% [
				offer.required_count, 
				lower_tier.display_name, 
			]
		OfferType.same_Tier: 
			offer.required_tier = shop_item.tier
			offer.required_count = 1 
			offer.dialog = "\"An equivalent exchange of 1 %s item for this %s.\"" % [
				shop_item.get_tier_name(),
				shop_item.display_name,
			]
		OfferType.specific_Item:
			var wanted: ItemData = matching_owned.pick_random()
			offer.required_item = wanted
			offer.required_count = 1
			if lower_tier != null and wanted.tier.id == lower_tier.id:
				offer.dialog = "\"I've been looking for a %s! Hand it over and this %s is yours — lucky day!\"" % [
					wanted.display_name,
					shop_item.display_name,
				]
			else:
				offer.dialog = "\"Ooh, I see you have a %s! Give me that and this %s is yours.\"" % [
					wanted.display_name,
					shop_item.display_name,
				]
	return offer

func _does_item_match(inv_item: ItemData, offer: ShopOffer) -> bool: 
	if not _is_tradeable_item(inv_item) or offer == null or offer.sold: 
		return false
	match offer.offer_type: 
		OfferType.tier_Bulk, OfferType.same_Tier: 
			return inv_item.tier != null and offer.required_tier != null and inv_item.tier.id == offer.required_tier.id 
		OfferType.specific_Item: 
			return offer.required_item != null and inv_item.id == offer.required_item.id
	return false
	
#-- UI Stuff man idk 
func _refresh_all() -> void:
	_refresh_shelf_ui()
	_refresh_inventory_ui()
	_refresh_trade_status()

func _refresh_shelf_ui() -> void:
	for child in shelf_grid.get_children():
		child.queue_free()
	
	for i in range(shelf_offers.size()):
		var offer := shelf_offers[i]
		var is_selected := (i == selected_shelf_idx)
		var slot := VBoxContainer.new()
		slot.custom_minimum_size = Vector2(138, 124)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(82, 82)
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		btn.disabled = offer.sold
		btn.icon = offer.item.icon
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.expand_icon = true
		if offer.sold:
			btn.modulate = Color(0.4, 0.4, 0.4, 0.6)
		
		elif is_selected:
			btn.modulate = Color(1.0, 0.92, 0.45, 1.0)
		btn.mouse_entered.connect(_on_shelf_hover.bind(i))
		btn.mouse_exited.connect(_on_shelf_hover_done)
		btn.pressed.connect(_pressed_on_shelf.bind(i))
		var name_lbl := Label.new()
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.add_theme_font_size_override("font_size", 13)
		name_lbl.text = "SOLD" if offer.sold else offer.item.display_name
		var tier_lbl := Label.new()
		tier_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tier_lbl.add_theme_font_size_override("font_size", 12)
		tier_lbl.text = "" if offer.sold else offer.item.get_tier_name()
		
		if offer.item.tier != null:
			tier_lbl.add_theme_color_override("font_color", offer.item.tier.color)
		slot.add_child(btn)
		slot.add_child(name_lbl)
		slot.add_child(tier_lbl)
		shelf_grid.add_child(slot)

func _refresh_inventory_ui() -> void:
	for child in inventory_box.get_children():
		child.queue_free()
	
	var active_offer: ShopOffer = null
	
	if selected_shelf_idx >= 0 and selected_shelf_idx < shelf_offers.size():
		active_offer = shelf_offers[selected_shelf_idx]
	
	var ada_item := false
	for i in range(inventory.size()):
		var item := inventory[i]
		if not _is_tradeable_item(item):
			continue
		ada_item = true
		var is_selected := i in selected_inventory_indices
		var can_offer := _does_item_match(item, active_offer)
		# Disable extra items once player already picked enough (keep already-selected ones clickable to deselect)
		var reached_limit := active_offer != null and selected_inventory_indices.size() >= active_offer.required_count
		var slot := VBoxContainer.new()
		slot.custom_minimum_size = Vector2(130, 145)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(84, 84)
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		btn.toggle_mode = true
		btn.button_pressed = is_selected
		btn.disabled = (active_offer == null) or (not can_offer) or (reached_limit and not is_selected)
		btn.icon = item.icon
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.expand_icon = true
		if is_selected:
			btn.modulate = Color(0.55, 1.0, 0.65, 1.0)
		btn.toggled.connect(_on_inventory_item_toggled.bind(i))
		var name_lbl := Label.new()
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.add_theme_font_size_override("font_size", 13)
		name_lbl.text = item.display_name
		var tier_lbl := Label.new()
		tier_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tier_lbl.add_theme_font_size_override("font_size", 12)
		tier_lbl.text = "[OFFERED]" if is_selected else item.get_tier_name()
		slot.add_child(btn)
		slot.add_child(name_lbl)
		slot.add_child(tier_lbl)
		inventory_box.add_child(slot)

	if not ada_item:
		var kosong_lbl := Label.new()
		kosong_lbl.text = "No tradeable items in your bag."
		kosong_lbl.add_theme_font_size_override("font_size", 16)
		kosong_lbl.add_theme_color_override("font_color", Color(0.75, 0.78, 0.85, 1))
		inventory_box.add_child(kosong_lbl)

func _refresh_trade_status() -> void:
	if selected_shelf_idx < 0 or selected_shelf_idx >= shelf_offers.size():
		if item_desc_label != null:
			item_desc_label.text = ""
		if item_desc_scroll != null:
			item_desc_scroll.visible = false
		offer_status_label.text = "Click an item on the shelf to start bartering."
		trade_button.disabled = true
		return
	
	var offer := shelf_offers[selected_shelf_idx]
	
	if offer.sold:
		if item_desc_label != null:
			item_desc_label.text = ""
		if item_desc_scroll != null:
			item_desc_scroll.visible = false
		offer_status_label.text = "This item is already sold."
		trade_button.disabled = true
		return
	if item_desc_label != null and item_desc_scroll != null:
		var desc_teks: String = offer.item.description.strip_edges()
		if desc_teks.is_empty():
			item_desc_label.text = "%s (%s)" % [offer.item.display_name, offer.item.get_tier_name()]
		else:
			item_desc_label.text = "%s (%s)\n%s" % [offer.item.display_name, offer.item.get_tier_name(), desc_teks]
		item_desc_scroll.visible = true
		item_desc_scroll.scroll_vertical = 0
	var picked := selected_inventory_indices.size()
	var needed := offer.required_count
	offer_status_label.text = "Bartering for: %s\nItems offered: %d / %d" % [
		offer.item.display_name, picked, needed
	]
	trade_button.disabled = (picked != needed)

#-- Interactions 
func _on_shelf_hover(index: int) -> void: 
	var offer := shelf_offers[index]
	if offer.sold: 
		dialog_label.text = "\"Sorry, that's already sold!\""
	else:
		dialog_label.text = offer.dialog

func _on_shelf_hover_done() -> void: 
	if selected_shelf_idx >= 0 and selected_shelf_idx < shelf_offers.size() and not shelf_offers[selected_shelf_idx].sold:
		dialog_label.text = shelf_offers[selected_shelf_idx].dialog
	else: 
		dialog_label.text = greeting 

func _pressed_on_shelf(index: int) -> void: 
	if shelf_offers[index].sold: 
		return 
	selected_shelf_idx = index 
	selected_inventory_indices.clear()
	dialog_label.text = shelf_offers[index].dialog
	_refresh_all()
	
func _on_inventory_item_toggled(pressed: bool, inv_idx: int) -> void: 
	if pressed and inv_idx not in selected_inventory_indices: 
		selected_inventory_indices.append(inv_idx)
	elif not pressed: 
		selected_inventory_indices.erase(inv_idx)
	_refresh_inventory_ui()
	_refresh_trade_status()
	
func _on_trade_pressed() -> void: 
	if selected_shelf_idx < 0 or selected_shelf_idx >= shelf_offers.size(): 
		return 
	var offer := shelf_offers[selected_shelf_idx]
	if offer.sold or selected_inventory_indices.size() != offer.required_count: 
		return 
	
	# Remove offered items back-to-front from GameState inventory
	_sedang_transaksi = true
	selected_inventory_indices.sort()
	selected_inventory_indices.reverse()
	for idx in selected_inventory_indices: 
		GameState.hapus_item_di(idx)
	selected_inventory_indices.clear()
	
	# Grant the shop item & mark shelf slot as sold 
	GameState.tambah_item(offer.item)
	_sedang_transaksi = false
	offer.sold = true 
	selected_shelf_idx = -1
	dialog_label.text = "\"Pleasure doing business!\"" 
	
	_refresh_all()
	
	#-- Test helper (Remove later)
func _reset_inventory() -> void:
	_sedang_transaksi = true
	for i in range(inventory.size() - 1, -1, -1):
		if _is_tradeable_item(inventory[i]):
			GameState.hapus_item_di(i)
	selected_inventory_indices.clear()
	if not sorted_tiers.is_empty():
		# Give 4 Common items + 1 Rare item so you can immediately test all 3 dialog types
		var commons := _get_items_by_tier(sorted_tiers[0])
		for i in range(4):
			if not commons.is_empty():
				GameState.tambah_item(commons[i % commons.size()])
		if sorted_tiers.size() > 1:
			var rares := _get_items_by_tier(sorted_tiers[1])
			if not rares.is_empty():
				GameState.tambah_item(rares[0])
	_sedang_transaksi = false

func _on_restock_pressed() -> void:
	_restock_shelf()
	_refresh_all()

func _on_add_common_pressed() -> void:
	if not sorted_tiers.is_empty():
		var pool := _get_items_by_tier(sorted_tiers[0])
		if not pool.is_empty():
			GameState.tambah_item(pool.pick_random())

func _on_add_rare_pressed() -> void:
	if sorted_tiers.size() > 1:
		var pool := _get_items_by_tier(sorted_tiers[1])
		if not pool.is_empty():
			GameState.tambah_item(pool.pick_random())

func _on_reset_pressed() -> void:
	_reset_inventory()
	_restock_shelf()
	_refresh_all()
