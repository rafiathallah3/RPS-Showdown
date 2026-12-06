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
var faktor_dmg_fake_hand_pemain: float = 0.25
var ronde_lawan_item_nonaktif: int = 0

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
var ronde_fake_hand_lawan: int = 0
var faktor_dmg_fake_hand_lawan: float = 0.25

# Prediksi AI: riwayat pilihan & hasil pemain, dipakai untuk menebak langkah berikutnya.
var riwayat_pilihan_pemain: Array[int] = []
var riwayat_hasil_pemain: Array[String] = []  # "menang" / "kalah" / "seri" dari sudut pandang pemain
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
var pasif_bloodstained_knife: bool = false
var bloodstained_bonus_per_hit: float = 0.15
var bloodstained_max_stacks: int = 4
var bloodstained_stacks: int = 0
var pasif_electric_chair_siap: bool = false
var electric_chair_aktif: bool = false
var electric_chair_stat_mult: float = 0.50
var pasif_tpab_vinyl: bool = false
var tpab_threshold: int = 20
var tpab_resist_per_hit: float = 0.15
var tpab_resist_max: float = 0.75
var tpab_resist_accum: float = 0.0
var pasif_lightning_bottle_siap: bool = false
var pasif_ads_trophy: bool = false
var ads_trophy_cd_max: int = 3
var ads_trophy_cooldown: int = 0
var pasif_sigma_mask: bool = false
var sigma_mask_cd_max: int = 3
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
var pasif_bloodstained_knife_lawan: bool = false
var bloodstained_bonus_lawan: float = 0.15
var bloodstained_max_stacks_lawan: int = 4
var bloodstained_stacks_lawan: int = 0
var pasif_electric_chair_lawan_siap: bool = false
var electric_chair_lawan_aktif: bool = false
var electric_chair_stat_mult_lawan: float = 0.50
var pasif_tpab_vinyl_lawan: bool = false
var tpab_threshold_lawan: int = 20
var tpab_resist_per_hit_lawan: float = 0.15
var tpab_resist_max_lawan: float = 0.75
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
	riwayat_pilihan_pemain.clear()
	riwayat_hasil_pemain.clear()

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
	faktor_dmg_fake_hand_pemain = 0.25
	ronde_lawan_item_nonaktif = 0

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
	ronde_fake_hand_lawan = 0
	faktor_dmg_fake_hand_lawan = 0.25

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
	pasif_bloodstained_knife = false
	bloodstained_bonus_per_hit = 0.15
	bloodstained_max_stacks = 4
	bloodstained_stacks = 0
	pasif_electric_chair_siap = false
	electric_chair_aktif = false
	electric_chair_stat_mult = 0.50
	pasif_tpab_vinyl = false
	tpab_threshold = 20
	tpab_resist_per_hit = 0.15
	tpab_resist_max = 0.75
	tpab_resist_accum = 0.0
	pasif_lightning_bottle_siap = false
	pasif_ads_trophy = false
	ads_trophy_cd_max = 3
	ads_trophy_cooldown = 0
	pasif_sigma_mask = false
	sigma_mask_cd_max = 3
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
	pasif_bloodstained_knife_lawan = false
	bloodstained_bonus_lawan = 0.15
	bloodstained_max_stacks_lawan = 4
	bloodstained_stacks_lawan = 0
	pasif_electric_chair_lawan_siap = false
	electric_chair_lawan_aktif = false
	electric_chair_stat_mult_lawan = 0.50
	pasif_tpab_vinyl_lawan = false
	tpab_threshold_lawan = 20
	tpab_resist_per_hit_lawan = 0.15
	tpab_resist_max_lawan = 0.75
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
				pasif_bloodstained_knife = true
				bloodstained_bonus_per_hit = ef.value if ef.value > 0.0 else 0.15
				bloodstained_max_stacks = maxi(1, int(round(ef.secondary_value))) if ef.secondary_value > 0.0 else 4
			ItemEffect.EffectType.ELECTRIC_CHAIR_REVIVE:
				pasif_electric_chair_siap = true
				electric_chair_stat_mult = ef.value if ef.value > 0.0 else 0.50
			ItemEffect.EffectType.BURST_RESIST_VINYL:
				pasif_tpab_vinyl = true
				tpab_resist_per_hit = ef.value if ef.value > 0.0 else 0.15
				tpab_threshold = maxi(1, int(round(ef.secondary_value))) if ef.secondary_value > 0.0 else 20
			ItemEffect.EffectType.FIRST_HIT_GUARANTEED:
				pasif_lightning_bottle_siap = true
			ItemEffect.EffectType.INTERCEPT_ENEMY_ITEM:
				pasif_ads_trophy = true
				ads_trophy_cd_max = maxi(1, ef.cooldown_rounds) if ef.cooldown_rounds > 0 else 3
			ItemEffect.EffectType.BLOCK_REVEAL_MASK:
				pasif_sigma_mask = true
				sigma_mask_cd_max = maxi(1, ef.cooldown_rounds) if ef.cooldown_rounds > 0 else 3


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
				pasif_bloodstained_knife_lawan = true
				bloodstained_bonus_lawan = ef.value if ef.value > 0.0 else 0.15
				bloodstained_max_stacks_lawan = maxi(1, int(round(ef.secondary_value))) if ef.secondary_value > 0.0 else 4
			ItemEffect.EffectType.ELECTRIC_CHAIR_REVIVE:
				pasif_electric_chair_lawan_siap = true
				electric_chair_stat_mult_lawan = ef.value if ef.value > 0.0 else 0.50
			ItemEffect.EffectType.BURST_RESIST_VINYL:
				pasif_tpab_vinyl_lawan = true
				tpab_resist_per_hit_lawan = ef.value if ef.value > 0.0 else 0.15
				tpab_threshold_lawan = maxi(1, int(round(ef.secondary_value))) if ef.secondary_value > 0.0 else 20
			ItemEffect.EffectType.FIRST_HIT_GUARANTEED:
				pasif_lightning_bottle_lawan_siap = true


func mulai_ronde_baru() -> void:
	pilihan_pemain = -1
	pilihan_pemain_multi.clear()
	max_pilihan_ronde = 1
	pilihan_terkunci = false
	pilihan_lawan = _pilih_lawan_pintar()
	damage_ganda_aktif = false
	damage_ganda_lawan_aktif = false
	bleed_siap = false
	peluang_crit_ronde = 0.0
	peluang_crit_ronde_lawan = 0.0
	lawan_stun = false
	pemain_stun = false
	hp_awal_ronde_pemain = hp_pemain
	hp_awal_ronde_lawan = hp_lawan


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
			sigma_mask_cooldown = sigma_mask_cd_max
			info["sigma_blocked_peek"] = true
		else:
			info["ordal_lawan_peek"] = true

	return info


## Mengecek apakah ADS/APS Trophy System pemain aktif dan siap mencegat item aktif lawan.
func coba_intercept_item_lawan() -> bool:
	if pasif_ads_trophy and ads_trophy_cooldown <= 0:
		ads_trophy_cooldown = ads_trophy_cd_max
		return true
	return false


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
					var acak: int = randi() % JUMLAH_PILIHAN
					pilihan_lawan = acak
					return {
						"ok": true, "warna": "amber",
						"status_text": TranslationServer.translate("ENEMY DICE [6]: ENEMY LOCKED (%s)!") % TranslationServer.translate(pilihan_ke_nama(acak)),
					}

		ItemEffect.EffectType.FAKE_HAND:
			ronde_fake_hand_lawan = maxi(1, ef.duration_rounds)
			faktor_dmg_fake_hand_lawan = clampf(ef.value if ef.value > 0.0 else 0.25, 0.05, 1.0)
			return {
				"ok": true,
				"status_text": TranslationServer.translate("ENEMY FAKE HAND! IMMUNE TO ATTACKS (%d%% DMG)") % int(round(faktor_dmg_fake_hand_lawan * 100.0)),
				"warna": "amber",
				"tint_lengan_lawan": Color(0.85, 0.92, 1.25, 1.0),
			}

		ItemEffect.EffectType.SUSPICIOUS_POTION:
			var rasio_pot: float = ef.value if ef.value > 0.0 else 0.50
			var peluang_heal: float = clampf(ef.chance, 0.0, 1.0)
			var jumlah_hp: int = maxi(1, int(round(float(max_hp_lawan) * rasio_pot)))
			if randf() < peluang_heal:
				hp_lawan = mini(max_hp_lawan, hp_lawan + jumlah_hp)
				return {
					"ok": true,
					"status_text": TranslationServer.translate("ENEMY SUSPICIOUS POTION! +%d HP") % jumlah_hp,
					"warna": "amber",
					"update_hp": true,
				}
			hp_lawan = maxi(0, hp_lawan - jumlah_hp)
			var enemy_revived_by: String = ""
			if hp_lawan <= 0:
				enemy_revived_by = _cek_revive_pasif_lawan()
			return {
				"ok": true,
				"status_text": TranslationServer.translate("ENEMY SUSPICIOUS POTION BACKFIRED! -%d HP") % jumlah_hp,
				"warna": "heal",
				"update_hp": true,
				"self_hit": true,
				"enemy_revived_by": enemy_revived_by,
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
				"ok": true,
				"label_text": "+%d%% DMG" % int(round(persen * 100.0)),
				"status_text": TranslationServer.translate("BASEBALL BAT! +%d%% ATTACK DAMAGE FOR THIS BATTLE") % int(round(persen * 100.0)),
				"warna": "amber",
				"tint_lengan": Color(1.20, 0.85, 0.72, 1.0),
			}

		ItemEffect.EffectType.ADD_TIMER_SECONDS:
			var detik: int = maxi(1, int(round(ef.value)))
			return {
				"ok": true,
				"label_text": "+%dS!" % detik,
				"status_text": TranslationServer.translate("TIME WARPED! +%d SECONDS") % detik,
				"warna": "amber",
				"timer_bonus": detik,
			}

		ItemEffect.EffectType.REDUCE_ENEMY_DAMAGE:
			ronde_kurang_dmg_lawan = maxi(1, ef.duration_rounds)
			faktor_dmg_lawan = clampf(ef.value, 0.1, 1.0)
			return {
				"ok": true,
				"label_text": "-%d%% IN" % int(round((1.0 - faktor_dmg_lawan) * 100.0)),
				"status_text": TranslationServer.translate("FATHER'S TIME! ENEMY DEALS %d%% DMG FOR %d ROUNDS") % [int(round(faktor_dmg_lawan * 100.0)), ronde_kurang_dmg_lawan],
				"warna": "amber",
			}

		ItemEffect.EffectType.BLEED_ON_HIT_CHANCE:
			var peluang: float = clampf(ef.chance, 0.05, 1.0)
			peluang_bleed_pertarungan = minf(1.0, peluang_bleed_pertarungan + peluang)
			return {
				"ok": true,
				"label_text": "BLEED!",
				"status_text": TranslationServer.translate("RUSTY BLADE! WINS HAVE %d%% CHANCE TO INFLICT BLEED") % int(round(peluang_bleed_pertarungan * 100.0)),
				"warna": "darah",
				"tint_lengan": Color(1.15, 0.82, 0.72, 1.0),
			}

		ItemEffect.EffectType.DOUBLE_PICK_BEST:
			max_pilihan_ronde = maxi(max_pilihan_ronde, 2)
			return {
				"ok": true,
				"label_text": "2 HANDS!",
				"status_text": TranslationServer.translate("QUANTUM FRIED RICE! PICK 2 HANDS — BEST RESULT WINS"),
				"warna": "amber",
			}

		ItemEffect.EffectType.CRIT_CHANCE_ROUND:
			var peluang_c: float = clampf(ef.chance, 0.05, 1.0)
			peluang_crit_ronde = minf(1.0, peluang_crit_ronde + peluang_c)
			if ef.secondary_value > 1.0:
				pengali_crit = ef.secondary_value
			return {
				"ok": true,
				"label_text": "CRIT!",
				"status_text": TranslationServer.translate("SPHERE ENERGY! %d%% CRIT CHANCE THIS ROUND") % int(round(peluang_crit_ronde * 100.0)),
				"warna": "amber",
				"tint_lengan": Color(1.15, 1.05, 0.72, 1.0),
			}

		ItemEffect.EffectType.HEAL_WITH_POISON_RISK:
			var heal_val: int = maxi(1, int(round(ef.value)))
			hp_pemain = mini(max_hp, hp_pemain + heal_val)
			var kena_perut: bool = randf() < clampf(ef.chance, 0.0, 1.0)
			if kena_perut:
				ronde_sakit_perut = maxi(1, ef.duration_rounds)
				dmg_sakit_perut = maxi(1, int(round(ef.secondary_value)))
			return {
				"ok": true,
				"label_text": "+%d HP" % heal_val,
				"status_text": (
					TranslationServer.translate("WARM BREAD! +%d HP — STOMACH ACHE (-%d HP x%d ROUNDS)") % [heal_val, dmg_sakit_perut, ronde_sakit_perut]
					if kena_perut
					else TranslationServer.translate("WARM BREAD! +%d HP RESTORED") % heal_val
				),
				"warna": "amber" if kena_perut else "heal",
				"update_hp": true,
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
					"ok": true,
					"label_text": "+%d SHD" % dapat_shield,
					"status_text": TranslationServer.translate("ES TEH MANIS! FULL HP + %d SHIELD") % dapat_shield,
					"warna": "heal",
					"update_hp": true,
				}
			hp_pemain = mini(max_hp, hp_pemain + jumlah_dasar)
			return {
				"ok": true,
				"label_text": "+%d HP" % jumlah_dasar,
				"status_text": TranslationServer.translate("ES TEH MANIS! +%d HP RESTORED") % jumlah_dasar,
				"warna": "heal",
				"update_hp": true,
			}

		ItemEffect.EffectType.CRIT_CHANCE_BATTLE:
			var peluang_b: float = clampf(ef.chance, 0.05, 1.0)
			peluang_crit_pertarungan = minf(1.0, peluang_crit_pertarungan + peluang_b)
			if ef.secondary_value > 1.0:
				pengali_crit = ef.secondary_value
			return {
				"ok": true,
				"label_text": "+%d%% CRIT" % int(round(peluang_b * 100.0)),
				"status_text": TranslationServer.translate("EXPIRED LOVE LETTER! +%d%% CRIT CHANCE ALL BATTLE") % int(round(peluang_b * 100.0)),
				"warna": "amber",
			}

		ItemEffect.EffectType.SPAWN_RANDOM_ITEMS:
			var jumlah_item: int = maxi(1, int(round(ef.value)))
			var kena_mimic: bool = randf() < clampf(ef.chance, 0.0, 1.0)
			var dmg_mimic: int = maxi(1, int(round(ef.secondary_value))) if kena_mimic else 0
			var revived_by: String = ""
			if kena_mimic:
				_terapkan_damage_ke_pemain(dmg_mimic)
				if hp_pemain <= 0:
					revived_by = _cek_revive_pasif()
			return {
				"ok": true,
				"label_text": "MIMIC!" if kena_mimic else "+%d ITEMS" % jumlah_item,
				"status_text": (
					TranslationServer.translate("MIMIC BITE! -%d HP, BUT FOUND +%d ITEMS") % [dmg_mimic, jumlah_item]
					if kena_mimic
					else TranslationServer.translate("LUNCHBOX OPENED! +%d RANDOM ITEMS") % jumlah_item
				),
				"warna": "darah" if kena_mimic else "amber",
				"spawn_items": jumlah_item,
				"mimic_hit": kena_mimic,
				"update_hp": kena_mimic,
				"revived_by": revived_by,
			}

		ItemEffect.EffectType.FORBIDDEN_INDOMIE:
			var bonus_dmg: float = ef.value if ef.value > 0.0 else 0.50
			var penalti_hp: int = maxi(1, int(round(ef.secondary_value)))
			max_hp = maxi(MIN_MAX_HP, max_hp - penalti_hp)
			hp_pemain = max_hp
			bonus_dmg_persen_pertarungan += bonus_dmg
			return {
				"ok": true,
				"label_text": "FULL+50%",
				"status_text": TranslationServer.translate("FORBIDDEN INDOMIE! FULL HP & +%d%% DMG (-%d MAX HP)") % [int(round(bonus_dmg * 100.0)), penalti_hp],
				"warna": "darah",
				"update_hp": true,
				"max_hp_penalty": penalti_hp,
			}

		ItemEffect.EffectType.TRIPLE_PICK_COOLDOWN:
			max_pilihan_ronde = maxi(max_pilihan_ronde, 3)
			return {
				"ok": true,
				"label_text": "3 HANDS!",
				"status_text": TranslationServer.translate("ISEKAI HAREM MANGA! PICK 3 HANDS — BEST RESULT WINS"),
				"warna": "amber",
			}

		ItemEffect.EffectType.CAFFEINATED:
			caffeinated_aktif = true
			caffeinated_deal_mult = ef.value if ef.value > 0.0 else 3.0
			caffeinated_take_mult = ef.secondary_value if ef.secondary_value > 0.0 else 2.0
			return {
				"ok": true,
				"label_text": "3X / 2X!",
				"status_text": TranslationServer.translate("CAFFEINATED! DEAL 3X DMG & TAKE 2X DMG ALL BATTLE"),
				"warna": "darah",
				"tint_lengan": Color(1.30, 0.72, 0.65, 1.0),
			}

		ItemEffect.EffectType.UNSTABLE_DICE:
			return _proses_dadu_tidak_stabil(ef, hasil_dadu_paksa)

		ItemEffect.EffectType.FAKE_HAND:
			ronde_fake_hand_pemain = maxi(1, ef.duration_rounds)
			faktor_dmg_fake_hand_pemain = clampf(ef.value if ef.value > 0.0 else 0.25, 0.05, 1.0)
			return {
				"ok": true,
				"label_text": "IMMUNE!",
				"status_text": TranslationServer.translate("FAKE HAND! IMMUNE TO ATTACKS, DEAL %d%% DMG THIS ROUND") % int(round(faktor_dmg_fake_hand_pemain * 100.0)),
				"warna": "amber",
				"tint_lengan": Color(0.85, 0.92, 1.25, 1.0),
			}

		ItemEffect.EffectType.SUSPICIOUS_POTION:
			var rasio_pot: float = ef.value if ef.value > 0.0 else 0.50
			var peluang_heal: float = clampf(ef.chance, 0.0, 1.0)
			var jumlah_hp: int = maxi(1, int(round(float(max_hp) * rasio_pot)))
			if randf() < peluang_heal:
				hp_pemain = mini(max_hp, hp_pemain + jumlah_hp)
				return {
					"ok": true,
					"label_text": "+%d HP" % jumlah_hp,
					"status_text": TranslationServer.translate("SUSPICIOUS POTION! HEALED +%d HP") % jumlah_hp,
					"warna": "heal",
					"update_hp": true,
				}
			hp_pemain = maxi(0, hp_pemain - jumlah_hp)
			var revived_by_pot: String = ""
			if hp_pemain <= 0:
				revived_by_pot = _cek_revive_pasif()
			return {
				"ok": true,
				"label_text": "-%d HP!" % jumlah_hp,
				"status_text": TranslationServer.translate("SUSPICIOUS POTION BACKFIRED! -%d HP") % jumlah_hp,
				"warna": "darah",
				"update_hp": true,
				"self_hit": true,
				"revived_by": revived_by_pot,
			}

		ItemEffect.EffectType.DISABLE_ENEMY_ITEM:
			ronde_lawan_item_nonaktif = maxi(1, ef.duration_rounds)
			# Juga batalkan buff ronde-ini lawan jika lawan baru memakai item di awal ronde
			damage_ganda_lawan_aktif = false
			peluang_crit_ronde_lawan = 0.0
			pemain_stun = false
			ronde_fake_hand_lawan = 0
			return {
				"ok": true,
				"label_text": "DISABLED!",
				"status_text": TranslationServer.translate("PARADOXICAL EXISTENCE! ENEMY ITEMS DISABLED"),
				"warna": "amber",
			}

	return {"ok": false}


func _proses_dadu_tidak_stabil(ef: ItemEffect, hasil_paksa: int = -1) -> Dictionary:
	var gulung: int = hasil_paksa if (hasil_paksa >= 1 and hasil_paksa <= 6) else randi_range(1, 6)
	match gulung:
		1:
			var heal_d: int = maxi(1, int(round(ef.value))) if ef.value > 0.0 else 25
			hp_pemain = mini(max_hp, hp_pemain + heal_d)
			return {
				"ok": true, "dice_roll": 1, "label_text": "ROLL 1!", "warna": "heal", "update_hp": true,
				"status_text": TranslationServer.translate("DICE [1]: HEAL +%d HP!") % heal_d,
			}
		2:
			damage_ganda_aktif = true
			return {
				"ok": true, "dice_roll": 2, "label_text": "ROLL 2!", "warna": "amber",
				"tint_lengan": Color(1.25, 0.78, 0.78, 1.0),
				"status_text": TranslationServer.translate("DICE [2]: 2X DAMAGE THIS ROUND!"),
			}
		3:
			lawan_stun = true
			return {
				"ok": true, "dice_roll": 3, "label_text": "ROLL 3!", "warna": "amber",
				"status_text": TranslationServer.translate("DICE [3]: ENEMY STUNNED FOR 1 ROUND!"),
			}
		4:
			var shd_d: int = maxi(1, int(round(ef.secondary_value))) if ef.secondary_value > 0.0 else 20
			shield_pemain += shd_d
			return {
				"ok": true, "dice_roll": 4, "label_text": "ROLL 4!", "warna": "heal", "update_hp": true,
				"status_text": TranslationServer.translate("DICE [4]: GAINED +%d SHIELD!") % shd_d,
			}
		5:
			return {
				"ok": true, "dice_roll": 5, "label_text": "ROLL 5...", "warna": "redup",
				"status_text": TranslationServer.translate("DICE [5]: NOTHING HAPPENS..."),
			}
		_:
			var acak: int = randi() % JUMLAH_PILIHAN
			pilihan_pemain = acak
			pilihan_pemain_multi = [acak]
			pilihan_terkunci = true
			return {
				"ok": true, "dice_roll": 6, "label_text": "ROLL 6!", "warna": "darah", "locked_move": acak,
				"status_text": TranslationServer.translate("DICE [6]: RANDOM HAND LOCKED (%s)!") % TranslationServer.translate(pilihan_ke_nama(acak)),
			}


## Menghitung hasil benturan ronde beserta seluruh modifier Active & Passive.
func hitung_hasil_ronde() -> Dictionary:
	var proc_pasif: Array[String] = []
	var proc_pasif_lawan: Array[String] = []
	_selesaikan_multi_pilihan()

	var hasil_dict: Dictionary

	if lawan_stun and not pemain_stun:
		hasil_dict = _selesaikan_kemenangan_pemain(proc_pasif, proc_pasif_lawan, true)
	elif pemain_stun and not lawan_stun:
		hasil_dict = _selesaikan_kekalahan_pemain("stunned", "STUNNED! -%d HP", 14.0, proc_pasif, proc_pasif_lawan)
	elif pilihan_pemain == -1:
		hasil_dict = _selesaikan_kekalahan_pemain("timeout", "TOO SLOW! -%d HP", 10.0, proc_pasif, proc_pasif_lawan)
	elif pasif_lightning_bottle_siap and not pasif_lightning_bottle_lawan_siap:
		pasif_lightning_bottle_siap = false
		proc_pasif.append("lightning_bottle")
		hasil_dict = _selesaikan_kemenangan_pemain(proc_pasif, proc_pasif_lawan, false)
	elif pasif_lightning_bottle_lawan_siap and not pasif_lightning_bottle_siap:
		pasif_lightning_bottle_lawan_siap = false
		proc_pasif_lawan.append("lightning_bottle")
		hasil_dict = _selesaikan_kekalahan_pemain("kalah", "LIGHTNING STRIKE! -%d HP", 12.0, proc_pasif, proc_pasif_lawan)
	elif pilihan_pemain == pilihan_lawan:
		if pasif_lightning_bottle_siap and pasif_lightning_bottle_lawan_siap:
			pasif_lightning_bottle_siap = false
			pasif_lightning_bottle_lawan_siap = false
		_kurangi_durasi_akhir_ronde()
		hasil_dict = {
			"hasil": "seri",
			"teks_key": "DRAW!",
			"damage": 0,
			"kena_pemain": false,
			"guncang": 4.0,
			"warna": "amber",
			"passive_procs": proc_pasif,
			"enemy_passive_procs": proc_pasif_lawan,
			"revived_by": "",
			"enemy_revived_by": "",
			"reflected_dmg": 0,
			"enemy_reflected_dmg": 0,
		}
	elif apakah_pemain_menang(pilihan_pemain, pilihan_lawan):
		hasil_dict = _selesaikan_kemenangan_pemain(proc_pasif, proc_pasif_lawan, false)
	else:
		hasil_dict = _selesaikan_kekalahan_pemain("kalah", "CRUSHED! -%d HP", 12.0, proc_pasif, proc_pasif_lawan)

	_catat_riwayat_pemain(hasil_dict)
	return hasil_dict


func _selesaikan_multi_pilihan() -> void:
	if pilihan_pemain_multi.size() <= 1:
		return
	var terbaik: int = pilihan_pemain_multi[0]
	var skor_terbaik: int = -1
	for p: int in pilihan_pemain_multi:
		var skor: int = 0
		if apakah_pemain_menang(p, pilihan_lawan):
			skor = 2
		elif p == pilihan_lawan:
			skor = 1
		if skor > skor_terbaik:
			skor_terbaik = skor
			terbaik = p
	pilihan_pemain = terbaik


func _selesaikan_kemenangan_pemain(proc_pasif: Array[String], proc_pasif_lawan: Array[String], dari_stun: bool) -> Dictionary:
	# Fake Hand (AI lawan): kebal terhadap serangan masuk ronde ini
	if ronde_fake_hand_lawan > 0:
		_kurangi_durasi_akhir_ronde()
		return {
			"hasil": "menang",
			"teks_key": "ENEMY FAKE HAND! IMMUNE TO ATTACK",
			"damage": 0,
			"kena_pemain": false,
			"guncang": 5.0,
			"warna": "amber",
			"crit": false,
			"bleed": false,
			"passive_procs": proc_pasif,
			"enemy_passive_procs": proc_pasif_lawan,
			"revived_by": "",
			"enemy_revived_by": "",
			"reflected_dmg": 0,
			"enemy_reflected_dmg": 0,
		}

	var dmg_float: float = float(base_damage)

	if ronde_kurang_dmg_pemain > 0:
		dmg_float *= faktor_dmg_pemain
	if ronde_fake_hand_pemain > 0:
		dmg_float *= faktor_dmg_fake_hand_pemain

	if pasif_hollow_crown:
		crown_streak += 1
		dmg_float += float(crown_streak * crown_bonus_per_win)
		proc_pasif.append("crown")

	var total_bonus_persen: float = bonus_dmg_persen_pertarungan
	if pasif_geo_dash and geo_dash_stacks > 0:
		total_bonus_persen += float(geo_dash_stacks) * geo_dash_bonus_per_fail
		geo_dash_stacks = 0
		proc_pasif.append("geo_dash")
	if pasif_bloodstained_knife:
		if bloodstained_stacks > 0:
			total_bonus_persen += float(bloodstained_stacks) * bloodstained_bonus_per_hit
			proc_pasif.append("bloodstained_knife")
		bloodstained_stacks = mini(bloodstained_max_stacks, bloodstained_stacks + 1)
	if electric_chair_aktif:
		total_bonus_persen += electric_chair_stat_mult
		proc_pasif.append("electric_chair")

	dmg_float *= (1.0 + total_bonus_persen)

	if damage_ganda_aktif:
		dmg_float *= 2.0
	if caffeinated_aktif:
		dmg_float *= caffeinated_deal_mult
	if caffeinated_lawan:
		dmg_float *= caffeinated_lawan_take_mult
	if pasif_greed_egg:
		dmg_float *= (1.0 - pasif_greed_penalty)
		proc_pasif.append("greed_egg")

	if pasif_hollow_crown_lawan:
		crown_streak_lawan = 0
		dmg_float *= crown_loss_mult_lawan
		proc_pasif_lawan.append("crown")
	if pasif_geo_dash_lawan:
		geo_dash_stacks_lawan += 1
		proc_pasif_lawan.append("geo_dash")
	if pasif_bloodstained_knife_lawan:
		bloodstained_stacks_lawan = 0
	if electric_chair_lawan_aktif:
		dmg_float *= maxf(0.1, 1.0 - electric_chair_stat_mult_lawan)
		proc_pasif_lawan.append("electric_chair")

	var total_crit: float = clampf(peluang_crit_ronde + peluang_crit_pertarungan + (electric_chair_stat_mult if electric_chair_aktif else 0.0), 0.0, 1.0)
	var kena_crit: bool = total_crit > 0.0 and randf() < total_crit
	if kena_crit:
		dmg_float *= pengali_crit

	var dmg_total: int = maxi(1, int(round(dmg_float)))
	if pasif_tpab_vinyl_lawan:
		if dmg_total >= tpab_threshold_lawan and tpab_resist_accum_lawan > 0.0:
			dmg_total = maxi(1, int(round(float(dmg_total) * (1.0 - tpab_resist_accum_lawan))))
			tpab_resist_accum_lawan = 0.0
			proc_pasif_lawan.append("tpab_vinyl")
		elif dmg_total < tpab_threshold_lawan:
			tpab_resist_accum_lawan = minf(tpab_resist_max_lawan, tpab_resist_accum_lawan + tpab_resist_per_hit_lawan)
			proc_pasif_lawan.append("tpab_vinyl")
	var diserap_lawan: int = mini(shield_lawan, dmg_total)
	shield_lawan -= diserap_lawan
	var dmg_hp_lawan: int = dmg_total - diserap_lawan
	hp_lawan = maxi(0, hp_lawan - dmg_hp_lawan)

	var bleed_masuk: bool = bleed_siap
	if not bleed_masuk and peluang_bleed_pertarungan > 0.0 and randf() < peluang_bleed_pertarungan:
		bleed_masuk = true
	if bleed_masuk:
		stack_bleed_lawan += 1

	var enemy_reflected: int = 0
	if pasif_thorns_lawan and dmg_total > 0:
		enemy_reflected = maxi(1, int(round(float(dmg_total) * thorns_ratio_lawan)))
		_terapkan_damage_ke_pemain(enemy_reflected)
		proc_pasif_lawan.append("thorns")

	var enemy_revived_by: String = ""
	if hp_lawan <= 0:
		enemy_revived_by = _cek_revive_pasif_lawan()
		if enemy_revived_by != "":
			proc_pasif_lawan.append(enemy_revived_by)

	var revived_by: String = ""
	if hp_pemain <= 0:
		revived_by = _cek_revive_pasif()
		if revived_by != "":
			proc_pasif.append(revived_by)

	_kurangi_durasi_akhir_ronde()

	var teks: String = "HIT! -%d HP"
	var warna: String = "heal"
	var guncang: float = 11.0
	if dmg_hp_lawan == 0 and diserap_lawan > 0:
		teks = "SHIELDED! -%d SHD"
		dmg_total = diserap_lawan
		warna = "amber"
		guncang = 7.0
	elif dari_stun:
		teks = "STUNNED! -%d HP"
		warna = "amber"
		guncang = 14.0
	elif kena_crit and bleed_masuk:
		teks = "CRIT SLASH! -%d HP + BLEED"
		warna = "amber"
		guncang = 18.0
	elif kena_crit:
		teks = "CRITICAL! -%d HP"
		warna = "amber"
		guncang = 18.0
	elif damage_ganda_aktif and bleed_masuk:
		teks = "SMASH! -%d HP + BLEED"
		warna = "amber"
		guncang = 18.0
	elif damage_ganda_aktif:
		teks = "SMASH! -%d HP"
		warna = "amber"
		guncang = 18.0
	elif bleed_masuk:
		teks = "SLASH! -%d HP + BLEED"
		warna = "darah"
		guncang = 13.0

	return {
		"hasil": "menang",
		"teks_key": teks,
		"damage": dmg_total,
		"kena_pemain": false,
		"guncang": guncang,
		"warna": warna,
		"crit": kena_crit,
		"bleed": bleed_masuk,
		"passive_procs": proc_pasif,
		"enemy_passive_procs": proc_pasif_lawan,
		"revived_by": revived_by,
		"enemy_revived_by": enemy_revived_by,
		"reflected_dmg": 0,
		"enemy_reflected_dmg": enemy_reflected,
	}


func _selesaikan_kekalahan_pemain(hasil_tipe: String, teks_dasar: String, guncang: float, proc_pasif: Array[String], proc_pasif_lawan: Array[String]) -> Dictionary:
	# Fake Hand (pemain): kebal terhadap serangan masuk ronde ini (prioritas sebelum Malik's Necklace)
	if ronde_fake_hand_pemain > 0:
		_kurangi_durasi_akhir_ronde()
		return {
			"hasil": hasil_tipe,
			"teks_key": "FAKE HAND! IMMUNE TO ATTACK",
			"damage": 0,
			"kena_pemain": false,
			"guncang": 5.0,
			"warna": "amber",
			"passive_procs": proc_pasif,
			"enemy_passive_procs": proc_pasif_lawan,
			"revived_by": "",
			"enemy_revived_by": "",
			"reflected_dmg": 0,
			"enemy_reflected_dmg": 0,
			"shield_absorbed": 0,
		}

	# Malik's Necklace (pemain): kekalahan pertama berubah menjadi seri
	if pasif_malik_siap:
		pasif_malik_siap = false
		proc_pasif.append("malik_necklace")
		_kurangi_durasi_akhir_ronde()
		return {
			"hasil": "seri",
			"teks_key": "MALIK'S NECKLACE! SAVED AS DRAW",
			"damage": 0,
			"kena_pemain": false,
			"guncang": 6.0,
			"warna": "amber",
			"passive_procs": proc_pasif,
			"enemy_passive_procs": proc_pasif_lawan,
			"revived_by": "",
			"enemy_revived_by": "",
			"reflected_dmg": 0,
			"enemy_reflected_dmg": 0,
		}

	# Malik's Necklace (AI lawan): jika pemain menang tapi lawan punya Malik's Necklace, berubah menjadi seri
	if pasif_malik_lawan_siap:
		pasif_malik_lawan_siap = false
		proc_pasif_lawan.append("malik_necklace")
		_kurangi_durasi_akhir_ronde()
		return {
			"hasil": "seri",
			"teks_key": "ENEMY MALIK'S NECKLACE! SAVED AS DRAW",
			"damage": 0,
			"kena_pemain": false,
			"guncang": 6.0,
			"warna": "amber",
			"passive_procs": proc_pasif,
			"enemy_passive_procs": proc_pasif_lawan,
			"revived_by": "",
			"enemy_revived_by": "",
			"reflected_dmg": 0,
			"enemy_reflected_dmg": 0,
		}

	var dmg_float: float = float(base_damage)
	if bonus_dmg_persen_lawan > 0.0:
		dmg_float *= (1.0 + bonus_dmg_persen_lawan)
	if damage_ganda_lawan_aktif:
		dmg_float *= 2.0
	if caffeinated_lawan:
		dmg_float *= caffeinated_lawan_deal_mult
	if ronde_kurang_dmg_lawan > 0:
		dmg_float *= faktor_dmg_lawan
	if ronde_fake_hand_lawan > 0:
		dmg_float *= faktor_dmg_fake_hand_lawan
	if caffeinated_aktif:
		dmg_float *= caffeinated_take_mult
	if pasif_greed_egg_lawan:
		dmg_float *= (1.0 - greed_penalty_lawan)
		proc_pasif_lawan.append("greed_egg")

	if pasif_hollow_crown_lawan:
		crown_streak_lawan += 1
		dmg_float += float(crown_streak_lawan * crown_bonus_per_win_lawan)
		proc_pasif_lawan.append("crown")

	if pasif_geo_dash_lawan and geo_dash_stacks_lawan > 0:
		dmg_float *= (1.0 + float(geo_dash_stacks_lawan) * geo_dash_bonus_lawan)
		geo_dash_stacks_lawan = 0
		proc_pasif_lawan.append("geo_dash")
	if pasif_bloodstained_knife_lawan:
		if bloodstained_stacks_lawan > 0:
			dmg_float *= (1.0 + float(bloodstained_stacks_lawan) * bloodstained_bonus_lawan)
			proc_pasif_lawan.append("bloodstained_knife")
		bloodstained_stacks_lawan = mini(bloodstained_max_stacks_lawan, bloodstained_stacks_lawan + 1)
	if electric_chair_lawan_aktif:
		dmg_float *= (1.0 + electric_chair_stat_mult_lawan)
		proc_pasif_lawan.append("electric_chair")

	var total_crit_lawan: float = clampf(peluang_crit_ronde_lawan + peluang_crit_pertarungan_lawan + (electric_chair_stat_mult_lawan if electric_chair_lawan_aktif else 0.0), 0.0, 1.0)
	if total_crit_lawan > 0.0 and randf() < total_crit_lawan:
		dmg_float *= pengali_crit

	if pasif_hollow_crown:
		crown_streak = 0
		dmg_float *= crown_loss_mult
		proc_pasif.append("crown")
	if pasif_geo_dash:
		geo_dash_stacks += 1
		proc_pasif.append("geo_dash")
	if pasif_bloodstained_knife:
		bloodstained_stacks = 0
	if electric_chair_aktif:
		dmg_float *= maxf(0.1, 1.0 - electric_chair_stat_mult)
		proc_pasif.append("electric_chair")

	var dmg_total: int = maxi(1, int(round(dmg_float)))
	if pasif_tpab_vinyl:
		if dmg_total >= tpab_threshold and tpab_resist_accum > 0.0:
			dmg_total = maxi(1, int(round(float(dmg_total) * (1.0 - tpab_resist_accum))))
			tpab_resist_accum = 0.0
			proc_pasif.append("tpab_vinyl")
		elif dmg_total < tpab_threshold:
			tpab_resist_accum = minf(tpab_resist_max, tpab_resist_accum + tpab_resist_per_hit)
			proc_pasif.append("tpab_vinyl")
	var info_serap: Dictionary = _terapkan_damage_ke_pemain(dmg_total)
	var dmg_hp_masuk: int = int(info_serap["hp_damage"])
	var reflected: int = 0

	if peluang_bleed_lawan > 0.0 and randf() < peluang_bleed_lawan:
		stack_bleed_pemain += 1

	if pasif_thorns and dmg_total > 0:
		reflected = maxi(1, int(round(float(dmg_total) * thorns_ratio)))
		hp_lawan = maxi(0, hp_lawan - reflected)
		proc_pasif.append("thorns")

	var enemy_revived_by: String = ""
	if hp_lawan <= 0:
		enemy_revived_by = _cek_revive_pasif_lawan()
		if enemy_revived_by != "":
			proc_pasif_lawan.append(enemy_revived_by)

	var revived_by: String = ""
	if hp_pemain <= 0:
		revived_by = _cek_revive_pasif()
		if revived_by != "":
			proc_pasif.append(revived_by)

	_kurangi_durasi_akhir_ronde()

	var teks_final: String = teks_dasar
	if dmg_hp_masuk == 0 and int(info_serap["shield_absorbed"]) > 0:
		teks_final = "SHIELD BLOCKED! -%d SHD"
		dmg_total = int(info_serap["shield_absorbed"])

	return {
		"hasil": hasil_tipe,
		"teks_key": teks_final,
		"damage": dmg_total,
		"kena_pemain": true,
		"guncang": guncang,
		"warna": "darah",
		"passive_procs": proc_pasif,
		"enemy_passive_procs": proc_pasif_lawan,
		"revived_by": revived_by,
		"enemy_revived_by": enemy_revived_by,
		"reflected_dmg": reflected,
		"enemy_reflected_dmg": 0,
		"shield_absorbed": int(info_serap["shield_absorbed"]),
	}


func _terapkan_damage_ke_pemain(dmg: int) -> Dictionary:
	var diserap: int = mini(shield_pemain, dmg)
	shield_pemain -= diserap
	var sisa: int = dmg - diserap
	hp_pemain = maxi(0, hp_pemain - sisa)
	return {"shield_absorbed": diserap, "hp_damage": sisa}


func _cek_revive_pasif() -> String:
	if pasif_grandma_siap:
		pasif_grandma_siap = false
		hp_pemain = maxi(1, int(round(float(max_hp) * grandma_revive_ratio)))
		return "grandma_recipe"
	if pasif_time_machine_siap:
		pasif_time_machine_siap = false
		hp_pemain = maxi(1, hp_awal_ronde_pemain)
		return "time_machine"
	if pasif_electric_chair_siap:
		pasif_electric_chair_siap = false
		electric_chair_aktif = true
		max_hp = maxi(MIN_MAX_HP, int(round(float(max_hp) * (1.0 + electric_chair_stat_mult))))
		hp_pemain = 1
		return "electric_chair"
	return ""


func _cek_revive_pasif_lawan() -> String:
	if pasif_grandma_lawan_siap:
		pasif_grandma_lawan_siap = false
		hp_lawan = maxi(1, int(round(float(max_hp_lawan) * grandma_revive_ratio_lawan)))
		return "grandma_recipe"
	if pasif_time_machine_lawan_siap:
		pasif_time_machine_lawan_siap = false
		hp_lawan = maxi(1, hp_awal_ronde_lawan)
		return "time_machine"
	if pasif_electric_chair_lawan_siap:
		pasif_electric_chair_lawan_siap = false
		electric_chair_lawan_aktif = true
		max_hp_lawan = maxi(MIN_MAX_HP, int(round(float(max_hp_lawan) * (1.0 + electric_chair_stat_mult_lawan))))
		hp_lawan = 1
		return "electric_chair"
	return ""


func _kurangi_durasi_akhir_ronde() -> void:
	if ronde_kurang_dmg_lawan > 0:
		ronde_kurang_dmg_lawan -= 1
		if ronde_kurang_dmg_lawan == 0:
			faktor_dmg_lawan = 1.0
	if ronde_kurang_dmg_pemain > 0:
		ronde_kurang_dmg_pemain -= 1
		if ronde_kurang_dmg_pemain == 0:
			faktor_dmg_pemain = 1.0
	if ronde_fake_hand_pemain > 0:
		ronde_fake_hand_pemain -= 1
		if ronde_fake_hand_pemain == 0:
			faktor_dmg_fake_hand_pemain = 0.25
	if ronde_fake_hand_lawan > 0:
		ronde_fake_hand_lawan -= 1
		if ronde_fake_hand_lawan == 0:
			faktor_dmg_fake_hand_lawan = 0.25
	if ronde_lawan_item_nonaktif > 0:
		ronde_lawan_item_nonaktif -= 1
	if ads_trophy_cooldown > 0:
		ads_trophy_cooldown -= 1
	if sigma_mask_cooldown > 0:
		sigma_mask_cooldown -= 1


## Mencatat pilihan & hasil pemain ronde ini untuk prediksi AI ronde berikutnya.
func _catat_riwayat_pemain(hasil_dict: Dictionary) -> void:
	if pilihan_pemain < 0:
		return
	riwayat_pilihan_pemain.append(pilihan_pemain)
	match str(hasil_dict.get("hasil", "seri")):
		"menang": riwayat_hasil_pemain.append("menang")
		"seri": riwayat_hasil_pemain.append("seri")
		_: riwayat_hasil_pemain.append("kalah")


## Memilih langkah lawan: meniru kebiasaan pemain (win-stay / lose-shift), dengan sedikit peluang asal pilih.
func _pilih_lawan_pintar() -> int:
	var peluang_meleset: float = peluang_ai_meleset + (0.20 if pasif_sigma_mask else 0.0)
	if riwayat_pilihan_pemain.is_empty() or randf() < peluang_meleset:
		return randi() % JUMLAH_PILIHAN
	var prediksi: int = _prediksi_pilihan_pemain()
	var pengalah: Array = _siapa_mengalahkan(prediksi)
	if pengalah.is_empty():
		return randi() % JUMLAH_PILIHAN
	return pengalah[randi() % pengalah.size()]


func _prediksi_pilihan_pemain() -> int:
	var terakhir: int = riwayat_pilihan_pemain[-1]
	var hasil_terakhir: String = riwayat_hasil_pemain[-1]
	match hasil_terakhir:
		"menang":
			return terakhir
		"kalah":
			var pengalah: Array = _siapa_mengalahkan(terakhir)
			if pengalah.size() > 0:
				return pengalah[randi() % pengalah.size()]
	return _pilihan_tersering_pemain()


func _pilihan_tersering_pemain() -> int:
	var hitungan: Dictionary = {}
	for p: int in riwayat_pilihan_pemain:
		hitungan[p] = hitungan.get(p, 0) + 1
	var terbanyak: int = riwayat_pilihan_pemain[0]
	var jumlah_terbanyak: int = -1
	for p in hitungan:
		if hitungan[p] > jumlah_terbanyak:
			jumlah_terbanyak = hitungan[p]
			terbanyak = p
	return terbanyak


func _siapa_mengalahkan(target: int) -> Array:
	var hasil: Array = []
	for pelaku in MATRIKS_MENANG:
		if target in MATRIKS_MENANG[pelaku]:
			hasil.append(pelaku)
	return hasil


static func apakah_pemain_menang(p: int, e: int) -> bool:
	var target: Array = MATRIKS_MENANG.get(p, [])
	return e in target


static func pilihan_ke_nama(pilihan: int) -> String:
	match pilihan:
		Pilihan.BATU:
			return "ROCK"
		Pilihan.KERTAS:
			return "PAPER"
		Pilihan.GUNTING:
			return "SCISSORS"
		Pilihan.SENJATA:
			return "GUN"
		Pilihan.BUAS:
			return "BEAST"
	return "???"
