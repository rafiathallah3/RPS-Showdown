extends Control
## Controller scene duel RPS (src/combat/fighting.tscn).
## Aturan & state machine ada di CombatRules; katalog item di CombatItemCatalog.

@export var max_hp: int = CombatRules.DEFAULT_MAX_HP
@export var base_damage: int = CombatRules.BASE_DAMAGE
@export var first_round_time: int = 30
@export var round_time: int = 15
@export var urgent_threshold: float = 5.0
@export var result_display_time: float = 2.0
@export var hourglass_bonus_time: int = 3
@export var item_anim_fps: float = 8.0
@export_range(1.0, 10.0, 0.5) var item_banner_duration: float = 4.0
@export var cheat_sheet_texture: Texture2D = null
@export var default_opponent_id: String = ""

@export_group("Enemy AI Items")
@export var enemy_can_use_items: bool = true
@export_range(0.0, 1.0, 0.05) var enemy_item_chance_per_round: float = 0.35
@export_range(0, 12, 1) var enemy_max_items_per_match: int = 6
@export var enemy_active_slots_count: int = 4
@export_range(1, 3, 1) var enemy_passive_min: int = 1
@export_range(1, 3, 1) var enemy_passive_max: int = 3
@export var normal_enemy_pool: ItemPoolConfig = preload("res://data/config/enemy_pool_normal.tres")
@export var normal_enemy_pool_late: ItemPoolConfig = preload("res://data/config/enemy_pool_normal_late.tres")
@export var miniboss_enemy_pool: ItemPoolConfig = preload("res://data/config/enemy_pool_miniboss.tres")
@export var final_boss_enemy_pool: ItemPoolConfig = preload("res://data/config/enemy_pool_final_boss.tres")

const IKON_BATU: Texture2D = preload("res://assets/ui/combat/icon_rock.png")
const IKON_KERTAS: Texture2D = preload("res://assets/ui/combat/icon_paper.png")
const IKON_GUNTING: Texture2D = preload("res://assets/ui/combat/icon_scissors.png")
const IKON_TIDAK_DIKETAHUI: Texture2D = preload("res://assets/ui/combat/icon_unknown.png")
const IKON_SENJATA: Texture2D = preload("res://assets/ui/combat/icon_gun.png")
const IKON_BUAS: Texture2D = preload("res://assets/ui/combat/icon_beast.png")

## Fight UI v4: potongan pixel art (x3) untuk skin layar duel.
const UI_V4 := "res://assets/ui/combat/v4/"
const TINTA_BANNER_MENANG := Color(0.20, 0.14, 0.12, 1.0)
const TINTA_BANNER_KENA := Color(0.50, 0.08, 0.09, 1.0)
const TINTA_BANNER_SERI := Color(0.27, 0.24, 0.22, 1.0)

const DEUS_ROCK_P2_PATH: String = "res://assets/sprites/Deus_Rock_Phase2-Sheet.png"
const DEUS_PAPER_P2_PATH: String = "res://assets/sprites/Deus_Paper_Phase2-Sheet.png"
const DEUS_SCISSORS_P2_PATH: String = "res://assets/sprites/Deus_Scissors_Phase2sheet.png"
const DEUS_BEAST_P2_PATH: String = "res://assets/sprites/Deus_Beast_Phase2-Sheet.png"
const DEUS_GUN_PATH: String = "res://assets/sprites/Deus_Gun.png"
const DEUS_PORTRAIT_P1_PATH: String = "res://assets/sprites/characters/portraits/Deus_Portrait_Dialogue_idle_sheet.png"
const DEUS_PORTRAIT_P2_PATH: String = "res://assets/sprites/characters/portraits/Deus_Portrait_Fight_Phase2_Idle_Sheet.png"
const PORTRAIT_GRID_2X2_FRAMES: Array[Rect2] = [
	Rect2(0.0, 0.0, 64.0, 64.0),
	Rect2(64.0, 0.0, 64.0, 64.0),
	Rect2(0.0, 64.0, 64.0, 64.0),
	Rect2(64.0, 64.0, 64.0, 64.0),
]
const DEUS_PORTRAIT_P2_FRAMES: Array[Rect2] = [
	Rect2(0.0, 0.0, 64.0, 64.0),
	Rect2(64.0, 0.0, 64.0, 64.0),
	Rect2(0.0, 64.0, 64.0, 64.0),
]
const DEUS_PORTRAIT_P2_FPS: float = 7.0
const LENGAN_FRAME_W: float = 256.0
const LENGAN_ANIM_FPS: float = 7.0

const SET_LENGAN: Dictionary = {
	"iman": {
		CombatRules.Pilihan.BATU: "res://assets/sprites/Iman_Rock.png",
		CombatRules.Pilihan.KERTAS: "res://assets/sprites/Iman_Paper.png",
		CombatRules.Pilihan.GUNTING: "res://assets/sprites/Iman_Scissor.png",
		CombatRules.Pilihan.SENJATA: "res://assets/sprites/Iman_Shoot.png",
		CombatRules.Pilihan.BUAS: "res://assets/sprites/Iman_Beast.png",
	},
	"valentine": {
		CombatRules.Pilihan.BATU: "res://assets/sprites/Valentine_Rock.png",
		CombatRules.Pilihan.KERTAS: "res://assets/sprites/Valentine_Paper.png",
		CombatRules.Pilihan.GUNTING: "res://assets/sprites/Valentine_Scissor.png",
		CombatRules.Pilihan.SENJATA: "res://assets/sprites/Valentine_Shoot.png",
		CombatRules.Pilihan.BUAS: "res://assets/sprites/Valentine_Beast.png",
	},
	"cataclysm": {
		CombatRules.Pilihan.BATU: "res://assets/sprites/Cataclysm_Rock.png",
		CombatRules.Pilihan.KERTAS: "res://assets/sprites/Cataclysm_Paper.png",
		CombatRules.Pilihan.GUNTING: "res://assets/sprites/Cataclysm_Scissors.png",
		CombatRules.Pilihan.SENJATA: "res://assets/sprites/Cataclysm_Shoot.png",
		CombatRules.Pilihan.BUAS: "res://assets/sprites/Cataclysm_Beast.png",
	},
	"deus": {
		CombatRules.Pilihan.BATU: "res://assets/sprites/Deus_Rock.png",
		CombatRules.Pilihan.KERTAS: "res://assets/sprites/Deus_Hands.png",
		CombatRules.Pilihan.GUNTING: "res://assets/sprites/Deus_Scissors.png",
		CombatRules.Pilihan.SENJATA: DEUS_GUN_PATH,
		CombatRules.Pilihan.BUAS: "res://assets/sprites/Deus_Beast.png",
	},
}

const SET_LENGAN_DEUS_FASE2: Dictionary = {
	CombatRules.Pilihan.BATU: DEUS_ROCK_P2_PATH,
	CombatRules.Pilihan.KERTAS: DEUS_PAPER_P2_PATH,
	CombatRules.Pilihan.GUNTING: DEUS_SCISSORS_P2_PATH,
	CombatRules.Pilihan.SENJATA: DEUS_GUN_PATH,
	CombatRules.Pilihan.BUAS: DEUS_BEAST_P2_PATH,
}

const LAWAN_NORMAL_ACAK: Array[String] = ["cataclysm", "valentine", "iman"]

const ItemUseFx := preload("res://src/combat/item_use_fx.gd")
const FloatingCombatText := preload("res://src/combat/floating_combat_text.gd")
const SHADER_SLOT_DISSOLVE: Shader = preload("res://shaders/slot_dissolve.gdshader")
const PIXEL_FONT: FontFile = preload("res://assets/ui/main_menu/pixel_font_x3.fnt")

# Palet warna wasteland
const WARNA_BG_SLOT := Color(0.13, 0.11, 0.135, 1.0)
const WARNA_BG_SLOT_HOVER := Color(0.20, 0.16, 0.18, 1.0)
const WARNA_BG_SLOT_AKTIF := Color(0.29, 0.12, 0.13, 1.0)
const WARNA_BG_SLOT_TERPAKAI := Color(0.07, 0.065, 0.075, 0.85)
const WARNA_TEPI_KARAT := Color(0.38, 0.25, 0.21, 1.0)
const WARNA_TEPI_TULANG := Color(0.84, 0.77, 0.61, 1.0)
const WARNA_TEPI_DARAH := Color(0.78, 0.16, 0.18, 1.0)
const WARNA_TEPI_AMBER := Color(0.86, 0.60, 0.16, 1.0)
const WARNA_TEPI_TERPAKAI := Color(0.22, 0.19, 0.22, 1.0)
const WARNA_HP_PEMAIN_ISI := Color(0.76, 0.15, 0.17, 1.0)
const WARNA_HP_LAWAN_ISI := Color(0.82, 0.56, 0.14, 1.0)
const WARNA_HP_KOSONG := Color(0.14, 0.12, 0.14, 1.0)
const WARNA_TEKS_TULANG := Color(0.91, 0.85, 0.71, 1.0)
const WARNA_TEKS_REDUP := Color(0.55, 0.50, 0.46, 1.0)
const WARNA_TEKS_DARAH := Color(0.92, 0.22, 0.22, 1.0)
const WARNA_TEKS_AMBER := Color(0.95, 0.72, 0.24, 1.0)
const WARNA_TEKS_HEAL := Color(0.45, 0.84, 0.48, 1.0)
const WARNA_LENGAN_LAWAN := Color(0.48, 0.36, 0.40, 1.0)

@onready var latar_arena: ColorRect = $ArenaBackground
@onready var partikel_abu: CPUParticles2D = $AshParticles
@onready var layout_utama: Control = $MainLayout
@onready var panel_pemain: VBoxContainer = $MainLayout/TopBar/TopMargin/TopHBox/PlayerPanel
@onready var label_nama_pemain: Label = $MainLayout/TopBar/TopMargin/TopHBox/PlayerPanel/PlayerHeader/PlayerNameLabel
@onready var nilai_hp_pemain: Label = $MainLayout/TopBar/TopMargin/TopHBox/PlayerPanel/PlayerHeader/PlayerHPValue
@onready var bar_hp_pemain: ProgressBar = $MainLayout/TopBar/TopMargin/TopHBox/PlayerPanel/PlayerHPWrap/PlayerHPBar
@onready var bar_hp_jejak_pemain: ProgressBar = $MainLayout/TopBar/TopMargin/TopHBox/PlayerPanel/PlayerHPWrap/PlayerHPTrail
@onready var baris_status_pemain: HBoxContainer = $MainLayout/TopBar/TopMargin/TopHBox/PlayerPanel/PlayerStatusRow
@onready var label_nama_lawan: Label = $MainLayout/TopBar/TopMargin/TopHBox/EnemyPanel/EnemyHeader/EnemyNameLabel
@onready var nilai_hp_lawan: Label = $MainLayout/TopBar/TopMargin/TopHBox/EnemyPanel/EnemyHeader/EnemyHPValue
@onready var ikon_perisai_lawan: TextureRect = $MainLayout/TopBar/TopMargin/TopHBox/EnemyPanel/EnemyHeader/EnemyShieldIcon
@onready var bar_hp_lawan: ProgressBar = $MainLayout/TopBar/TopMargin/TopHBox/EnemyPanel/EnemyHPWrap/EnemyHPBar
@onready var bar_hp_jejak_lawan: ProgressBar = $MainLayout/TopBar/TopMargin/TopHBox/EnemyPanel/EnemyHPWrap/EnemyHPTrail
@onready var baris_status_lawan: HBoxContainer = $MainLayout/TopBar/TopMargin/TopHBox/EnemyPanel/EnemyStatusRow

@onready var panel_hitung_mundur: PanelContainer = $MainLayout/TopBar/TopMargin/TopHBox/CountdownPanel
@onready var label_ronde: Label = $MainLayout/TopBar/TopMargin/TopHBox/CountdownPanel/CountdownMargin/CountdownVBox/RoundLabel
@onready var label_hitung_mundur: Label = $MainLayout/TopBar/TopMargin/TopHBox/CountdownPanel/CountdownMargin/CountdownVBox/CountdownLabel

@onready var panggung_arena: Control = $MainLayout/ArenaStage
@onready var lengan_pemain: TextureRect = $MainLayout/ArenaStage/PlayerArm
@onready var outline_pemain: TextureRect = $MainLayout/ArenaStage/PlayerArm/PlayerOutline
@onready var lengan_lawan: TextureRect = $MainLayout/ArenaStage/EnemyArm
@onready var outline_lawan: TextureRect = $MainLayout/ArenaStage/EnemyArm/EnemyOutline
@onready var baris_portrait_pemain: HBoxContainer = $MainLayout/ArenaStage/PlayerPortraitRow
@onready var portrait_pemain: TextureRect = $MainLayout/ArenaStage/PlayerPortraitRow/PlayerPortraitFrame/PlayerPortrait
@onready var gelembung_pemain: PanelContainer = $MainLayout/ArenaStage/PlayerPortraitRow/PlayerSpeechBubble
@onready var ikon_gelembung_pemain: TextureRect = $MainLayout/ArenaStage/PlayerPortraitRow/PlayerSpeechBubble/BubbleMargin/BubbleHBox/Icon
@onready var label_gelembung_pemain: Label = $MainLayout/ArenaStage/PlayerPortraitRow/PlayerSpeechBubble/BubbleMargin/BubbleHBox/MoveLabel
@onready var baris_portrait_lawan: HBoxContainer = $MainLayout/ArenaStage/EnemyPortraitRow
@onready var portrait_lawan: TextureRect = $MainLayout/ArenaStage/EnemyPortraitRow/EnemyPortraitFrame/EnemyPortrait
@onready var gelembung_lawan: PanelContainer = $MainLayout/ArenaStage/EnemyPortraitRow/EnemySpeechBubble
@onready var ikon_gelembung_lawan: TextureRect = $MainLayout/ArenaStage/EnemyPortraitRow/EnemySpeechBubble/BubbleMargin/BubbleHBox/Icon
@onready var label_gelembung_lawan: Label = $MainLayout/ArenaStage/EnemyPortraitRow/EnemySpeechBubble/BubbleMargin/BubbleHBox/MoveLabel
@onready var banner_hasil: Label = $MainLayout/ArenaStage/CenterClash/ResultBanner
@onready var label_status_item: Label = $MainLayout/ArenaStage/CenterClash/ItemStatusLabel
@onready var badge_intip: Label = $MainLayout/ArenaStage/CenterClash/PeekBadge
@onready var tombol_kunci: Button = $MainLayout/ArenaStage/LockInButton

@onready var tombol_batu: Button = $MainLayout/BottomDock/DockMargin/DockHBox/MovesSection/MovesRow/RockButton
@onready var tombol_kertas: Button = $MainLayout/BottomDock/DockMargin/DockHBox/MovesSection/MovesRow/PaperButton
@onready var tombol_gunting: Button = $MainLayout/BottomDock/DockMargin/DockHBox/MovesSection/MovesRow/ScissorsButton
@onready var tombol_senjata: Button = $MainLayout/BottomDock/DockMargin/DockHBox/MovesSection/MovesRow/GunButton
@onready var tombol_buas: Button = $MainLayout/BottomDock/DockMargin/DockHBox/MovesSection/MovesRow/BeastButton
@onready var label_header_gerak: Label = $MainLayout/BottomDock/DockMargin/DockHBox/MovesSection/MovesHeader
@onready var label_header_gear: Label = $MainLayout/BottomDock/DockMargin/DockHBox/InventorySection/InventoryHeader
@onready var seksi_inventory: VBoxContainer = $MainLayout/BottomDock/DockMargin/DockHBox/InventorySection
@onready var baris_inventory: HBoxContainer = $MainLayout/BottomDock/DockMargin/DockHBox/InventorySection/InventoryScroll/InventoryRow

@onready var overlay_selesai: ColorRect = $MatchOverOverlay
@onready var judul_selesai: Label = $MatchOverOverlay/CenterBox/MatchOverPanel/ModalMargin/ModalVBox/MatchOverTitle
@onready var subjudul_selesai: Label = $MatchOverOverlay/CenterBox/MatchOverPanel/ModalMargin/ModalVBox/BodyMargin/BodyVBox/MatchOverSub
@onready var tombol_aksi_utama: Button = $MatchOverOverlay/CenterBox/MatchOverPanel/ModalMargin/ModalVBox/BodyMargin/BodyVBox/PrimaryActionButton
@onready var tombol_aksi_sekunder: Button = $MatchOverOverlay/CenterBox/MatchOverPanel/ModalMargin/ModalVBox/BodyMargin/BodyVBox/SecondaryActionButton

@onready var timer_ronde: Timer = $RoundTimer
@onready var timer_reset: Timer = $ResetTimer

var aturan := CombatRules.new()
var slot_item: Array[Dictionary] = []
var slot_pasif: Array[Dictionary] = []
var item_beranimasi: Array[Dictionary] = []
var _tooltip_item: ItemHoverTooltip = null
@onready var _baris_pasif: HBoxContainer = $MainLayout/BottomDock/DockMargin/DockHBox/InventorySection/PassiveStrip
var _banner_item_pemain: ItemUseBanner = null
var _banner_item_lawan: ItemUseBanner = null
@onready var _tombol_cheatsheet: Button = $MainLayout/TopBar/TopMargin/TopHBox/PlayerPanel/CheatSheetButtonRow/CheatSheetButton
var _overlay_cheatsheet: ColorRect = null
var _panel_cheatsheet: PanelContainer = null
var _tombol_tutup_cheatsheet: Button = null
var _gambar_cheatsheet: TextureRect = null
var _label_kosong_cheatsheet: Label = null
var _pause_sebelum_cheatsheet: bool = false
var _fokus_sebelum_cheatsheet: Control = null

# State item roguelite AI lawan (4 slot aktif + 1-3 pasif + cooldown per item)
var _stok_item_lawan: Array[Dictionary] = []
var _pasif_lawan: Array[ItemData] = []
var _slot_pasif_lawan: Array[Dictionary] = []
@onready var _panel_item_lawan: HBoxContainer = $MainLayout/TopBar/TopMargin/TopHBox/EnemyPanel/EnemyGearRow
@onready var _baris_aktif_lawan: HBoxContainer = $MainLayout/TopBar/TopMargin/TopHBox/EnemyPanel/EnemyGearRow/EnemyActiveRow
@onready var _pemisah_item_lawan: ColorRect = $MainLayout/TopBar/TopMargin/TopHBox/EnemyPanel/EnemyGearRow/GearDivider
@onready var _baris_pasif_lawan: HBoxContainer = $MainLayout/TopBar/TopMargin/TopHBox/EnemyPanel/EnemyGearRow/EnemyPassiveRow
var _jumlah_item_dipakai_lawan: int = 0
var _ronde_terakhir_item_lawan: int = -99

# Mechanical Keyboard QTE minigame state
var _qte_aktif: bool = false
var _qte_overlay: Control = null
var _qte_label_prompt: RichTextLabel = null
var _qte_bar_waktu: ProgressBar = null
var _qte_label_hint: Label = null
var _qte_sisa_waktu: float = 0.0
var _qte_durasi_maks: float = 1.0
var _qte_mode_controller: bool = false
var _qte_urutan: Array[String] = []
var _qte_indeks: int = 0
const _QTE_KATA_KEYBOARD: Array[String] = ["FAST", "TYPE", "PLAY", "BOOM", "SNAP", "HACK", "RUSH", "KICK", "WIN", "ZAP"]
const _QTE_ARAH_CONTROLLER: Array[String] = ["UP", "DOWN", "LEFT", "RIGHT"]

var _waktu_berjalan: float = 0.0
var _intensitas_guncang: float = 0.0
var _peluruhan_guncang: float = 28.0
var _kilat_damage: float = 0.0
var _offset_lengan_pemain: Vector2 = Vector2.ZERO
var _offset_lengan_lawan: Vector2 = Vector2.ZERO
var _rotasi_lengan_pemain: float = 0.0
var _rotasi_lengan_lawan: float = 0.0
var _fase_ayun: float = 0.0
var _kecepatan_ayun: float = 4.5
var _amplitudo_ayun: float = 0.0
var _tween_lengan: Tween = null
var _tween_hit: Tween = null
var _tween_hp_pemain: Tween = null
var _tween_hp_lawan: Tween = null
var _tween_jejak_pemain: Tween = null
var _tween_jejak_lawan: Tween = null
var _tween_kunci_pulse: Tween = null
var _generasi_match: int = 0
var _detik_terakhir: int = -1
var _durasi_ronde_sekarang: float = 30.0
var _posisi_dasar_lengan_pemain: Vector2 = Vector2.ZERO
var _posisi_dasar_lengan_lawan: Vector2 = Vector2.ZERO
var _lengan_siap: bool = false

var _tombol_pilihan: Array[Button] = []
var _set_lengan_pemain: Dictionary = SET_LENGAN["iman"]
var _set_lengan_lawan: Dictionary = SET_LENGAN["cataclysm"]
var _sheet_lengan_pemain: Texture2D = null
var _atlas_lengan_pemain: AtlasTexture = AtlasTexture.new()
var _frame_lengan_pemain: int = 0
var _waktu_lengan_pemain: float = 0.0
var _sheet_lengan_lawan: Texture2D = null
var _atlas_lengan_lawan: AtlasTexture = AtlasTexture.new()
var _frame_lengan_lawan: int = 0
var _waktu_lengan_lawan: float = 0.0
var _deus_fase2_aktif: bool = false
var _lawan_normal_acak: String = ""
var _sedang_transisi_fase2: bool = false
var _tween_warna_hp_pemain: Tween = null
var _tween_warna_hp_lawan: Tween = null

var _sheet_portrait_pemain: Texture2D = null
var _atlas_portrait_pemain := AtlasTexture.new()
var _frames_portrait_pemain: Array[Rect2] = []
var _fps_portrait_pemain: float = 0.0
var _frame_portrait_pemain: int = 0
var _waktu_portrait_pemain: float = 0.0

var _sheet_portrait_lawan: Texture2D = null
var _atlas_portrait_lawan := AtlasTexture.new()
var _frame_portrait_lawan: int = 0
var _waktu_portrait_lawan: float = 0.0
var _frames_portrait_lawan: Array[Rect2] = []
var _fps_portrait_lawan: float = 0.0
var _durabilitas_sudah_dikonsumsi: bool = false

var _sb_hp_pemain_isi: StyleBoxTexture
var _sb_hp_lawan_isi: StyleBoxTexture
var _sb_hp_jejak: StyleBoxTexture
var _sb_hp_kosong: StyleBoxTexture
var _sb_pilihan_normal: StyleBoxTexture
var _sb_pilihan_dipilih: StyleBoxTexture
var _sb_gelembung_normal: StyleBoxTexture
var _sb_gelembung_aktif: StyleBoxTexture
var _sb_gelembung_intip: StyleBoxTexture
var _sb_ronde_normal: StyleBox
var _sb_ronde_genting: StyleBoxTexture
var _sb_potret_normal: StyleBox
var _sb_potret_kena: StyleBoxTexture
var _sb_banner: Dictionary = {}
var _sb_empty: StyleBoxEmpty = StyleBoxEmpty.new()
var _cache_tex_v4: Dictionary = {}
var _cache_lengan: Dictionary = {}
var _cache_sb_pill: Dictionary = {}
var _sig_status_pemain: String = ""
var _sig_status_lawan: String = ""
var _tex_timer_isi: Texture2D
var _tex_timer_genting: Texture2D
var _tutup_angka: Array[TextureRect] = []
@onready var bar_waktu: TextureProgressBar = $MainLayout/TopBar/TopMargin/TopHBox/CountdownPanel/CountdownMargin/CountdownVBox/TimerBar
@onready var ikon_perisai_pemain: TextureRect = $MainLayout/TopBar/TopMargin/TopHBox/PlayerPanel/PlayerHeader/ShieldIcon
@onready var bingkai_potret_pemain: PanelContainer = $MainLayout/ArenaStage/PlayerPortraitRow/PlayerPortraitFrame
@onready var bingkai_potret_lawan: PanelContainer = $MainLayout/ArenaStage/EnemyPortraitRow/EnemyPortraitFrame
@onready var panel_selesai: PanelContainer = $MatchOverOverlay/CenterBox/MatchOverPanel


func _ready() -> void:
	var tex_hp_abu: Texture2D = _buat_tekstur_hp_grayscale()
	_sb_hp_pemain_isi = _gaya_v4("hp_isi", 6, 0, 6, 0)
	_sb_hp_lawan_isi = _gaya_v4("hp_isi", 6, 0, 6, 0)
	if tex_hp_abu != null:
		_sb_hp_pemain_isi.texture = tex_hp_abu
		_sb_hp_lawan_isi.texture = tex_hp_abu
	_sb_hp_jejak = _gaya_v4("hp_jejak", 6, 0, 6, 0)
	_sb_hp_kosong = _gaya_v4("hp_bingkai", 6, 6, 6, 6)
	_sb_pilihan_normal = _gaya_v4("tombol_tangan_biasa", 15, 15, 15, 33, Vector4(9, 12, 9, 6))
	_sb_pilihan_dipilih = _gaya_v4("tombol_tangan_pilih", 15, 15, 15, 33, Vector4(9, 12, 9, 6))
	_sb_gelembung_normal = _gaya_v4("gelembung_9", 9, 9, 9, 9, Vector4(6, 3, 6, 3), Color(0.85, 0.85, 0.85, 1.0))
	_sb_gelembung_aktif = _gaya_v4("gelembung_9", 9, 9, 9, 9, Vector4(6, 3, 6, 3))
	_sb_gelembung_intip = _gaya_v4("gelembung_9", 9, 9, 9, 9, Vector4(6, 3, 6, 3), Color(1.25, 1.05, 0.7, 1.0))
	_sb_ronde_normal = panel_hitung_mundur.get_theme_stylebox("panel")
	_sb_ronde_genting = _gaya_v4("kotak_ronde_genting", 9, 9, 9, 9, Vector4.ZERO)
	_sb_potret_normal = bingkai_potret_pemain.get_theme_stylebox("panel")
	_sb_potret_kena = _gaya_v4("bingkai_potret_kena", 6, 6, 6, 6, Vector4(3, 3, 3, 3))
	for k: String in ["kertas", "kena", "seri"]:
		_sb_banner[k] = _gaya_v4("banner_%s_9" % k, 18, 9, 18, 9, Vector4(30, 9, 30, 6))
	_tex_timer_isi = load(UI_V4 + "timer_isi.png")
	_tex_timer_genting = load(UI_V4 + "timer_isi_genting.png")
	banner_hasil.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	banner_hasil.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	banner_hasil.add_theme_font_size_override("font_size", 22)

	_tombol_pilihan = [tombol_batu, tombol_kertas, tombol_gunting, tombol_senjata, tombol_buas]
	tombol_batu.icon = IKON_BATU
	tombol_kertas.icon = IKON_KERTAS
	tombol_gunting.icon = IKON_GUNTING
	tombol_senjata.icon = IKON_SENJATA
	tombol_buas.icon = IKON_BUAS
	tombol_batu.pressed.connect(_saat_pilihan_ditekan.bind(CombatRules.Pilihan.BATU))
	tombol_kertas.pressed.connect(_saat_pilihan_ditekan.bind(CombatRules.Pilihan.KERTAS))
	tombol_gunting.pressed.connect(_saat_pilihan_ditekan.bind(CombatRules.Pilihan.GUNTING))
	tombol_senjata.pressed.connect(_saat_pilihan_ditekan.bind(CombatRules.Pilihan.SENJATA))
	tombol_buas.pressed.connect(_saat_pilihan_ditekan.bind(CombatRules.Pilihan.BUAS))

	tombol_aksi_utama.pressed.connect(_saat_aksi_utama_ditekan)
	tombol_aksi_sekunder.pressed.connect(_saat_aksi_sekunder_ditekan)
	tombol_kunci.pressed.connect(_saat_kunci_ditekan)

	timer_ronde.one_shot = true
	timer_ronde.timeout.connect(_saat_timer_ronde_habis)
	timer_reset.one_shot = true
	timer_reset.timeout.connect(_saat_timer_reset_habis)

	_bangun_bar_hp()
	_atur_gaya_tombol_pilihan()
	_bangun_ui_tambahan()
	_perbarui_teks_statis_ui()

	if Bahasa.has_signal("bahasa_berganti") and not Bahasa.bahasa_berganti.is_connected(_saat_bahasa_berganti):
		Bahasa.bahasa_berganti.connect(_saat_bahasa_berganti)

	get_viewport().size_changed.connect(_simpan_posisi_lengan)
	_simpan_posisi_lengan.call_deferred()

	mulai_pertandingan()


func _exit_tree() -> void:
	if _overlay_cheatsheet != null and _overlay_cheatsheet.visible:
		get_tree().paused = _pause_sebelum_cheatsheet
	_reset_tween_lengan()
	_reset_tween_hp()
	_henti_pulse_kunci()
	if _tween_hit != null and _tween_hit.is_running():
		_tween_hit.kill()
	_tween_hit = null
	if Bahasa.has_signal("bahasa_berganti") and Bahasa.bahasa_berganti.is_connected(_saat_bahasa_berganti):
		Bahasa.bahasa_berganti.disconnect(_saat_bahasa_berganti)
	var vp := get_viewport()
	if vp != null and vp.size_changed.is_connected(_simpan_posisi_lengan):
		vp.size_changed.disconnect(_simpan_posisi_lengan)


func _simpan_posisi_lengan() -> void:
	if not is_instance_valid(lengan_pemain) or not is_instance_valid(lengan_lawan):
		return
	var ukuran_panggung: Vector2 = panggung_arena.size
	if ukuran_panggung.x <= 10.0 or ukuran_panggung.y <= 10.0:
		return
	var tinggi_lengan: float = clampf(ukuran_panggung.y * 0.54, 125.0, 200.0)
	var lebar_lengan: float = tinggi_lengan * 2.0
	lengan_pemain.size = Vector2(lebar_lengan, tinggi_lengan)
	lengan_lawan.size = Vector2(lebar_lengan, tinggi_lengan)
	lengan_pemain.pivot_offset = Vector2(0.0, tinggi_lengan * 0.55)
	lengan_lawan.pivot_offset = Vector2(lebar_lengan, tinggi_lengan * 0.55)
	var tengah_y: float = clampf(ukuran_panggung.y - tinggi_lengan - 12.0, 124.0, ukuran_panggung.y - tinggi_lengan)
	_posisi_dasar_lengan_pemain = Vector2(-lebar_lengan * 0.12, tengah_y)
	_posisi_dasar_lengan_lawan = Vector2(ukuran_panggung.x - lebar_lengan * 0.88, tengah_y)
	lengan_pemain.position = _posisi_dasar_lengan_pemain + _offset_lengan_pemain
	lengan_lawan.position = _posisi_dasar_lengan_lawan + _offset_lengan_lawan
	lengan_pemain.rotation_degrees = _rotasi_lengan_pemain
	lengan_lawan.rotation_degrees = _rotasi_lengan_lawan

	var y_portrait: float = maxf(10.0, tengah_y - 116.0)
	baris_portrait_pemain.position = Vector2(24.0, roundf(y_portrait))
	_posisikan_baris_portrait_lawan(roundf(y_portrait))

	if is_instance_valid(partikel_abu):
		var ukuran_vp: Vector2 = get_viewport_rect().size
		partikel_abu.position = Vector2(roundf(ukuran_vp.x * 0.5), roundf(ukuran_vp.y * 0.42))
		partikel_abu.emission_rect_extents = Vector2(maxf(ukuran_vp.x * 0.55, 420.0), maxf(ukuran_vp.y * 0.45, 220.0))

	_lengan_siap = true


func _posisikan_baris_portrait_lawan(y_override: float = -1.0) -> void:
	if not is_instance_valid(baris_portrait_lawan) or not is_instance_valid(panggung_arena):
		return
	baris_portrait_lawan.reset_size()
	var lebar_baris_lawan: float = maxf(baris_portrait_lawan.size.x, baris_portrait_lawan.get_combined_minimum_size().x)
	var pos_y: float = y_override if y_override >= 0.0 else baris_portrait_lawan.position.y
	baris_portrait_lawan.position = Vector2(roundf(panggung_arena.size.x - lebar_baris_lawan - 24.0), roundf(pos_y))


func _saat_bahasa_berganti(_kode: String) -> void:
	_perbarui_teks_statis_ui()
	_perbarui_ui_hp(true)
	_perbarui_status_pills()


func _perbarui_teks_statis_ui() -> void:
	if is_instance_valid(_tombol_cheatsheet):
		_tombol_cheatsheet.text = tr("MATCHUPS [M]")
	if is_instance_valid(tombol_kunci):
		tombol_kunci.text = tr("LOCK IN")
		tombol_kunci.tooltip_text = tr("Lock in your hand (Space / Enter)")
	if is_instance_valid(label_header_gerak):
		label_header_gerak.text = tr("CHOOSE YOUR HAND  (1 - 5)")
	if is_instance_valid(label_header_gear):
		label_header_gear.text = tr("SCAVENGED GEAR (1X PER MATCH)")


func _unhandled_input(event: InputEvent) -> void:
	if _qte_aktif:
		_proses_input_qte(event)
		get_viewport().set_input_as_handled()
		return
	if _overlay_cheatsheet != null and _overlay_cheatsheet.visible:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE, KEY_M]:
			_tutup_cheatsheet()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_M:
		if not overlay_selesai.visible:
			_toggle_cheatsheet()
			get_viewport().set_input_as_handled()
			return
	if not aturan.bisa_terima_input():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1, KEY_KP_1:
				_saat_pilihan_ditekan(CombatRules.Pilihan.BATU)
				get_viewport().set_input_as_handled()
			KEY_2, KEY_KP_2:
				_saat_pilihan_ditekan(CombatRules.Pilihan.KERTAS)
				get_viewport().set_input_as_handled()
			KEY_3, KEY_KP_3:
				_saat_pilihan_ditekan(CombatRules.Pilihan.GUNTING)
				get_viewport().set_input_as_handled()
			KEY_4, KEY_KP_4:
				_saat_pilihan_ditekan(CombatRules.Pilihan.SENJATA)
				get_viewport().set_input_as_handled()
			KEY_5, KEY_KP_5:
				_saat_pilihan_ditekan(CombatRules.Pilihan.BUAS)
				get_viewport().set_input_as_handled()
			KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
				if not aturan.pilihan_pemain_multi.is_empty():
					_saat_kunci_ditekan()
					get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_waktu_berjalan += delta

	if _qte_aktif:
		_qte_sisa_waktu -= delta
		if is_instance_valid(_qte_bar_waktu):
			_qte_bar_waktu.value = maxf(0.0, _qte_sisa_waktu)
		if _qte_sisa_waktu <= 0.0:
			_selesaikan_qte_keyboard(false)
		return

	if aturan.fase == CombatRules.Fase.MEMILIH and not timer_ronde.is_stopped():
		var sisa: float = timer_ronde.time_left
		var detik_tampil: int = int(ceil(sisa))
		if detik_tampil != _detik_terakhir:
			_detik_terakhir = detik_tampil
			if detik_tampil > 0 and detik_tampil <= int(urgent_threshold):
				Sfx.mainkan("duel_hitung_tik_akhir" if detik_tampil <= 1 else "duel_hitung_tik")
			label_hitung_mundur.text = str(detik_tampil)
			if sisa > urgent_threshold:
				label_hitung_mundur.add_theme_color_override("font_color", WARNA_TEKS_TULANG)
			_atur_waktu_genting(sisa <= urgent_threshold)
		bar_waktu.value = clampf(sisa / maxf(_durasi_ronde_sekarang, 0.1), 0.0, 1.0) * 100.0
		if sisa <= urgent_threshold:
			var denyut: float = 0.5 + 0.5 * sin(_waktu_berjalan * 22.0)
			label_hitung_mundur.self_modulate = WARNA_TEKS_DARAH.lerp(WARNA_TEKS_TULANG, denyut * 0.35)
		elif label_hitung_mundur.self_modulate != Color.WHITE:
			label_hitung_mundur.self_modulate = Color.WHITE

	_perbarui_animasi_item(delta)
	_perbarui_animasi_portrait(delta)
	_perbarui_animasi_lengan(delta)

	if _lengan_siap:
		var target_kecepatan: float = 2.4
		var target_amplitudo: float = 3.0
		if aturan.fase in [CombatRules.Fase.INTRO, CombatRules.Fase.MELEMPAR, CombatRules.Fase.RESET]:
			target_amplitudo = 0.0
		elif aturan.fase == CombatRules.Fase.MEMILIH and not timer_ronde.is_stopped():
			var total_waktu: float = maxf(_durasi_ronde_sekarang, 0.1)
			var progres: float = clampf(1.0 - (timer_ronde.time_left / total_waktu), 0.0, 1.0)
			var urgensi: float = pow(progres, 1.65)
			target_kecepatan = lerpf(4.5, 14.5, urgensi)
			target_amplitudo = lerpf(5.5, 10.5, urgensi)

		var campur: float = clampf(delta * 6.5, 0.0, 1.0)
		_kecepatan_ayun = lerpf(_kecepatan_ayun, target_kecepatan, campur)
		_amplitudo_ayun = lerpf(_amplitudo_ayun, target_amplitudo, clampf(delta * 8.0, 0.0, 1.0))
		_fase_ayun += delta * _kecepatan_ayun

		var ayun_y: float = sin(_fase_ayun) * _amplitudo_ayun
		var ayun_lawan_y: float = sin(_fase_ayun + 0.6) * _amplitudo_ayun
		lengan_pemain.position = _posisi_dasar_lengan_pemain + _offset_lengan_pemain + Vector2(0.0, ayun_y)
		lengan_lawan.position = _posisi_dasar_lengan_lawan + _offset_lengan_lawan + Vector2(0.0, ayun_lawan_y)
		lengan_pemain.rotation_degrees = _rotasi_lengan_pemain
		lengan_lawan.rotation_degrees = _rotasi_lengan_lawan

	if _intensitas_guncang > 0.1:
		layout_utama.position = Vector2(
			randf_range(-_intensitas_guncang, _intensitas_guncang),
			randf_range(-_intensitas_guncang, _intensitas_guncang)
		)
		_intensitas_guncang = maxf(0.0, _intensitas_guncang - _peluruhan_guncang * delta)
	elif layout_utama.position != Vector2.ZERO:
		layout_utama.position = Vector2.ZERO

	if _kilat_damage > 0.001:
		_kilat_damage = maxf(0.0, _kilat_damage - delta * 2.4)
		var mat := latar_arena.material as ShaderMaterial
		if mat != null:
			mat.set_shader_parameter("damage_flash", _kilat_damage)


func _gaya_v4(nama: String, kiri: float, atas: float, kanan: float, bawah: float, isi: Vector4 = Vector4(-1, -1, -1, -1), warna: Color = Color.WHITE) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	var tex: Texture2D = _cache_tex_v4.get(nama, null)
	if tex == null:
		tex = load(UI_V4 + nama + ".png") as Texture2D
		_cache_tex_v4[nama] = tex
	sb.texture = tex
	sb.texture_margin_left = kiri
	sb.texture_margin_top = atas
	sb.texture_margin_right = kanan
	sb.texture_margin_bottom = bawah
	sb.content_margin_left = isi.x
	sb.content_margin_top = isi.y
	sb.content_margin_right = isi.z
	sb.content_margin_bottom = isi.w
	sb.modulate_color = warna
	return sb


func _atur_banner_hasil(jenis: String) -> void:
	if jenis == "" or not _sb_banner.has(jenis):
		banner_hasil.add_theme_stylebox_override("normal", _sb_empty)
		return
	banner_hasil.add_theme_stylebox_override("normal", _sb_banner[jenis])
	var tinta: Color = TINTA_BANNER_KENA if jenis == "kena" else (TINTA_BANNER_SERI if jenis == "seri" else TINTA_BANNER_MENANG)
	banner_hasil.add_theme_color_override("font_color", tinta)
	banner_hasil.add_theme_constant_override("shadow_offset_x", 0)
	banner_hasil.add_theme_constant_override("shadow_offset_y", 0)


func _atur_waktu_genting(genting: bool) -> void:
	panel_hitung_mundur.add_theme_stylebox_override("panel", _sb_ronde_genting if genting else _sb_ronde_normal)
	bar_waktu.texture_progress = _tex_timer_genting if genting else _tex_timer_isi


func _kilat_bingkai_potret(kena_pemain: bool) -> void:
	var bingkai: PanelContainer = bingkai_potret_pemain if kena_pemain else bingkai_potret_lawan
	bingkai.add_theme_stylebox_override("panel", _sb_potret_kena)
	get_tree().create_timer(0.45).timeout.connect(func() -> void:
		if is_instance_valid(bingkai):
			bingkai.add_theme_stylebox_override("panel", _sb_potret_normal)
	)


func _buat_gaya_kotak(bg: Color, tepi: Color, tebal_tepi: int = 3, radius: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = tepi
	sb.set_border_width_all(tebal_tepi)
	sb.set_corner_radius_all(radius)
	return sb


func _buat_gaya_gelembung(tepi: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.095, 0.082, 0.105, 0.96)
	sb.border_color = tepi
	sb.set_border_width_all(3)
	sb.border_width_top = 5
	sb.set_corner_radius_all(8)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.5)
	sb.shadow_offset = Vector2(4, 4)
	return sb


func _bangun_bar_hp() -> void:
	var kosong := StyleBoxEmpty.new()
	bar_hp_pemain.min_value = 0.0
	bar_hp_pemain.max_value = float(max_hp)
	bar_hp_pemain.value = float(max_hp)
	bar_hp_pemain.add_theme_stylebox_override("background", kosong)
	bar_hp_pemain.add_theme_stylebox_override("fill", _sb_hp_pemain_isi)

	bar_hp_jejak_pemain.min_value = 0.0
	bar_hp_jejak_pemain.max_value = float(max_hp)
	bar_hp_jejak_pemain.value = float(max_hp)
	bar_hp_jejak_pemain.add_theme_stylebox_override("background", kosong)
	bar_hp_jejak_pemain.add_theme_stylebox_override("fill", _sb_hp_jejak)

	bar_hp_lawan.min_value = 0.0
	bar_hp_lawan.max_value = float(max_hp)
	bar_hp_lawan.value = float(max_hp)
	bar_hp_lawan.add_theme_stylebox_override("background", kosong)
	bar_hp_lawan.add_theme_stylebox_override("fill", _sb_hp_lawan_isi)

	bar_hp_jejak_lawan.min_value = 0.0
	bar_hp_jejak_lawan.max_value = float(max_hp)
	bar_hp_jejak_lawan.value = float(max_hp)
	bar_hp_jejak_lawan.add_theme_stylebox_override("background", kosong)
	bar_hp_jejak_lawan.add_theme_stylebox_override("fill", _sb_hp_jejak)


func _buat_tekstur_hp_grayscale() -> ImageTexture:
	return OverworldUtil.ambil_tekstur_hp_grayscale()


func _warna_bar_hp(rasio: float) -> Color:
	if rasio >= 0.80:
		return Color(0.36, 0.78, 0.38, 1.0)
	if rasio >= 0.35:
		return Color(0.92, 0.56, 0.16, 1.0)
	return Color(0.761, 0.231, 0.200, 1.0)


func _warna_teks_hp(rasio: float) -> Color:
	if rasio >= 0.80:
		return Color(0.45, 0.84, 0.48, 1.0)
	if rasio >= 0.35:
		return Color(0.95, 0.72, 0.24, 1.0)
	return Color(0.92, 0.22, 0.22, 1.0)


func _reset_tween_hp() -> void:
	if _tween_hp_pemain != null and _tween_hp_pemain.is_running():
		_tween_hp_pemain.kill()
	_tween_hp_pemain = null
	if _tween_hp_lawan != null and _tween_hp_lawan.is_running():
		_tween_hp_lawan.kill()
	_tween_hp_lawan = null
	if _tween_jejak_pemain != null and _tween_jejak_pemain.is_running():
		_tween_jejak_pemain.kill()
	_tween_jejak_pemain = null
	if _tween_jejak_lawan != null and _tween_jejak_lawan.is_running():
		_tween_jejak_lawan.kill()
	_tween_jejak_lawan = null
	if _tween_warna_hp_pemain != null and _tween_warna_hp_pemain.is_running():
		_tween_warna_hp_pemain.kill()
	_tween_warna_hp_pemain = null
	if _tween_warna_hp_lawan != null and _tween_warna_hp_lawan.is_running():
		_tween_warna_hp_lawan.kill()
	_tween_warna_hp_lawan = null


func _perbarui_ui_hp(instan: bool = false) -> void:
	label_nama_pemain.text = tr("YOU")
	ikon_perisai_pemain.visible = aturan.shield_pemain > 0
	if aturan.shield_pemain > 0:
		nilai_hp_pemain.text = "%d / %d  [+%d %s]" % [aturan.hp_pemain, aturan.max_hp, aturan.shield_pemain, tr("SHD")]
	else:
		nilai_hp_pemain.text = "%d / %d" % [aturan.hp_pemain, aturan.max_hp]
	var nama_lawan: String = GameState.nama_lawan_aktif.to_upper() if GameState.nama_lawan_aktif != "" else (default_opponent_id.to_upper() if default_opponent_id != "" else tr("ENEMY"))
	if _deus_fase2_aktif:
		nama_lawan = "%s [II]" % nama_lawan
	label_nama_lawan.text = nama_lawan
	ikon_perisai_lawan.visible = aturan.shield_lawan > 0
	if aturan.shield_lawan > 0:
		nilai_hp_lawan.text = "%d / %d  [+%d %s]" % [aturan.hp_lawan, aturan.max_hp_lawan, aturan.shield_lawan, tr("SHD")]
	else:
		nilai_hp_lawan.text = "%d / %d" % [aturan.hp_lawan, aturan.max_hp_lawan]

	bar_hp_pemain.max_value = float(aturan.max_hp)
	bar_hp_jejak_pemain.max_value = float(aturan.max_hp)
	bar_hp_lawan.max_value = float(aturan.max_hp_lawan)
	bar_hp_jejak_lawan.max_value = float(aturan.max_hp_lawan)

	var rasio_p: float = float(aturan.hp_pemain) / maxf(float(aturan.max_hp), 1.0)
	var rasio_l: float = float(aturan.hp_lawan) / maxf(float(aturan.max_hp_lawan), 1.0)
	var warna_bar_p: Color = _warna_bar_hp(rasio_p)
	var warna_teks_p: Color = _warna_teks_hp(rasio_p)
	var warna_bar_l: Color = _warna_bar_hp(rasio_l)
	var warna_teks_l: Color = _warna_teks_hp(rasio_l)

	if instan:
		_reset_tween_hp()
		bar_hp_pemain.value = float(aturan.hp_pemain)
		bar_hp_jejak_pemain.value = float(aturan.hp_pemain)
		bar_hp_lawan.value = float(aturan.hp_lawan)
		bar_hp_jejak_lawan.value = float(aturan.hp_lawan)
		bar_hp_pemain.modulate = Color.WHITE
		bar_hp_lawan.modulate = Color.WHITE
		if _sb_hp_pemain_isi != null:
			_sb_hp_pemain_isi.modulate_color = warna_bar_p
		if _sb_hp_lawan_isi != null:
			_sb_hp_lawan_isi.modulate_color = warna_bar_l
		nilai_hp_pemain.add_theme_color_override("font_color", warna_teks_p)
		nilai_hp_lawan.add_theme_color_override("font_color", warna_teks_l)
		return

	var target_p: float = float(aturan.hp_pemain)
	if not is_equal_approx(bar_hp_pemain.value, target_p):
		var turun_p: bool = target_p < bar_hp_pemain.value
		if _tween_hp_pemain != null and _tween_hp_pemain.is_running():
			_tween_hp_pemain.kill()
		_tween_hp_pemain = create_tween()
		_tween_hp_pemain.tween_property(bar_hp_pemain, "value", target_p, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

		if _tween_warna_hp_pemain != null and _tween_warna_hp_pemain.is_running():
			_tween_warna_hp_pemain.kill()
		_tween_warna_hp_pemain = create_tween().set_parallel(true)
		if _sb_hp_pemain_isi != null:
			_tween_warna_hp_pemain.tween_property(_sb_hp_pemain_isi, "modulate_color", warna_bar_p, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		if not turun_p:
			bar_hp_pemain.modulate = Color(1.35, 1.5, 1.35, 1.0)
			_tween_warna_hp_pemain.tween_property(bar_hp_pemain, "modulate", Color.WHITE, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		nilai_hp_pemain.add_theme_color_override("font_color", warna_teks_p)

		if _tween_jejak_pemain != null and _tween_jejak_pemain.is_running():
			_tween_jejak_pemain.kill()
		_tween_jejak_pemain = create_tween()
		if turun_p:
			_tween_jejak_pemain.tween_interval(0.24)
			_tween_jejak_pemain.tween_property(bar_hp_jejak_pemain, "value", target_p, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		else:
			_tween_jejak_pemain.tween_property(bar_hp_jejak_pemain, "value", target_p, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	var target_l: float = float(aturan.hp_lawan)
	if not is_equal_approx(bar_hp_lawan.value, target_l):
		var turun_l: bool = target_l < bar_hp_lawan.value
		if _tween_hp_lawan != null and _tween_hp_lawan.is_running():
			_tween_hp_lawan.kill()
		_tween_hp_lawan = create_tween()
		_tween_hp_lawan.tween_property(bar_hp_lawan, "value", target_l, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

		if _tween_warna_hp_lawan != null and _tween_warna_hp_lawan.is_running():
			_tween_warna_hp_lawan.kill()
		_tween_warna_hp_lawan = create_tween().set_parallel(true)
		if _sb_hp_lawan_isi != null:
			_tween_warna_hp_lawan.tween_property(_sb_hp_lawan_isi, "modulate_color", warna_bar_l, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		if not turun_l:
			bar_hp_lawan.modulate = Color(1.35, 1.5, 1.35, 1.0)
			_tween_warna_hp_lawan.tween_property(bar_hp_lawan, "modulate", Color.WHITE, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		nilai_hp_lawan.add_theme_color_override("font_color", warna_teks_l)

		if _tween_jejak_lawan != null and _tween_jejak_lawan.is_running():
			_tween_jejak_lawan.kill()
		_tween_jejak_lawan = create_tween()
		if turun_l:
			_tween_jejak_lawan.tween_interval(0.24)
			_tween_jejak_lawan.tween_property(bar_hp_jejak_lawan, "value", target_l, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		else:
			_tween_jejak_lawan.tween_property(bar_hp_jejak_lawan, "value", target_l, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _spawn_teks_tempur(sisi_pemain: bool, teks: String, warna: Color, ukuran_font: int = 22, crit: bool = false) -> void:
	if not is_instance_valid(panggung_arena):
		return
	var target_lengan: Control = lengan_pemain if sisi_pemain else lengan_lawan
	var pos: Vector2
	if is_instance_valid(target_lengan) and target_lengan.size.x > 10.0:
		var x_ratio: float = 0.62 if sisi_pemain else 0.38
		pos = target_lengan.position + Vector2(target_lengan.size.x * x_ratio, target_lengan.size.y * 0.25)
	else:
		pos = panggung_arena.size * (Vector2(0.26, 0.48) if sisi_pemain else Vector2(0.74, 0.48))
	FloatingCombatText.spawn(panggung_arena, pos, teks, warna, ukuran_font, crit)


func _perbarui_status_pills() -> void:
	var d_pemain := _kumpulkan_status_pemain()
	var sig_p := _signature_status(d_pemain)
	if sig_p != _sig_status_pemain:
		_sig_status_pemain = sig_p
		_isi_baris_status(baris_status_pemain, d_pemain)
	var d_lawan := _kumpulkan_status_lawan()
	var sig_l := _signature_status(d_lawan)
	if sig_l != _sig_status_lawan:
		_sig_status_lawan = sig_l
		_isi_baris_status(baris_status_lawan, d_lawan)


func _signature_status(daftar: Array[Dictionary]) -> String:
	var parts: PackedStringArray = []
	for info: Dictionary in daftar:
		parts.append(str(info["teks"]))
	return "|".join(parts)


func _kumpulkan_status_pemain() -> Array[Dictionary]:
	var daftar: Array[Dictionary] = []
	if aturan.stack_bleed_pemain > 0:
		daftar.append({"teks": "%s x%d" % [tr("BLEED"), aturan.stack_bleed_pemain], "warna": WARNA_TEKS_DARAH, "tip": tr("Takes bleed damage at the start of each round.")})
	if aturan.damage_ganda_aktif:
		daftar.append({"teks": "x2 DMG", "warna": WARNA_TEKS_AMBER, "tip": tr("Next winning hit deals double damage.")})
	if aturan.caffeinated_aktif:
		daftar.append({"teks": tr("CAFF"), "warna": WARNA_TEKS_AMBER, "tip": tr("Caffeinated: deals 3x damage, takes 2x damage.")})
	if aturan.pemain_stun:
		daftar.append({"teks": tr("STUN"), "warna": WARNA_TEKS_DARAH, "tip": tr("Stunned this round.")})
	if aturan.ronde_kurang_dmg_pemain > 0:
		daftar.append({"teks": "%s %d" % [tr("WEAK"), aturan.ronde_kurang_dmg_pemain], "warna": WARNA_TEKS_DARAH, "tip": tr("Reduced attack damage for %d round(s).") % aturan.ronde_kurang_dmg_pemain})
	if aturan.ronde_sakit_perut > 0:
		daftar.append({"teks": "%s %d" % [tr("SICK"), aturan.ronde_sakit_perut], "warna": WARNA_TEKS_DARAH, "tip": tr("Stomach ache ticks for %d round(s).") % aturan.ronde_sakit_perut})
	if aturan.ronde_fake_hand_pemain > 0:
		daftar.append({"teks": "%s %d" % [tr("FAKE"), aturan.ronde_fake_hand_pemain], "warna": WARNA_TEKS_AMBER, "tip": tr("Fake Hand active for %d round(s).") % aturan.ronde_fake_hand_pemain})
	if aturan.max_pilihan_ronde > 1:
		daftar.append({"teks": "%s x%d" % [tr("MULTI"), aturan.max_pilihan_ronde], "warna": WARNA_TEKS_HEAL, "tip": tr("Choose up to %d hands this round.") % aturan.max_pilihan_ronde})
	if aturan.bonus_dmg_persen_pertarungan > 0.001:
		daftar.append({"teks": "+%d%% DMG" % int(round(aturan.bonus_dmg_persen_pertarungan * 100.0)), "warna": WARNA_TEKS_AMBER, "tip": tr("Bonus damage active for this fight.")})
	var crit_p: float = aturan.peluang_crit_ronde + aturan.peluang_crit_pertarungan
	if crit_p > 0.001:
		daftar.append({"teks": "CRIT %d%%" % int(round(clampf(crit_p, 0.0, 1.0) * 100.0)), "warna": WARNA_TEKS_AMBER, "tip": tr("Critical hit chance active.")})
	return daftar


func _kumpulkan_status_lawan() -> Array[Dictionary]:
	var daftar: Array[Dictionary] = []
	if _deus_fase2_aktif:
		daftar.append({"teks": tr("TACTICAL AI"), "warna": WARNA_TEKS_AMBER, "tip": tr("Deus Phase 2 reads patterns, counters spammed hands, and times items tactically.")})
	if aturan.stack_bleed_lawan > 0:
		daftar.append({"teks": "%s x%d" % [tr("BLEED"), aturan.stack_bleed_lawan], "warna": WARNA_TEKS_DARAH, "tip": tr("Enemy takes bleed damage at round start.")})
	if aturan.damage_ganda_lawan_aktif:
		daftar.append({"teks": "x2 DMG", "warna": WARNA_TEKS_AMBER, "tip": tr("Enemy deals double damage on next win.")})
	if aturan.caffeinated_lawan:
		daftar.append({"teks": tr("CAFF"), "warna": WARNA_TEKS_AMBER, "tip": tr("Enemy is caffeinated.")})
	if aturan.lawan_stun:
		daftar.append({"teks": tr("STUN"), "warna": WARNA_TEKS_HEAL, "tip": tr("Enemy is stunned this round.")})
	if aturan.ronde_kurang_dmg_lawan > 0:
		daftar.append({"teks": "%s %d" % [tr("WEAK"), aturan.ronde_kurang_dmg_lawan], "warna": WARNA_TEKS_HEAL, "tip": tr("Enemy attack damage reduced for %d round(s).") % aturan.ronde_kurang_dmg_lawan})
	if aturan.ronde_lawan_item_nonaktif > 0:
		daftar.append({"teks": "%s %d" % [tr("NO ITEM"), aturan.ronde_lawan_item_nonaktif], "warna": WARNA_TEKS_HEAL, "tip": tr("Enemy items disabled for %d round(s).") % aturan.ronde_lawan_item_nonaktif})
	if aturan.ronde_fake_hand_lawan > 0:
		daftar.append({"teks": "%s %d" % [tr("FAKE"), aturan.ronde_fake_hand_lawan], "warna": WARNA_TEKS_AMBER, "tip": tr("Enemy Fake Hand active.")})
	if aturan.bonus_dmg_persen_lawan > 0.001:
		daftar.append({"teks": "+%d%% DMG" % int(round(aturan.bonus_dmg_persen_lawan * 100.0)), "warna": WARNA_TEKS_AMBER, "tip": tr("Enemy bonus damage active.")})
	return daftar


func _isi_baris_status(wadah: HBoxContainer, daftar: Array[Dictionary]) -> void:
	if not is_instance_valid(wadah):
		return
	for anak in wadah.get_children():
		anak.queue_free()
	for info: Dictionary in daftar:
		var warna: Color = info["warna"]
		var pill := PanelContainer.new()
		pill.tooltip_text = str(info.get("tip", ""))
		pill.mouse_filter = Control.MOUSE_FILTER_STOP
		var k_pill := warna.to_html(true)
		var sb: StyleBoxFlat = _cache_sb_pill.get(k_pill, null)
		if sb == null:
			sb = StyleBoxFlat.new()
			sb.bg_color = Color(0.095, 0.082, 0.105, 0.94)
			sb.border_color = warna
			sb.set_border_width_all(1)
			sb.border_width_top = 2
			sb.set_corner_radius_all(0)
			sb.content_margin_left = 5
			sb.content_margin_right = 5
			sb.content_margin_top = 1
			sb.content_margin_bottom = 1
			_cache_sb_pill[k_pill] = sb
		pill.add_theme_stylebox_override("panel", sb)

		var lbl := Label.new()
		lbl.text = str(info["teks"])
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		lbl.add_theme_font_override("font", PIXEL_FONT)
		lbl.add_theme_font_size_override("font_size", 9)
		lbl.add_theme_color_override("font_color", warna)
		pill.add_child(lbl)
		wadah.add_child(pill)


func _atur_gaya_tombol_pilihan() -> void:
	var isi := Vector4(9, 12, 9, 6)
	var hover_sb := _gaya_v4("tombol_tangan_hover", 15, 15, 15, 33, isi)
	var pressed_sb := _sb_pilihan_dipilih
	var disabled_sb := _gaya_v4("tombol_tangan_mati", 15, 15, 15, 33, isi)

	_tutup_angka.clear()
	for i in range(_tombol_pilihan.size()):
		var tutup := TextureRect.new()
		tutup.name = "Keycap"
		tutup.texture = load(UI_V4 + "tutup_angka_%d.png" % (i + 1))
		tutup.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tutup.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tutup.position = Vector2(-6, -6)
		_tombol_pilihan[i].add_child(tutup)
		_tutup_angka.append(tutup)

	for btn in _tombol_pilihan:
		btn.add_theme_stylebox_override("normal", _sb_pilihan_normal)
		btn.add_theme_stylebox_override("hover", hover_sb)
		btn.add_theme_stylebox_override("pressed", pressed_sb)
		btn.add_theme_stylebox_override("disabled", disabled_sb)
		btn.add_theme_stylebox_override("focus", hover_sb)
		btn.add_theme_color_override("font_color", WARNA_TEKS_TULANG)
		btn.add_theme_color_override("font_hover_color", Color.WHITE)
		btn.add_theme_color_override("font_disabled_color", WARNA_TEKS_REDUP)


func _sorot_pilihan_terpilih(terpilih: int) -> void:
	for i in range(_tombol_pilihan.size()):
		var aktif: bool = (i in aturan.pilihan_pemain_multi) if not aturan.pilihan_pemain_multi.is_empty() else (i == terpilih)
		_tombol_pilihan[i].add_theme_stylebox_override("normal", _sb_pilihan_dipilih if aktif else _sb_pilihan_normal)
		if i < _tutup_angka.size():
			_tutup_angka[i].texture = load(UI_V4 + "tutup_angka_%d%s.png" % [i + 1, "_aktif" if aktif else ""])


func _bangun_ui_tambahan() -> void:
	_tooltip_item = ItemHoverTooltip.new()
	add_child(_tooltip_item)

	_banner_item_pemain = ItemUseBanner.new()
	_banner_item_pemain.name = "PlayerItemUseBanner"
	_banner_item_pemain.durasi_tahan = item_banner_duration
	_banner_item_pemain.atur_sisi(true)
	panggung_arena.add_child(_banner_item_pemain)

	_banner_item_lawan = ItemUseBanner.new()
	_banner_item_lawan.name = "EnemyItemUseBanner"
	_banner_item_lawan.durasi_tahan = item_banner_duration
	_banner_item_lawan.atur_sisi(false)
	panggung_arena.add_child(_banner_item_lawan)

	_baris_pasif.visible = false

	_bangun_tombol_dan_modal_cheatsheet()


func _bangun_tombol_dan_modal_cheatsheet() -> void:
	if is_instance_valid(_tombol_cheatsheet):
		_tombol_cheatsheet.text = tr("MATCHUPS [M]")
		_tombol_cheatsheet.disabled = false
		_tombol_cheatsheet.mouse_filter = Control.MOUSE_FILTER_STOP
		_tombol_cheatsheet.focus_mode = Control.FOCUS_ALL
		_tombol_cheatsheet.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
		_tombol_cheatsheet.z_index = 10
		if _tombol_cheatsheet.get_parent() is Control:
			(_tombol_cheatsheet.get_parent() as Control).mouse_filter = Control.MOUSE_FILTER_PASS
		if not _tombol_cheatsheet.pressed.is_connected(_toggle_cheatsheet):
			_tombol_cheatsheet.pressed.connect(_toggle_cheatsheet)

	_overlay_cheatsheet = ColorRect.new()
	_overlay_cheatsheet.name = "CheatSheetOverlay"
	_overlay_cheatsheet.visible = false
	_overlay_cheatsheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay_cheatsheet.color = Color(0.03, 0.025, 0.03, 0.78)
	_overlay_cheatsheet.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay_cheatsheet.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	_overlay_cheatsheet.z_index = 85
	_overlay_cheatsheet.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_tutup_cheatsheet()
	)
	add_child(_overlay_cheatsheet)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	_overlay_cheatsheet.add_child(center)

	_panel_cheatsheet = PanelContainer.new()
	_panel_cheatsheet.name = "CheatSheetPanel"
	_panel_cheatsheet.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb_panel := StyleBoxFlat.new()
	sb_panel.bg_color = Color(0.095, 0.082, 0.105, 0.96)
	sb_panel.border_color = WARNA_TEPI_KARAT
	sb_panel.set_border_width_all(4)
	sb_panel.border_width_top = 8
	sb_panel.set_corner_radius_all(0)
	sb_panel.set_content_margin_all(16)
	sb_panel.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	sb_panel.shadow_offset = Vector2(6, 6)
	_panel_cheatsheet.add_theme_stylebox_override("panel", sb_panel)
	center.add_child(_panel_cheatsheet)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	_panel_cheatsheet.add_child(vbox)

	var judul := Label.new()
	judul.text = tr("HAND MATCHUPS")
	judul.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	judul.add_theme_font_override("font", PIXEL_FONT)
	judul.add_theme_font_size_override("font_size", 21)
	judul.add_theme_color_override("font_color", Color(0.95, 0.78, 0.28, 1.0))
	vbox.add_child(judul)

	var pemisah := ColorRect.new()
	pemisah.custom_minimum_size = Vector2(0, 2)
	pemisah.color = WARNA_TEPI_KARAT
	vbox.add_child(pemisah)

	_gambar_cheatsheet = TextureRect.new()
	_gambar_cheatsheet.name = "CheatSheetPicture"
	_gambar_cheatsheet.texture = cheat_sheet_texture
	_gambar_cheatsheet.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_gambar_cheatsheet.custom_minimum_size = Vector2(480, 320)
	_gambar_cheatsheet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_gambar_cheatsheet.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_gambar_cheatsheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_gambar_cheatsheet)

	_label_kosong_cheatsheet = Label.new()
	_label_kosong_cheatsheet.name = "CheatSheetMissingLabel"
	_label_kosong_cheatsheet.visible = false
	_label_kosong_cheatsheet.text = tr("NO CHEAT SHEET TEXTURE ASSIGNED")
	_label_kosong_cheatsheet.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_kosong_cheatsheet.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label_kosong_cheatsheet.custom_minimum_size = Vector2(420, 120)
	_label_kosong_cheatsheet.add_theme_font_override("font", PIXEL_FONT)
	_label_kosong_cheatsheet.add_theme_font_size_override("font_size", 14)
	_label_kosong_cheatsheet.add_theme_color_override("font_color", WARNA_TEKS_AMBER)
	vbox.add_child(_label_kosong_cheatsheet)

	var gaya_btn_normal := _gaya_v4("tombol_modal_biasa_9", 9, 9, 9, 9, Vector4(8, 2, 8, 2))
	var gaya_btn_hover := _gaya_v4("tombol_modal_hover_9", 9, 9, 9, 9, Vector4(8, 2, 8, 2))
	var gaya_btn_tekan := _gaya_v4("tombol_modal_tekan_9", 9, 9, 9, 9, Vector4(8, 2, 8, 2))

	_tombol_tutup_cheatsheet = Button.new()
	_tombol_tutup_cheatsheet.text = tr("CLOSE  (ESC / M)")
	_tombol_tutup_cheatsheet.custom_minimum_size = Vector2(210, 38)
	_tombol_tutup_cheatsheet.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_tombol_tutup_cheatsheet.mouse_filter = Control.MOUSE_FILTER_STOP
	_tombol_tutup_cheatsheet.focus_mode = Control.FOCUS_ALL
	_tombol_tutup_cheatsheet.add_theme_font_override("font", PIXEL_FONT)
	_tombol_tutup_cheatsheet.add_theme_font_size_override("font_size", 14)
	_tombol_tutup_cheatsheet.add_theme_color_override("font_color", WARNA_TEKS_TULANG)
	_tombol_tutup_cheatsheet.add_theme_stylebox_override("normal", gaya_btn_normal)
	_tombol_tutup_cheatsheet.add_theme_stylebox_override("hover", gaya_btn_hover)
	_tombol_tutup_cheatsheet.add_theme_stylebox_override("focus", gaya_btn_hover)
	_tombol_tutup_cheatsheet.add_theme_stylebox_override("pressed", gaya_btn_tekan)
	_tombol_tutup_cheatsheet.pressed.connect(_tutup_cheatsheet)
	vbox.add_child(_tombol_tutup_cheatsheet)


func _toggle_cheatsheet() -> void:
	if _overlay_cheatsheet == null:
		return
	if _overlay_cheatsheet.visible:
		_tutup_cheatsheet()
	else:
		_buka_cheatsheet()


func _buka_cheatsheet() -> void:
	if _overlay_cheatsheet == null or _overlay_cheatsheet.visible:
		return
	if cheat_sheet_texture == null:
		for kandidat in ["res://assets/ui/STAROFDAVID.jpg", "res://assets/ui/STAROFDAVID.png"]:
			if ResourceLoader.exists(kandidat):
				cheat_sheet_texture = load(kandidat)
				break
	if _gambar_cheatsheet != null:
		_gambar_cheatsheet.texture = cheat_sheet_texture
		_gambar_cheatsheet.visible = cheat_sheet_texture != null
	if _label_kosong_cheatsheet != null:
		_label_kosong_cheatsheet.visible = cheat_sheet_texture == null
	_sembunyikan_tooltip_item()
	_fokus_sebelum_cheatsheet = get_viewport().gui_get_focus_owner()
	_pause_sebelum_cheatsheet = get_tree().paused
	_overlay_cheatsheet.visible = true
	get_tree().paused = true
	if is_instance_valid(_panel_cheatsheet):
		_animasi_pop_modal(_panel_cheatsheet)
	if is_instance_valid(_tombol_tutup_cheatsheet):
		_tombol_tutup_cheatsheet.grab_focus()


func _tutup_cheatsheet() -> void:
	if _overlay_cheatsheet == null or not _overlay_cheatsheet.visible:
		return
	_overlay_cheatsheet.visible = false
	get_tree().paused = _pause_sebelum_cheatsheet
	if is_instance_valid(_fokus_sebelum_cheatsheet) and _fokus_sebelum_cheatsheet.is_visible_in_tree():
		_fokus_sebelum_cheatsheet.grab_focus()
	_fokus_sebelum_cheatsheet = null


func _animasi_pop_modal(panel: Control) -> void:
	panel.reset_size()
	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2(0.85, 0.85)
	panel.modulate.a = 0.0
	var tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "modulate:a", 1.0, 0.10)


# ==============================================================================
# Roguelite Enemy AI Item System (4 Active Slots + 1-3 Passives + Cooldowns)
# ==============================================================================

func _ambil_pool_item_lawan() -> ItemPoolConfig:
	match GameState.tipe_lawan_aktif:
		"final_boss", "malik":
			return final_boss_enemy_pool
		"miniboss":
			return miniboss_enemy_pool
	if GameState.sudah_kalahkan_miniboss() and normal_enemy_pool_late != null:
		return normal_enemy_pool_late
	return normal_enemy_pool


func _siapkan_stok_item_lawan() -> void:
	_stok_item_lawan.clear()
	_pasif_lawan.clear()
	_slot_pasif_lawan.clear()
	_jumlah_item_dipakai_lawan = 0
	_ronde_terakhir_item_lawan = -99
	aturan.pasang_daftar_pasif_lawan([])

	if not enemy_can_use_items:
		return

	var semua_item: Array[ItemData] = GameState.ambil_semua_item()
	var pool_cfg: ItemPoolConfig = _ambil_pool_item_lawan()
	var filter_aktif := func(item: ItemData) -> bool:
		return _adalah_item_ai_valid(item)
	var filter_pasif := func(item: ItemData) -> bool:
		return item != null and item.effect != null and item.is_passive() and not item.enemy_blacklisted and item.id != GameState.ID_KALUNG

	var terpilih_aktif: Array[ItemData] = []
	if enemy_active_slots_count > 0:
		if pool_cfg != null:
			terpilih_aktif = pool_cfg.roll_items(semua_item, enemy_active_slots_count, filter_aktif)
		else:
			var kandidat_aktif: Array[ItemData] = []
			for item: ItemData in semua_item:
				if filter_aktif.call(item):
					kandidat_aktif.append(item)
			kandidat_aktif.shuffle()
			terpilih_aktif = kandidat_aktif.slice(0, mini(enemy_active_slots_count, kandidat_aktif.size()))

	for item_terpilih: ItemData in terpilih_aktif:
		_stok_item_lawan.append({
			"item_data": item_terpilih,
			"used": false,
			"cooldown": 0,
			"button": null,
			"cd_badge": null,
			"used_badge": null,
		})

	var batas_bawah: int = maxi(0, enemy_passive_min)
	var batas_atas: int = maxi(batas_bawah, enemy_passive_max)
	var jumlah_pasif: int = randi_range(batas_bawah, batas_atas)
	if jumlah_pasif > 0:
		var terpilih_pasif: Array[ItemData] = []
		if pool_cfg != null:
			terpilih_pasif = pool_cfg.roll_items(semua_item, jumlah_pasif, filter_pasif)
		else:
			var kandidat_pasif: Array[ItemData] = []
			for item: ItemData in semua_item:
				if filter_pasif.call(item):
					kandidat_pasif.append(item)
			kandidat_pasif.shuffle()
			terpilih_pasif = kandidat_pasif.slice(0, mini(jumlah_pasif, kandidat_pasif.size()))
		for item_p: ItemData in terpilih_pasif:
			_pasif_lawan.append(item_p)
		aturan.pasang_daftar_pasif_lawan(_pasif_lawan)


func _adalah_item_ai_valid(item: ItemData) -> bool:
	if item == null or item.effect == null or not item.effect.apakah_efek_aktif():
		return false
	if item.enemy_blacklisted:
		return false
	if item.is_passive() or item.is_map_only():
		return false
	if item.effect.effect_type in [
		ItemEffect.EffectType.ADD_TIMER_SECONDS,
		ItemEffect.EffectType.DOUBLE_PICK_BEST,
		ItemEffect.EffectType.TRIPLE_PICK_COOLDOWN,
		ItemEffect.EffectType.SPAWN_RANDOM_ITEMS,
	]:
		return false
	return true


## Evaluates how tactically useful an item is right now (used heavily in Deus Phase 2).
func _skor_strategi_item_lawan(item_ai: ItemData) -> float:
	if item_ai == null or item_ai.effect == null:
		return -1.0
	var et: int = item_ai.effect.effect_type
	var rasio_hp_boss: float = float(aturan.hp_lawan) / maxf(float(aturan.max_hp_lawan), 1.0)
	var rasio_hp_pemain: float = float(aturan.hp_pemain) / maxf(float(aturan.max_hp), 1.0)
	var skor: float = 1.0

	match et:
		ItemEffect.EffectType.HEAL_OR_SHIELD, ItemEffect.EffectType.HEAL_WITH_POISON_RISK:
			if rasio_hp_boss <= 0.45:
				skor = 6.5
			elif rasio_hp_boss <= 0.70:
				skor = 3.2
			elif et == ItemEffect.EffectType.HEAL_OR_SHIELD and aturan.shield_lawan <= 0:
				skor = 2.4
			else:
				skor = 0.35
		ItemEffect.EffectType.FORBIDDEN_INDOMIE:
			if rasio_hp_boss <= 0.50 and aturan.max_hp_lawan > CombatRules.MIN_MAX_HP + 15:
				skor = 5.5
			else:
				skor = 0.4
		ItemEffect.EffectType.DAMAGE_BONUS_PERCENT, ItemEffect.EffectType.CRIT_CHANCE_ROUND, ItemEffect.EffectType.CRIT_CHANCE_BATTLE, ItemEffect.EffectType.BLEED_ON_HIT_CHANCE:
			if rasio_hp_pemain <= 0.45:
				skor = 5.0
			elif rasio_hp_boss >= 0.50:
				skor = 3.6
			else:
				skor = 1.8
		ItemEffect.EffectType.CAFFEINATED:
			if rasio_hp_boss >= 0.65 and aturan.shield_lawan >= 10:
				skor = 4.5
			elif rasio_hp_boss <= 0.35:
				skor = 0.25
			else:
				skor = 1.4
		ItemEffect.EffectType.REDUCE_ENEMY_DAMAGE:
			if aturan.ronde_kurang_dmg_pemain <= 0 and rasio_hp_pemain >= 0.60:
				skor = 4.2
			else:
				skor = 1.1
		ItemEffect.EffectType.UNSTABLE_DICE:
			skor = 2.5 if rasio_hp_boss <= 0.60 else 1.5
		_:
			skor = 1.2

	return skor


func _proses_giliran_item_lawan() -> void:
	if not enemy_can_use_items or _stok_item_lawan.is_empty() or enemy_max_items_per_match <= 0:
		return
	if aturan.ronde_lawan_item_nonaktif > 0:
		label_status_item.text = tr("PARADOXICAL EXISTENCE! ENEMY ITEM DISABLED THIS ROUND")
		label_status_item.add_theme_color_override("font_color", WARNA_TEKS_AMBER)
		return
	if _jumlah_item_dipakai_lawan >= enemy_max_items_per_match:
		return

	var jeda_min: int = 1 if _deus_fase2_aktif else 2
	if aturan.nomor_ronde - _ronde_terakhir_item_lawan < jeda_min:
		return

	var peluang: float = enemy_item_chance_per_round
	if _deus_fase2_aktif:
		peluang = maxf(peluang, 0.55)
	if float(aturan.hp_lawan) <= float(aturan.max_hp_lawan) * 0.45:
		peluang = minf(0.90, peluang + 0.18)

	if randf() > peluang:
		return

	var indeks_tersedia: Array[int] = []
	for i in range(_stok_item_lawan.size()):
		var entri: Dictionary = _stok_item_lawan[i]
		if not bool(entri.get("used", false)) and int(entri.get("cooldown", 0)) <= 0:
			indeks_tersedia.append(i)

	if indeks_tersedia.is_empty():
		return

	var idx_pilih: int = -1
	if _deus_fase2_aktif:
		var skor_terbaik: float = -999.0
		var kandidat_terbaik: Array[int] = []
		for i: int in indeks_tersedia:
			var item_k: ItemData = _stok_item_lawan[i].get("item_data", null)
			var s: float = _skor_strategi_item_lawan(item_k)
			if s > skor_terbaik + 0.05:
				skor_terbaik = s
				kandidat_terbaik = [i]
			elif absf(s - skor_terbaik) <= 0.05:
				kandidat_terbaik.append(i)
		if skor_terbaik < 1.2 and float(aturan.hp_lawan) > float(aturan.max_hp_lawan) * 0.30:
			return
		if not kandidat_terbaik.is_empty():
			idx_pilih = kandidat_terbaik[randi() % kandidat_terbaik.size()]
	else:
		idx_pilih = indeks_tersedia[randi() % indeks_tersedia.size()]

	if idx_pilih < 0:
		return

	var slot_ai: Dictionary = _stok_item_lawan[idx_pilih]
	var item_ai: ItemData = slot_ai.get("item_data", null)
	if item_ai == null or item_ai.effect == null:
		return

	if aturan.coba_intercept_item_lawan():
		_ronde_terakhir_item_lawan = aturan.nomor_ronde
		if item_ai.effect.adalah_reusable() and not item_ai.is_healing_item():
			slot_ai["cooldown"] = maxi(1, item_ai.effect.cooldown_rounds)
		else:
			slot_ai["used"] = true
		_perbarui_ui_item_lawan()
		_sorot_slot_aktif_lawan(idx_pilih)
		_kilat_pasif("ads_trophy")
		_perbarui_badge_pasif()
		var pesan_ads: String = tr("ADS TROPHY SYSTEM! INTERCEPTED ENEMY %s!") % item_ai.display_name.to_upper()
		label_status_item.text = pesan_ads
		label_status_item.add_theme_color_override("font_color", WARNA_TEKS_AMBER)
		return

	var hasil: Dictionary = aturan.terapkan_efek_aktif_lawan(item_ai.effect)
	if not bool(hasil.get("ok", false)):
		return

	_jumlah_item_dipakai_lawan += 1
	_ronde_terakhir_item_lawan = aturan.nomor_ronde

	if item_ai.effect.adalah_reusable() and not item_ai.is_healing_item():
		slot_ai["cooldown"] = maxi(1, item_ai.effect.cooldown_rounds)
	else:
		slot_ai["used"] = true

	var warna_teks: Color = _warna_dari_kunci(str(hasil.get("warna", "amber")))
	var status_teks: String = str(hasil.get("status_text", ""))
	if status_teks != "":
		label_status_item.text = status_teks
		label_status_item.add_theme_color_override("font_color", warna_teks)

	if hasil.has("tint_lengan_lawan"):
		lengan_lawan.self_modulate = hasil["tint_lengan_lawan"]

	if bool(hasil.get("update_hp", false)):
		_perbarui_ui_hp()
		_pop_kontrol(bar_hp_lawan)

	_perbarui_ui_item_lawan()
	_perbarui_status_pills()
	_sorot_slot_aktif_lawan(idx_pilih)
	tampilkan_penggunaan_item(item_ai, false, false, status_teks)

	if bool(hasil.get("self_hit", false)):
		_picu_efek_hit(false, 10.0)
		if str(hasil.get("enemy_revived_by", "")) != "":
			_kilat_pasif_lawan(str(hasil["enemy_revived_by"]))
			_perbarui_badge_pasif_lawan()
		elif aturan.hp_lawan <= 0:
			_akhiri_pertandingan(true)
			return


func _kilat_pasif_lawan(kunci_proc: String) -> void:
	for s: Dictionary in _slot_pasif_lawan:
		if str(s.get("proc_key", "")) != kunci_proc:
			continue
		var btn: Button = s.get("button", null)
		if is_instance_valid(btn):
			_pop_kontrol(btn)
			var tw := create_tween()
			tw.tween_property(btn, "modulate", Color(1.5, 1.35, 0.85, 1.0), 0.08)
			tw.tween_property(btn, "modulate", Color.WHITE, 0.25)
		var item_res: ItemData = s.get("item_data", null)
		if item_res != null:
			tampilkan_penggunaan_item(item_res, false, true)
		return
	for item_res: ItemData in _pasif_lawan:
		if item_res != null and _kunci_proc_pasif(item_res) == kunci_proc:
			tampilkan_penggunaan_item(item_res, false, true)
			return


func _bangun_ui_item_lawan() -> void:
	if _baris_aktif_lawan == null or _baris_pasif_lawan == null:
		return
	for anak in _baris_aktif_lawan.get_children():
		anak.queue_free()
	for anak in _baris_pasif_lawan.get_children():
		anak.queue_free()
	_slot_pasif_lawan.clear()

	if _panel_item_lawan != null:
		_panel_item_lawan.visible = not _stok_item_lawan.is_empty() or not _pasif_lawan.is_empty()
	if _pemisah_item_lawan != null:
		_pemisah_item_lawan.visible = not _stok_item_lawan.is_empty() and not _pasif_lawan.is_empty()

	_baris_aktif_lawan.visible = not _stok_item_lawan.is_empty()
	if not _stok_item_lawan.is_empty():
		for idx in range(_stok_item_lawan.size()):
			var entri: Dictionary = _stok_item_lawan[idx]
			var item: ItemData = entri.get("item_data", null)
			if item == null:
				continue
			var warna_tier: Color = Color.WHITE.lerp(item.tier.color, 0.35) if item.tier != null else Color.WHITE
			var normal_sb := _gaya_v4("slot_gear_biasa", 9, 9, 9, 9, Vector4(4, 4, 4, 4), warna_tier)
			var hover_sb := _gaya_v4("slot_gear_hover", 9, 9, 9, 9, Vector4(4, 4, 4, 4))

			var btn := Button.new()
			btn.custom_minimum_size = Vector2(34, 34)
			btn.clip_contents = true
			btn.focus_mode = Control.FOCUS_NONE
			btn.icon = item.icon
			btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			btn.expand_icon = true
			btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			btn.add_theme_stylebox_override("normal", normal_sb)
			btn.add_theme_stylebox_override("hover", hover_sb)
			btn.add_theme_stylebox_override("pressed", normal_sb)
			btn.add_theme_stylebox_override("disabled", normal_sb)
			btn.mouse_entered.connect(_tampilkan_tooltip_slot_aktif_lawan.bind(idx))
			btn.mouse_exited.connect(_sembunyikan_tooltip_item)

			var cd_scrim := ColorRect.new()
			cd_scrim.name = "CooldownScrim"
			cd_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			cd_scrim.offset_left = 3.0
			cd_scrim.offset_top = 3.0
			cd_scrim.offset_right = -3.0
			cd_scrim.offset_bottom = -3.0
			cd_scrim.color = Color(0.05, 0.04, 0.06, 0.68)
			cd_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cd_scrim.visible = false
			btn.add_child(cd_scrim)

			var cd_badge := Label.new()
			cd_badge.name = "CooldownBadge"
			cd_badge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			cd_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cd_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			cd_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cd_badge.add_theme_font_override("font", PIXEL_FONT)
			cd_badge.add_theme_font_size_override("font_size", 11)
			cd_badge.add_theme_color_override("font_color", WARNA_TEKS_AMBER)
			cd_badge.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.06, 1.0))
			cd_badge.add_theme_constant_override("outline_size", 3)
			cd_badge.visible = false
			btn.add_child(cd_badge)

			var used_badge := Label.new()
			used_badge.name = "UsedBadge"
			used_badge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
			used_badge.offset_left = 3.0
			used_badge.offset_top = -12.0
			used_badge.offset_right = -3.0
			used_badge.offset_bottom = -2.0
			used_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			used_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			used_badge.add_theme_font_override("font", PIXEL_FONT)
			used_badge.add_theme_font_size_override("font_size", 7)
			used_badge.add_theme_color_override("font_color", WARNA_TEKS_DARAH)
			used_badge.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.06, 1.0))
			used_badge.add_theme_constant_override("outline_size", 3)
			used_badge.text = tr("USED")
			used_badge.visible = false
			btn.add_child(used_badge)

			_baris_aktif_lawan.add_child(btn)
			if item.idle_sheet != null and item.idle_frames > 1:
				_pasang_animasi_item(btn, item.idle_sheet, item.idle_frames)

			entri["button"] = btn
			entri["cd_scrim"] = cd_scrim
			entri["cd_badge"] = cd_badge
			entri["used_badge"] = used_badge

	_baris_pasif_lawan.visible = not _pasif_lawan.is_empty()
	if not _pasif_lawan.is_empty():
		for idx in range(_pasif_lawan.size()):
			var item: ItemData = _pasif_lawan[idx]
			if item == null:
				continue
			var warna_tier: Color = Color.WHITE.lerp(item.tier.color, 0.3) if item.tier != null else Color.WHITE
			var normal_sb := _gaya_v4("slot_pasif", 6, 6, 6, 6, Vector4(3, 3, 3, 3), warna_tier)
			var hover_sb := _gaya_v4("slot_pasif_aktif", 6, 6, 6, 6, Vector4(3, 3, 3, 3))

			var btn := Button.new()
			btn.custom_minimum_size = Vector2(32, 32)
			btn.clip_contents = true
			btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			btn.focus_mode = Control.FOCUS_NONE
			btn.icon = item.icon
			btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			btn.expand_icon = true
			btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			btn.add_theme_stylebox_override("normal", normal_sb)
			btn.add_theme_stylebox_override("hover", hover_sb)
			btn.add_theme_stylebox_override("pressed", normal_sb)
			btn.mouse_entered.connect(_tampilkan_tooltip_slot_pasif_lawan.bind(idx))
			btn.mouse_exited.connect(_sembunyikan_tooltip_item)

			var badge := Label.new()
			badge.name = "StackBadge"
			badge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
			badge.offset_left = -26.0
			badge.offset_top = -13.0
			badge.offset_right = -3.0
			badge.offset_bottom = -2.0
			badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			badge.add_theme_font_override("font", PIXEL_FONT)
			badge.add_theme_font_size_override("font_size", 8)
			badge.add_theme_color_override("font_color", WARNA_TEKS_AMBER)
			btn.add_child(badge)

			_baris_pasif_lawan.add_child(btn)
			if item.idle_sheet != null and item.idle_frames > 1:
				_pasang_animasi_item(btn, item.idle_sheet, item.idle_frames)

			_slot_pasif_lawan.append({
				"item_data": item,
				"button": btn,
				"badge": badge,
				"proc_key": _kunci_proc_pasif(item),
			})

	_perbarui_ui_item_lawan()
	_perbarui_badge_pasif_lawan()


func _perbarui_ui_item_lawan() -> void:
	for entri: Dictionary in _stok_item_lawan:
		var btn: Button = entri.get("button", null)
		var cd_scrim: ColorRect = entri.get("cd_scrim", null)
		var cd_badge: Label = entri.get("cd_badge", null)
		var used_badge: Label = entri.get("used_badge", null)
		if not is_instance_valid(btn):
			continue
		var terpakai: bool = bool(entri.get("used", false))
		var cd: int = int(entri.get("cooldown", 0))
		if terpakai:
			btn.modulate = Color(0.45, 0.42, 0.42, 0.78)
			if is_instance_valid(cd_scrim):
				cd_scrim.visible = false
			if is_instance_valid(cd_badge):
				cd_badge.visible = false
			if is_instance_valid(used_badge):
				used_badge.visible = true
		elif cd > 0:
			btn.modulate = Color(0.85, 0.80, 0.76, 0.96)
			if is_instance_valid(cd_scrim):
				cd_scrim.visible = true
			if is_instance_valid(cd_badge):
				cd_badge.text = str(cd)
				cd_badge.visible = true
			if is_instance_valid(used_badge):
				used_badge.visible = false
		else:
			btn.modulate = Color.WHITE
			if is_instance_valid(cd_scrim):
				cd_scrim.visible = false
			if is_instance_valid(cd_badge):
				cd_badge.visible = false
			if is_instance_valid(used_badge):
				used_badge.visible = false


func _sorot_slot_aktif_lawan(idx: int) -> void:
	if idx < 0 or idx >= _stok_item_lawan.size():
		return
	var btn: Button = _stok_item_lawan[idx].get("button", null)
	if not is_instance_valid(btn):
		return
	_pop_kontrol(btn)
	var warna_akhir: Color = btn.modulate
	var tw := create_tween()
	tw.tween_property(btn, "modulate", Color(1.6, 1.35, 0.85, 1.0), 0.12)
	tw.tween_property(btn, "modulate", warna_akhir, 0.35)


func _perbarui_badge_pasif_lawan() -> void:
	for s: Dictionary in _slot_pasif_lawan:
		var badge: Label = s.get("badge", null)
		var btn: Button = s.get("button", null)
		var item: ItemData = s.get("item_data", null)
		if not is_instance_valid(badge) or not is_instance_valid(btn) or item == null:
			continue
		var teks: String = ""
		var terpakai: bool = false
		match item.get_effect_type():
			ItemEffect.EffectType.WIN_STREAK_CROWN:
				if aturan.crown_streak_lawan > 0:
					teks = "+%d" % (aturan.crown_streak_lawan * aturan.crown_bonus_per_win_lawan)
			ItemEffect.EffectType.FAIL_STACK_DAMAGE:
				if aturan.geo_dash_stacks_lawan > 0:
					teks = "x%d" % aturan.geo_dash_stacks_lawan
			ItemEffect.EffectType.FIRST_DEFEAT_DRAW:
				terpakai = not aturan.pasif_malik_lawan_siap
				teks = "USED" if terpakai else "1X"
			ItemEffect.EffectType.REVIVE_HALF_HP:
				terpakai = not aturan.pasif_grandma_lawan_siap
				teks = "USED" if terpakai else "1X"
			ItemEffect.EffectType.TIME_MACHINE_REVIVE:
				terpakai = not aturan.pasif_time_machine_lawan_siap
				teks = "USED" if terpakai else "1X"
			ItemEffect.EffectType.CONSECUTIVE_HIT_BONUS:
				if aturan.bloodstained_stacks_lawan > 0:
					teks = "+%d%%" % int(round(float(aturan.bloodstained_stacks_lawan) * aturan.bloodstained_bonus_lawan * 100.0))
			ItemEffect.EffectType.ELECTRIC_CHAIR_REVIVE:
				terpakai = not aturan.pasif_electric_chair_lawan_siap and not aturan.electric_chair_lawan_aktif
				teks = "+50%" if aturan.electric_chair_lawan_aktif else "1X"
			ItemEffect.EffectType.BURST_RESIST_VINYL:
				if aturan.tpab_resist_accum_lawan > 0.0:
					teks = "-%d%%" % int(round(aturan.tpab_resist_accum_lawan * 100.0))
			ItemEffect.EffectType.FIRST_HIT_GUARANTEED:
				terpakai = not aturan.pasif_lightning_bottle_lawan_siap
				teks = "USED" if terpakai else "1ST"
		badge.text = teks
		btn.modulate = Color(0.45, 0.42, 0.42, 0.72) if terpakai else Color.WHITE


func _tampilkan_tooltip_slot_aktif_lawan(idx: int) -> void:
	if _tooltip_item == null or idx < 0 or idx >= _stok_item_lawan.size():
		return
	var entri: Dictionary = _stok_item_lawan[idx]
	var item: ItemData = entri.get("item_data", null)
	var btn: Button = entri.get("button", null)
	if item == null or not is_instance_valid(btn):
		return
	var catatan: String = tr("ENEMY ITEM — READY")
	var cd: int = int(entri.get("cooldown", 0))
	if bool(entri.get("used", false)):
		catatan = tr("ENEMY ITEM — USED THIS FIGHT")
	elif cd > 0:
		catatan = tr("ENEMY COOLDOWN: %d ROUND(S)") % cd
	elif item.is_healing_item():
		catatan = tr("ENEMY ONE-TIME USE")
	elif item.effect != null and item.effect.adalah_reusable():
		catatan = tr("ENEMY REUSABLE — %d ROUND COOLDOWN") % item.effect.cooldown_rounds
	_tooltip_item.tampilkan_untuk_item(item, btn, catatan)


func _tampilkan_tooltip_slot_pasif_lawan(idx: int) -> void:
	if _tooltip_item == null or idx < 0 or idx >= _slot_pasif_lawan.size():
		return
	var s: Dictionary = _slot_pasif_lawan[idx]
	var item: ItemData = s.get("item_data", null)
	var btn: Button = s.get("button", null)
	if item == null or not is_instance_valid(btn):
		return
	var catatan: String = tr("ENEMY PASSIVE")
	match item.get_effect_type():
		ItemEffect.EffectType.WIN_STREAK_CROWN:
			catatan = tr("ENEMY WIN STREAK: +%d DMG") % (aturan.crown_streak_lawan * aturan.crown_bonus_per_win_lawan)
		ItemEffect.EffectType.FAIL_STACK_DAMAGE:
			catatan = tr("ENEMY FAIL STACKS: %d (+%d%% NEXT WIN)") % [aturan.geo_dash_stacks_lawan, int(round(aturan.geo_dash_stacks_lawan * aturan.geo_dash_bonus_lawan * 100.0))]
		ItemEffect.EffectType.FIRST_DEFEAT_DRAW:
			catatan = tr("ENEMY PASSIVE — READY") if aturan.pasif_malik_lawan_siap else tr("ENEMY PASSIVE — USED")
		ItemEffect.EffectType.REVIVE_HALF_HP:
			catatan = tr("ENEMY PASSIVE — READY") if aturan.pasif_grandma_lawan_siap else tr("ENEMY PASSIVE — USED")
		ItemEffect.EffectType.TIME_MACHINE_REVIVE:
			catatan = tr("ENEMY PASSIVE — READY") if aturan.pasif_time_machine_lawan_siap else tr("ENEMY PASSIVE — USED")
	_tooltip_item.tampilkan_untuk_item(item, btn, catatan)


# ==============================================================================
# Inventory & Passives UI
# ==============================================================================

func _bangun_slot_inventory() -> void:
	for anak in baris_inventory.get_children():
		anak.queue_free()
	slot_item.clear()
	item_beranimasi.clear()

	var daftar_def: Array[Dictionary] = CombatItemCatalog.ambil_definisi_item_duel(
		GameState.ambil_item_equip(),
		GameState.id_lawan_aktif == "",
		hourglass_bonus_time
	)

	baris_inventory.custom_minimum_size.y = 82.0
	baris_inventory.alignment = BoxContainer.ALIGNMENT_BEGIN
	baris_inventory.add_theme_constant_override("separation", 10)

	if daftar_def.is_empty():
		_cek_baris_item_kosong()
		return

	for def: Dictionary in daftar_def:
		_tambah_slot_item_ke_baris(def)


func _tambah_slot_item_ke_baris(def: Dictionary) -> void:
	var kosong_lama: Node = baris_inventory.get_node_or_null("EmptyItemsLabel")
	if kosong_lama != null:
		kosong_lama.queue_free()

	var idx: int = slot_item.size()
	var item_res: ItemData = def.get("item_data", null)
	var warna_tier: Color = Color.WHITE.lerp(item_res.tier.color, 0.3) if (item_res != null and item_res.tier != null) else Color.WHITE
	var isi_slot := Vector4(9, 9, 9, 9)
	var normal_sb := _gaya_v4("slot_gear_biasa", 9, 9, 9, 9, isi_slot, warna_tier)
	var hover_sb := _gaya_v4("slot_gear_hover", 9, 9, 9, 9, isi_slot)
	var pressed_sb := _gaya_v4("slot_gear_hover", 9, 9, 9, 9, isi_slot, Color(1.2, 0.85, 0.85, 1.0))
	var disabled_sb := _gaya_v4("slot_gear_pakai", 9, 9, 9, 9, isi_slot)

	var kotak_slot := VBoxContainer.new()
	kotak_slot.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	kotak_slot.custom_minimum_size = Vector2(68, 0)
	kotak_slot.alignment = BoxContainer.ALIGNMENT_CENTER
	kotak_slot.add_theme_constant_override("separation", 3)

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(68, 68)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.focus_mode = Control.FOCUS_ALL
	btn.icon = def["icon"]
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.expand_icon = true
	btn.add_theme_stylebox_override("normal", normal_sb)
	btn.add_theme_stylebox_override("hover", hover_sb)
	btn.add_theme_stylebox_override("pressed", pressed_sb)
	btn.add_theme_stylebox_override("disabled", disabled_sb)
	btn.add_theme_stylebox_override("focus", hover_sb)
	btn.pressed.connect(_saat_slot_item_ditekan.bind(idx))
	btn.mouse_entered.connect(_tampilkan_tooltip_slot_aktif.bind(idx))
	btn.mouse_exited.connect(_sembunyikan_tooltip_item)
	btn.focus_entered.connect(_tampilkan_tooltip_slot_aktif.bind(idx))
	btn.focus_exited.connect(_sembunyikan_tooltip_item)

	var cd_badge := Label.new()
	cd_badge.name = "CooldownBadge"
	cd_badge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	cd_badge.offset_left = -30.0
	cd_badge.offset_top = -22.0
	cd_badge.offset_right = -6.0
	cd_badge.offset_bottom = -4.0
	cd_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cd_badge.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	cd_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cd_badge.visible = false
	cd_badge.add_theme_font_override("font", PIXEL_FONT)
	cd_badge.add_theme_font_size_override("font_size", 14)
	cd_badge.add_theme_color_override("font_color", WARNA_TEKS_AMBER)
	cd_badge.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.06, 1.0))
	cd_badge.add_theme_constant_override("outline_size", 3)
	btn.add_child(cd_badge)
	if item_res != null and not item_res.is_healing_item():
		_pasang_pip_durabilitas(btn, item_res, 4.0)

	var lbl := Label.new()
	lbl.text = def["short"]
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", PIXEL_FONT)
	lbl.add_theme_font_size_override("font_size", 10)
	lbl.add_theme_color_override("font_color", WARNA_TEKS_TULANG)

	kotak_slot.add_child(btn)
	kotak_slot.add_child(lbl)
	baris_inventory.add_child(kotak_slot)

	if def["sheet"] != null and int(def["frames"]) > 1:
		_pasang_animasi_item(btn, def["sheet"], int(def["frames"]))

	slot_item.append({
		"def": def,
		"slot_box": kotak_slot,
		"button": btn,
		"label": lbl,
		"cd_badge": cd_badge,
		"item_data": item_res,
		"used": false,
		"used_in_fight": false,
		"cooldown": 0,
	})


func _bangun_strip_pasif() -> void:
	if _baris_pasif == null:
		return
	for anak in _baris_pasif.get_children():
		anak.queue_free()
	slot_pasif.clear()

	var daftar_pasif: Array[ItemData] = CombatItemCatalog.ambil_daftar_pasif_duel(
		GameState.ambil_item_passive(),
		GameState.punya_kalung_malik,
		GameState.id_lawan_aktif == ""
	)
	aturan.pasang_daftar_pasif(daftar_pasif, GameState.punya_kalung_malik)

	_baris_pasif.visible = not daftar_pasif.is_empty()
	if daftar_pasif.is_empty():
		return

	var lbl_judul := Label.new()
	lbl_judul.text = tr("PASSIVES:")
	lbl_judul.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_judul.add_theme_font_override("font", PIXEL_FONT)
	lbl_judul.add_theme_font_size_override("font_size", 10)
	lbl_judul.add_theme_color_override("font_color", WARNA_TEKS_REDUP)
	_baris_pasif.add_child(lbl_judul)

	for idx in range(daftar_pasif.size()):
		var item: ItemData = daftar_pasif[idx]
		var warna_tier: Color = Color.WHITE.lerp(item.tier.color, 0.3) if item.tier != null else Color.WHITE
		var normal_sb := _gaya_v4("slot_pasif", 6, 6, 6, 6, Vector4(6, 6, 6, 6), warna_tier)
		var hover_sb := _gaya_v4("slot_pasif_aktif", 6, 6, 6, 6, Vector4(6, 6, 6, 6))

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(38, 38)
		btn.focus_mode = Control.FOCUS_ALL
		btn.icon = item.icon
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.expand_icon = true
		btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		btn.add_theme_stylebox_override("normal", normal_sb)
		btn.add_theme_stylebox_override("hover", hover_sb)
		btn.add_theme_stylebox_override("pressed", hover_sb)
		btn.add_theme_stylebox_override("focus", hover_sb)
		btn.mouse_entered.connect(_tampilkan_tooltip_slot_pasif.bind(idx))
		btn.mouse_exited.connect(_sembunyikan_tooltip_item)
		btn.focus_entered.connect(_tampilkan_tooltip_slot_pasif.bind(idx))
		btn.focus_exited.connect(_sembunyikan_tooltip_item)

		var badge := Label.new()
		badge.name = "StackBadge"
		badge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		badge.offset_left = -26.0
		badge.offset_top = -14.0
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_theme_font_override("font", PIXEL_FONT)
		badge.add_theme_font_size_override("font_size", 9)
		badge.add_theme_color_override("font_color", WARNA_TEKS_AMBER)
		btn.add_child(badge)
		_pasang_pip_durabilitas(btn, item, 3.0)

		_baris_pasif.add_child(btn)
		if item.idle_sheet != null and item.idle_frames > 1:
			_pasang_animasi_item(btn, item.idle_sheet, item.idle_frames)

		slot_pasif.append({
			"item_data": item,
			"button": btn,
			"badge": badge,
			"proc_key": _kunci_proc_pasif(item),
			"triggered_in_fight": false,
		})
	_perbarui_badge_pasif()


func _kunci_proc_pasif(item: ItemData) -> String:
	if item == null:
		return ""
	match item.get_effect_type():
		ItemEffect.EffectType.GREED_EGG: return "greed_egg"
		ItemEffect.EffectType.FIRST_DEFEAT_DRAW: return "malik_necklace"
		ItemEffect.EffectType.FAIL_STACK_DAMAGE: return "geo_dash"
		ItemEffect.EffectType.REVIVE_HALF_HP: return "grandma_recipe"
		ItemEffect.EffectType.THORNS_REFLECT: return "thorns"
		ItemEffect.EffectType.INSIDER_PEEK: return "ordal"
		ItemEffect.EffectType.WIN_STREAK_CROWN: return "crown"
		ItemEffect.EffectType.TIME_MACHINE_REVIVE: return "time_machine"
		ItemEffect.EffectType.CONSECUTIVE_HIT_BONUS: return "bloodstained_knife"
		ItemEffect.EffectType.ELECTRIC_CHAIR_REVIVE: return "electric_chair"
		ItemEffect.EffectType.BURST_RESIST_VINYL: return "tpab_vinyl"
		ItemEffect.EffectType.FIRST_HIT_GUARANTEED: return "lightning_bottle"
		ItemEffect.EffectType.INTERCEPT_ENEMY_ITEM: return "ads_trophy"
		ItemEffect.EffectType.BLOCK_REVEAL_MASK: return "sigma_mask"
	return ""


func _perbarui_badge_pasif() -> void:
	var ada_tersisa: bool = false
	for s: Dictionary in slot_pasif:
		if bool(s.get("removed", false)):
			continue
		var badge: Label = s["badge"]
		var btn: Button = s["button"]
		if not is_instance_valid(badge) or not is_instance_valid(btn):
			continue
		var item: ItemData = s["item_data"]
		var teks: String = ""
		var terpakai: bool = false
		match item.get_effect_type():
			ItemEffect.EffectType.WIN_STREAK_CROWN:
				if aturan.crown_streak > 0:
					teks = "+%d" % (aturan.crown_streak * aturan.crown_bonus_per_win)
			ItemEffect.EffectType.FAIL_STACK_DAMAGE:
				if aturan.geo_dash_stacks > 0:
					teks = "x%d" % aturan.geo_dash_stacks
			ItemEffect.EffectType.FIRST_DEFEAT_DRAW:
				terpakai = not aturan.pasif_malik_siap
				teks = "1X"
			ItemEffect.EffectType.REVIVE_HALF_HP:
				terpakai = not aturan.pasif_grandma_siap
				teks = "1X"
			ItemEffect.EffectType.TIME_MACHINE_REVIVE:
				terpakai = not aturan.pasif_time_machine_siap
				teks = "1X"
			ItemEffect.EffectType.CONSECUTIVE_HIT_BONUS:
				if aturan.bloodstained_stacks > 0:
					teks = "+%d%%" % int(round(float(aturan.bloodstained_stacks) * aturan.bloodstained_bonus_per_hit * 100.0))
			ItemEffect.EffectType.ELECTRIC_CHAIR_REVIVE:
				terpakai = not aturan.pasif_electric_chair_siap and not aturan.electric_chair_aktif
				teks = "+50%" if aturan.electric_chair_aktif else "1X"
			ItemEffect.EffectType.BURST_RESIST_VINYL:
				if aturan.tpab_resist_accum > 0.0:
					teks = "-%d%%" % int(round(aturan.tpab_resist_accum * 100.0))
			ItemEffect.EffectType.FIRST_HIT_GUARANTEED:
				terpakai = not aturan.pasif_lightning_bottle_siap
				teks = "1ST"
			ItemEffect.EffectType.INTERCEPT_ENEMY_ITEM:
				teks = "CD %d" % aturan.ads_trophy_cooldown if aturan.ads_trophy_cooldown > 0 else "RDY"
			ItemEffect.EffectType.BLOCK_REVEAL_MASK:
				teks = "CD %d" % aturan.sigma_mask_cooldown if aturan.sigma_mask_cooldown > 0 else "RDY"
		if terpakai:
			_hapus_slot_pasif_terpakai(s)
		else:
			ada_tersisa = true
			badge.text = teks
			btn.modulate = Color.WHITE
	if _baris_pasif != null and is_instance_valid(_baris_pasif) and not ada_tersisa:
		_baris_pasif.visible = false


func _hapus_slot_pasif_terpakai(s: Dictionary) -> void:
	s["removed"] = true
	var btn: Button = s.get("button", null)
	if not is_instance_valid(btn):
		return
	_sembunyikan_tooltip_item()
	btn.disabled = true
	btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.focus_mode = Control.FOCUS_NONE
	btn.pivot_offset = btn.size * 0.5
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(btn, "modulate", Color(1.5, 1.25, 0.75, 0.0), 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(btn, "scale", Vector2(0.45, 0.45), 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(btn):
			btn.queue_free()
	)


func _kilat_pasif(kunci_proc: String) -> void:
	for s: Dictionary in slot_pasif:
		if s["proc_key"] != kunci_proc:
			continue
		s["triggered_in_fight"] = true
		var btn: Button = s["button"]
		if is_instance_valid(btn):
			_pop_kontrol(btn)
			var sb_lama: StyleBox = btn.get_theme_stylebox("normal")
			btn.add_theme_stylebox_override("normal", btn.get_theme_stylebox("hover"))
			get_tree().create_timer(0.6).timeout.connect(func() -> void:
				if is_instance_valid(btn):
					btn.add_theme_stylebox_override("normal", sb_lama)
			)
			var tw := create_tween()
			tw.tween_property(btn, "modulate", Color(1.5, 1.35, 0.85, 1.0), 0.08)
			tw.tween_property(btn, "modulate", Color.WHITE, 0.25)
		var item_res: ItemData = s.get("item_data", null)
		if item_res != null:
			tampilkan_penggunaan_item(item_res, true, true)


func _pasang_pip_durabilitas(btn: Button, item: ItemData, tinggi_pip: float = 4.0) -> void:
	var maks: int = maxi(1, item.max_durability)
	var sisa: int = item.get_durability()
	var baris := HBoxContainer.new()
	baris.name = "DurabilityPips"
	baris.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	baris.offset_left = 8.0
	baris.offset_right = -8.0
	baris.offset_top = -(tinggi_pip + 5.0)
	baris.offset_bottom = -5.0
	baris.alignment = BoxContainer.ALIGNMENT_CENTER
	baris.add_theme_constant_override("separation", 3)
	baris.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var warna_isi: Color = Color("#5ed47a") if sisa >= 3 else (Color("#e8b84b") if sisa == 2 else Color("#e05252"))
	var warna_kosong := Color(0.16, 0.14, 0.14, 0.78)
	for p in range(maks):
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(8.0, tinggi_pip)
		pip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pip.color = warna_isi if p < sisa else warna_kosong
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		baris.add_child(pip)
	btn.add_child(baris)


func _tampilkan_tooltip_slot_aktif(idx: int) -> void:
	if _tooltip_item == null or idx < 0 or idx >= slot_item.size():
		return
	var s: Dictionary = slot_item[idx]
	var item: ItemData = s.get("item_data", null)
	var btn: Button = s.get("button", null)
	if item == null or not is_instance_valid(btn):
		return
	var catatan: String = ""
	var dur_teks: String = tr("DURABILITY: %d/%d") % [item.get_durability(), maxi(1, item.max_durability)]
	if item.is_healing_item():
		catatan = tr("ONE-TIME USE")
	elif s["used"]:
		catatan = tr("USED THIS FIGHT — %s") % dur_teks
	else:
		var cd: int = int(s.get("cooldown", 0))
		if cd > 0:
			catatan = tr("COOLDOWN: %d ROUND(S) — %s") % [cd, dur_teks]
		elif item.effect != null and item.effect.adalah_reusable():
			catatan = tr("CD: %dR — %s") % [item.effect.cooldown_rounds, dur_teks]
		elif maxi(1, item.max_durability) <= 1:
			catatan = tr("ONE-TIME USE")
		else:
			catatan = tr("1 USE/FIGHT — %s") % dur_teks
	_tooltip_item.tampilkan_untuk_item(item, btn, catatan)


func _tampilkan_tooltip_slot_pasif(idx: int) -> void:
	if _tooltip_item == null or idx < 0 or idx >= slot_pasif.size():
		return
	var s: Dictionary = slot_pasif[idx]
	if bool(s.get("removed", false)):
		return
	var item: ItemData = s.get("item_data", null)
	var btn: Button = s.get("button", null)
	if item == null or not is_instance_valid(btn):
		return
	var catatan: String = _catatan_status_pasif(item)
	_tooltip_item.tampilkan_untuk_item(item, btn, catatan)


func _catatan_status_pasif(item: ItemData) -> String:
	var dur_teks: String = tr("DURABILITY: %d/%d") % [item.get_durability(), maxi(1, item.max_durability)]
	var base: String = tr("ACTIVE PASSIVE")
	match item.get_effect_type():
		ItemEffect.EffectType.WIN_STREAK_CROWN:
			base = tr("WIN STREAK: +%d DMG") % (aturan.crown_streak * aturan.crown_bonus_per_win)
		ItemEffect.EffectType.FAIL_STACK_DAMAGE:
			base = tr("FAIL STACKS: %d (+%d%% NEXT WIN)") % [aturan.geo_dash_stacks, int(round(aturan.geo_dash_stacks * aturan.geo_dash_bonus_per_fail * 100.0))]
		ItemEffect.EffectType.FIRST_DEFEAT_DRAW:
			base = tr("READY — TRIGGERS ONCE") if aturan.pasif_malik_siap else tr("USED THIS FIGHT")
		ItemEffect.EffectType.REVIVE_HALF_HP:
			base = tr("READY — TRIGGERS ONCE") if aturan.pasif_grandma_siap else tr("USED THIS FIGHT")
		ItemEffect.EffectType.TIME_MACHINE_REVIVE:
			base = tr("READY — TRIGGERS ONCE") if aturan.pasif_time_machine_siap else tr("USED THIS FIGHT")
	return "%s — %s" % [base, dur_teks]


func _sembunyikan_tooltip_item() -> void:
	if _tooltip_item != null:
		_tooltip_item.sembunyikan()


func _pasang_animasi_item(btn: Button, sheet: Texture2D, jumlah_frame: int) -> void:
	var lebar_frame: float = sheet.get_width() / float(jumlah_frame)
	var tinggi_frame: float = sheet.get_height()
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = Rect2(0.0, 0.0, lebar_frame, tinggi_frame)
	btn.icon = atlas
	item_beranimasi.append({
		"button": btn,
		"atlas": atlas,
		"frame_count": jumlah_frame,
		"frame_w": lebar_frame,
		"frame_h": tinggi_frame,
		"frame": 0,
		"timer": 0.0,
	})


func _perbarui_animasi_item(delta: float) -> void:
	if item_anim_fps <= 0.0:
		return
	var durasi_frame: float = 1.0 / item_anim_fps
	for i in range(item_beranimasi.size() - 1, -1, -1):
		var data: Dictionary = item_beranimasi[i]
		if not is_instance_valid(data["button"]):
			item_beranimasi.remove_at(i)
			continue
		var btn: Button = data["button"]
		var atlas: AtlasTexture = data["atlas"]
		if btn.disabled:
			if data["frame"] != 0:
				data["frame"] = 0
				data["timer"] = 0.0
				atlas.region = Rect2(0.0, 0.0, data["frame_w"], data["frame_h"])
			continue
		data["timer"] += delta
		if data["timer"] >= durasi_frame:
			data["timer"] -= durasi_frame
			data["frame"] = (data["frame"] + 1) % data["frame_count"]
			atlas.region = Rect2(data["frame"] * data["frame_w"], 0.0, data["frame_w"], data["frame_h"])


func _atur_tombol_item_aktif(aktif: bool) -> void:
	for slot in slot_item:
		if not is_instance_valid(slot["button"]):
			continue
		var btn: Button = slot["button"]
		var cd: int = int(slot.get("cooldown", 0))
		btn.disabled = (not aktif) or slot["used"] or cd > 0


func _reset_label_item() -> void:
	for slot in slot_item:
		if slot["used"]:
			continue
		var cd: int = int(slot.get("cooldown", 0))
		var cd_badge: Label = slot.get("cd_badge", null)
		if is_instance_valid(cd_badge):
			cd_badge.visible = cd > 0
			cd_badge.text = str(cd) if cd > 0 else ""
		if is_instance_valid(slot["label"]):
			slot["label"].text = slot["def"]["short"]
			slot["label"].add_theme_color_override("font_color", WARNA_TEKS_TULANG)


func _tentukan_set_lengan() -> void:
	var id_pemain: String = GameState.karakter_aktif if GameState.karakter_aktif != "" else "iman"
	var id_lawan: String = _id_karakter_lawan()
	_set_lengan_pemain = SET_LENGAN.get(id_pemain, SET_LENGAN["iman"])
	_set_lengan_lawan = SET_LENGAN.get(id_lawan, SET_LENGAN["cataclysm"])
	_pasang_portrait_karakter(id_pemain, true)
	_pasang_portrait_karakter(id_lawan, false)


func _id_karakter_lawan() -> String:
	if GameState.karakter_lawan_aktif != "":
		return GameState.karakter_lawan_aktif
	if GameState.tipe_lawan_aktif in ["miniboss", "final_boss"]:
		var bos: String = GameState.bos_aktif()
		if bos != "":
			return bos
	if default_opponent_id != "" and default_opponent_id != "deus":
		return default_opponent_id
	if _lawan_normal_acak == "":
		var kandidat: Array[String] = []
		for id_k: String in LAWAN_NORMAL_ACAK:
			if id_k != GameState.karakter_aktif:
				kandidat.append(id_k)
		if kandidat.is_empty():
			kandidat = LAWAN_NORMAL_ACAK.duplicate()
		_lawan_normal_acak = kandidat[randi() % kandidat.size()]
	return _lawan_normal_acak


func _pasang_portrait_karakter(id_karakter: String, adalah_pemain: bool) -> void:
	var id_efektif: String = id_karakter
	var tex: Texture2D = null
	if id_efektif == "deus" and not _deus_fase2_aktif and ResourceLoader.exists(DEUS_PORTRAIT_P1_PATH):
		tex = load(DEUS_PORTRAIT_P1_PATH) as Texture2D
	if tex == null:
		tex = GameState.portrait_karakter(id_efektif, "fight")
	if tex == null:
		id_efektif = "iman" if adalah_pemain else "cataclysm"
		tex = GameState.portrait_karakter(id_efektif, "fight")
	var target_rect: TextureRect = portrait_pemain if adalah_pemain else portrait_lawan
	var flip_dasar: bool = GameState.portrait_hadap_kiri(id_efektif, "fight")
	target_rect.flip_h = ((not adalah_pemain) != flip_dasar)
	if adalah_pemain:
		_sheet_portrait_pemain = null
		_frame_portrait_pemain = 0
		_waktu_portrait_pemain = 0.0
		_frames_portrait_pemain.clear()
		_fps_portrait_pemain = 0.0
	else:
		_sheet_portrait_lawan = null
		_frame_portrait_lawan = 0
		_waktu_portrait_lawan = 0.0
		_frames_portrait_lawan.clear()
		_fps_portrait_lawan = 0.0
	if tex == null:
		target_rect.texture = null
		return
	if tex.get_width() == 128 and tex.get_height() == 128:
		if adalah_pemain:
			_sheet_portrait_pemain = tex
			_frames_portrait_pemain = PORTRAIT_GRID_2X2_FRAMES.duplicate()
			_fps_portrait_pemain = DEUS_PORTRAIT_P2_FPS
			_atlas_portrait_pemain.atlas = tex
			_atlas_portrait_pemain.region = _frames_portrait_pemain[0]
			target_rect.texture = _atlas_portrait_pemain
		else:
			_sheet_portrait_lawan = tex
			_frames_portrait_lawan = PORTRAIT_GRID_2X2_FRAMES.duplicate()
			_fps_portrait_lawan = DEUS_PORTRAIT_P2_FPS
			_atlas_portrait_lawan.atlas = tex
			_atlas_portrait_lawan.region = _frames_portrait_lawan[0]
			target_rect.texture = _atlas_portrait_lawan
	elif tex.get_width() > tex.get_height():
		var h: float = float(tex.get_height())
		if adalah_pemain:
			_sheet_portrait_pemain = tex
			_atlas_portrait_pemain.atlas = tex
			_atlas_portrait_pemain.region = Rect2(0.0, 0.0, h, h)
			target_rect.texture = _atlas_portrait_pemain
		else:
			_sheet_portrait_lawan = tex
			_atlas_portrait_lawan.atlas = tex
			_atlas_portrait_lawan.region = Rect2(0.0, 0.0, h, h)
			target_rect.texture = _atlas_portrait_lawan
	else:
		target_rect.texture = tex


func _pasang_portrait_deus_fase2() -> void:
	if not ResourceLoader.exists(DEUS_PORTRAIT_P2_PATH):
		return
	var tex: Texture2D = load(DEUS_PORTRAIT_P2_PATH) as Texture2D
	if tex == null:
		return
	_sheet_portrait_lawan = tex
	_frames_portrait_lawan = DEUS_PORTRAIT_P2_FRAMES.duplicate()
	_fps_portrait_lawan = DEUS_PORTRAIT_P2_FPS
	_frame_portrait_lawan = 0
	_waktu_portrait_lawan = 0.0
	_atlas_portrait_lawan.atlas = tex
	_atlas_portrait_lawan.region = _frames_portrait_lawan[0]
	portrait_lawan.texture = _atlas_portrait_lawan
	portrait_lawan.flip_h = true


func _perbarui_animasi_portrait(delta: float) -> void:
	if _sheet_portrait_pemain != null:
		_waktu_portrait_pemain += delta
		if not _frames_portrait_pemain.is_empty() and _fps_portrait_pemain > 0.0:
			var durasi_grid_p: float = 1.0 / _fps_portrait_pemain
			if _waktu_portrait_pemain >= durasi_grid_p:
				_waktu_portrait_pemain -= durasi_grid_p
				_frame_portrait_pemain = (_frame_portrait_pemain + 1) % _frames_portrait_pemain.size()
				_atlas_portrait_pemain.region = _frames_portrait_pemain[_frame_portrait_pemain]
		else:
			var jumlah_p: int = floori(float(_sheet_portrait_pemain.get_width()) / _sheet_portrait_pemain.get_height())
			var durasi_p: float = KotakDialog.DURASI_PORTRAIT[_frame_portrait_pemain % KotakDialog.DURASI_PORTRAIT.size()]
			if _waktu_portrait_pemain >= durasi_p and jumlah_p > 0:
				_waktu_portrait_pemain -= durasi_p
				_frame_portrait_pemain = (_frame_portrait_pemain + 1) % jumlah_p
				var hp_h: float = float(_sheet_portrait_pemain.get_height())
				_atlas_portrait_pemain.region = Rect2(_frame_portrait_pemain * hp_h, 0.0, hp_h, hp_h)

	if _sheet_portrait_lawan != null:
		_waktu_portrait_lawan += delta
		if not _frames_portrait_lawan.is_empty() and _fps_portrait_lawan > 0.0:
			var durasi_grid: float = 1.0 / _fps_portrait_lawan
			if _waktu_portrait_lawan >= durasi_grid:
				_waktu_portrait_lawan -= durasi_grid
				_frame_portrait_lawan = (_frame_portrait_lawan + 1) % _frames_portrait_lawan.size()
				_atlas_portrait_lawan.region = _frames_portrait_lawan[_frame_portrait_lawan]
		else:
			var jumlah_l: int = floori(float(_sheet_portrait_lawan.get_width()) / _sheet_portrait_lawan.get_height())
			var durasi_l: float = KotakDialog.DURASI_PORTRAIT[_frame_portrait_lawan % KotakDialog.DURASI_PORTRAIT.size()]
			if _waktu_portrait_lawan >= durasi_l and jumlah_l > 0:
				_waktu_portrait_lawan -= durasi_l
				_frame_portrait_lawan = (_frame_portrait_lawan + 1) % jumlah_l
				var hl_h: float = float(_sheet_portrait_lawan.get_height())
				_atlas_portrait_lawan.region = Rect2(_frame_portrait_lawan * hl_h, 0.0, hl_h, hl_h)


func _perbarui_animasi_lengan(delta: float) -> void:
	var durasi_frame: float = 1.0 / LENGAN_ANIM_FPS
	if _sheet_lengan_pemain != null:
		_waktu_lengan_pemain += delta
		var jumlah_p: int = floori(float(_sheet_lengan_pemain.get_width()) / LENGAN_FRAME_W)
		if _waktu_lengan_pemain >= durasi_frame and jumlah_p > 1:
			_waktu_lengan_pemain -= durasi_frame
			_frame_lengan_pemain = (_frame_lengan_pemain + 1) % jumlah_p
			_atlas_lengan_pemain.region = Rect2(_frame_lengan_pemain * LENGAN_FRAME_W, 0.0, LENGAN_FRAME_W, float(_sheet_lengan_pemain.get_height()))
	if _sheet_lengan_lawan != null:
		_waktu_lengan_lawan += delta
		var jumlah_l: int = floori(float(_sheet_lengan_lawan.get_width()) / LENGAN_FRAME_W)
		if _waktu_lengan_lawan >= durasi_frame and jumlah_l > 1:
			_waktu_lengan_lawan -= durasi_frame
			_frame_lengan_lawan = (_frame_lengan_lawan + 1) % jumlah_l
			_atlas_lengan_lawan.region = Rect2(_frame_lengan_lawan * LENGAN_FRAME_W, 0.0, LENGAN_FRAME_W, float(_sheet_lengan_lawan.get_height()))


func _pasang_tekstur_lengan(pilihan: int, adalah_pemain: bool) -> void:
	var tex: Texture2D = _pilihan_ke_tekstur_lengan(pilihan, adalah_pemain)
	var target_lengan: TextureRect = lengan_pemain if adalah_pemain else lengan_lawan
	var target_outline: TextureRect = outline_pemain if adalah_pemain else outline_lawan
	var adalah_sheet: bool = tex != null and tex.get_width() > int(LENGAN_FRAME_W)
	var boleh_anim: bool = (not adalah_pemain) and _deus_fase2_aktif and adalah_sheet
	if adalah_pemain:
		_sheet_lengan_pemain = tex if boleh_anim else null
		_frame_lengan_pemain = 0
		_waktu_lengan_pemain = 0.0
	else:
		_sheet_lengan_lawan = tex if boleh_anim else null
		_frame_lengan_lawan = 0
		_waktu_lengan_lawan = 0.0
	if adalah_sheet:
		var atlas: AtlasTexture = _atlas_lengan_pemain if adalah_pemain else _atlas_lengan_lawan
		atlas.atlas = tex
		atlas.region = Rect2(0.0, 0.0, LENGAN_FRAME_W, float(tex.get_height()))
		target_lengan.texture = atlas
		target_outline.texture = atlas
	else:
		target_lengan.texture = tex
		target_outline.texture = tex


func mulai_pertandingan() -> void:
	_generasi_match += 1
	_deus_fase2_aktif = false
	_lawan_normal_acak = ""
	_sedang_transisi_fase2 = false
	_durabilitas_sudah_dikonsumsi = false
	_sheet_lengan_pemain = null
	_sheet_lengan_lawan = null
	timer_ronde.stop()
	timer_reset.stop()
	_reset_tween_lengan()
	if _tween_hit != null and _tween_hit.is_running():
		_tween_hit.kill()
	_tween_hit = null
	_intensitas_guncang = 0.0
	_kilat_damage = 0.0
	_detik_terakhir = -1
	layout_utama.position = Vector2.ZERO
	var mat := latar_arena.material as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("damage_flash", 0.0)
	for side_name: String in [ItemUseFx.nama_node_sisi(true), ItemUseFx.nama_node_sisi(false), ItemUseFx.NAMA_NODE]:
		var fx_lama: Node = panggung_arena.get_node_or_null(side_name)
		if fx_lama != null:
			fx_lama.queue_free()

	_sig_status_pemain = ""
	_sig_status_lawan = ""
	if GameState.id_lawan_aktif != "":
		GameState.catat_pertarungan_dimulai()
	_tentukan_set_lengan()
	var hp_maks_efektif: int = GameState.ambil_max_hp_pemain(max_hp)
	var hp_awal_efektif: int = GameState.ambil_hp_pemain_run(max_hp) if GameState.id_lawan_aktif != "" else hp_maks_efektif
	aturan.reset_pertandingan(hp_maks_efektif, base_damage, max_hp, hp_awal_efektif)
	aturan.fase2_bos_aktif = false
	_siapkan_stok_item_lawan()

	_fase_ayun = 0.0
	_kecepatan_ayun = 4.5
	_amplitudo_ayun = 0.0
	banner_hasil.modulate.a = 1.0
	label_status_item.modulate.a = 1.0
	overlay_selesai.visible = false
	_sembunyikan_tooltip_item()

	_bangun_slot_inventory()
	_bangun_strip_pasif()
	_bangun_ui_item_lawan()
	_perbarui_ui_hp(true)
	_reset_label_item()
	mulai_ronde(true)


func mulai_ronde(putar_intro: bool = false) -> void:
	_reset_tween_lengan()
	aturan.mulai_ronde_baru()
	for s: Dictionary in slot_item:
		var cd: int = int(s.get("cooldown", 0))
		if cd > 0:
			s["cooldown"] = cd - 1
	for s_ai: Dictionary in _stok_item_lawan:
		var cd_ai: int = int(s_ai.get("cooldown", 0))
		if cd_ai > 0:
			s_ai["cooldown"] = cd_ai - 1
	_perbarui_ui_item_lawan()
	_detik_terakhir = -1
	_offset_lengan_pemain = Vector2.ZERO
	_offset_lengan_lawan = Vector2.ZERO
	_rotasi_lengan_pemain = 0.0
	_rotasi_lengan_lawan = 0.0

	_reset_hud_ronde()

	var info_awal: Dictionary = aturan.proses_awal_ronde()
	if bool(info_awal["bleed_terjadi"]):
		if int(info_awal["bleed_dmg"]) > 0:
			GameState.catat_pemain_beri_damage()
		_perbarui_ui_hp()
		label_status_item.text = tr("BLEED TICKS! ENEMY -%d HP") % int(info_awal["bleed_dmg"])
		label_status_item.add_theme_color_override("font_color", WARNA_TEKS_DARAH)
		_spawn_teks_tempur(false, "%s -%d" % [tr("BLEED"), int(info_awal["bleed_dmg"])], WARNA_TEKS_DARAH, 20)
		_picu_efek_hit(false, 8.0)
		if str(info_awal.get("lawan_revived_by", "")) != "":
			_kilat_pasif_lawan(str(info_awal["lawan_revived_by"]))
			_perbarui_ui_hp()
		elif aturan.hp_lawan <= 0:
			_akhiri_pertandingan(true)
			return

	if bool(info_awal["bleed_pemain_terjadi"]):
		_perbarui_ui_hp()
		label_status_item.text = tr("BLEEDING! YOU -%d HP") % int(info_awal["bleed_pemain_dmg"])
		label_status_item.add_theme_color_override("font_color", WARNA_TEKS_DARAH)
		_spawn_teks_tempur(true, "%s -%d" % [tr("BLEED"), int(info_awal["bleed_pemain_dmg"])], WARNA_TEKS_DARAH, 20)
		_picu_efek_hit(true, 8.0)
		if str(info_awal["revived_by"]) != "":
			_kilat_pasif(str(info_awal["revived_by"]))
			_perbarui_badge_pasif()
		elif aturan.hp_pemain <= 0:
			_akhiri_pertandingan(false)
			return

	if bool(info_awal["sakit_perut_terjadi"]):
		_perbarui_ui_hp()
		label_status_item.text = tr("STOMACH ACHE! -%d HP") % int(info_awal["sakit_perut_dmg"])
		label_status_item.add_theme_color_override("font_color", WARNA_TEKS_DARAH)
		_spawn_teks_tempur(true, "-%d HP" % int(info_awal["sakit_perut_dmg"]), WARNA_TEKS_DARAH, 18)
		if str(info_awal["revived_by"]) != "":
			_kilat_pasif(str(info_awal["revived_by"]))
			_perbarui_badge_pasif()
		elif aturan.hp_pemain <= 0:
			_akhiri_pertandingan(false)
			return

	if bool(info_awal["ordal_peek"]):
		_tampilkan_intip_lawan(tr("ORDAL'S PHONE! ENEMY CHOSE %s") % tr(CombatRules.pilihan_ke_nama(aturan.pilihan_lawan)))
		_kilat_pasif("ordal")

	if bool(info_awal.get("sigma_blocked_peek", false)):
		_kilat_pasif("sigma_mask")
		_perbarui_badge_pasif()
		label_status_item.text = tr("SIGMA MASK! BLOCKED ENEMY HAND REVEAL!")
		label_status_item.add_theme_color_override("font_color", WARNA_TEKS_AMBER)

	if bool(info_awal.get("ordal_lawan_peek", false)):
		_kilat_pasif_lawan("ordal")

	_perbarui_status_pills()

	var durasi_ronde: int = _durasi_ronde_aktif()
	label_hitung_mundur.text = str(durasi_ronde)
	label_hitung_mundur.add_theme_color_override("font_color", WARNA_TEKS_TULANG)

	if putar_intro:
		for btn in _tombol_pilihan:
			btn.disabled = true
		_atur_tombol_item_aktif(false)
		_perbarui_tombol_kunci(false)
		_putar_intro_duel()
	else:
		_mulai_hitung_mundur_ronde()


func _reset_hud_ronde() -> void:
	_pasang_tekstur_lengan(CombatRules.Pilihan.BATU, true)
	_pasang_tekstur_lengan(CombatRules.Pilihan.BATU, false)
	lengan_pemain.self_modulate = Color.WHITE
	lengan_lawan.self_modulate = WARNA_LENGAN_LAWAN
	outline_pemain.visible = false
	outline_lawan.visible = false

	label_ronde.text = tr("ROUND %d") % aturan.nomor_ronde
	ikon_gelembung_pemain.texture = IKON_TIDAK_DIKETAHUI
	label_gelembung_pemain.text = "..."
	label_gelembung_pemain.add_theme_color_override("font_color", WARNA_TEKS_REDUP)
	gelembung_pemain.add_theme_stylebox_override("panel", _sb_gelembung_normal)

	ikon_gelembung_lawan.texture = IKON_TIDAK_DIKETAHUI
	label_gelembung_lawan.text = "???"
	label_gelembung_lawan.add_theme_color_override("font_color", WARNA_TEKS_AMBER)
	gelembung_lawan.add_theme_stylebox_override("panel", _sb_gelembung_normal)
	_posisikan_baris_portrait_lawan.call_deferred()

	banner_hasil.text = ""
	_atur_banner_hasil("")
	_atur_waktu_genting(false)
	bar_waktu.value = 100.0
	banner_hasil.modulate.a = 1.0
	label_status_item.text = ""
	label_status_item.modulate.a = 1.0
	badge_intip.text = ""
	badge_intip.visible = false

	_sorot_pilihan_terpilih(-1)
	_perbarui_tombol_kunci(false)
	_reset_label_item()


func _durasi_ronde_aktif() -> int:
	return first_round_time if aturan.nomor_ronde <= 1 else round_time


func _henti_pulse_kunci() -> void:
	if _tween_kunci_pulse != null and _tween_kunci_pulse.is_valid():
		_tween_kunci_pulse.kill()
	_tween_kunci_pulse = null
	if is_instance_valid(tombol_kunci):
		tombol_kunci.modulate = Color.WHITE


func _perbarui_tombol_kunci(tampil: bool = true) -> void:
	var boleh_tampil: bool = tampil and aturan.fase == CombatRules.Fase.MEMILIH
	var siap_kunci: bool = boleh_tampil and not aturan.pilihan_pemain_multi.is_empty()
	tombol_kunci.visible = boleh_tampil
	tombol_kunci.disabled = not siap_kunci
	if siap_kunci:
		if _tween_kunci_pulse == null or not _tween_kunci_pulse.is_valid():
			_tween_kunci_pulse = create_tween().set_loops()
			_tween_kunci_pulse.tween_property(tombol_kunci, "modulate", Color(1.22, 1.12, 0.86, 1.0), 0.45).set_trans(Tween.TRANS_SINE)
			_tween_kunci_pulse.tween_property(tombol_kunci, "modulate", Color.WHITE, 0.45).set_trans(Tween.TRANS_SINE)
	else:
		_henti_pulse_kunci()


func _saat_kunci_ditekan() -> void:
	if not aturan.bisa_terima_input() or aturan.pilihan_pemain_multi.is_empty():
		return
	Sfx.mainkan("duel_pilih_tangan", 0.0, 0.05)
	timer_ronde.stop()
	_saat_timer_ronde_habis()


func _mulai_hitung_mundur_ronde() -> void:
	if aturan.fase == CombatRules.Fase.SELESAI:
		return
	_proses_giliran_item_lawan()
	_perbarui_status_pills()
	if aturan.fase == CombatRules.Fase.SELESAI:
		return
	aturan.fase = CombatRules.Fase.MEMILIH
	for btn in _tombol_pilihan:
		btn.disabled = false
	_atur_tombol_item_aktif(true)
	var durasi_ronde: int = _durasi_ronde_aktif()
	_durasi_ronde_sekarang = float(durasi_ronde)
	timer_ronde.wait_time = durasi_ronde
	timer_ronde.start()
	_detik_terakhir = durasi_ronde
	label_hitung_mundur.text = str(durasi_ronde)
	_perbarui_tombol_kunci(true)


func _saat_pilihan_ditekan(pilihan: int) -> void:
	if not aturan.bisa_terima_input():
		return
	if not aturan.pilih_tangan_pemain(pilihan):
		return
	Sfx.mainkan("duel_pilih_tangan", 0.0, 0.05)
	if aturan.pilihan_pemain_multi.is_empty():
		ikon_gelembung_pemain.texture = IKON_TIDAK_DIKETAHUI
		label_gelembung_pemain.text = "..."
		label_gelembung_pemain.add_theme_color_override("font_color", WARNA_TEKS_REDUP)
		gelembung_pemain.add_theme_stylebox_override("panel", _sb_gelembung_normal)
	else:
		ikon_gelembung_pemain.texture = _pilihan_ke_ikon(aturan.pilihan_pemain_multi[0])
		var nama_bagian: Array[String] = []
		for p: int in aturan.pilihan_pemain_multi:
			nama_bagian.append(tr(CombatRules.pilihan_ke_nama(p)))
		label_gelembung_pemain.text = " + ".join(nama_bagian)
		label_gelembung_pemain.add_theme_color_override("font_color", WARNA_TEKS_TULANG)
		gelembung_pemain.add_theme_stylebox_override("panel", _sb_gelembung_aktif)
	_sorot_pilihan_terpilih(aturan.pilihan_pemain)
	_perbarui_tombol_kunci(true)
	_pop_kontrol(gelembung_pemain)


func _tampilkan_intip_lawan(pesan_status: String) -> void:
	ikon_gelembung_lawan.texture = _pilihan_ke_ikon(aturan.pilihan_lawan)
	label_gelembung_lawan.text = tr(CombatRules.pilihan_ke_nama(aturan.pilihan_lawan))
	label_gelembung_lawan.add_theme_color_override("font_color", WARNA_TEKS_AMBER)
	gelembung_lawan.add_theme_stylebox_override("panel", _sb_gelembung_intip)
	_posisikan_baris_portrait_lawan.call_deferred()
	_pop_kontrol(gelembung_lawan)
	label_status_item.text = pesan_status
	label_status_item.add_theme_color_override("font_color", WARNA_TEKS_AMBER)


func _saat_slot_item_ditekan(idx: int) -> void:
	if idx < 0 or idx >= slot_item.size():
		return
	var slot: Dictionary = slot_item[idx]
	if slot["used"] or int(slot.get("cooldown", 0)) > 0 or not aturan.bisa_terima_input():
		return

	var res_item: ItemData = slot.get("item_data", null)
	if res_item == null or res_item.effect == null:
		return

	if res_item.get_effect_type() == ItemEffect.EffectType.TYPING_QTE_INSTAKILL:
		if GameState.tipe_lawan_aktif in ["miniboss", "final_boss", "malik"]:
			label_status_item.text = tr("MECHANICAL KEYBOARD DOESN'T WORK ON BOSSES!")
			label_status_item.add_theme_color_override("font_color", WARNA_TEKS_DARAH)
			return
		_sembunyikan_tooltip_item()
		slot["used"] = true
		slot["button"].disabled = true
		GameState.pakai_item_equip(res_item)
		_animasi_hapus_slot(slot)
		var durasi_qte: float = res_item.effect.value if res_item.effect.value > 0.0 else 1.0
		_buka_qte_keyboard(durasi_qte)
		return

	var hasil: Dictionary = aturan.terapkan_efek_aktif(res_item.effect)
	if not bool(hasil.get("ok", false)):
		return

	_sembunyikan_tooltip_item()
	var warna_teks: Color = _warna_dari_kunci(str(hasil.get("warna", "amber")))
	slot["label"].text = str(hasil.get("label_text", "USED"))
	slot["label"].add_theme_color_override("font_color", warna_teks)
	label_status_item.text = str(hasil.get("status_text", ""))
	label_status_item.add_theme_color_override("font_color", warna_teks)

	if hasil.has("tint_lengan"):
		lengan_pemain.self_modulate = hasil["tint_lengan"]

	var bonus_waktu: int = int(hasil.get("timer_bonus", 0))
	if bonus_waktu > 0:
		var waktu_baru: float = timer_ronde.time_left + bonus_waktu
		_durasi_ronde_sekarang = maxf(_durasi_ronde_sekarang, waktu_baru)
		timer_ronde.start(waktu_baru)
		_pop_kontrol(panel_hitung_mundur)

	var penalti_hp: int = int(hasil.get("max_hp_penalty", 0))
	if penalti_hp > 0:
		GameState.kurangi_max_hp_run(penalti_hp)

	if bool(hasil.get("update_hp", false)):
		var delta_hp_p: int = aturan.hp_pemain - int(round(bar_hp_pemain.value))
		_perbarui_ui_hp()
		_pop_kontrol(bar_hp_pemain)
		if delta_hp_p > 0:
			_spawn_teks_tempur(true, "+%d HP" % delta_hp_p, WARNA_TEKS_HEAL, 20)
		elif delta_hp_p < 0:
			_spawn_teks_tempur(true, "%d HP" % delta_hp_p, WARNA_TEKS_DARAH, 20)
	_perbarui_status_pills()

	if bool(hasil.get("mimic_hit", false)) or bool(hasil.get("self_hit", false)):
		_picu_efek_hit(true, 10.0)
		if str(hasil.get("revived_by", "")) != "":
			_kilat_pasif(str(hasil["revived_by"]))
			_perbarui_badge_pasif()
		elif aturan.hp_pemain <= 0:
			_akhiri_pertandingan(false)
			return

	var jumlah_spawn: int = int(hasil.get("spawn_items", 0))
	if jumlah_spawn > 0:
		_tambah_item_acak_lunchbox(jumlah_spawn)

	if hasil.has("locked_move"):
		var gerak_kunci: int = int(hasil["locked_move"])
		ikon_gelembung_pemain.texture = _pilihan_ke_ikon(gerak_kunci)
		label_gelembung_pemain.text = tr(CombatRules.pilihan_ke_nama(gerak_kunci))
		label_gelembung_pemain.add_theme_color_override("font_color", WARNA_TEKS_AMBER)
		gelembung_pemain.add_theme_stylebox_override("panel", _sb_gelembung_aktif)
		_sorot_pilihan_terpilih(gerak_kunci)
		for btn in _tombol_pilihan:
			btn.disabled = true
		_perbarui_tombol_kunci(true)

	tampilkan_penggunaan_item(res_item, true, false, str(hasil.get("status_text", "")))

	var adalah_sekali_pakai_permanen: bool = res_item.is_healing_item() or (not res_item.effect.adalah_reusable() and maxi(1, res_item.max_durability) <= 1)
	if adalah_sekali_pakai_permanen:
		slot["used"] = true
		slot["used_in_fight"] = false
		slot["cooldown"] = 0
		slot["button"].disabled = true
		GameState.pakai_item_equip(res_item)
		_animasi_hapus_slot(slot)
	elif res_item.effect.adalah_reusable():
		slot["used_in_fight"] = true
		var cd_val: int = maxi(1, res_item.effect.cooldown_rounds)
		slot["cooldown"] = cd_val
		slot["button"].disabled = true
		var cd_badge: Label = slot.get("cd_badge", null)
		if is_instance_valid(cd_badge):
			cd_badge.text = str(cd_val)
			cd_badge.visible = true
	else:
		slot["used"] = true
		slot["used_in_fight"] = true
		slot["cooldown"] = 0
		slot["button"].disabled = true
		slot["button"].modulate = Color(0.55, 0.52, 0.52, 1.0)
		if is_instance_valid(slot["label"]):
			slot["label"].text = tr("USED")
			slot["label"].add_theme_color_override("font_color", WARNA_TEKS_REDUP)


func _tambah_item_acak_lunchbox(jumlah: int) -> void:
	var pool: Array[ItemData] = []
	for item: ItemData in GameState.ambil_semua_item():
		if item != null and not item.is_passive() and not item.is_map_only() and item.id != "R07":
			pool.append(item)
	if pool.is_empty():
		return
	for _i in range(jumlah):
		var dipilih: ItemData = pool[randi() % pool.size()]
		GameState.tambah_item(dipilih)
		_tambah_slot_item_ke_baris(CombatItemCatalog.konversi_item_ke_def(dipilih))


func _warna_dari_kunci(kunci: String) -> Color:
	match kunci:
		"darah": return WARNA_TEKS_DARAH
		"heal": return WARNA_TEKS_HEAL
		"redup": return WARNA_TEKS_REDUP
	return WARNA_TEKS_AMBER


# ---------- Mechanical Keyboard Typing / Controller QTE ----------
func _buka_qte_keyboard(durasi_detik: float) -> void:
	_qte_aktif = true
	_qte_durasi_maks = maxf(0.5, durasi_detik)
	_qte_sisa_waktu = _qte_durasi_maks
	_qte_indeks = 0
	_qte_mode_controller = not Input.get_connected_joypads().is_empty()
	_qte_urutan.clear()

	if _qte_mode_controller:
		var panjang: int = 4
		for _i in range(panjang):
			_qte_urutan.append(_QTE_ARAH_CONTROLLER[randi() % _QTE_ARAH_CONTROLLER.size()])
	else:
		var kata: String = _QTE_KATA_KEYBOARD[randi() % _QTE_KATA_KEYBOARD.size()]
		for idx_c in range(kata.length()):
			_qte_urutan.append(kata[idx_c])

	if timer_ronde != null and not timer_ronde.is_stopped():
		timer_ronde.paused = true

	if _qte_overlay != null and is_instance_valid(_qte_overlay):
		_qte_overlay.queue_free()

	_qte_overlay = ColorRect.new()
	_qte_overlay.name = "KeyboardQTEOverlay"
	_qte_overlay.color = Color(0.05, 0.04, 0.06, 0.78)
	_qte_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_qte_overlay.z_index = 90
	add_child(_qte_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_qte_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(420, 180)
	var sb_qte := StyleBoxFlat.new()
	sb_qte.bg_color = Color(0.095, 0.082, 0.105, 0.96)
	sb_qte.border_color = WARNA_TEKS_AMBER
	sb_qte.set_border_width_all(4)
	sb_qte.border_width_top = 8
	sb_qte.set_corner_radius_all(0)
	sb_qte.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	sb_qte.shadow_offset = Vector2(6, 6)
	panel.add_theme_stylebox_override("panel", sb_qte)
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)

	var judul := Label.new()
	judul.text = tr("MECHANICAL KEYBOARD QTE!")
	judul.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	judul.add_theme_font_override("font", PIXEL_FONT)
	judul.add_theme_font_size_override("font_size", 16)
	judul.add_theme_color_override("font_color", WARNA_TEKS_AMBER)
	vbox.add_child(judul)

	_qte_label_prompt = RichTextLabel.new()
	_qte_label_prompt.bbcode_enabled = true
	_qte_label_prompt.fit_content = true
	_qte_label_prompt.scroll_active = false
	_qte_label_prompt.add_theme_font_override("normal_font", PIXEL_FONT)
	_qte_label_prompt.add_theme_font_size_override("normal_font_size", 28)
	vbox.add_child(_qte_label_prompt)

	_qte_bar_waktu = ProgressBar.new()
	_qte_bar_waktu.max_value = _qte_durasi_maks
	_qte_bar_waktu.value = _qte_sisa_waktu
	_qte_bar_waktu.show_percentage = false
	_qte_bar_waktu.custom_minimum_size = Vector2(0, 16)
	var sb_qte_fill := StyleBoxFlat.new()
	sb_qte_fill.bg_color = WARNA_TEKS_AMBER
	sb_qte_fill.set_corner_radius_all(0)
	_qte_bar_waktu.add_theme_stylebox_override("background", _sb_hp_kosong)
	_qte_bar_waktu.add_theme_stylebox_override("fill", sb_qte_fill)
	vbox.add_child(_qte_bar_waktu)

	_qte_label_hint = Label.new()
	_qte_label_hint.text = tr("PRESS D-PAD SEQUENCE!") if _qte_mode_controller else tr("TYPE THE WORD FAST!")
	_qte_label_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_qte_label_hint.add_theme_font_override("font", PIXEL_FONT)
	_qte_label_hint.add_theme_font_size_override("font_size", 11)
	_qte_label_hint.add_theme_color_override("font_color", WARNA_TEKS_REDUP)
	vbox.add_child(_qte_label_hint)

	_perbarui_tampilan_qte()
	_animasi_pop_modal.call_deferred(panel)


func _perbarui_tampilan_qte() -> void:
	if not is_instance_valid(_qte_label_prompt):
		return
	var simbol_arah: Dictionary = {"UP": "▲", "DOWN": "▼", "LEFT": "◄", "RIGHT": "►"}
	var teks: String = "[center]"
	for i in range(_qte_urutan.size()):
		var token: String = _qte_urutan[i]
		var tampil: String = simbol_arah.get(token, token) if _qte_mode_controller else token
		if i < _qte_indeks:
			teks += "[color=#7be495]%s[/color] " % tampil
		elif i == _qte_indeks:
			teks += "[color=#f5b942]%s[/color] " % tampil
		else:
			teks += "[color=#e8e2d6]%s[/color] " % tampil
	teks += "[/center]"
	_qte_label_prompt.text = teks


func _proses_input_qte(event: InputEvent) -> void:
	if not _qte_aktif or _qte_indeks >= _qte_urutan.size():
		return
	var target: String = _qte_urutan[_qte_indeks]
	if _qte_mode_controller:
		var arah: String = ""
		if event is InputEventJoypadButton and event.pressed:
			match event.button_index:
				JOY_BUTTON_DPAD_UP: arah = "UP"
				JOY_BUTTON_DPAD_DOWN: arah = "DOWN"
				JOY_BUTTON_DPAD_LEFT: arah = "LEFT"
				JOY_BUTTON_DPAD_RIGHT: arah = "RIGHT"
		elif event is InputEventKey and event.pressed and not event.echo:
			match event.keycode:
				KEY_UP, KEY_W: arah = "UP"
				KEY_DOWN, KEY_S: arah = "DOWN"
				KEY_LEFT, KEY_A: arah = "LEFT"
				KEY_RIGHT, KEY_D: arah = "RIGHT"
		if arah == "":
			return
		if arah == target:
			_qte_indeks += 1
			_perbarui_tampilan_qte()
			if _qte_indeks >= _qte_urutan.size():
				_selesaikan_qte_keyboard(true)
		else:
			_selesaikan_qte_keyboard(false)
	else:
		if not (event is InputEventKey and event.pressed and not event.echo):
			return
		var key_ev := event as InputEventKey
		if key_ev.unicode <= 0:
			return
		var huruf: String = char(key_ev.unicode).to_upper()
		if huruf == target:
			_qte_indeks += 1
			_perbarui_tampilan_qte()
			if _qte_indeks >= _qte_urutan.size():
				_selesaikan_qte_keyboard(true)
		else:
			_selesaikan_qte_keyboard(false)


func _selesaikan_qte_keyboard(berhasil: bool) -> void:
	_qte_aktif = false
	if _qte_overlay != null and is_instance_valid(_qte_overlay):
		_qte_overlay.queue_free()
		_qte_overlay = null
	if timer_ronde != null:
		timer_ronde.paused = false

	if berhasil:
		GameState.catat_pemain_beri_damage()
		aturan.hp_lawan = 0
		_perbarui_ui_hp()
		_spawn_teks_tempur(false, "KO!", WARNA_TEKS_AMBER, 28, true)
		_picu_efek_hit(false, 18.0)
		label_status_item.text = tr("MECHANICAL KEYBOARD! INSTANT KO!")
		label_status_item.add_theme_color_override("font_color", WARNA_TEKS_HEAL)
		_akhiri_pertandingan(true)
	else:
		label_status_item.text = tr("TYPING FAILED! MISSED THE QTE!")
		label_status_item.add_theme_color_override("font_color", WARNA_TEKS_DARAH)


func _animasi_hapus_slot(slot: Dictionary) -> void:
	var kotak_slot: Control = slot.get("slot_box", null)
	var btn: Button = slot.get("button", null)
	var lbl: Label = slot.get("label", null)
	if not is_instance_valid(kotak_slot) or not is_instance_valid(btn):
		return

	var gen_saat_ini := _generasi_match
	btn.disabled = true
	btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kotak_slot.pivot_offset = kotak_slot.size * 0.5
	btn.pivot_offset = btn.size * 0.5

	var warna_bakar := WARNA_TEKS_AMBER
	var res_item: ItemData = slot.get("item_data", null)
	if res_item != null and res_item.tier != null:
		warna_bakar = res_item.tier.color.lightened(0.25)

	var mat := ShaderMaterial.new()
	mat.shader = SHADER_SLOT_DISSOLVE
	mat.set_shader_parameter("dissolve", 0.0)
	mat.set_shader_parameter("edge_color", warna_bakar)
	btn.material = mat

	var lebar_awal := maxf(kotak_slot.size.x, 84.0)
	kotak_slot.custom_minimum_size.x = lebar_awal
	var pos_x_dasar := btn.position.x

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(btn, "modulate", Color(1.65, 1.35, 0.78, 1.0), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(btn, "scale", Vector2(1.18, 1.18), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_method(
		func(t: float) -> void:
			if is_instance_valid(btn):
				btn.position.x = pos_x_dasar + sin(t * TAU * 4.0) * 4.0 * (1.0 - t),
		0.0, 1.0, 0.14
	)

	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(btn):
			_munculkan_percikan_slot(btn.global_position + btn.size * 0.5, warna_bakar)
	)
	tw.set_parallel(true)
	tw.tween_property(mat, "shader_parameter/dissolve", 1.0, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(btn, "scale", Vector2(0.75, 0.75), 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if is_instance_valid(lbl):
		tw.tween_property(lbl, "modulate:a", 0.0, 0.20)

	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(kotak_slot):
			kotak_slot.clip_contents = true
		if is_instance_valid(btn):
			btn.custom_minimum_size.x = 0.0
	)
	tw.chain().set_parallel(true)
	tw.tween_property(kotak_slot, "custom_minimum_size:x", 0.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(kotak_slot, "modulate:a", 0.0, 0.16)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(kotak_slot):
			kotak_slot.queue_free()
		if gen_saat_ini == _generasi_match:
			_cek_baris_item_kosong()
	)


func _munculkan_percikan_slot(pusat_global: Vector2, warna_bara: Color) -> void:
	var fx := CPUParticles2D.new()
	fx.global_position = pusat_global
	fx.z_index = 50
	fx.one_shot = true
	fx.explosiveness = 0.88
	fx.amount = 24
	fx.lifetime = 0.55
	fx.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	fx.emission_rect_extents = Vector2(24.0, 24.0)
	fx.direction = Vector2(0.0, -1.0)
	fx.spread = 180.0
	fx.gravity = Vector2(0.0, -45.0)
	fx.initial_velocity_min = 45.0
	fx.initial_velocity_max = 130.0
	fx.scale_amount_min = 3.0
	fx.scale_amount_max = 6.0
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.96, 0.80, 1.0),
		Color(warna_bara.r, warna_bara.g, warna_bara.b, 0.95),
		Color(0.25, 0.12, 0.10, 0.0),
	])
	fx.color_ramp = grad
	add_child(fx)
	fx.finished.connect(fx.queue_free)
	fx.emitting = true


func _cek_baris_item_kosong() -> void:
	for s in slot_item:
		if not s["used"]:
			return
	if baris_inventory.get_node_or_null("EmptyItemsLabel") != null:
		return
	var lbl_kosong := Label.new()
	lbl_kosong.name = "EmptyItemsLabel"
	lbl_kosong.text = tr("NO ITEMS LEFT")
	lbl_kosong.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_kosong.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lbl_kosong.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_kosong.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_kosong.add_theme_font_override("font", PIXEL_FONT)
	lbl_kosong.add_theme_font_size_override("font_size", 14)
	lbl_kosong.add_theme_color_override("font_color", WARNA_TEKS_REDUP)
	lbl_kosong.modulate.a = 0.0
	baris_inventory.add_child(lbl_kosong)
	create_tween().tween_property(lbl_kosong, "modulate:a", 1.0, 0.25)


## API publik untuk menampilkan efek & banner penggunaan item (pemain maupun lawan).
func tampilkan_penggunaan_item(
	item: ItemData,
	is_pemain: bool,
	is_pasif: bool = false,
	detail_efek: String = ""
) -> void:
	if item == null:
		return
	var banner: ItemUseBanner = _banner_item_pemain if is_pemain else _banner_item_lawan
	if banner != null and is_instance_valid(banner):
		var baris_portrait: Control = baris_portrait_pemain if is_pemain else baris_portrait_lawan
		var pos_banner: Vector2
		if is_pemain:
			pos_banner = Vector2(baris_portrait.position.x, baris_portrait.position.y + baris_portrait.size.y + 8.0)
		else:
			pos_banner = Vector2(baris_portrait.position.x + baris_portrait.size.x, baris_portrait.position.y + baris_portrait.size.y + 8.0)
		banner.tampilkan(item, pos_banner, is_pemain, is_pasif, detail_efek)
	_putar_fx_pakai_item(item, is_pemain)


func _putar_fx_pakai_item(item: ItemData, is_pemain: bool = true) -> void:
	if item == null:
		return
	var nama_node: String = ItemUseFx.nama_node_sisi(is_pemain)
	var sebelumnya: Node = panggung_arena.get_node_or_null(nama_node)
	if sebelumnya != null:
		panggung_arena.remove_child(sebelumnya)
		sebelumnya.queue_free()

	var pusat: Vector2 = panggung_arena.size * (Vector2(0.30, 0.60) if is_pemain else Vector2(0.70, 0.60))
	var fx := ItemUseFx.new()
	panggung_arena.add_child(fx)

	var sheet: Texture2D = ItemUseFx.cari_sheet(item.display_name.strip_edges())
	if sheet != null:
		fx.putar(sheet, pusat, is_pemain)
	elif item.icon != null:
		var warna_aksen: Color = WARNA_TEKS_AMBER if not is_pemain else WARNA_TEKS_DARAH
		if item.tier != null:
			warna_aksen = item.tier.color
		fx.putar_fallback_ikon(item.icon, pusat, warna_aksen, is_pemain)
		_munculkan_percikan_slot(panggung_arena.global_position + pusat, warna_aksen)
	else:
		fx.queue_free()


func _saat_timer_ronde_habis() -> void:
	_detik_terakhir = 0
	label_hitung_mundur.text = "0"
	label_hitung_mundur.add_theme_color_override("font_color", WARNA_TEKS_REDUP)

	for btn in _tombol_pilihan:
		btn.disabled = true
	_atur_tombol_item_aktif(false)
	_perbarui_tombol_kunci(false)

	outline_pemain.visible = false
	outline_lawan.visible = false

	_putar_lempar_dan_selesaikan()


func _selesaikan_hasil_ronde() -> void:
	var res := aturan.hitung_hasil_ronde()
	var dmg: int = int(res.get("damage", 0))
	var kena_crit: bool = bool(res.get("crit", false))
	var kena_pemain: bool = bool(res["kena_pemain"])
	banner_hasil.text = tr(res["teks_key"]) % dmg if dmg > 0 else tr(res["teks_key"])
	banner_hasil.add_theme_color_override("font_color", _warna_dari_kunci(str(res["warna"])))
	if res["hasil"] == "seri":
		_atur_banner_hasil("seri")
		_spawn_teks_tempur(true, tr("DRAW!"), WARNA_TEKS_AMBER, 18)
	elif kena_pemain:
		_atur_banner_hasil("kena")
		if dmg > 0:
			var teks_p: String = ("CRIT! -%d" if kena_crit else "-%d") % dmg
			_spawn_teks_tempur(true, teks_p, WARNA_TEKS_DARAH, 22, kena_crit)
		else:
			_spawn_teks_tempur(true, tr("BLOCKED"), WARNA_TEKS_AMBER, 18)
	else:
		_atur_banner_hasil("kertas")
		if dmg > 0:
			if res["hasil"] == "menang":
				GameState.catat_pemain_beri_damage()
			var teks_l: String = ("CRIT! -%d" if kena_crit else "-%d") % dmg
			_spawn_teks_tempur(false, teks_l, WARNA_TEKS_AMBER if kena_crit else WARNA_TEKS_TULANG, 22, kena_crit)
		else:
			_spawn_teks_tempur(false, tr("IMMUNE"), WARNA_TEKS_AMBER, 18)

	for proc_key in res.get("passive_procs", []):
		_kilat_pasif(str(proc_key))
	for proc_key_ai in res.get("enemy_passive_procs", []):
		_kilat_pasif_lawan(str(proc_key_ai))
	_perbarui_badge_pasif()
	_perbarui_badge_pasif_lawan()
	_perbarui_status_pills()

	var catatan_ekstra: Array[String] = []
	var dmg_pantul: int = int(res.get("reflected_dmg", 0))
	if dmg_pantul > 0:
		GameState.catat_pemain_beri_damage()
		catatan_ekstra.append(tr("MIRROR OF THORNS! REFLECTED %d DMG") % dmg_pantul)
		_spawn_teks_tempur(false, "-%d" % dmg_pantul, WARNA_TEKS_AMBER, 18)
	var dmg_pantul_ai: int = int(res.get("enemy_reflected_dmg", 0))
	if dmg_pantul_ai > 0:
		catatan_ekstra.append(tr("ENEMY THORNS! REFLECTED %d DMG") % dmg_pantul_ai)
		_spawn_teks_tempur(true, "-%d" % dmg_pantul_ai, WARNA_TEKS_DARAH, 18)
	var nama_revive: String = str(res.get("revived_by", ""))
	if nama_revive == "grandma_recipe":
		catatan_ekstra.append(tr("GRANDMA'S RECIPE! REVIVED WITH 50% HP"))
	elif nama_revive == "time_machine":
		catatan_ekstra.append(tr("TIME MACHINE! REWOUND TO ROUND HP"))
	var nama_revive_ai: String = str(res.get("enemy_revived_by", ""))
	if nama_revive_ai == "grandma_recipe":
		catatan_ekstra.append(tr("ENEMY GRANDMA'S RECIPE! REVIVED WITH 50% HP"))
	elif nama_revive_ai == "time_machine":
		catatan_ekstra.append(tr("ENEMY TIME MACHINE! REWOUND TO ROUND HP"))
	if not catatan_ekstra.is_empty():
		label_status_item.text = "  |  ".join(catatan_ekstra)
		label_status_item.add_theme_color_override("font_color", WARNA_TEKS_AMBER)

	if res["hasil"] == "seri":
		Sfx.mainkan("duel_ronde_seri")
	elif bool(res["kena_pemain"]):
		Sfx.mainkan("duel_kena_damage"); Sfx.mainkan("duel_ronde_kalah", 0.3)
	else:
		Sfx.mainkan("duel_ronde_menang")
	if res["hasil"] == "seri":
		_intensitas_guncang = float(res["guncang"])
	else:
		_picu_efek_hit(bool(res["kena_pemain"]), float(res["guncang"]))
		_kilat_bingkai_potret(bool(res["kena_pemain"]))

	_pop_kontrol(banner_hasil)
	_perbarui_ui_hp()

	if aturan.hp_lawan <= 0:
		_akhiri_pertandingan(true)
	elif aturan.hp_pemain <= 0:
		_akhiri_pertandingan(false)
	else:
		aturan.fase = CombatRules.Fase.HASIL
		aturan.nomor_ronde += 1
		timer_reset.wait_time = result_display_time
		timer_reset.start()


func _bisa_picu_fase2_deus() -> bool:
	return _id_karakter_lawan() == "deus" and not _deus_fase2_aktif and not _sedang_transisi_fase2


func _putar_transisi_fase2_deus() -> void:
	_sedang_transisi_fase2 = true
	_deus_fase2_aktif = true
	aturan.fase2_bos_aktif = true
	timer_ronde.stop()
	timer_reset.stop()
	_reset_tween_lengan()
	aturan.fase = CombatRules.Fase.RESET
	var gen_ini: int = _generasi_match

	_intensitas_guncang = 18.0
	_kilat_damage = 1.0
	banner_hasil.text = tr("DEUS — PHASE 2")
	banner_hasil.add_theme_color_override("font_color", WARNA_TEKS_AMBER)
	banner_hasil.modulate.a = 1.0
	_atur_banner_hasil("kertas")
	_pop_kontrol(banner_hasil)
	Sfx.mainkan("duel_reveal")

	_tween_lengan = create_tween()
	_tween_lengan.tween_property(self, "_rotasi_lengan_lawan", 28.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween_lengan.parallel().tween_property(self, "_offset_lengan_lawan", Vector2(36.0, -18.0), 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween_lengan.parallel().tween_property(lengan_lawan, "self_modulate", Color(1.8, 1.25, 0.45, 1.0), 0.25)

	_tween_lengan.tween_callback(func() -> void:
		if not is_inside_tree() or gen_ini != _generasi_match:
			return
		_set_lengan_lawan = SET_LENGAN_DEUS_FASE2
		_pasang_tekstur_lengan(CombatRules.Pilihan.BATU, false)
		_pasang_portrait_deus_fase2()
		_pop_kontrol(bingkai_potret_lawan)
		aturan.hp_lawan = aturan.max_hp_lawan
		_intensitas_guncang = 14.0
		_spawn_teks_tempur(false, tr("PHASE 2!"), WARNA_TEKS_AMBER, 26, true)
	)

	_tween_lengan.tween_property(self, "_rotasi_lengan_lawan", 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween_lengan.parallel().tween_property(self, "_offset_lengan_lawan", Vector2.ZERO, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween_lengan.parallel().tween_property(lengan_lawan, "self_modulate", WARNA_LENGAN_LAWAN, 0.45)
	_tween_lengan.parallel().tween_method(func(val: float) -> void:
		if not is_inside_tree() or gen_ini != _generasi_match:
			return
		bar_hp_lawan.value = val
		bar_hp_jejak_lawan.value = val
		nilai_hp_lawan.text = "%d / %d" % [roundi(val), aturan.max_hp_lawan]
	, 0.0, float(aturan.max_hp_lawan), 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	_tween_lengan.tween_interval(0.5)
	_tween_lengan.tween_callback(func() -> void:
		if not is_inside_tree() or gen_ini != _generasi_match:
			return
		_sedang_transisi_fase2 = false
		_perbarui_ui_hp(true)
		_perbarui_status_pills()
		aturan.nomor_ronde += 1
		_putar_transisi_reset_ronde()
	)


func _konsumsi_item_terpakai_setelah_duel() -> void:
	if _durabilitas_sudah_dikonsumsi:
		return
	_durabilitas_sudah_dikonsumsi = true

	for slot: Dictionary in slot_item:
		if not bool(slot.get("used_in_fight", false)):
			continue
		var res_item: ItemData = slot.get("item_data", null)
		if res_item != null:
			GameState.kurangi_durabilitas_item(res_item, "equipped")
		slot["used_in_fight"] = false

	for s: Dictionary in slot_pasif:
		var pasif_item: ItemData = s.get("item_data", null)
		if pasif_item == null:
			continue
		var et: int = pasif_item.get_effect_type()
		var hanya_saat_proc: bool = et in [
			ItemEffect.EffectType.REVIVE_HALF_HP,
			ItemEffect.EffectType.TIME_MACHINE_REVIVE,
			ItemEffect.EffectType.FIRST_DEFEAT_DRAW,
			ItemEffect.EffectType.ELECTRIC_CHAIR_REVIVE,
		]
		var sudah_proc: bool = (
			bool(s.get("triggered_in_fight", false))
			or bool(s.get("removed", false))
			or (et == ItemEffect.EffectType.ELECTRIC_CHAIR_REVIVE and aturan.electric_chair_aktif)
		)
		if hanya_saat_proc and not sudah_proc:
			continue
		GameState.kurangi_durabilitas_item(pasif_item, "passive")


func _akhiri_pertandingan(menang: bool) -> void:
	if menang and _bisa_picu_fase2_deus():
		_putar_transisi_fase2_deus()
		return
	_tutup_cheatsheet()
	_konsumsi_item_terpakai_setelah_duel()
	aturan.fase = CombatRules.Fase.SELESAI
	aturan.pemain_menang = menang
	if menang and GameState.id_lawan_aktif != "":
		GameState.simpan_hp_pemain_run(aturan.hp_pemain, max_hp)
		Sfx.mainkan("duel_menang", 0.5)
		banner_hasil.text = tr("VICTORY")
		banner_hasil.add_theme_color_override("font_color", WARNA_TEKS_AMBER)
		_atur_banner_hasil("kertas")
		_pop_kontrol(banner_hasil)
		var gen_ini: int = _generasi_match
		get_tree().create_timer(1.2, false).timeout.connect(func() -> void:
			if is_inside_tree() and gen_ini == _generasi_match:
				GameState.kembali_ke_dunia(true)
		)
		return
	overlay_selesai.visible = true
	panel_selesai.add_theme_stylebox_override("panel", _gaya_v4("modal_victory_9" if menang else "modal_defeat_9", 36, 90, 36, 24, Vector4(36, 33, 36, 18)))
	Sfx.mainkan("duel_menang" if menang else "duel_kalah", 0.5)
	if menang:
		judul_selesai.text = tr("VICTORY")
		judul_selesai.add_theme_color_override("font_color", WARNA_TEKS_AMBER)
		subjudul_selesai.text = tr("THE WASTELAND CLAIMS ANOTHER.")
		tombol_aksi_utama.text = tr("RETURN TO WORLD") if GameState.id_lawan_aktif != "" else tr("PLAY AGAIN")
		tombol_aksi_sekunder.visible = false
	else:
		judul_selesai.text = tr("DEFEAT")
		judul_selesai.add_theme_color_override("font_color", WARNA_TEKS_DARAH.lightened(0.1))
		subjudul_selesai.text = tr("YOUR BONES STAY IN THE ALLEY.")
		tombol_aksi_utama.text = tr("MAIN MENU") if GameState.id_lawan_aktif != "" else tr("REMATCH")
		tombol_aksi_sekunder.visible = false
	_animasi_pop_modal.call_deferred(panel_selesai)
	tombol_aksi_utama.grab_focus.call_deferred()


func _saat_timer_reset_habis() -> void:
	if aturan.fase != CombatRules.Fase.SELESAI:
		_putar_transisi_reset_ronde()


func _putar_transisi_reset_ronde() -> void:
	_reset_tween_lengan()
	aturan.fase = CombatRules.Fase.RESET

	_tween_lengan = create_tween()
	_tween_lengan.tween_property(self, "_rotasi_lengan_pemain", -16.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween_lengan.parallel().tween_property(self, "_offset_lengan_pemain", Vector2(-22.0, -8.0), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween_lengan.parallel().tween_property(self, "_rotasi_lengan_lawan", 16.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween_lengan.parallel().tween_property(self, "_offset_lengan_lawan", Vector2(22.0, -8.0), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween_lengan.parallel().tween_property(banner_hasil, "modulate:a", 0.0, 0.16)
	_tween_lengan.parallel().tween_property(label_status_item, "modulate:a", 0.0, 0.16)

	_tween_lengan.tween_callback(func() -> void:
		_reset_hud_ronde()
		label_hitung_mundur.text = str(_durasi_ronde_aktif())
		label_hitung_mundur.add_theme_color_override("font_color", WARNA_TEKS_TULANG)
	)

	_tween_lengan.tween_property(self, "_rotasi_lengan_pemain", 0.0, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween_lengan.parallel().tween_property(self, "_offset_lengan_pemain", Vector2.ZERO, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween_lengan.parallel().tween_property(self, "_rotasi_lengan_lawan", 0.0, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween_lengan.parallel().tween_property(self, "_offset_lengan_lawan", Vector2.ZERO, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	_tween_lengan.tween_callback(func() -> void:
		if aturan.fase != CombatRules.Fase.SELESAI:
			mulai_ronde(false)
	)


func _saat_aksi_utama_ditekan() -> void:
	if aturan.pemain_menang and GameState.id_lawan_aktif != "":
		GameState.kembali_ke_dunia(true)
	elif GameState.id_lawan_aktif != "":
		GameState.kalah_total()
	else:
		mulai_pertandingan()


func _saat_aksi_sekunder_ditekan() -> void:
	GameState.kalah_total()


func _reset_tween_lengan() -> void:
	if _tween_lengan != null and _tween_lengan.is_running():
		_tween_lengan.kill()
	_tween_lengan = null


func _putar_intro_duel() -> void:
	_reset_tween_lengan()
	aturan.fase = CombatRules.Fase.INTRO
	_rotasi_lengan_pemain = -72.0
	_rotasi_lengan_lawan = 72.0
	_offset_lengan_pemain = Vector2(-28.0, -10.0)
	_offset_lengan_lawan = Vector2(28.0, -10.0)

	_tween_lengan = create_tween()
	_tween_lengan.tween_interval(0.18)
	_tween_lengan.tween_property(self, "_rotasi_lengan_pemain", 0.0, 0.48).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween_lengan.parallel().tween_property(self, "_rotasi_lengan_lawan", 0.0, 0.48).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween_lengan.parallel().tween_property(self, "_offset_lengan_pemain", Vector2.ZERO, 0.48).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween_lengan.parallel().tween_property(self, "_offset_lengan_lawan", Vector2.ZERO, 0.48).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween_lengan.tween_callback(_mulai_hitung_mundur_ronde)


func _putar_lempar_dan_selesaikan() -> void:
	_reset_tween_lengan()
	aturan.fase = CombatRules.Fase.MELEMPAR
	Sfx.mainkan("duel_shoot")
	var pemain_memilih: bool = (aturan.pilihan_pemain != -1)
	if not pemain_memilih:
		_pasang_tekstur_lengan(CombatRules.Pilihan.BATU, true)
		lengan_pemain.self_modulate = Color(0.55, 0.5, 0.5, 0.85)

	_tween_lengan = create_tween()

	if pemain_memilih:
		_tween_lengan.tween_property(self, "_rotasi_lengan_pemain", -22.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_tween_lengan.parallel().tween_property(self, "_offset_lengan_pemain", Vector2(-18.0, -24.0), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_tween_lengan.parallel().tween_property(self, "_rotasi_lengan_lawan", 22.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_tween_lengan.parallel().tween_property(self, "_offset_lengan_lawan", Vector2(18.0, -24.0), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		_tween_lengan.tween_property(self, "_rotasi_lengan_lawan", 22.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_tween_lengan.parallel().tween_property(self, "_offset_lengan_lawan", Vector2(18.0, -24.0), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	_tween_lengan.tween_callback(func() -> void:
		if pemain_memilih:
			_pasang_tekstur_lengan(aturan.pilihan_pemain, true)
		_pasang_tekstur_lengan(aturan.pilihan_lawan, false)
		ikon_gelembung_lawan.texture = _pilihan_ke_ikon(aturan.pilihan_lawan)
		label_gelembung_lawan.text = tr(CombatRules.pilihan_ke_nama(aturan.pilihan_lawan))
		label_gelembung_lawan.add_theme_color_override("font_color", WARNA_TEKS_TULANG)
		gelembung_lawan.add_theme_stylebox_override("panel", _sb_gelembung_aktif)
		_posisikan_baris_portrait_lawan.call_deferred()
		_pop_kontrol(gelembung_lawan)
		Sfx.mainkan("duel_reveal")
	)

	if pemain_memilih:
		_tween_lengan.tween_property(self, "_rotasi_lengan_pemain", 8.0, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tween_lengan.parallel().tween_property(self, "_offset_lengan_pemain", Vector2(56.0, 14.0), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tween_lengan.parallel().tween_property(self, "_rotasi_lengan_lawan", -8.0, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tween_lengan.parallel().tween_property(self, "_offset_lengan_lawan", Vector2(-56.0, 14.0), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_tween_lengan.tween_property(self, "_rotasi_lengan_lawan", -8.0, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tween_lengan.parallel().tween_property(self, "_offset_lengan_lawan", Vector2(-56.0, 14.0), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	_tween_lengan.tween_callback(_selesaikan_hasil_ronde)

	if pemain_memilih:
		_tween_lengan.tween_property(self, "_rotasi_lengan_pemain", 0.0, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		_tween_lengan.parallel().tween_property(self, "_offset_lengan_pemain", Vector2.ZERO, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		_tween_lengan.parallel().tween_property(self, "_rotasi_lengan_lawan", 0.0, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		_tween_lengan.parallel().tween_property(self, "_offset_lengan_lawan", Vector2.ZERO, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	else:
		_tween_lengan.tween_property(self, "_rotasi_lengan_lawan", 0.0, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		_tween_lengan.parallel().tween_property(self, "_offset_lengan_lawan", Vector2.ZERO, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


func _picu_efek_hit(kena_pemain: bool, guncang: float) -> void:
	_intensitas_guncang = maxf(_intensitas_guncang, guncang)
	if _tween_hit != null and _tween_hit.is_running():
		_tween_hit.kill()
	_tween_hit = create_tween()
	if kena_pemain:
		_kilat_damage = 1.0
		_tween_hit.tween_property(lengan_pemain, "self_modulate", Color(1.5, 0.35, 0.35, 1.0), 0.06)
		_tween_hit.tween_property(lengan_pemain, "self_modulate", Color.WHITE, 0.22)
	else:
		_tween_hit.tween_property(lengan_lawan, "self_modulate", Color(1.5, 0.45, 0.35, 1.0), 0.06)
		_tween_hit.tween_property(lengan_lawan, "self_modulate", WARNA_LENGAN_LAWAN, 0.22)


func _pop_kontrol(ctrl: Control) -> void:
	ctrl.pivot_offset = ctrl.size * 0.5
	ctrl.scale = Vector2(1.16, 1.16)
	var tw := create_tween()
	tw.tween_property(ctrl, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _pilihan_ke_ikon(pilihan: int) -> Texture2D:
	match pilihan:
		CombatRules.Pilihan.BATU:
			return IKON_BATU
		CombatRules.Pilihan.KERTAS:
			return IKON_KERTAS
		CombatRules.Pilihan.GUNTING:
			return IKON_GUNTING
		CombatRules.Pilihan.SENJATA:
			return IKON_SENJATA
		CombatRules.Pilihan.BUAS:
			return IKON_BUAS
	return IKON_TIDAK_DIKETAHUI


func _pilihan_ke_tekstur_lengan(pilihan: int, adalah_pemain: bool = true) -> Texture2D:
	var set_lengan: Dictionary = _set_lengan_pemain if adalah_pemain else _set_lengan_lawan
	var path: String = str(set_lengan.get(pilihan, set_lengan[CombatRules.Pilihan.BATU]))
	var tex: Texture2D = _cache_lengan.get(path, null)
	if tex == null and path != "":
		tex = load(path) as Texture2D
		_cache_lengan[path] = tex
	return tex
