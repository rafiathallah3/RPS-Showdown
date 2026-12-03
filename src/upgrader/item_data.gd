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
