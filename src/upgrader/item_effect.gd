class_name ItemEffect
extends Resource
## Definisi efek item terstruktur (Active & Passive) yang menempel langsung pada ItemData.

enum EffectType {
	NONE,
	# Active items (14)
	DAMAGE_BONUS_PERCENT,    # C01 Baseball Bat: +10% DMG sampai akhir duel
	ADD_TIMER_SECONDS,       # C02 Broken Hourglass: +3 detik timer ronde
	REDUCE_ENEMY_DAMAGE,     # C03 Dad's Old Wristwatch: lawan hanya beri 75% DMG selama 3 ronde
	BLEED_ON_HIT_CHANCE,     # C04 Rusty Knife: serangan berhasil punya 33% peluang Bleed
	DOUBLE_PICK_BEST,        # C07 Quantum Fried Rice: pilih 2 tangan, sistem ambil hasil terbaik
	CRIT_CHANCE_ROUND,       # C08 Sphere Energy: 50% peluang Critical (2x DMG) ronde ini
	HEAL_WITH_POISON_RISK,   # C09 Suspicious Warm Bread: heal besar, 30% sakit perut (-1 HP/ronde x3)
	HEAL_OR_SHIELD,          # R01 Es Teh Manis: heal 50% max HP; jika HP > 50%, jadi shield 25% efisiensi
	CRIT_CHANCE_BATTLE,      # R02 Expire Love Letter: peluang Critical (2x DMG) naik sampai akhir duel
	SPAWN_RANDOM_ITEMS,      # R07 Suspicious Lunchbox: dapat 2 item acak; 15% digigit mimic
	FORBIDDEN_INDOMIE,       # R08 The Forbidden Indomie: full heal + +50% DMG, max HP run berkurang permanen
	TRIPLE_PICK_COOLDOWN,    # E01 Isekai Harem Manga: pilih 3 tangan, bisa dipakai ulang tiap 3 ronde
	CAFFEINATED,             # E04 Triple Shot Espresso: 3x DMG keluar, 2x DMG masuk sampai akhir duel
	UNSTABLE_DICE,           # L01 The Unstable Dice: lempar dadu 1-6 dengan 6 efek acak
	# Passive items (8)
	GREED_EGG,               # C05 Golden Goose Egg: -20% DMG, +30% peluang bonus loot peti
	FIRST_DEFEAT_DRAW,       # C06 Malik's Necklace: kekalahan pertama per duel jadi seri
	FAIL_STACK_DAMAGE,       # R03 Geometry Dash Cube: tiap gagal tambah DMG serangan menang berikutnya
	REVIVE_HALF_HP,          # R04 Grandma's Last Recipe: jika HP 0, bangkit sekali dengan 50% max HP
	THORNS_REFLECT,          # R05 Mirror of Thorns: pantulkan 100% DMG yang diterima ke lawan
	INSIDER_PEEK,            # R06 Ordal's Phone: tiap 3 ronde otomatis intip gerakan lawan
	WIN_STREAK_CROWN,        # E02 The Hollow Crown: tiap menang beruntun +1 DMG; kalah reset & terima 2x DMG
	TIME_MACHINE_REVIVE,     # E03 Time Machine: jika HP 0, bangkit sekali dengan HP awal ronde
	# Active items tambahan (ditaruh di akhir agar indeks enum .tres lama tidak bergeser)
	FAKE_HAND,               # C10 Fake Hand: kebal serangan masuk ronde ini, tapi hanya beri 25% DMG keluar
	SUSPICIOUS_POTION,       # C11 Suspicious Potion: 50/50 heal 50% max HP atau kena 50% max HP damage
	# Item baru dari dfcecc9 (25-32)
	CONSECUTIVE_HIT_BONUS,   # R09 Freshly Bloodstained Knife (Passive): serangan beruntun beri bonus DMG (+15%/stack)
	ELECTRIC_CHAIR_REVIVE,   # E05 Electric Chair Hat (Passive): sekali per duel, bangkit dengan 1 HP & +50% semua stat
	BURST_RESIST_VINYL,      # E06 TPAB Album Vinyl (Passive): hit kecil (<20) bangun resist terhadap burst (>=20), lalu reset
	FIRST_HIT_GUARANTEED,    # E07 Lightning in a Bottle (Passive): serangan pertama setiap duel selalu menang/kena
	DISABLE_ENEMY_ITEM,      # R10 Paradoxical Existence (Active): nonaktifkan penggunaan item lawan ronde ini
	INTERCEPT_ENEMY_ITEM,    # R11 ADS/APS Trophy System (Passive): otomatis menangkap/membatalkan item aktif lawan (cooldown)
	BLOCK_REVEAL_MASK,       # R12 Sigma Mask (Passive): memblokir item intip tangan lawan (cooldown) & ganggu prediksi AI
	TYPING_QTE_INSTAKILL,    # L02 Mechanical Keyboard (Active): minigame ketik / QTE 1 detik -> langsung kalahkan musuh non-bos
}

@export var effect_type: EffectType = EffectType.NONE
## Label singkat untuk slot HUD duel (contoh: "+10% DMG", "+3S TIME", "THORNS").
@export var short_label: String = ""
## Nilai utama efek (persentase desimal, jumlah heal, detik, bonus DMG, dll.).
@export var value: float = 0.0
## Nilai sekunder efek (efisiensi shield, pengali crit, pengurangan max HP, DMG mimic, dll.).
@export var secondary_value: float = 0.0
## Peluang terjadinya efek/risiko (0.0 - 1.0).
@export_range(0.0, 1.0, 0.01) var chance: float = 1.0
## Durasi ronde: 0 = instan / ronde ini saja, -1 = sampai duel selesai, >0 = N ronde.
@export var duration_rounds: int = 0
## Cooldown ronde: 0 = sekali pakai (habis), >0 = bisa dipakai ulang setelah N ronde.
@export var cooldown_rounds: int = 0


func adalah_reusable() -> bool:
	return cooldown_rounds > 0


func apakah_efek_aktif() -> bool:
	return effect_type != EffectType.NONE
