class_name CombatRules
extends RefCounted
## Aturan duel RPS dan state machine eksplisit untuk fighting.gd.

enum Pilihan { BATU, KERTAS, GUNTING }
enum Fase { INTRO, MEMILIH, MELEMPAR, HASIL, RESET, SELESAI }

var max_hp: int = 5
var hp_pemain: int = 5
var hp_lawan: int = 5
var nomor_ronde: int = 1
var pilihan_pemain: int = -1
var pilihan_lawan: int = -1
var damage_ganda_aktif: bool = false
var bleed_siap: bool = false
var stack_bleed_lawan: int = 0
var pemain_menang: bool = false
var fase: Fase = Fase.INTRO


func reset_pertandingan(hp_maks: int) -> void:
	max_hp = hp_maks
	hp_pemain = max_hp
	hp_lawan = max_hp
	nomor_ronde = 1
	pilihan_pemain = -1
	pilihan_lawan = -1
	damage_ganda_aktif = false
	bleed_siap = false
	stack_bleed_lawan = 0
	pemain_menang = false
	fase = Fase.INTRO


func mulai_ronde_baru() -> void:
	pilihan_pemain = -1
	pilihan_lawan = randi() % 3
	damage_ganda_aktif = false
	bleed_siap = false


func bisa_terima_input() -> bool:
	return fase == Fase.MEMILIH


## Memproses stack bleed di awal ronde. Mengembalikan true jika bleed terjadi.
func proses_bleed_awal_ronde() -> bool:
	if stack_bleed_lawan <= 0:
		return false
	stack_bleed_lawan -= 1
	hp_lawan = maxi(0, hp_lawan - 1)
	return true


## Menghitung hasil benturan ronde dan memperbarui HP/bleed.
## Mengembalikan Dictionary: {hasil, teks, kena_pemain, guncang, warna_jenis}.
func hitung_hasil_ronde() -> Dictionary:
	if pilihan_pemain == -1:
		hp_pemain = maxi(0, hp_pemain - 1)
		return {"hasil": "timeout", "teks": "TOO SLOW! -1 HP", "kena_pemain": true, "guncang": 10.0, "warna": "darah"}
	if pilihan_pemain == pilihan_lawan:
		return {"hasil": "seri", "teks": "DRAW!", "kena_pemain": false, "guncang": 4.0, "warna": "amber"}
	if apakah_pemain_menang(pilihan_pemain, pilihan_lawan):
		var dmg: int = 2 if damage_ganda_aktif else 1
		hp_lawan = maxi(0, hp_lawan - dmg)
		if bleed_siap:
			stack_bleed_lawan += 1
		if damage_ganda_aktif and bleed_siap:
			return {"hasil": "menang", "teks": "SMASH! -2 HP + BLEED", "kena_pemain": false, "guncang": 18.0, "warna": "amber"}
		if damage_ganda_aktif:
			return {"hasil": "menang", "teks": "SMASH! -2 HP", "kena_pemain": false, "guncang": 18.0, "warna": "amber"}
		if bleed_siap:
			return {"hasil": "menang", "teks": "SLASH! -1 HP + BLEED", "kena_pemain": false, "guncang": 13.0, "warna": "darah"}
		return {"hasil": "menang", "teks": "HIT! -1 HP", "kena_pemain": false, "guncang": 11.0, "warna": "heal"}

	hp_pemain = maxi(0, hp_pemain - 1)
	return {"hasil": "kalah", "teks": "CRUSHED! -1 HP", "kena_pemain": true, "guncang": 12.0, "warna": "darah"}


static func apakah_pemain_menang(p: int, e: int) -> bool:
	return (
		(p == Pilihan.BATU and e == Pilihan.GUNTING) or
		(p == Pilihan.GUNTING and e == Pilihan.KERTAS) or
		(p == Pilihan.KERTAS and e == Pilihan.BATU)
	)


static func pilihan_ke_nama(pilihan: int) -> String:
	match pilihan:
		Pilihan.BATU:
			return "ROCK"
		Pilihan.KERTAS:
			return "PAPER"
		Pilihan.GUNTING:
			return "SCISSORS"
	return "???"
