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

@onready var shelf_grid: GridContainer = $ShelfGrid
@onready var dialog_label: Label = $ShopkeeperPanel/DialogLabel
@onready var offer_status_label: Label = $ShopkeeperPanel/OfferStatusLabel
@onready var trade_button: Button = $ShopkeeperPanel/TradeButton
@onready var inventory_box: HBoxContainer = $InventoryScroll/InventoryBox 

#Test Control, Remove Later yaa
@onready var restock_button: Button = $TestControls/RestockButton
@onready var add_common_button: Button = $TestControls/AddCommonButton
@onready var add_rare_button: Button = $TestControls/AddRareButton
@onready var reset_button: Button = $TestControls/ResetButton

var sorted_tiers: Array[TierData] = []
var inventory: Array[ItemData] = []
var shelf_offers: Array[ShopOffer] = []

var selected_shelf_idx: int = -1
var selected_inventory_indices: Array[int] = []
var greeting: String = "Howdy! Fancy any of my wares?"

func _ready() -> void: 
	if all_items.is_empty():
		_load_items_from_folder("res://data/items")
	_setup_tiers()
	_reset_inventory()
	_restock_shelf()
	
	trade_button.pressed.connect(_on_trade_pressed)
	restock_button.pressed.connect(_on_restock_pressed)
	add_common_button.pressed.connect(_on_add_common_pressed)
	add_rare_button.pressed.connect(_on_add_rare_pressed)
	reset_button.pressed.connect(_on_reset_pressed)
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
	
#-- Offer generation 
func _restock_shelf() -> void: 
	shelf_offers.clear()
	selected_shelf_idx = -1
	selected_inventory_indices.clear()
	
	if all_items.is_empty():
		return 
	for i in range(item_shelf_size):
		var shop_item := _pick_weighted_shop_item()
		if shop_item != null:
			shelf_offers.append(_offer_for_item(shop_item))
		
	dialog_label.text = greeting
	
func _pick_weighted_tier() -> TierData:
	var valid_tiers: Array[TierData] = []
	var total_weight := 0.0
	for tier in sorted_tiers:
		if tier.drop_weight > 0.0 and not _get_items_by_tier(tier).is_empty():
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

func _pick_weighted_shop_item() -> ItemData:
	var chosen_tier := _pick_weighted_tier()
	if chosen_tier == null:
		return null
	return _get_items_by_tier(chosen_tier).pick_random()
	
func _offer_for_item(shop_item: ItemData) -> ShopOffer: 
	var offer := ShopOffer.new()
	offer.item = shop_item
	
	var lower_tier := _get_lower_tier(shop_item.tier)
	var matching_owned: Array[ItemData] = []
	for owned in inventory: 
		if owned != null and owned.tier != null and shop_item.tier != null: 
			if owned.tier.id == shop_item.tier.id and owned.id != shop_item.id: 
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
			offer.dialog = "\"Ooh, I see you have a %s! Give me that and this %s is yours.\"" % [
				wanted.display_name,
				shop_item.display_name,
			]
	return offer

func _does_item_match(inv_item: ItemData, offer: ShopOffer) -> bool: 
	if inv_item == null or offer == null or offer.sold: 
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
		btn.tooltip_text = "%s (%s)\n%s" % [offer.item.display_name, offer.item.get_tier_name(), offer.item.description]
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
	
	for i in range(inventory.size()):
		var item := inventory[i]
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

func _refresh_trade_status() -> void:
	if selected_shelf_idx < 0 or selected_shelf_idx >= shelf_offers.size():
		offer_status_label.text = "Click an item on the shelf to start bartering."
		trade_button.disabled = true
		return
	
	var offer := shelf_offers[selected_shelf_idx]
	
	if offer.sold:
		offer_status_label.text = "This item is already sold."
		trade_button.disabled = true
		return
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
	
	#Remove offered items back-to-front
	selected_inventory_indices.sort()
	selected_inventory_indices.reverse()
	for idx in selected_inventory_indices: 
		inventory.remove_at(idx)
	selected_inventory_indices.clear()
	
	#Grant the shop item & mark shelf slot as sold 
	inventory.append(offer.item)
	offer.sold = true 
	selected_shelf_idx = -1
	dialog_label.text = "\"Pleasure doing business!\"" 
	
	_refresh_all()
	
	#-- Test helper (Remove later)
func _reset_inventory() -> void:
	inventory.clear()
	selected_inventory_indices.clear()
	if sorted_tiers.is_empty():
		return
	
	# Give 4 Common items + 1 Rare item so you can immediately test all 3 dialog types
	var commons := _get_items_by_tier(sorted_tiers[0])
	for i in range(4):
		if not commons.is_empty():
			inventory.append(commons[i % commons.size()])
	if sorted_tiers.size() > 1:
		var rares := _get_items_by_tier(sorted_tiers[1])
		if not rares.is_empty():
			inventory.append(rares[0])

func _on_restock_pressed() -> void:
	_restock_shelf()
	_refresh_all()

func _on_add_common_pressed() -> void:
	if not sorted_tiers.is_empty():
		var pool := _get_items_by_tier(sorted_tiers[0])
		if not pool.is_empty():
			inventory.append(pool.pick_random())
			_refresh_all()

func _on_add_rare_pressed() -> void:
	if sorted_tiers.size() > 1:
		var pool := _get_items_by_tier(sorted_tiers[1])
		if not pool.is_empty():
			inventory.append(pool.pick_random())
			_refresh_all()

func _on_reset_pressed() -> void:
	_reset_inventory()
	_restock_shelf()
	_refresh_all()
