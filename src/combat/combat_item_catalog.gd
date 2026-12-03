class_name CombatItemCatalog
extends RefCounted
## Katalog definisi item duel (ikon, idle sheet, efek) untuk fighting.gd.

const TEX_BAT: Texture2D = preload("res://assets/sprites/items/baseball_bat.png")
const TEX_HOURGLASS: Texture2D = preload("res://assets/sprites/items/broken_hourglass.png")
const TEX_ESTEH: Texture2D = preload("res://assets/sprites/items/es_teh_manis.png")
const TEX_SURAT: Texture2D = preload("res://assets/sprites/items/expired_love_letter.png")
const TEX_PISAU: Texture2D = preload("res://assets/sprites/items/rusted_knife.png")

const SHEET_BAT: Texture2D = preload("res://assets/sprites/items/baseball_bat_idle_sheet.png")
const SHEET_HOURGLASS: Texture2D = preload("res://assets/sprites/items/broken_hourglass_idle_sheet.png")
const SHEET_PISAU: Texture2D = preload("res://assets/sprites/items/rusted_knife_sheet.png")


static func ambil_definisi_item_duel(terpasang: Array[ItemData], adalah_standalone: bool, bonus_jam_pasir: int) -> Array[Dictionary]:
	var daftar_def: Array[Dictionary] = []
	for item: ItemData in terpasang:
		if item == null:
			continue
		var d := konversi_item_ke_def(item, bonus_jam_pasir)
		d["item_data"] = item
		daftar_def.append(d)

	# Loadout cadangan HANYA untuk pengujian scene standalone (bukan duel kampanye)
	if daftar_def.is_empty() and adalah_standalone:
		daftar_def = [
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
				"short": TranslationServer.translate("+%dS TIME") % bonus_jam_pasir,
				"tooltip": TranslationServer.translate("Broken Hourglass: Add +%d seconds to the round timer.") % bonus_jam_pasir,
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
				"icon": TEX_SURAT,
				"sheet": null,
				"frames": 1,
			},
		]
	return daftar_def


static func konversi_item_ke_def(item: ItemData, bonus_jam_pasir: int) -> Dictionary:
	var id_kecil: String = item.id.strip_edges().to_lower()
	var nama_kecil: String = item.display_name.to_lower()
	if id_kecil == "001" or "bat" in nama_kecil:
		return {
			"kind": "bat",
			"name": "BASEBALL BAT",
			"short": "2X DMG",
			"tooltip": "Baseball Bat: Deal 2x damage if you win this round.",
			"icon": item.icon if item.icon != null else TEX_BAT,
			"sheet": SHEET_BAT,
			"frames": 8,
		}
	elif id_kecil == "002" or "hourglass" in nama_kecil:
		return {
			"kind": "hourglass",
			"name": "HOURGLASS",
			"short": TranslationServer.translate("+%dS TIME") % bonus_jam_pasir,
			"tooltip": TranslationServer.translate("Broken Hourglass: Add +%d seconds to the round timer.") % bonus_jam_pasir,
			"icon": item.icon if item.icon != null else TEX_HOURGLASS,
			"sheet": SHEET_HOURGLASS,
			"frames": 8,
		}
	elif id_kecil == "004" or "teh" in nama_kecil:
		return {
			"kind": "esteh",
			"name": "ES TEH MANIS",
			"short": "+1 HP",
			"tooltip": "Es Teh Manis: Heal +1 HP immediately.",
			"icon": item.icon if item.icon != null else TEX_ESTEH,
			"sheet": null,
			"frames": 1,
		}
	elif id_kecil == "003" or "letter" in nama_kecil:
		return {
			"kind": "letter",
			"name": "LOVE LETTER",
			"short": "PEEK",
			"tooltip": "Expired Love Letter: Distract the enemy to peek their move.",
			"icon": item.icon if item.icon != null else TEX_SURAT,
			"sheet": null,
			"frames": 1,
		}
	elif id_kecil == "rknife" or "knife" in nama_kecil:
		return {
			"kind": "knife",
			"name": "RUSTY KNIFE",
			"short": "BLEED +1",
			"tooltip": "Rusty Knife: Winning this round inflicts Bleed (-1 HP next round).",
			"icon": item.icon if item.icon != null else TEX_PISAU,
			"sheet": SHEET_PISAU,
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
