class_name ItemData
extends Resource

enum ItemType { ACTIVE, PASSIVE, MAP }

@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var icon: Texture2D
@export var idle_sheet: Texture2D
@export_range(1, 64, 1) var idle_frames: int = 1
@export_range(0.1, 60.0, 0.1) var idle_fps: float = 8.0
@export var tier: TierData
@export var item_type: ItemType = ItemType.ACTIVE
@export var effect: ItemEffect
@export var upgrade_power_override: float = -1.0
@export_range(1, 3, 1) var max_durability: int = 3
@export var is_healing: bool = false
## Jika dicentang, musuh AI tidak akan pernah membawa atau memakai item ini (pemain tetap bisa loot).
@export var enemy_blacklisted: bool = false

## Runtime durability (auto-initialized from max_durability on first read).
var current_durability: int = -1


func get_durability() -> int:
	if current_durability < 0:
		current_durability = maxi(1, max_durability)
	return current_durability


func consume_durability(amount: int = 1) -> bool:
	var cur: int = get_durability()
	current_durability = maxi(0, cur - amount)
	return current_durability <= 0


func is_healing_item() -> bool:
	if is_healing:
		return true
	var et: int = get_effect_type()
	return et in [
		ItemEffect.EffectType.HEAL_WITH_POISON_RISK,
		ItemEffect.EffectType.HEAL_OR_SHIELD,
		ItemEffect.EffectType.FORBIDDEN_INDOMIE,
		ItemEffect.EffectType.SUSPICIOUS_POTION,
	]


func get_effect_type() -> int:
	return effect.effect_type if effect != null else ItemEffect.EffectType.NONE


func get_short_label() -> String:
	if effect != null and effect.short_label.strip_edges() != "":
		return effect.short_label.strip_edges()
	return display_name.strip_edges().to_upper() if display_name.strip_edges() != "" else "ITEM"


func is_passive() -> bool:
	return item_type == ItemType.PASSIVE


func is_map_only() -> bool:
	return item_type == ItemType.MAP


func get_upgrade_price() -> float:
	if upgrade_power_override >= 0.0:
		return upgrade_power_override
	return tier.default_sacrifice_price if tier != null else 0.0


func get_tier_name() -> String:
	return tier.display_name if tier != null else tr("Unknown")


func get_tier_rank() -> int:
	return tier.rank if tier != null else 0
