class_name CombatRules
extends RefCounted
## Aturan duel 5-gerak (Rock, Paper, Scissors, Gun, Beast), state machine, dan semua efek item Active & Passive.

enum Pilihan { BATU, KERTAS, GUNTING, SENJATA, BUAS }
enum Fase { INTRO, MEMILIH, MELEMPAR, HASIL, RESET, SELESAI }

const DEFAULT_MAX_HP: int = 100
const MIN_MAX_HP: int = 20
const BASE_DAMAGE: int = 15
const BLEED_DAMAGE: int = 10
const HEAL_AMOUNT: int = 20
const JUMLAH_PILIHAN: int = 5

const MATRIKS_MENANG: Dictionary = {
	Pilihan.BATU: [Pilihan.GUNTING, Pilihan.SENJATA],
	Pilihan.KERTAS: [Pilihan.BATU, Pilihan.SENJATA],
	Pilihan.GUNTING: [Pilihan.KERTAS, Pilihan.BUAS],
	Pilihan.SENJATA: [Pilihan.GUNTING, Pilihan.BUAS],
	Pilihan.BUAS: [Pilihan.KERTAS, Pilihan.BATU],
}

var max_hp: int = DEFAULT_MAX_HP
var max_hp_lawan: int = DEFAULT_MAX_HP
var base_damage: int = BASE_DAMAGE
var hp_pemain: int = DEFAULT_MAX_HP
var hp_lawan: int = DEFAULT_MAX_HP
var shield_pemain: int = 0
var shield_lawan: int = 0
var nomor_ronde: int = 1
var pilihan_pemain: int = -1
var pilihan_lawan: int = -1
var pilihan_pemain_multi: Array[int] = []
var max_pilihan_ronde: int = 1
var pilihan_terkunci: bool = false
var fase2_bos_aktif: bool = false

# Buff & debuff aktif dalam duel (pemain)
var damage_ganda_aktif: bool = false
var bleed_siap: bool = false
var stack_bleed_lawan: int = 0
var bonus_dmg_persen_pertarungan: float = 0.0
var ronde_kurang_dmg_lawan: int = 0
var faktor_dmg_lawan: float = 1.0
var peluang_bleed_pertarungan: float = 0.0
var peluang_crit_ronde: float = 0.0
var peluang_crit_pertarungan: float = 0.0
var pengali_crit: float = 2.0
var ronde_sakit_perut: int = 0
var dmg_sakit_perut: int = 1
var caffeinated_aktif: bool = false
var caffeinated_deal_mult: float = 3.0
var caffeinated_take_mult: float = 2.0
var lawan_stun: bool = false
var hp_awal_ronde_pemain: int = DEFAULT_MAX_HP
var ronde_fake_hand_pemain: int = 0

# Buff & debuff aktif dalam duel (AI lawan)
var bonus_dmg_persen_lawan: float = 0.0
var damage_ganda_lawan_aktif: bool = false
var ronde_kurang_dmg_pemain: int = 0
var faktor_dmg_pemain: float = 1.0
var stack_bleed_pemain: int = 0
var peluang_bleed_lawan: float = 0.0
var peluang_crit_ronde_lawan: float = 0.0
var peluang_crit_pertarungan_lawan: float = 0.0
var caffeinated_lawan: bool = false
var caffeinated_lawan_deal_mult: float = 3.0
var caffeinated_lawan_take_mult: float = 2.0
var pemain_stun: bool = false
var hp_awal_ronde_lawan: int = DEFAULT_MAX_HP
var ronde_lawan_item_nonaktif: int = 0
var ronde_fake_hand_lawan: int = 0

# Prediksi AI: riwayat pilihan & hasil pemain, dipakai untuk menebak langkah berikutnya.
var riwayat_pilihan_pemain: Array[int] = []
var riwayat_hasil_pemain: Array[String] = []  # "menang" / "kalah" / "seri" dari sudut pandang pemain
var riwayat_pilihan_lawan: Array[int] = []
var peluang_ai_meleset: float = 0.25          # 25% AI sengaja asal pilih, supaya tidak terasa curang

# Status efek pasif pemain selama duel
var pasif_greed_egg: bool = false
var pasif_greed_penalty: float = 0.20
var pasif_malik_siap: bool = false
var pasif_geo_dash: bool = false
var geo_dash_bonus_per_fail: float = 0.25
var geo_dash_stacks: int = 0
var pasif_grandma_siap: bool = false
var grandma_revive_ratio: float = 0.50
var pasif_thorns: bool = false
var thorns_ratio: float = 1.0
var pasif_ordal_interval: int = 0
var pasif_hollow_crown: bool = false
var crown_streak: int = 0
var crown_bonus_per_win: int = 1
var crown_loss_mult: float = 2.0
var pasif_time_machine_siap: bool = false
var bloodstained_stacks: int = 0
var bloodstained_bonus_per_hit: float = 0.15
var pasif_electric_chair_siap: bool = false
var electric_chair_aktif: bool = false
var tpab_resist_accum: float = 0.0
var pasif_lightning_bottle_siap: bool = false
var pasif_ads_trophy: bool = false
var ads_trophy_cooldown: int = 0
var pasif_sigma_mask: bool = false
var sigma_mask_cooldown: int = 0

# Status efek pasif AI lawan selama duel
var pasif_greed_egg_lawan: bool = false
var greed_penalty_lawan: float = 0.20
var pasif_malik_lawan_siap: bool = false
var pasif_geo_dash_lawan: bool = false
var geo_dash_bonus_lawan: float = 0.25
var geo_dash_stacks_lawan: int = 0
var pasif_grandma_lawan_siap: bool = false
var grandma_revive_ratio_lawan: float = 0.50
var pasif_thorns_lawan: bool = false
var thorns_ratio_lawan: float = 1.0
var pasif_ordal_interval_lawan: int = 0
var pasif_hollow_crown_lawan: bool = false
var crown_streak_lawan: int = 0
var crown_bonus_per_win_lawan: int = 1
var crown_loss_mult_lawan: float = 2.0
var pasif_time_machine_lawan_siap: bool = false
var bloodstained_stacks_lawan: int = 0
var bloodstained_bonus_lawan: float = 0.15
var pasif_electric_chair_lawan_siap: bool = false
var electric_chair_lawan_aktif: bool = false
var tpab_resist_accum_lawan: float = 0.0
var pasif_lightning_bottle_lawan_siap: bool = false

var pemain_menang: bool = false
var fase: Fase = Fase.INTRO


func reset_pertandingan(hp_maks: int = DEFAULT_MAX_HP, damage_dasar: int = BASE_DAMAGE, hp_maks_lawan: int = DEFAULT_MAX_HP, hp_awal_pemain: int = -1) -> void:
	max_hp = maxi(MIN_MAX_HP, hp_maks)
	max_hp_lawan = maxi(MIN_MAX_HP, hp_maks_lawan)
	base_damage = damage_dasar
	hp_pemain = max_hp if hp_awal_pemain < 0 else clampi(hp_awal_pemain, 1, max_hp)
	hp_lawan = max_hp_lawan
	shield_pemain = 0
	shield_lawan = 0
	nomor_ronde = 1
	pilihan_pemain = -1
	pilihan_lawan = -1
	pilihan_pemain_multi.clear()
	max_pilihan_ronde = 1
	pilihan_terkunci = false
	fase2_bos_aktif = false
	riwayat_pilihan_pemain.clear()
	riwayat_hasil_pemain.clear()
	riwayat_pilihan_lawan.clear()

	damage_ganda_aktif = false
	bleed_siap = false
	stack_bleed_lawan = 0
	bonus_dmg_persen_pertarungan = 0.0
	ronde_kurang_dmg_lawan = 0
	faktor_dmg_lawan = 1.0
	peluang_bleed_pertarungan = 0.0
	peluang_crit_ronde = 0.0
	peluang_crit_pertarungan = 0.0
	pengali_crit = 2.0
	ronde_sakit_perut = 0
	dmg_sakit_perut = 1
	caffeinated_aktif = false
	caffeinated_deal_mult = 3.0
	caffeinated_take_mult = 2.0
	lawan_stun = false
	hp_awal_ronde_pemain = hp_pemain
	ronde_fake_hand_pemain = 0

	bonus_dmg_persen_lawan = 0.0
	damage_ganda_lawan_aktif = false
	ronde_kurang_dmg_pemain = 0
	faktor_dmg_pemain = 1.0
	stack_bleed_pemain = 0
	peluang_bleed_lawan = 0.0
	peluang_crit_ronde_lawan = 0.0
	peluang_crit_pertarungan_lawan = 0.0
	caffeinated_lawan = false
	caffeinated_lawan_deal_mult = 3.0
	caffeinated_lawan_take_mult = 2.0
	pemain_stun = false
	hp_awal_ronde_lawan = hp_lawan
	ronde_lawan_item_nonaktif = 0
	ronde_fake_hand_lawan = 0

	_reset_status_pasif()
	_reset_status_pasif_lawan()
	pemain_menang = false
	fase = Fase.INTRO


func _reset_status_pasif() -> void:
	pasif_greed_egg = false
	pasif_greed_penalty = 0.20
	pasif_malik_siap = false
	pasif_geo_dash = false
	geo_dash_bonus_per_fail = 0.25
	geo_dash_stacks = 0
	pasif_grandma_siap = false
	grandma_revive_ratio = 0.50
	pasif_thorns = false
	thorns_ratio = 1.0
	pasif_ordal_interval = 0
	pasif_hollow_crown = false
	crown_streak = 0
	crown_bonus_per_win = 1
	crown_loss_mult = 2.0
	pasif_time_machine_siap = false
	bloodstained_stacks = 0
	pasif_electric_chair_siap = false
	electric_chair_aktif = false
	tpab_resist_accum = 0.0
	pasif_lightning_bottle_siap = false
	pasif_ads_trophy = false
	ads_trophy_cooldown = 0
	pasif_sigma_mask = false
	sigma_mask_cooldown = 0


func _reset_status_pasif_lawan() -> void:
	pasif_greed_egg_lawan = false
	greed_penalty_lawan = 0.20
	pasif_malik_lawan_siap = false
	pasif_geo_dash_lawan = false
	geo_dash_bonus_lawan = 0.25
	geo_dash_stacks_lawan = 0
	pasif_grandma_lawan_siap = false
	grandma_revive_ratio_lawan = 0.50
	pasif_thorns_lawan = false
	thorns_ratio_lawan = 1.0
	pasif_ordal_interval_lawan = 0
	pasif_hollow_crown_lawan = false
	crown_streak_lawan = 0
	crown_bonus_per_win_lawan = 1
	crown_loss_mult_lawan = 2.0
	pasif_time_machine_lawan_siap = false
	bloodstained_stacks_lawan = 0
	pasif_electric_chair_lawan_siap = false
	electric_chair_lawan_aktif = false
	tpab_resist_accum_lawan = 0.0
	pasif_lightning_bottle_lawan_siap = false


## Mendaftarkan semua item Passive pemain untuk duel ini.
func pasang_daftar_pasif(daftar_pasif: Array[ItemData], punya_kalung_malik: bool = false) -> void:
	_reset_status_pasif()
	if punya_kalung_malik:
		pasif_malik_siap = true
	for item: ItemData in daftar_pasif:
		if item == null or item.effect == null:
			continue
		var ef: ItemEffect = item.effect
		match ef.effect_type:
			ItemEffect.EffectType.GREED_EGG:
				pasif_greed_egg = true
				pasif_greed_penalty = ef.value if ef.value > 0.0 else 0.20
			ItemEffect.EffectType.FIRST_DEFEAT_DRAW:
				pasif_malik_siap = true
			ItemEffect.EffectType.FAIL_STACK_DAMAGE:
				pasif_geo_dash = true
				geo_dash_bonus_per_fail = ef.value if ef.value > 0.0 else 0.25
			ItemEffect.EffectType.REVIVE_HALF_HP:
				pasif_grandma_siap = true
				grandma_revive_ratio = ef.value if ef.value > 0.0 else 0.50
			ItemEffect.EffectType.THORNS_REFLECT:
				pasif_thorns = true
				thorns_ratio = ef.value if ef.value > 0.0 else 1.0
			ItemEffect.EffectType.INSIDER_PEEK:
				pasif_ordal_interval = maxi(1, ef.duration_rounds)
			ItemEffect.EffectType.WIN_STREAK_CROWN:
				pasif_hollow_crown = true
				crown_bonus_per_win = maxi(1, int(round(ef.value)))
				crown_loss_mult = ef.secondary_value if ef.secondary_value > 1.0 else 2.0
			ItemEffect.EffectType.TIME_MACHINE_REVIVE:
				pasif_time_machine_siap = true
			ItemEffect.EffectType.CONSECUTIVE_HIT_BONUS:
				if ef.value > 0.0:
					bloodstained_bonus_per_hit = ef.value
			ItemEffect.EffectType.ELECTRIC_CHAIR_REVIVE:
				pasif_electric_chair_siap = true
			ItemEffect.EffectType.FIRST_HIT_GUARANTEED:
				pasif_lightning_bottle_siap = true
			ItemEffect.EffectType.INTERCEPT_ENEMY_ITEM:
				pasif_ads_trophy = true
			ItemEffect.EffectType.BLOCK_REVEAL_MASK:
				pasif_sigma_mask = true


## Mendaftarkan 1-3 item Passive AI lawan untuk duel ini.
func pasang_daftar_pasif_lawan(daftar_pasif: Array[ItemData]) -> void:
	_reset_status_pasif_lawan()
	for item: ItemData in daftar_pasif:
		if item == null or item.effect == null:
			continue
		var ef: ItemEffect = item.effect
		match ef.effect_type:
			ItemEffect.EffectType.GREED_EGG:
				pasif_greed_egg_lawan = true
				greed_penalty_lawan = ef.value if ef.value > 0.0 else 0.20
			ItemEffect.EffectType.FIRST_DEFEAT_DRAW:
				pasif_malik_lawan_siap = true
			ItemEffect.EffectType.FAIL_STACK_DAMAGE:
				pasif_geo_dash_lawan = true
				geo_dash_bonus_lawan = ef.value if ef.value > 0.0 else 0.25
			ItemEffect.EffectType.REVIVE_HALF_HP:
				pasif_grandma_lawan_siap = true
				grandma_revive_ratio_lawan = ef.value if ef.value > 0.0 else 0.50
			ItemEffect.EffectType.THORNS_REFLECT:
				pasif_thorns_lawan = true
				thorns_ratio_lawan = ef.value if ef.value > 0.0 else 1.0
			ItemEffect.EffectType.INSIDER_PEEK:
				pasif_ordal_interval_lawan = maxi(1, ef.duration_rounds)
			ItemEffect.EffectType.WIN_STREAK_CROWN:
				pasif_hollow_crown_lawan = true
				crown_bonus_per_win_lawan = maxi(1, int(round(ef.value)))
				crown_loss_mult_lawan = ef.secondary_value if ef.secondary_value > 1.0 else 2.0
			ItemEffect.EffectType.TIME_MACHINE_REVIVE:
				pasif_time_machine_lawan_siap = true
			ItemEffect.EffectType.CONSECUTIVE_HIT_BONUS:
				if ef.value > 0.0:
					bloodstained_bonus_lawan = ef.value
			ItemEffect.EffectType.ELECTRIC_CHAIR_REVIVE:
				pasif_electric_chair_lawan_siap = true
			ItemEffect.EffectType.FIRST_HIT_GUARANTEED:
				pasif_lightning_bottle_lawan_siap = true


func coba_intercept_item_lawan() -> bool:
	if not pasif_ads_trophy or ads_trophy_cooldown > 0:
		return false
	ads_trophy_cooldown = 2
	return true


func mulai_ronde_baru() -> void:
	pilihan_pemain = -1
	pilihan_pemain_multi.clear()
	max_pilihan_ronde = 1
	pilihan_terkunci = false
	pilihan_lawan = _pilih_lawan_pintar()
	riwayat_pilihan_lawan.append(pilihan_lawan)
	damage_ganda_aktif = false
	damage_ganda_lawan_aktif = false
	bleed_siap = false
	peluang_crit_ronde = 0.0
	peluang_crit_ronde_lawan = 0.0
	lawan_stun = false
	pemain_stun = false
	hp_awal_ronde_pemain = hp_pemain
	hp_awal_ronde_lawan = hp_lawan

	if ronde_lawan_item_nonaktif > 0:
		ronde_lawan_item_nonaktif -= 1
	if ronde_fake_hand_pemain > 0:
		ronde_fake_hand_pemain -= 1
	if ronde_fake_hand_lawan > 0:
		ronde_fake_hand_lawan -= 1
	if ads_trophy_cooldown > 0:
		ads_trophy_cooldown -= 1
	if sigma_mask_cooldown > 0:
		sigma_mask_cooldown -= 1


func bisa_terima_input() -> bool:
	return fase == Fase.MEMILIH


## Memilih tangan pemain (mendukung single-pick maupun multi-pick 2/3 tangan).
func pilih_tangan_pemain(pilihan: int) -> bool:
	if pilihan_terkunci or pilihan < 0 or pilihan >= JUMLAH_PILIHAN:
		return false
	if max_pilihan_ronde <= 1:
		pilihan_pemain = pilihan
		pilihan_pemain_multi = [pilihan]
		return true
	if pilihan in pilihan_pemain_multi:
		pilihan_pemain_multi.erase(pilihan)
	else:
		if pilihan_pemain_multi.size() >= max_pilihan_ronde:
			pilihan_pemain_multi.pop_front()
		pilihan_pemain_multi.append(pilihan)
	pilihan_pemain = pilihan_pemain_multi[0] if not pilihan_pemain_multi.is_empty() else -1
	return true


## Memproses efek awal ronde: bleed lawan & pemain, sakit perut pemain, dan intip Ordal's Phone.
func proses_awal_ronde() -> Dictionary:
	var info := {
		"bleed_terjadi": false,
		"bleed_dmg": 0,
		"bleed_pemain_terjadi": false,
		"bleed_pemain_dmg": 0,
		"sakit_perut_terjadi": false,
		"sakit_perut_dmg": 0,
		"ordal_peek": false,
		"ordal_lawan_peek": false,
		"sigma_blocked_peek": false,
		"revived_by": "",
		"lawan_revived_by": "",
	}
	if stack_bleed_lawan > 0:
		stack_bleed_lawan -= 1
		hp_lawan = maxi(0, hp_lawan - BLEED_DAMAGE)
		info["bleed_terjadi"] = true
		info["bleed_dmg"] = BLEED_DAMAGE
		if hp_lawan <= 0:
			info["lawan_revived_by"] = _cek_revive_pasif_lawan()

	if stack_bleed_pemain > 0 and hp_lawan > 0:
		stack_bleed_pemain -= 1
		_terapkan_damage_ke_pemain(BLEED_DAMAGE)
		info["bleed_pemain_terjadi"] = true
		info["bleed_pemain_dmg"] = BLEED_DAMAGE
		if hp_pemain <= 0:
			info["revived_by"] = _cek_revive_pasif()

	if ronde_sakit_perut > 0 and hp_lawan > 0 and hp_pemain > 0:
		ronde_sakit_perut -= 1
		hp_pemain = maxi(0, hp_pemain - dmg_sakit_perut)
		info["sakit_perut_terjadi"] = true
		info["sakit_perut_dmg"] = dmg_sakit_perut
		if hp_pemain <= 0:
			info["revived_by"] = _cek_revive_pasif()

	if pasif_ordal_interval > 0 and ((nomor_ronde - 1) % pasif_ordal_interval == 0):
		info["ordal_peek"] = true

	if pasif_ordal_interval_lawan > 0 and ((nomor_ronde - 1) % pasif_ordal_interval_lawan == 0):
		if pasif_sigma_mask and sigma_mask_cooldown <= 0:
			sigma_mask_cooldown = 2
			info["sigma_blocked_peek"] = true
		else:
			info["ordal_lawan_peek"] = true

	return info


## Kompatibilitas lama untuk kode yang memanggil proses_bleed_awal_ronde().
func proses_bleed_awal_ronde() -> bool:
	if stack_bleed_lawan <= 0:
		return false
	stack_bleed_lawan -= 1
	hp_lawan = maxi(0, hp_lawan - BLEED_DAMAGE)
	return true


## Menjalankan efek item Active untuk AI lawan secara roguelite.
func terapkan_efek_aktif_lawan(ef: ItemEffect) -> Dictionary:
	if ef == null or ef.effect_type == ItemEffect.EffectType.NONE:
		return {"ok": false}

	match ef.effect_type:
		ItemEffect.EffectType.DAMAGE_BONUS_PERCENT:
			var persen: float = ef.value if ef.value > 0.0 else 0.10
			bonus_dmg_persen_lawan += persen
			return {
				"ok": true,
				"status_text": TranslationServer.translate("ENEMY USED %s! +%d%% DMG") % [TranslationServer.translate(ef.short_label if ef.short_label != "" else "BAT"), int(round(persen * 100.0))],
				"warna": "darah",
				"tint_lengan_lawan": Color(1.30, 0.72, 0.72, 1.0),
			}

		ItemEffect.EffectType.REDUCE_ENEMY_DAMAGE:
			ronde_kurang_dmg_pemain = maxi(1, ef.duration_rounds)
			faktor_dmg_pemain = clampf(ef.value, 0.1, 1.0)
			return {
				"ok": true,
				"status_text": TranslationServer.translate("ENEMY WRISTWATCH! YOUR DMG %d%% FOR %d ROUNDS") % [int(round(faktor_dmg_pemain * 100.0)), ronde_kurang_dmg_pemain],
				"warna": "amber",
			}

		ItemEffect.EffectType.BLEED_ON_HIT_CHANCE:
			var peluang: float = clampf(ef.chance, 0.05, 1.0)
			peluang_bleed_lawan = minf(1.0, peluang_bleed_lawan + peluang)
			return {
				"ok": true,
				"status_text": TranslationServer.translate("ENEMY RUSTY KNIFE! %d%% BLEED CHANCE") % int(round(peluang_bleed_lawan * 100.0)),
				"warna": "darah",
				"tint_lengan_lawan": Color(1.25, 0.70, 0.70, 1.0),
			}

		ItemEffect.EffectType.CRIT_CHANCE_ROUND:
			var peluang_c: float = clampf(ef.chance, 0.05, 1.0)
			peluang_crit_ronde_lawan = minf(1.0, peluang_crit_ronde_lawan + peluang_c)
			if ef.secondary_value > 1.0:
				pengali_crit = maxf(pengali_crit, ef.secondary_value)
			return {
				"ok": true,
				"status_text": TranslationServer.translate("ENEMY SPHERE ENERGY! %d%% CRIT THIS ROUND") % int(round(peluang_crit_ronde_lawan * 100.0)),
				"warna": "amber",
			}

		ItemEffect.EffectType.HEAL_WITH_POISON_RISK:
			var heal_val: int = maxi(1, int(round(ef.value)))
			hp_lawan = mini(max_hp_lawan, hp_lawan + heal_val)
			return {
				"ok": true,
				"status_text": TranslationServer.translate("ENEMY WARM BREAD! ENEMY +%d HP") % heal_val,
				"warna": "amber",
				"update_hp": true,
			}

		ItemEffect.EffectType.HEAL_OR_SHIELD:
			var rasio_heal: float = ef.value if ef.value > 0.0 else 0.50
			var efisiensi_shd: float = ef.secondary_value if ef.secondary_value > 0.0 else 0.25
			var jumlah_dasar: int = int(round(float(max_hp_lawan) * rasio_heal))
			if hp_lawan > int(round(float(max_hp_lawan) * 0.50)):
				var kurang_hp: int = max_hp_lawan - hp_lawan
				var sisa_overheal: int = maxi(0, jumlah_dasar - kurang_hp)
				hp_lawan = max_hp_lawan
				var dapat_shield: int = maxi(1, int(round(float(sisa_overheal if sisa_overheal > 0 else jumlah_dasar) * efisiensi_shd)))
				shield_lawan += dapat_shield
				return {
					"ok": true,
					"status_text": TranslationServer.translate("ENEMY ES TEH MANIS! FULL HP + %d SHD") % dapat_shield,
					"warna": "amber",
					"update_hp": true,
				}
			hp_lawan = mini(max_hp_lawan, hp_lawan + jumlah_dasar)
			return {
				"ok": true,
				"status_text": TranslationServer.translate("ENEMY ES TEH MANIS! +%d HP") % jumlah_dasar,
				"warna": "amber",
				"update_hp": true,
			}

		ItemEffect.EffectType.CRIT_CHANCE_BATTLE:
			var peluang_b: float = clampf(ef.chance, 0.05, 1.0)
			peluang_crit_pertarungan_lawan = minf(1.0, peluang_crit_pertarungan_lawan + peluang_b)
			if ef.secondary_value > 1.0:
				pengali_crit = maxf(pengali_crit, ef.secondary_value)
			return {
				"ok": true,
				"status_text": TranslationServer.translate("ENEMY LOVE LETTER! +%d%% CRIT ALL BATTLE") % int(round(peluang_b * 100.0)),
				"warna": "amber",
			}

		ItemEffect.EffectType.FORBIDDEN_INDOMIE:
			var bonus_dmg: float = ef.value if ef.value > 0.0 else 0.50
			var penalti_hp: int = maxi(1, int(round(ef.secondary_value)))
			max_hp_lawan = maxi(MIN_MAX_HP, max_hp_lawan - penalti_hp)
			hp_lawan = max_hp_lawan
			bonus_dmg_persen_lawan += bonus_dmg
			return {
				"ok": true,
				"status_text": TranslationServer.translate("ENEMY FORBIDDEN INDOMIE! FULL HP + +%d%% DMG") % int(round(bonus_dmg * 100.0)),
				"warna": "darah",
				"update_hp": true,
			}

		ItemEffect.EffectType.CAFFEINATED:
			caffeinated_lawan = true
			caffeinated_lawan_deal_mult = ef.value if ef.value > 0.0 else 3.0
			caffeinated_lawan_take_mult = ef.secondary_value if ef.secondary_value > 0.0 else 2.0
			return {
				"ok": true,
				"status_text": TranslationServer.translate("ENEMY CAFFEINATED! 3X OUT / 2X IN DMG"),
				"warna": "darah",
				"tint_lengan_lawan": Color(1.35, 0.65, 0.65, 1.0),
			}

		ItemEffect.EffectType.UNSTABLE_DICE:
			var gulung: int = randi_range(1, 6)
			if fase2_bos_aktif:
				var rasio_l: float = float(hp_lawan) / maxf(float(max_hp_lawan), 1.0)
				if rasio_l <= 0.45 and randf() < 0.65:
					gulung = 1 if randf() < 0.65 else 4
				elif rasio_l >= 0.65 and randf() < 0.65:
					gulung = 2 if randf() < 0.6 else 3
			match gulung:
				1:
					var heal_d: int = maxi(1, int(round(ef.value))) if ef.value > 0.0 else 25
					hp_lawan = mini(max_hp_lawan, hp_lawan + heal_d)
					return {
						"ok": true, "warna": "amber", "update_hp": true,
						"status_text": TranslationServer.translate("ENEMY DICE [1]: HEAL +%d HP!") % heal_d,
					}
				2:
					damage_ganda_lawan_aktif = true
					return {
						"ok": true, "warna": "darah", "tint_lengan_lawan": Color(1.30, 0.70, 0.70, 1.0),
						"status_text": TranslationServer.translate("ENEMY DICE [2]: 2X DMG THIS ROUND!"),
					}
				3:
					pemain_stun = true
					return {
						"ok": true, "warna": "darah",
						"status_text": TranslationServer.translate("ENEMY DICE [3]: YOU ARE STUNNED THIS ROUND!"),
					}
				4:
					var shd_d: int = maxi(1, int(round(ef.secondary_value))) if ef.secondary_value > 0.0 else 20
					shield_lawan += shd_d
					return {
						"ok": true, "warna": "amber", "update_hp": true,
						"status_text": TranslationServer.translate("ENEMY DICE [4]: +%d ENEMY SHIELD!") % shd_d,
					}
				5:
					return {
						"ok": true, "warna": "redup",
						"status_text": TranslationServer.translate("ENEMY DICE [5]: NOTHING HAPPENS..."),
					}
				_:
					var acak: int = _pilih_lawan_pintar()
					pilihan_lawan = acak
					return {
						"ok": true, "warna": "amber",
						"status_text": TranslationServer.translate("ENEMY DICE [6]: ENEMY LOCKED (%s)!") % TranslationServer.translate(pilihan_ke_nama(acak)),
					}

	return {"ok": false}


## Menjalankan efek item Active untuk pemain berdasarkan ItemEffect.
func terapkan_efek_aktif(ef: ItemEffect, hasil_dadu_paksa: int = -1) -> Dictionary:
	if ef == null or ef.effect_type == ItemEffect.EffectType.NONE:
		return {"ok": false}

	match ef.effect_type:
		ItemEffect.EffectType.DAMAGE_BONUS_PERCENT:
			var persen: float = ef.value if ef.value > 0.0 else 0.10
			bonus_dmg_persen_pertarungan += persen
			return {
				"ok": true, "label_text": "BUFFED", "warna": "amber",
				"status_text": TranslationServer.translate("BASEBALL BAT! +%d%% DMG FOR THIS FIGHT") % int(round(persen * 100.0)),
				"tint_lengan": Color(1.30, 0.72, 0.72, 1.0),
			}

		ItemEffect.EffectType.ADD_TIMER_SECONDS:
			var detik: int = maxi(1, int(round(ef.value)))
			return {
				"ok": true, "label_text": "+%dS" % detik, "warna": "heal",
				"status_text": TranslationServer.translate("BROKEN HOURGLASS! +%d SECONDS ADDED") % detik,
				"timer_bonus": detik,
			}

		ItemEffect.EffectType.REDUCE_ENEMY_DAMAGE:
			ronde_kurang_dmg_lawan = maxi(1, ef.duration_rounds)
			faktor_dmg_lawan = clampf(ef.value, 0.1, 1.0)
			return {
				"ok": true, "label_text": "WEAKEN", "warna": "heal",
				"status_text": TranslationServer.translate("RUSTY WRISTWATCH! ENEMY DMG %d%% FOR %d ROUNDS") % [int(round(faktor_dmg_lawan * 100.0)), ronde_kurang_dmg_lawan],
			}

		ItemEffect.EffectType.BLEED_ON_HIT_CHANCE:
			var peluang: float = clampf(ef.chance, 0.05, 1.0)
			peluang_bleed_pertarungan = minf(1.0, peluang_bleed_pertarungan + peluang)
			return {
				"ok": true, "label_text": "BLEED", "warna": "darah",
				"status_text": TranslationServer.translate("RUSTY KNIFE! %d%% BLEED ON HIT") % int(round(peluang_bleed_pertarungan * 100.0)),
				"tint_lengan": Color(1.25, 0.70, 0.70, 1.0),
			}

		ItemEffect.EffectType.CRIT_CHANCE_ROUND:
			var peluang_c: float = clampf(ef.chance, 0.05, 1.0)
			peluang_crit_ronde = minf(1.0, peluang_crit_ronde + peluang_c)
			if ef.secondary_value > 1.0:
				pengali_crit = maxf(pengali_crit, ef.secondary_value)
			return {
				"ok": true, "label_text": "CRIT", "warna": "amber",
				"status_text": TranslationServer.translate("SPHERE ENERGY! %d%% CRIT THIS ROUND") % int(round(peluang_crit_ronde * 100.0)),
			}

		ItemEffect.EffectType.HEAL_WITH_POISON_RISK:
			var heal_val: int = maxi(1, int(round(ef.value)))
			hp_pemain = mini(max_hp, hp_pemain + heal_val)
			var peluang_sakit: float = clampf(ef.chance, 0.0, 1.0)
			var kena_sakit: bool = randf() < peluang_sakit
			if kena_sakit:
				ronde_sakit_perut = maxi(1, ef.duration_rounds)
				dmg_sakit_perut = maxi(1, int(round(ef.secondary_value)))
				return {
					"ok": true, "label_text": "SICK!", "warna": "darah", "update_hp": true,
					"status_text": TranslationServer.translate("WARM BREAD! +%d HP BUT STOMACH ACHE (%d DMG/RND)") % [heal_val, dmg_sakit_perut],
				}
			return {
				"ok": true, "label_text": "+%d HP" % heal_val, "warna": "heal", "update_hp": true,
				"status_text": TranslationServer.translate("WARM BREAD! RECOVERED +%d HP") % heal_val,
			}

		ItemEffect.EffectType.HEAL_OR_SHIELD:
			var rasio_heal: float = ef.value if ef.value > 0.0 else 0.50
			var efisiensi_shd: float = ef.secondary_value if ef.secondary_value > 0.0 else 0.25
			var jumlah_dasar: int = int(round(float(max_hp) * rasio_heal))
			if hp_pemain > int(round(float(max_hp) * 0.50)):
				var kurang_hp: int = max_hp - hp_pemain
				var sisa_overheal: int = maxi(0, jumlah_dasar - kurang_hp)
				hp_pemain = max_hp
				var dapat_shield: int = maxi(1, int(round(float(sisa_overheal if sisa_overheal > 0 else jumlah_dasar) * efisiensi_shd)))
				shield_pemain += dapat_shield
				return {
					"ok": true, "label_text": "+%d SHD" % dapat_shield, "warna": "amber", "update_hp": true,
					"status_text": TranslationServer.translate("ES TEH MANIS! FULL HP + %d SHIELD") % dapat_shield,
				}
			hp_pemain = mini(max_hp, hp_pemain + jumlah_dasar)
			return {
				"ok": true, "label_text": "+%d HP" % jumlah_dasar, "warna": "heal", "update_hp": true,
				"status_text": TranslationServer.translate("ES TEH MANIS! RECOVERED +%d HP") % jumlah_dasar,
			}

		ItemEffect.EffectType.CRIT_CHANCE_BATTLE:
			var peluang_b: float = clampf(ef.chance, 0.05, 1.0)
			peluang_crit_pertarungan = minf(1.0, peluang_crit_pertarungan + peluang_b)
			if ef.secondary_value > 1.0:
				pengali_crit = maxf(pengali_crit, ef.secondary_value)
			return {
				"ok": true, "label_text": "+CRIT", "warna": "amber",
				"status_text": TranslationServer.translate("LOVE LETTER! +%d%% CRIT FOR THIS BATTLE") % int(round(peluang_b * 100.0)),
			}

		ItemEffect.EffectType.FORBIDDEN_INDOMIE:
			var bonus_dmg: float = ef.value if ef.value > 0.0 else 0.50
			var penalti_hp: int = maxi(1, int(round(ef.secondary_value)))
			max_hp = maxi(MIN_MAX_HP, max_hp - penalti_hp)
			hp_pemain = max_hp
			bonus_dmg_persen_pertarungan += bonus_dmg
			return {
				"ok": true, "label_text": "INDOMIE!", "warna": "amber", "update_hp": true,
				"max_hp_penalty": penalti_hp,
				"status_text": TranslationServer.translate("FORBIDDEN INDOMIE! FULL HP, +%d%% DMG, -%d MAX HP") % [int(round(bonus_dmg * 100.0)), penalti_hp],
			}

		ItemEffect.EffectType.DOUBLE_PICK_BEST:
			max_pilihan_ronde = 2
			pilihan_pemain = -1
			pilihan_pemain_multi.clear()
			return {
				"ok": true, "label_text": "2X PICK", "warna": "heal",
				"status_text": TranslationServer.translate("CHOPSTICKS! PICK 2 HANDS — BEST OUTCOME WINS"),
			}

		ItemEffect.EffectType.TRIPLE_PICK_COOLDOWN:
			max_pilihan_ronde = 3
			pilihan_pemain = -1
			pilihan_pemain_multi.clear()
			return {
				"ok": true, "label_text": "3X PICK", "warna": "heal",
				"status_text": TranslationServer.translate("PS5 CONTROLLER! PICK 3 HANDS (3R COOLDOWN)"),
			}

		ItemEffect.EffectType.SPAWN_RANDOM_ITEMS:
			var jumlah: int = maxi(1, int(round(ef.value)))
			return {
				"ok": true, "label_text": "+%d GEAR" % jumlah, "warna": "amber",
				"spawn_items": jumlah,
				"status_text": TranslationServer.translate("LUNCHBOX! SPAWNED %d RANDOM ITEM(S)") % jumlah,
			}

		ItemEffect.EffectType.CAFFEINATED:
			caffeinated_aktif = true
			caffeinated_deal_mult = ef.value if ef.value > 0.0 else 3.0
			caffeinated_take_mult = ef.secondary_value if ef.secondary_value > 0.0 else 2.0
			return {
				"ok": true, "label_text": "CAFFEINATED", "warna": "amber",
				"status_text": TranslationServer.translate("KOPI KENANGAN! 3X DMG DEALT, 2X DMG TAKEN"),
				"tint_lengan": Color(1.35, 0.65, 0.65, 1.0),
			}

		ItemEffect.EffectType.UNSTABLE_DICE:
			var gulung: int = hasil_dadu_paksa if hasil_dadu_paksa in range(1, 7) else randi_range(1, 6)
			match gulung:
				1:
					var heal_d: int = maxi(1, int(round(ef.value))) if ef.value > 0.0 else 25
					hp_pemain = mini(max_hp, hp_pemain + heal_d)
					return {
						"ok": true, "label_text": "DICE 1", "warna": "heal", "update_hp": true,
						"status_text": TranslationServer.translate("DICE [1]: HEALED +%d HP!") % heal_d,
					}
				2:
					damage_ganda_aktif = true
					return {
						"ok": true, "label_text": "DICE 2", "warna": "amber", "tint_lengan": Color(1.30, 0.70, 0.70, 1.0),
						"status_text": TranslationServer.translate("DICE [2]: 2X DAMAGE THIS ROUND!"),
					}
				3:
					lawan_stun = true
					return {
						"ok": true, "label_text": "DICE 3", "warna": "heal",
						"status_text": TranslationServer.translate("DICE [3]: ENEMY STUNNED THIS ROUND!"),
					}
				4:
					var shd_d: int = maxi(1, int(round(ef.secondary_value))) if ef.secondary_value > 0.0 else 20
					shield_pemain += shd_d
					return {
						"ok": true, "label_text": "DICE 4", "warna": "amber", "update_hp": true,
						"status_text": TranslationServer.translate("DICE [4]: GAINED +%d SHIELD!") % shd_d,
					}
				5:
					return {
						"ok": true, "label_text": "DICE 5", "warna": "redup",
						"status_text": TranslationServer.translate("DICE [5]: NOTHING HAPPENED..."),
					}
				_:
					var acak: int = randi() % JUMLAH_PILIHAN
					pilihan_pemain = acak
					pilihan_pemain_multi = [acak]
					pilihan_terkunci = true
					return {
						"ok": true, "label_text": "DICE 6", "warna": "amber", "locked_move": acak,
						"status_text": TranslationServer.translate("DICE [6]: FORCED HAND %s!") % TranslationServer.translate(pilihan_ke_nama(acak)),
					}

	return {"ok": false}


## Kompatibilitas lama untuk efek aktif dasar.
func terapkan_efek_item(efek: String) -> Dictionary:
	match efek:
		"damage_up":
			return terapkan_efek_aktif(_efek_sementara(ItemEffect.EffectType.DAMAGE_BONUS_PERCENT, 0.10))
		"heal":
			return terapkan_efek_aktif(_efek_sementara(ItemEffect.EffectType.HEAL_WITH_POISON_RISK, float(HEAL_AMOUNT), 0.0))
		"time_up":
			return terapkan_efek_aktif(_efek_sementara(ItemEffect.EffectType.ADD_TIMER_SECONDS, 3.0))
		"weaken":
			var ef_w := _efek_sementara(ItemEffect.EffectType.REDUCE_ENEMY_DAMAGE, 0.50)
			ef_w.duration_rounds = 2
			return terapkan_efek_aktif(ef_w)
		"bleed":
			var ef_b := _efek_sementara(ItemEffect.EffectType.BLEED_ON_HIT_CHANCE, 0.0)
			ef_b.chance = 1.0
			return terapkan_efek_aktif(ef_b)
	return {"ok": false}


func _efek_sementara(tipe: int, val: float, sec: float = 0.0) -> ItemEffect:
	var ef := ItemEffect.new()
	ef.effect_type = tipe
	ef.value = val
	ef.secondary_value = sec
	return ef


## Mengevaluasi hasil duel antara satu pilihan pemain dan satu pilihan AI lawan.
static func adu_satu_tangan(p_gerak: int, l_gerak: int) -> String:
	if p_gerak == l_gerak:
		return "seri"
	var menang_oleh: Array = MATRIKS_MENANG.get(p_gerak, [])
	return "menang" if l_gerak in menang_oleh else "kalah"


func hitung_hasil_ronde() -> Dictionary:
	var daftar_pemain: Array[int] = pilihan_pemain_multi.duplicate()
	if daftar_pemain.is_empty():
		daftar_pemain.append(pilihan_pemain if pilihan_pemain != -1 else (randi() % JUMLAH_PILIHAN))

	var gerak_terpilih: int = daftar_pemain[0]
	var hasil: String = "kalah"
	var ada_kalah: bool = false
	var ada_seri: bool = false

	for kandidat: int in daftar_pemain:
		var h: String = _evaluasi_hasil_awal(kandidat, pilihan_lawan)
		if h == "menang":
			hasil = "menang"
			gerak_terpilih = kandidat
			break
		elif h == "seri":
			ada_seri = true
			if gerak_terpilih == daftar_pemain[0]:
				gerak_terpilih = kandidat
		else:
			ada_kalah = true

	if hasil != "menang":
		if ada_seri and not ada_kalah:
			hasil = "seri"
		elif ada_seri and ada_kalah:
			hasil = "seri"
		else:
			hasil = "kalah"

	pilihan_pemain = gerak_terpilih
	_catat_riwayat(pilihan_pemain, hasil)

	var info := {
		"hasil": hasil, "kena_pemain": false, "damage": 0, "crit": false,
		"teks_key": "DRAW!", "warna": "amber", "guncang": 4.0,
		"passive_procs": [], "enemy_passive_procs": [],
		"reflected_dmg": 0, "enemy_reflected_dmg": 0,
		"revived_by": "", "enemy_revived_by": "",
	}

	if hasil == "seri":
		if pasif_geo_dash:
			geo_dash_stacks += 1
			info["passive_procs"].append("geo_dash")
		if pasif_geo_dash_lawan:
			geo_dash_stacks_lawan += 1
			info["enemy_passive_procs"].append("geo_dash")
		info["teks_key"] = "DRAW!"
		info["warna"] = "amber"
		info["guncang"] = 4.0
		return info

	if hasil == "menang":
		if lawan_stun:
			info["hasil"] = "seri"
			info["teks_key"] = "ENEMY STUNNED!"
			info["warna"] = "heal"
			info["guncang"] = 3.0
			return info

		var dmg_dasar: float = float(base_damage) * (1.0 + bonus_dmg_persen_pertarungan)
		if pasif_geo_dash and geo_dash_stacks > 0:
			dmg_dasar *= (1.0 + float(geo_dash_stacks) * geo_dash_bonus_per_fail)
			info["passive_procs"].append("geo_dash")
			geo_dash_stacks = 0
		if pasif_hollow_crown:
			crown_streak += 1
			dmg_dasar += float(crown_streak * crown_bonus_per_win)
			info["passive_procs"].append("crown")
		if pasif_hollow_crown_lawan and crown_streak_lawan > 0:
			dmg_dasar *= crown_loss_mult_lawan
			info["enemy_passive_procs"].append("crown")
			crown_streak_lawan = 0
		if ronde_kurang_dmg_lawan > 0:
			dmg_dasar *= faktor_dmg_lawan
			ronde_kurang_dmg_lawan -= 1
		if damage_ganda_aktif:
			dmg_dasar *= 2.0
			damage_ganda_aktif = false
		if caffeinated_aktif:
			dmg_dasar *= caffeinated_deal_mult
		if caffeinated_lawan:
			dmg_dasar *= caffeinated_lawan_take_mult
		if pasif_greed_egg_lawan:
			dmg_dasar *= (1.0 + greed_penalty_lawan)
			info["enemy_passive_procs"].append("greed_egg")

		var peluang_c: float = clampf(peluang_crit_ronde + peluang_crit_pertarungan, 0.0, 1.0)
		var kena_crit: bool = (peluang_c > 0.0 and randf() < peluang_c)
		if kena_crit:
			dmg_dasar *= pengali_crit

		var dmg_final: int = maxi(1, int(round(dmg_dasar)))
		_terapkan_damage_ke_lawan(dmg_final)

		var pantul_ke_pemain: int = 0
		if pasif_thorns_lawan:
			pantul_ke_pemain = maxi(1, int(round(float(dmg_final) * thorns_ratio_lawan)))
			_terapkan_damage_ke_pemain(pantul_ke_pemain)
			info["enemy_reflected_dmg"] = pantul_ke_pemain
			info["enemy_passive_procs"].append("thorns")

		var kena_bleed_ai: bool = false
		if peluang_bleed_pertarungan > 0.0 and randf() < peluang_bleed_pertarungan:
			stack_bleed_lawan += 1
			kena_bleed_ai = true
		if bleed_siap:
			stack_bleed_lawan += 1
			bleed_siap = false
			kena_bleed_ai = true

		if kena_bleed_ai:
			info["passive_procs"].append("bleed_knife")

		if hp_lawan <= 0:
			var rev_ai: String = _cek_revive_pasif_lawan()
			if rev_ai != "":
				info["enemy_revived_by"] = rev_ai
				info["enemy_passive_procs"].append(rev_ai)

		if hp_pemain <= 0 and pantul_ke_pemain > 0:
			var rev_p_pantul: String = _cek_revive_pasif()
			if rev_p_pantul != "":
				info["revived_by"] = rev_p_pantul
				info["passive_procs"].append(rev_p_pantul)

		info["kena_pemain"] = false
		info["damage"] = dmg_final
		info["crit"] = kena_crit
		info["teks_key"] = "CRIT HIT! -%d HP" if kena_crit else ("HIT! -%d HP (+BLEED)" if kena_bleed_ai else "HIT! -%d HP")
		info["warna"] = "amber"
		info["guncang"] = 14.0 if kena_crit else 9.0
		return info

	if pemain_stun:
		info["hasil"] = "seri"
		info["teks_key"] = "YOU ARE STUNNED!"
		info["warna"] = "darah"
		info["guncang"] = 3.0
		return info

	var dmg_ai: float = float(base_damage) * (1.0 + bonus_dmg_persen_lawan)
	if pasif_geo_dash_lawan and geo_dash_stacks_lawan > 0:
		dmg_ai *= (1.0 + float(geo_dash_stacks_lawan) * geo_dash_bonus_lawan)
		info["enemy_passive_procs"].append("geo_dash")
		geo_dash_stacks_lawan = 0
	if pasif_hollow_crown_lawan:
		crown_streak_lawan += 1
		dmg_ai += float(crown_streak_lawan * crown_bonus_per_win_lawan)
		info["enemy_passive_procs"].append("crown")
	if pasif_hollow_crown and crown_streak > 0:
		dmg_ai *= crown_loss_mult
		info["passive_procs"].append("crown")
		crown_streak = 0
	if ronde_kurang_dmg_pemain > 0:
		dmg_ai *= faktor_dmg_pemain
		ronde_kurang_dmg_pemain -= 1
	if damage_ganda_lawan_aktif:
		dmg_ai *= 2.0
		damage_ganda_lawan_aktif = false
	if caffeinated_lawan:
		dmg_ai *= caffeinated_lawan_deal_mult
	if caffeinated_aktif:
		dmg_ai *= caffeinated_take_mult
	if pasif_greed_egg:
		dmg_ai *= (1.0 + pasif_greed_penalty)
		info["passive_procs"].append("greed_egg")

	var peluang_c_ai: float = clampf(peluang_crit_ronde_lawan + peluang_crit_pertarungan_lawan, 0.0, 1.0)
	var kena_crit_ai: bool = (peluang_c_ai > 0.0 and randf() < peluang_c_ai)
	if kena_crit_ai:
		dmg_ai *= pengali_crit

	var dmg_terima: int = maxi(1, int(round(dmg_ai)))
	_terapkan_damage_ke_pemain(dmg_terima)

	var pantul_ke_lawan: int = 0
	if pasif_thorns:
		pantul_ke_lawan = maxi(1, int(round(float(dmg_terima) * thorns_ratio)))
		_terapkan_damage_ke_lawan(pantul_ke_lawan)
		info["reflected_dmg"] = pantul_ke_lawan
		info["passive_procs"].append("thorns")

	if peluang_bleed_lawan > 0.0 and randf() < peluang_bleed_lawan:
		stack_bleed_pemain += 1
		info["enemy_passive_procs"].append("bleed_knife")

	var revived_by: String = ""
	if hp_pemain <= 0:
		revived_by = _cek_revive_pasif()
		if revived_by != "":
			info["revived_by"] = revived_by
			info["passive_procs"].append(revived_by)

	if hp_lawan <= 0 and pantul_ke_lawan > 0:
		var rev_ai_pantul: String = _cek_revive_pasif_lawan()
		if rev_ai_pantul != "":
			info["enemy_revived_by"] = rev_ai_pantul
			info["enemy_passive_procs"].append(rev_ai_pantul)

	info["kena_pemain"] = true
	info["damage"] = dmg_terima
	info["crit"] = kena_crit_ai
	info["teks_key"] = "OUCH! -%d HP" if revived_by == "" else "SAVED! -%d HP"
	info["warna"] = "darah"
	info["guncang"] = 14.0 if kena_crit_ai else 10.0
	return info


func _evaluasi_hasil_awal(p_gerak: int, l_gerak: int) -> String:
	return adu_satu_tangan(p_gerak, l_gerak)


func _terapkan_damage_ke_pemain(jumlah: int) -> void:
	var sisa: int = maxi(0, jumlah)
	if shield_pemain > 0 and sisa > 0:
		var serap: int = mini(shield_pemain, sisa)
		shield_pemain -= serap
		sisa -= serap
	hp_pemain = maxi(0, hp_pemain - sisa)


func _terapkan_damage_ke_lawan(jumlah: int) -> void:
	var sisa: int = maxi(0, jumlah)
	if shield_lawan > 0 and sisa > 0:
		var serap: int = mini(shield_lawan, sisa)
		shield_lawan -= serap
		sisa -= serap
	hp_lawan = maxi(0, hp_lawan - sisa)


func _cek_revive_pasif() -> String:
	if pasif_malik_siap:
		pasif_malik_siap = false
		hp_pemain = 1
		return "malik_necklace"
	if pasif_grandma_siap:
		pasif_grandma_siap = false
		hp_pemain = maxi(1, int(round(float(max_hp) * grandma_revive_ratio)))
		return "grandma_recipe"
	if pasif_time_machine_siap:
		pasif_time_machine_siap = false
		hp_pemain = clampi(hp_awal_ronde_pemain, 1, max_hp)
		return "time_machine"
	return ""


func _cek_revive_pasif_lawan() -> String:
	if pasif_malik_lawan_siap:
		pasif_malik_lawan_siap = false
		hp_lawan = 1
		return "malik_necklace"
	if pasif_grandma_lawan_siap:
		pasif_grandma_lawan_siap = false
		hp_lawan = maxi(1, int(round(float(max_hp_lawan) * grandma_revive_ratio_lawan)))
		return "grandma_recipe"
	if pasif_time_machine_lawan_siap:
		pasif_time_machine_lawan_siap = false
		hp_lawan = clampi(hp_awal_ronde_lawan, 1, max_hp_lawan)
		return "time_machine"
	return ""


func _catat_riwayat(gerak: int, hasil: String) -> void:
	if gerak < 0 or gerak >= JUMLAH_PILIHAN:
		return
	riwayat_pilihan_pemain.append(gerak)
	riwayat_hasil_pemain.append(hasil)


## Memilih tangan AI lawan.
## Di Fase 2 bos akhir, AI membaca frekuensi, pengulangan/spam, dan pola menang/kalah pemain.
func _pilih_lawan_pintar() -> int:
	var tingkat_meleset: float = 0.08 if fase2_bos_aktif else peluang_ai_meleset
	if riwayat_pilihan_pemain.is_empty() or randf() < tingkat_meleset:
		return randi() % JUMLAH_PILIHAN

	var skor_prediksi: Array[float] = [1.0, 1.0, 1.0, 1.0, 1.0]

	# 1. Frekuensi keseluruhan pilihan pemain (menghukum spam satu tombol)
	for g: int in riwayat_pilihan_pemain:
		if g >= 0 and g < JUMLAH_PILIHAN:
			skor_prediksi[g] += 1.4 if fase2_bos_aktif else 1.0

	# 2. Deteksi spam beruntun (2+ kali berturut-turut memilih gerak yang sama)
	var n: int = riwayat_pilihan_pemain.size()
	var terakhir: int = riwayat_pilihan_pemain[n - 1]
	var streak_sama: int = 1
	for i in range(n - 2, -1, -1):
		if riwayat_pilihan_pemain[i] == terakhir:
			streak_sama += 1
		else:
			break
	if streak_sama >= 2 and terakhir >= 0 and terakhir < JUMLAH_PILIHAN:
		skor_prediksi[terakhir] += (3.2 * float(streak_sama)) if fase2_bos_aktif else (1.5 * float(streak_sama))

	# 3. Pola Win-Stay / Lose-Shift (khususnya saat Fase 2 bos aktif)
	if fase2_bos_aktif and n >= 2:
		var hasil_terakhir: String = riwayat_hasil_pemain[n - 1]
		if hasil_terakhir == "menang":
			skor_prediksi[terakhir] += 2.2
		elif hasil_terakhir == "kalah":
			var gerak_ai_lalu: int = riwayat_pilihan_lawan[n - 1] if not riwayat_pilihan_lawan.is_empty() else terakhir
			var pengalah_ai_lalu: Array[int] = _gerakan_yang_mengalahkan(gerak_ai_lalu)
			for p_counter: int in pengalah_ai_lalu:
				skor_prediksi[p_counter] += 1.8

	var tebakan_pemain: int = _pilih_indeks_berbobot(skor_prediksi)
	var daftar_pengalah: Array[int] = _gerakan_yang_mengalahkan(tebakan_pemain)
	if daftar_pengalah.is_empty():
		return randi() % JUMLAH_PILIHAN

	if fase2_bos_aktif:
		var counter_terbaik: int = daftar_pengalah[0]
		var ancaman_terendah: float = INF
		for c_gerak: int in daftar_pengalah:
			var ancaman: float = 0.0
			for p_gerak in range(JUMLAH_PILIHAN):
				if adu_satu_tangan(p_gerak, c_gerak) == "menang":
					ancaman += skor_prediksi[p_gerak]
			if ancaman < ancaman_terendah:
				ancaman_terendah = ancaman
				counter_terbaik = c_gerak
		return counter_terbaik

	return daftar_pengalah[randi() % daftar_pengalah.size()]


func _gerakan_yang_mengalahkan(target_gerak: int) -> Array[int]:
	var hasil: Array[int] = []
	for g in range(JUMLAH_PILIHAN):
		var menang_oleh: Array = MATRIKS_MENANG.get(g, [])
		if target_gerak in menang_oleh:
			hasil.append(g)
	return hasil


func _pilih_indeks_berbobot(bobot: Array[float]) -> int:
	var total: float = 0.0
	for w: float in bobot:
		total += maxf(0.0, w)
	if total <= 0.0:
		return randi() % JUMLAH_PILIHAN
	var roll: float = randf() * total
	var akum: float = 0.0
	for i in range(bobot.size()):
		akum += maxf(0.0, bobot[i])
		if roll <= akum:
			return i
	return bobot.size() - 1

static func pilihan_ke_nama(pilihan: int) -> String:
	match pilihan:
		Pilihan.BATU: return "ROCK"
		Pilihan.KERTAS: return "PAPER"
		Pilihan.GUNTING: return "SCISSORS"
		Pilihan.SENJATA: return "GUN"
		Pilihan.BUAS: return "BEAST"
		_: return "NONE"
