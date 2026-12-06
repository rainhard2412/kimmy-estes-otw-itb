extends Control
## Main menu.
##
## Flow:
##   IDLE      animated starfield + logo, START pulses, icon buttons react to hover
##   MODE      mode cards pop in under the logo
##   SHIP_IN   chosen card flashes, logo fades away, the ship flies in
##   READY     "click / press SPACE to launch" — ESC goes back to the mode cards
##   LAUNCHING ship charges up, then jumps to hyperspace -> battle scene

## Combat Mode: arena real-time tanpa akhir (lihat Chapter/Endless/).
const BATTLE_SCENE := "res://Chapter/Endless/EndlessArena.tscn"
## Story Mode dimulai dari layar judul Bab 1 (alur Bab 1 ada di Chapter/Chapter1/Bab1.gd).
const CHAPTER1_SCENE := "res://Chapter/Chapter1/JudulBab1.tscn"
## Backsound main menu. Terus berputar selama di scene ini (menu utama, pilih
## mode, collection, crafting, setting, kredit) dan memudar saat meluncur.
const BACKSOUND := "res://asset/SFX/BacksoundMainmenu.mp3"
const BACKSOUND_DB := -1.0
## Suara klik tombol. Dipasang otomatis ke semua tombol di scene ini, termasuk
## yang dibuat lewat kode (lihat _setup_ui_sfx()).
const SFX_KLIK := "res://asset/Klikutama.mp3"
const SFX_KLIK_DB := 3.0

const TIPS := [
	"TIP: Tahan Shift untuk guard: damage yang masuk jauh lebih kecil.",
	"TIP: Dash (Spasi) membuat Bara kebal sesaat — pakai untuk menembus panah.",
	"TIP: Mana penuh? Lepas ultimate, lalu pukul drum pas di lingkaran.",
	"TIP: Di Story Mode kamu tidak akan game over. Haikal selalu siap membantu.",
	"TIP: Di Combat Mode, bertahanlah selama mungkin dan cetak skor tertinggi!",
]

const CARD_IDLE := Color.WHITE
const CARD_FOCUS := Color(1.08, 1.08, 1.12)

enum Phase { IDLE, MODE, SHIP_IN, READY, LAUNCHING }

@export_group("Art (opsional)")
## Ganti artwork background dari Inspector.
@export var background_texture: Texture2D
## Artwork karakter di sisi kanan (PNG transparan).
@export var character_texture: Texture2D

@export_group("Tombol Mode (opsional)")
## Gambar tombol Story Mode. Kalau diisi, teks bawaan tombol disembunyikan.
@export var story_button_texture: Texture2D
## Gambar Story Mode saat disorot mouse (opsional).
@export var story_button_hover_texture: Texture2D
## Gambar tombol Combat Mode. Kalau diisi, teks bawaan tombol disembunyikan.
@export var endless_button_texture: Texture2D
## Gambar Combat Mode saat disorot mouse (opsional).
@export var endless_button_hover_texture: Texture2D

@export_group("Pesawat (opsional)")
## Gambar pesawat (tampak belakang, PNG transparan). Kosong = pesawat bawaan.
@export var ship_texture: Texture2D
## Kapal tampak samping (PNG transparan). Diam di pojok kanan bawah menu dan
## di atas bar layar loading. Kosong = tidak ditampilkan.
@export var side_ship_texture: Texture2D

## Lebar kapal samping di latar menu, relatif ke lebar layar.
const SIDE_SHIP_WIDTH := 0.28
## Jarak kapal samping dari tepi kanan dan bawah layar (pixel viewport).
const SIDE_SHIP_MARGIN := Vector2(4.0, 6.0)
## Transparansi kapal samping di latar menu (biar terasa jauh).
const SIDE_SHIP_ALPHA := 0.85
## Layar loading tampil minimal selama ini, supaya kapalnya sempat terlihat.
const LOADING_MIN_TIME := 2.0

@onready var _background: TextureRect = $Background
@onready var _shade: ColorRect = $BackgroundShade
@onready var _starfield := $Starfield as MenuStarfield
@onready var _character: TextureRect = $CharacterArt
@onready var _judul: TextureRect = $Judul
@onready var _top_right: VBoxContainer = $TopRightMenu
@onready var _start_area: Control = $StartArea
@onready var _start_button: Button = $StartArea/Rows/StartButton
@onready var _setting_menu_button: Button = $StartArea/Rows/SettingMenuButton
@onready var _kredit_menu_button: Button = $StartArea/Rows/KreditMenuButton
@onready var _quit_menu_button: Button = $StartArea/Rows/QuitMenuButton
@onready var _footer: Label = $Footer

@onready var _settings_button: TextureButton = $TopRightMenu/SettingsButton
@onready var _credits_button: TextureButton = $TopRightMenu/CreditsButton
@onready var _quit_button: TextureButton = $TopRightMenu/QuitButton

@onready var _ship := $Ship as MenuShip
@onready var _launch_ui: Control = $LaunchUI
@onready var _launch_mode: Label = $LaunchUI/ModeName
@onready var _launch_prompt: Label = $LaunchUI/Prompt
@onready var _launch_tip: Label = $LaunchUI/Tip

@onready var _mode_panel: Control = $ModePanel
@onready var _mode_dim: ColorRect = $ModePanel/Dim
@onready var _mode_title: Label = $ModePanel/PanelTitle
@onready var _mode_emblem: TextureRect = $ModePanel/Emblem
@onready var _story_button: Button = $ModePanel/StoryButton
@onready var _endless_button: Button = $ModePanel/EndlessButton
@onready var _mode_back_button: Button = $ModePanel/BackButton
@onready var _chapter1_button: Button = $ModePanel/StoryButton/Chapter1Button
@onready var _crafting_button: Button = $ModePanel/CraftingButton
@onready var _collection_button: Button = $ModePanel/CollectionButton

@onready var _settings_panel: Control = $SettingsPanel
@onready var _settings_back_button: Button = $SettingsPanel/Panel/BackButton
@onready var _volume_slider: HSlider = $SettingsPanel/Panel/AudioPage/VolumeSlider
@onready var _fullscreen_check: CheckButton = $SettingsPanel/Panel/AudioPage/FullscreenCheck
@onready var _audio_tab: Button = $SettingsPanel/Panel/Tabs/AudioTab
@onready var _controls_tab: Button = $SettingsPanel/Panel/Tabs/ControlsTab
@onready var _audio_page: Control = $SettingsPanel/Panel/AudioPage
@onready var _controls_page: Control = $SettingsPanel/Panel/ControlsPage

@onready var _credits_panel: Control = $CreditsPanel
@onready var _credits_back_button: Button = $CreditsPanel/Panel/BackButton

@onready var _flash: ColorRect = $Transition/Flash
@onready var _fade: ColorRect = $Transition/Fade
@onready var _loading: Control = $Transition/Loading
@onready var _loading_bar: ColorRect = $Transition/Loading/LoadingBar
@onready var _loading_bar_bg: ColorRect = $Transition/Loading/LoadingBarBg
@onready var _loading_tip: Label = $Transition/Loading/Tip
@onready var _loading_ship: TextureRect = $Transition/Loading/LoadingShip

@onready var _side_ship: TextureRect = $SideShip

const MenuGlitch := preload("res://ui/MenuGlitch.gd")

var _phase := Phase.IDLE
## Efek glitch latar (dibuat di _start_glitch()).
var _glitch: Node
## Pemutar backsound menu (dibuat di _start_backsound()).
var _backsound: AudioStreamPlayer
## Pemutar suara klik tombol.
var _sfx_klik: AudioStreamPlayer
## True selama animasi pembuka (judul -> latar -> tombol) masih berjalan.
var _intro_playing := false
var _tweens: Dictionary = {}
var _bg_tweens: Array[Tween] = []
var _pulse_tween: Tween
var _prompt_tween: Tween
## Scene yang sudah dimuat di layar loading; disimpan agar tetap di cache.
var _loaded_scene: Resource
## Story Mode: true = lanjutkan dari titik simpan, false = mulai Bab 1 dari awal.
var _lanjutkan := false
## Pemain sudah memilih LANJUT / MULAI BARU di kotak simpanan.
var _simpanan_dipilih := false
## Kotak pilihan LANJUT / MULAI BARU (dibuat lewat kode saat pertama dibutuhkan).
var _kotak_simpanan: Control
## Panel MULAI STORY: kesulitan Normal/Baby + pilih bab (Chapter/PanelCerita.gd).
var _panel_cerita: PanelCerita
## Bab yang dipilih di panel (dimulai dari awal), 0 = tidak ada / ikut simpanan.
var _bab_dipilih := 0
## Panel tambahan dari RemakeTotal.pdf (dibuat lewat kode agar scene tetap ringan).
var _crafting_panel: Control
var _collection_panel: Control
var _craft_rows: VBoxContainer
## Collection: 4 kotak di kanan, diisi barang di tas (bab yang dipilih di kiri).
var _collection_slots: Array[Control] = []
var _collection_chapter := 1

var _t := 0.0
var _mouse := Vector2.ZERO
## Camera shake strength in pixels; tweened during the launch.
var _shake := 0.0
var _judul_base_pos: Vector2
var _judul_base_scale: Vector2
var _start_base_scale: Vector2


func _ready() -> void:
	_apply_art()
	_skin_card(_story_button, story_button_texture, story_button_hover_texture)
	_skin_card(_endless_button, endless_button_texture, endless_button_hover_texture)
	_dress_cards()
	if ship_texture:
		_ship.texture = ship_texture
	_side_ship.texture = side_ship_texture
	_loading_ship.texture = side_ship_texture
	_loading_ship.visible = side_ship_texture != null
	_loading.hide()

	_mode_panel.hide()
	_settings_panel.hide()
	_credits_panel.hide()
	_ship.hide()
	_launch_ui.hide()

	# Logo and START are scaled-down nodes with a (0, 0) pivot. Move the pivot
	# to their centre and compensate the position so they look identical but
	# zoom around their middle.
	_judul.pivot_offset = _judul.size / 2.0
	_judul.position -= _judul.pivot_offset * (Vector2.ONE - _judul.scale)
	_judul_base_pos = _judul.position
	_judul_base_scale = _judul.scale
	_start_area.pivot_offset = _start_area.size / 2.0
	_start_area.position -= _start_area.pivot_offset * (Vector2.ONE - _start_area.scale)
	_start_base_scale = _start_area.scale

	# Image buttons are mouse-driven; the panels keep keyboard support.
	for b in [_start_button, _settings_button, _credits_button, _quit_button]:
		b.focus_mode = Control.FOCUS_NONE
	_start_button.mouse_entered.connect(_on_start_hover.bind(true))
	_start_button.mouse_exited.connect(_on_start_hover.bind(false))
	_start_button.button_down.connect(_on_start_button_down)
	_start_button.button_up.connect(_on_start_button_up)
	for b in [_settings_button, _credits_button, _quit_button]:
		b.mouse_entered.connect(_on_icon_hover.bind(b, true))
		b.mouse_exited.connect(_on_icon_hover.bind(b, false))
	# Baris menu lain membesar sedikit saat disorot (START sudah di atas).
	for b: Button in [_setting_menu_button, _kredit_menu_button, _quit_menu_button]:
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_entered.connect(_on_menu_row_hover.bind(b, true))
		b.mouse_exited.connect(_on_menu_row_hover.bind(b, false))
	# Tumbuh dari tepi kiri (tengah tinggi), supaya teksnya tetap rata kiri.
	for b: Button in [_start_button, _setting_menu_button, _kredit_menu_button, _quit_menu_button]:
		b.pivot_offset = Vector2(0.0, b.size.y * 0.5)
	for b in [_story_button, _endless_button]:
		# Hover == focus, so mouse and keyboard share one highlight.
		b.mouse_entered.connect(_focus_card.bind(b))
		b.focus_entered.connect(_on_card_focus.bind(b, true))
		b.focus_exited.connect(_on_card_focus.bind(b, false))
	for b in [_mode_back_button, _settings_back_button, _credits_back_button]:
		b.mouse_entered.connect(_on_small_hover.bind(b, true))
		b.mouse_exited.connect(_on_small_hover.bind(b, false))

	_start_button.pressed.connect(_on_start_pressed)
	_story_button.pressed.connect(_choose_mode.bind(true))
	_endless_button.pressed.connect(_choose_mode.bind(false))
	_mode_back_button.pressed.connect(_close_mode_panel)

	_settings_button.pressed.connect(_open_panel.bind(_settings_panel))
	_credits_button.pressed.connect(_open_panel.bind(_credits_panel))
	_quit_button.pressed.connect(_on_quit_pressed)
	# Teks menu di PDF memakai tombol sendiri; ikon lama tetap terhubung.
	_setting_menu_button.pressed.connect(_open_panel.bind(_settings_panel))
	_kredit_menu_button.pressed.connect(_open_panel.bind(_credits_panel))
	_quit_menu_button.pressed.connect(_on_quit_pressed)
	_settings_back_button.pressed.connect(_close_panel.bind(_settings_panel))
	_credits_back_button.pressed.connect(_close_panel.bind(_credits_panel))
	_pasang_kredit_bergulir()

	_volume_slider.value_changed.connect(_on_volume_changed)
	_fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	_volume_slider.value = 100.0

	# Tab SUARA & LAYAR / KONTROL di panel SETTING.
	_audio_tab.pressed.connect(_show_settings_tab.bind(false))
	_controls_tab.pressed.connect(_show_settings_tab.bind(true))
	_build_controls_page()

	# Tombol bab: tiap "Chapter N" membuka panel MULAI STORY dengan bab itu terpilih.
	_chapter1_button.pressed.connect(_pilih_bab_cepat.bind(1))
	$ModePanel/StoryButton/Chapter2Button.pressed.connect(_pilih_bab_cepat.bind(2))
	$ModePanel/StoryButton/Chapter3Button.pressed.connect(_pilih_bab_cepat.bind(3))
	$ModePanel/StoryButton/Chapter4Button.pressed.connect(_pilih_bab_cepat.bind(4))
	_crafting_button.pressed.connect(_pop_lalu_buka.bind(_crafting_button, _open_crafting_panel))
	_collection_button.pressed.connect(_pop_lalu_buka.bind(_collection_button, _open_collection_panel))
	_setup_mode_button_zoom()
	# Chapter 2-4, COMBAT, CRAFTING & COLLECTION dibuka/dikunci sesuai kemajuan
	# pemain (Chapter/Kemajuan.gd): COMBAT terbuka setelah Chapter 2 tamat.
	_segarkan_kunci()
	_build_extra_panels()
	Inventory.changed.connect(_refresh_crafting_rows)
	Inventory.changed.connect(_refresh_collection)
	_setup_ui_sfx()

	resized.connect(_update_pivots)

	_flash.color.a = 0.0
	_fade.color.a = 1.0
	for n in [_judul, _top_right, _start_area, _footer]:
		n.modulate.a = 0.0

	# Layout is only final after a frame; pivots are needed for the effects.
	await get_tree().process_frame
	_update_pivots()
	_start_backsound()
	_play_intro()
	_start_background_drift()
	_start_button_pulse()
	_start_side_ship()
	_start_glitch()


## Isi layar KREDIT dengan daftar bergulir (tim, font, musik, efek suara) dari
## KreditGame. Teks lama di scene disembunyikan; panel diperlebar dari kode supaya
## MainMenuAwal.tscn tidak perlu diubah.
func _pasang_kredit_bergulir() -> void:
	var panel: Panel = _credits_panel.get_node("Panel")
	var lama := panel.get_node_or_null("Body") as CanvasItem
	if lama != null:
		lama.hide()
	var gulir := ScrollContainer.new()
	gulir.name = "Gulir"
	gulir.position = Vector2(10.0, 28.0)
	gulir.size = Vector2(200.0, 62.0)
	gulir.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(gulir)
	var teks := Label.new()
	teks.text = KreditGame.teks()
	teks.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	teks.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	teks.custom_minimum_size = Vector2(190.0, 0.0)
	teks.add_theme_font_size_override("font_size", 6)
	teks.add_theme_color_override("font_color", Color(0.9, 0.94, 1.0, 0.9))
	var f := GameFont.ui("medium")
	if f != null:
		teks.add_theme_font_override("font", f)
	gulir.add_child(teks)


## Buka / kunci tombol menurut kemajuan pemain (Chapter/Kemajuan.gd):
##   Chapter 2-4 setelah bab sebelumnya tamat; COMBAT, CRAFTING, COLLECTION
##   setelah Chapter 2 tamat. Dipanggil tiap menu dibuka.
func _segarkan_kunci() -> void:
	var bab_btn := [_chapter1_button,
		$ModePanel/StoryButton/Chapter2Button as Button,
		$ModePanel/StoryButton/Chapter3Button as Button,
		$ModePanel/StoryButton/Chapter4Button as Button]
	for i in bab_btn.size():
		var b: Button = bab_btn[i]
		var buka := Kemajuan.bab_terbuka(i + 1)
		b.disabled = not buka
		var kunci := b.get_node_or_null("Lock") as CanvasItem
		if kunci != null:
			kunci.visible = not buka
		var teks := b.get_node_or_null("Teks") as Label
		if teks != null:
			teks.add_theme_color_override("font_color", Color.WHITE if buka else Color(0.74, 0.74, 0.74))
	# COMBAT (Endless): terbuka setelah Chapter 2 tamat.
	_endless_button.disabled = not Kemajuan.combat_terbuka()
	var tutup := _endless_button.get_node_or_null("LockedOverlay") as CanvasItem
	if tutup != null:
		tutup.visible = _endless_button.disabled
	# CRAFTING & COLLECTION di menu: juga setelah Chapter 2.
	_crafting_button.disabled = not Kemajuan.senjata_terbuka()
	_collection_button.disabled = not Kemajuan.koleksi_terbuka()
	_crafting_button.modulate.a = 1.0 if not _crafting_button.disabled else 0.45
	_collection_button.modulate.a = 1.0 if not _collection_button.disabled else 0.45


## Tombol "Chapter N" di kartu STORY: langsung buka panel dengan bab itu terpilih.
func _pilih_bab_cepat(bab: int) -> void:
	_bab_dipilih = bab
	_choose_mode(true)


func _update_pivots() -> void:
	_background.pivot_offset = _background.size / 2.0
	_character.pivot_offset = Vector2(_character.size.x / 2.0, _character.size.y)
	_ship.pivot_offset = _ship.size / 2.0
	for c: Control in [
		_settings_button, _credits_button, _quit_button,
		_story_button, _endless_button, _mode_back_button, _mode_emblem,
		_settings_back_button, _credits_back_button,
		_settings_panel.get_node("Panel"), _credits_panel.get_node("Panel"),
	]:
		c.pivot_offset = c.size / 2.0
	for b in _chapter_buttons():
		b.pivot_offset = b.size / 2.0
	# Tombol bawah menempel di tepi layar: tumbuh ke atas, bukan ke bawah layar.
	for b in [_crafting_button, _collection_button]:
		b.pivot_offset = Vector2(b.size.x / 2.0, b.size.y)
	# Logo / StartArea pivots are set once in _ready (their size never changes).
	if side_ship_texture:
		var ts := side_ship_texture.get_size()
		var w := size.x * SIDE_SHIP_WIDTH
		_side_ship.size = Vector2(w, w * ts.y / ts.x)
		# Whole pixels only: a still image on a fractional position can look soft.
		_side_ship.position = (size - _side_ship.size - SIDE_SHIP_MARGIN).round()
		var lw := _loading_ship.size.x
		_loading_ship.size = Vector2(lw, lw * ts.y / ts.x)


func _process(delta: float) -> void:
	_t += delta

	# Mouse parallax: everything leans slightly away from the cursor.
	var target := Vector2.ZERO
	if _phase != Phase.LAUNCHING and size.x > 0.0 and size.y > 0.0:
		target = (get_local_mouse_position() / size - Vector2(0.5, 0.5)) * 2.0
		target = target.clamp(-Vector2.ONE, Vector2.ONE)
	_mouse = _mouse.lerp(target, 1.0 - exp(-delta * 3.0))

	var jitter := Vector2.ZERO
	if _shake > 0.0:
		jitter = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake

	_background.position = -_mouse * 5.0 + jitter
	_starfield.parallax = -_mouse * 12.0 + jitter * 2.0
	_judul.position = _judul_base_pos - _mouse * 3.0 + Vector2(0.0, sin(_t * 1.4) * 1.5)


# ------------------------------------------------------------------ setup

func _apply_art() -> void:
	if background_texture:
		_background.texture = background_texture
	if character_texture:
		_character.texture = character_texture
	_character.visible = _character.texture != null


## Swap a mode card's built-in look for the artwork set in the Inspector.
func _skin_card(card: Button, normal: Texture2D, hover: Texture2D) -> void:
	if normal == null:
		return
	var n := StyleBoxTexture.new()
	n.texture = normal
	var h := n
	if hover:
		h = StyleBoxTexture.new()
		h.texture = hover
	card.add_theme_stylebox_override("normal", n)
	card.add_theme_stylebox_override("disabled", n)
	card.add_theme_stylebox_override("hover", h)
	card.add_theme_stylebox_override("pressed", h)
	card.add_theme_stylebox_override("hover_pressed", h)
	card.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for child in card.get_children():
		if child is CanvasItem:
			child.hide()


func _play_intro() -> void:
	_intro_playing = true
	# 1) Layar masih hitam: hanya judul yang muncul (digambar di atas lapisan hitam).
	_judul.z_index = 1
	_judul.scale = _judul_base_scale * 1.12
	var chime := IntroSfx.chime()
	if chime != null:
		var p := AudioStreamPlayer.new()
		p.stream = chime
		p.volume_db = -8.0
		add_child(p)
		p.play()
		p.finished.connect(p.queue_free)
	_tween_to(_judul, "scale", _judul_base_scale, 2.0, 0.0, Tween.TRANS_EXPO)
	_tween_to(_judul, "modulate:a", 1.0, 1.2, 0.0, Tween.TRANS_SINE)

	# 2) Setelah judul tampil, baru latar dan yang lain menyusul.
	await get_tree().create_timer(1.8).timeout
	var bg := _tween_to(_fade, "color:a", 0.0, 1.0, 0.0, Tween.TRANS_SINE, Tween.EASE_IN_OUT)
	bg.tween_callback(func(): _judul.z_index = 0)
	_tween_to(_top_right, "modulate:a", 1.0, 0.6, 0.7)
	_tween_to(_start_area, "modulate:a", 1.0, 0.6, 0.9)
	_tween_to(_footer, "modulate:a", 1.0, 0.6, 1.0)
	await get_tree().create_timer(1.0).timeout
	_intro_playing = false


## Putar backsound menu berulang-ulang, masuk pelan (fade in).
func _start_backsound() -> void:
	if not ResourceLoader.exists(BACKSOUND):
		return
	var stream := load(BACKSOUND) as AudioStream
	if stream == null:
		return
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	_backsound = AudioStreamPlayer.new()
	_backsound.name = "Backsound"
	_backsound.stream = stream
	_backsound.volume_db = -40.0
	add_child(_backsound)
	_backsound.play()
	_tween_to(_backsound, "volume_db", BACKSOUND_DB, 2.0, 0.0, Tween.TRANS_SINE)


## Pelankan backsound sampai hening (dipakai saat meluncur ke game).
func _fade_out_backsound(dur: float) -> void:
	if _backsound == null or not _backsound.playing:
		return
	var t := _tween_to(_backsound, "volume_db", -60.0, dur, 0.0, Tween.TRANS_SINE, Tween.EASE_IN)
	t.tween_callback(_backsound.stop)


# ------------------------------------------------------------------ suara tombol

## Siapkan suara klik, lalu pasang ke semua tombol yang sudah ada dan yang
## nanti ditambahkan (baris crafting dibuat ulang, kotak simpanan, dst.).
func _setup_ui_sfx() -> void:
	_sfx_klik = _buat_pemutar_sfx(SFX_KLIK, SFX_KLIK_DB, "SfxKlik")
	_pasang_sfx_rekursif(self)
	get_tree().node_added.connect(_on_node_added_sfx)


func _buat_pemutar_sfx(path: String, db: float, nama: String) -> AudioStreamPlayer:
	if not ResourceLoader.exists(path):
		return null
	var stream := load(path) as AudioStream
	if stream == null:
		return null
	var p := AudioStreamPlayer.new()
	p.name = nama
	p.stream = stream
	p.volume_db = db
	# Beberapa suara boleh tumpang tindih (klik cepat beruntun).
	p.max_polyphony = 3
	add_child(p)
	return p


func _pasang_sfx_rekursif(node: Node) -> void:
	if node is BaseButton:
		_pasang_sfx(node as BaseButton)
	for c in node.get_children():
		_pasang_sfx_rekursif(c)


func _on_node_added_sfx(node: Node) -> void:
	if node is BaseButton and is_ancestor_of(node):
		_pasang_sfx(node as BaseButton)


func _pasang_sfx(b: BaseButton) -> void:
	if b.has_meta(&"_ui_sfx"):
		return
	b.set_meta(&"_ui_sfx", true)
	b.pressed.connect(_play_klik_sfx)


func _play_klik_sfx() -> void:
	if _sfx_klik != null:
		_sfx_klik.play()


func _start_background_drift() -> void:
	for t in _bg_tweens:
		t.kill()
	_bg_tweens.clear()
	_background.scale = Vector2.ONE * 1.04
	_background.rotation = 0.0

	var zoom := create_tween().set_loops()
	zoom.tween_property(_background, "scale", Vector2.ONE * 1.09, 12.0) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	zoom.tween_property(_background, "scale", Vector2.ONE * 1.04, 12.0) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	var tilt := create_tween().set_loops()
	tilt.tween_property(_background, "rotation", deg_to_rad(0.25), 9.0) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tilt.tween_property(_background, "rotation", deg_to_rad(-0.25), 9.0) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	_bg_tweens = [zoom, tilt]


func _start_button_pulse() -> void:
	if _pulse_tween:
		_pulse_tween.kill()
	_start_button.self_modulate.a = 1.0
	_pulse_tween = create_tween().set_loops()
	_pulse_tween.tween_property(_start_button, "self_modulate:a", 0.88, 1.6) \
		.set_trans(Tween.TRANS_SINE)
	_pulse_tween.tween_property(_start_button, "self_modulate:a", 1.0, 1.6) \
		.set_trans(Tween.TRANS_SINE)


## Side-view ship parked in the lower-right corner. It never moves (moving a
## large, finely-lined image at sub-pixel steps makes it flicker); it only
## fades in together with the rest of the menu.
func _start_side_ship() -> void:
	# Referensi MainMenu.pdf membiarkan latar Earth tetap bersih, jadi kapal
	# samping tidak ditampilkan saat IDLE. Asetnya tetap dipakai di layar loading.
	_side_ship.hide()


## Latar menu sesekali glitch -> berubah jadi gambar pixel -> glitch -> kembali
## normal, berulang terus (lihat MenuGlitch.gd).
func _start_glitch() -> void:
	_glitch = MenuGlitch.new()
	_glitch.name = "BackgroundGlitch"
	add_child(_glitch)
	if _glitch.setup(_background):
		_glitch.start()


## Tween one property, replacing any tween still running on the same property.
func _tween_to(
	node: Object, prop: String, value: Variant, dur: float, delay := 0.0,
	trans := Tween.TRANS_QUAD, ease_type := Tween.EASE_OUT
) -> Tween:
	var key := "%d:%s" % [node.get_instance_id(), prop]
	var old: Tween = _tweens.get(key)
	if old and old.is_valid():
		old.kill()
	var t := create_tween()
	t.tween_property(node, prop, value, dur).set_delay(delay) \
		.set_trans(trans).set_ease(ease_type)
	_tweens[key] = t
	return t


# ------------------------------------------------------------------ hover fx

## Pembesaran satu baris menu saat disorot. Kecil saja (6%) dan tumbuh dari
## tepi kiri, jadi barisnya tetap rata kiri dan tidak menutupi baris lain.
const MENU_HOVER_SCALE := 1.06


## Satu baris menu (START / SETTING / KREDIT / QUIT) disorot mouse.
func _on_menu_row_hover(button: Button, hovered: bool) -> void:
	if _phase != Phase.IDLE:
		return
	_tween_to(button, "scale", Vector2.ONE * (MENU_HOVER_SCALE if hovered else 1.0),
		0.18, 0.0, Tween.TRANS_SINE)
	_tween_to(button, "modulate",
		Color(1.25, 1.25, 1.3) if hovered else Color.WHITE, 0.15)


func _on_start_hover(hovered: bool) -> void:
	_on_menu_row_hover(_start_button, hovered)


## Kembalikan semua baris menu ke ukuran & warna normal.
func _reset_menu_rows() -> void:
	for b: Button in [_start_button, _setting_menu_button, _kredit_menu_button, _quit_menu_button]:
		_tween_to(b, "scale", Vector2.ONE, 0.12)
		_tween_to(b, "modulate", Color.WHITE, 0.12)


## Feedback saat tombol START ditekan: sedikit mengecil lalu kembali saat dilepas.
func _on_start_button_down() -> void:
	if _phase != Phase.IDLE:
		return
	_tween_to(_start_button, "scale", Vector2.ONE * 0.98, 0.08)
	_tween_to(_start_button, "modulate", Color(1.5, 1.5, 1.55), 0.08)


func _on_start_button_up() -> void:
	if _phase != Phase.IDLE:
		return
	var hovered := _start_button.get_global_rect().has_point(get_global_mouse_position())
	_on_start_hover(hovered)


func _on_icon_hover(button: TextureButton, hovered: bool) -> void:
	_tween_to(button, "scale", Vector2.ONE * (1.18 if hovered else 1.0),
		0.18, 0.0, Tween.TRANS_BACK)
	_tween_to(button, "modulate", Color(1.35, 1.35, 1.4) if hovered else Color.WHITE, 0.12)
	if button == _settings_button:
		_tween_to(button, "rotation", deg_to_rad(90.0) if hovered else 0.0,
			0.4, 0.0, Tween.TRANS_CUBIC)


func _on_small_hover(button: Control, hovered: bool) -> void:
	_tween_to(button, "scale", Vector2.ONE * (1.08 if hovered else 1.0),
		0.15, 0.0, Tween.TRANS_BACK)


func _focus_card(card: Button) -> void:
	if _phase == Phase.MODE:
		card.grab_focus()


func _on_card_focus(card: Button, focused: bool) -> void:
	if _phase != Phase.MODE:
		return
	_tween_to(card, "scale", Vector2.ONE * (1.01 if focused else 1.0),
		0.2, 0.0, Tween.TRANS_SINE)
	_tween_to(card, "modulate", CARD_FOCUS if focused else CARD_IDLE, 0.15)


func _punch(node: Control) -> void:
	node.scale = Vector2.ONE * 0.9
	_tween_to(node, "scale", Vector2.ONE, 0.25, 0.0, Tween.TRANS_BACK)


# ------------------------------------------------------------------ zoom tombol mode

## Skala tombol Chapter & CRAFTING/COLLECTION saat disorot dan saat diklik.
## Dibatasi supaya tidak menabrak tetangga: jarak antar Chapter 3-5 px, jarak
## antar tombol bawah hanya 2 px (1,06 x 47 px = +1,4 px tiap sisi).
const CHAPTER_HOVER_SCALE := 1.1
const CHAPTER_KLIK_SCALE := 1.16
const BAWAH_HOVER_SCALE := 1.06
const BAWAH_KLIK_SCALE := 1.06


## Tombol Chapter 1..4 di kartu STORY (yang terkunci ikut, tapi baru bereaksi
## setelah terbuka / tidak disabled).
func _chapter_buttons() -> Array[Button]:
	var hasil: Array[Button] = []
	for i in range(1, 5):
		var b := _story_button.get_node_or_null("Chapter%dButton" % i) as Button
		if b != null:
			hasil.append(b)
	return hasil


func _setup_mode_button_zoom() -> void:
	for b in _chapter_buttons():
		_pasang_zoom(b, CHAPTER_HOVER_SCALE, CHAPTER_KLIK_SCALE)
	for b in [_crafting_button, _collection_button]:
		_pasang_zoom(b, BAWAH_HOVER_SCALE, BAWAH_KLIK_SCALE)


func _pasang_zoom(b: Button, hover: float, klik: float) -> void:
	b.mouse_entered.connect(_zoom_tombol.bind(b, hover))
	b.mouse_exited.connect(_zoom_tombol.bind(b, 1.0))
	b.focus_entered.connect(_zoom_tombol.bind(b, hover))
	b.focus_exited.connect(_zoom_tombol.bind(b, 1.0))
	b.button_down.connect(_pop_tombol.bind(b, klik, hover))


## Perbesar / kembalikan satu tombol (hanya saat panel mode aktif & tidak terkunci).
func _zoom_tombol(b: Button, skala: float) -> void:
	if skala > 1.0 and (b.disabled or _phase != Phase.MODE):
		return
	_tween_to(b, "scale", Vector2.ONE * skala, 0.15, 0.0, Tween.TRANS_SINE)
	_tween_to(b, "modulate", Color(1.15, 1.15, 1.2) if skala > 1.0 else Color.WHITE, 0.15)


## Klik: membesar cepat lalu turun ke ukuran hover.
func _pop_tombol(b: Button, klik: float, hover: float) -> void:
	if b.disabled or _phase != Phase.MODE:
		return
	var t := _tween_to(b, "scale", Vector2.ONE * klik, 0.07, 0.0, Tween.TRANS_SINE)
	t.tween_property(b, "scale", Vector2.ONE * hover, 0.18) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Kembalikan semua tombol mode ke ukuran normal (saat panel dibuka/ditutup).
func _reset_mode_button_zoom() -> void:
	for b: Button in _chapter_buttons() + [_crafting_button, _collection_button]:
		for prop in ["scale", "modulate"]:
			var key := "%d:%s" % [b.get_instance_id(), prop]
			var old: Tween = _tweens.get(key)
			if old and old.is_valid():
				old.kill()
		b.scale = Vector2.ONE
		b.modulate = Color.WHITE


## CRAFTING / COLLECTION: tampilkan efek klik sebentar, baru buka halamannya
## (kalau langsung dibuka, panel mode sudah hilang sebelum efeknya terlihat).
func _pop_lalu_buka(b: Button, buka: Callable) -> void:
	if _phase != Phase.MODE:
		return
	await get_tree().create_timer(0.14).timeout
	if _phase != Phase.MODE or not _mode_panel.visible:
		return
	buka.call()
	_reset_mode_button_zoom()


# ------------------------------------------------------------------ menu flow

func _on_start_pressed() -> void:
	if _intro_playing or _phase != Phase.IDLE or _settings_panel.visible or _credits_panel.visible:
		return
	_phase = Phase.MODE
	if _pulse_tween:
		_pulse_tween.kill()
	_reset_menu_rows()
	_start_button.disabled = true
	_start_button.self_modulate.a = 1.0
	_start_area.scale = _start_base_scale

	var t := _tween_to(_start_area, "modulate:a", 0.0, 0.15)
	t.tween_callback(func(): if _phase != Phase.IDLE: _start_area.hide())
	_tween_to(_judul, "scale", _judul_base_scale * 0.88, 0.4, 0.0, Tween.TRANS_CUBIC)
	_tween_to(_top_right, "modulate:a", 0.0, 0.2)
	_top_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for b in [_settings_button, _credits_button, _quit_button]:
		b.disabled = true
	_open_mode_panel()


func _open_mode_panel() -> void:
	_mode_panel.show()
	# PilihMode.pdf tidak menampilkan judul besar; latarkannya saja yang tetap.
	_tween_to(_judul, "modulate:a", 0.0, 0.2)
	# Footer hanya ada di halaman 1 PDF.
	_tween_to(_footer, "modulate:a", 0.0, 0.2)
	_tween_to(_mode_panel, "modulate:a", 1.0, 0.01)
	_mode_dim.modulate.a = 0.0
	_tween_to(_mode_dim, "modulate:a", 1.0, 0.3)
	_mode_title.modulate.a = 0.0
	_tween_to(_mode_title, "modulate:a", 1.0, 0.3, 0.05)
	_mode_back_button.modulate.a = 0.0
	_mode_back_button.scale = Vector2.ONE
	_reset_mode_button_zoom()
	_tween_to(_mode_back_button, "modulate:a", 1.0, 0.3, 0.3)

	_mode_emblem.modulate.a = 0.0
	_mode_emblem.scale = Vector2.ONE * 0.94
	_tween_to(_mode_emblem, "modulate:a", 1.0, 0.5, 0.15)
	_tween_to(_mode_emblem, "scale", Vector2.ONE, 0.5, 0.15, Tween.TRANS_SINE)

	var cards := [_story_button, _endless_button]
	for i in cards.size():
		var card: Button = cards[i]
		card.scale = Vector2.ONE * 0.96
		card.modulate = Color(CARD_IDLE, 0.0)
		_tween_to(card, "scale", Vector2.ONE, 0.4, 0.08 + i * 0.08, Tween.TRANS_SINE)
		_tween_to(card, "modulate", CARD_IDLE, 0.3, 0.08 + i * 0.08)

	await get_tree().create_timer(0.45).timeout
	if _phase == Phase.MODE and get_viewport().gui_get_focus_owner() == null:
		_story_button.grab_focus()


func _close_mode_panel() -> void:
	if _phase != Phase.MODE:
		return
	_phase = Phase.IDLE
	get_viewport().gui_release_focus()

	var t := _tween_to(_mode_panel, "modulate:a", 0.0, 0.2)
	t.tween_callback(func(): if _phase == Phase.IDLE: _mode_panel.hide())

	_start_area.show()
	_start_button.disabled = false
	_reset_menu_rows()
	_start_button.self_modulate.a = 1.0
	_start_button_pulse()
	_tween_to(_start_area, "modulate:a", 1.0, 0.25, 0.1)
	_tween_to(_judul, "scale", _judul_base_scale, 0.4, 0.0, Tween.TRANS_CUBIC)
	_tween_to(_judul, "modulate:a", 1.0, 0.25)
	_tween_to(_footer, "modulate:a", 1.0, 0.25)
	_tween_to(_top_right, "modulate:a", 1.0, 0.25)
	_top_right.mouse_filter = Control.MOUSE_FILTER_PASS
	for b in [_settings_button, _credits_button, _quit_button]:
		b.disabled = false


func _open_panel(panel: Control) -> void:
	if _phase != Phase.IDLE:
		return
	panel.show()
	panel.modulate.a = 0.0
	_tween_to(panel, "modulate:a", 1.0, 0.15)
	var box: Control = panel.get_node("Panel")
	box.scale = Vector2.ONE * 0.85
	_tween_to(box, "scale", Vector2.ONE, 0.25, 0.0, Tween.TRANS_BACK)
	if panel == _settings_panel:
		_show_settings_tab(false)
	var back: Button = panel.get_node("Panel/BackButton")
	back.grab_focus()


func _close_panel(panel: Control) -> void:
	panel.hide()
	get_viewport().gui_release_focus()
	if panel == _settings_panel:
		_batal_tunggu_tombol()


func _on_quit_pressed() -> void:
	get_tree().quit()


# ------------------------------------------------------------------ launch

## Mode picked: the card flashes, logo fades away, the ship flies in.
func _choose_mode(story: bool) -> void:
	if _phase != Phase.MODE:
		return
	# STORY: pilih tingkat kesulitan & bab dulu (PanelCerita). COMBAT langsung jalan.
	if story and not _simpanan_dipilih:
		_buka_panel_cerita()
		return
	if not story:
		_lanjutkan = false
		_bab_dipilih = 0
	_phase = Phase.SHIP_IN
	GameState.story_mode = story
	get_viewport().gui_release_focus()

	var chosen := _story_button if story else _endless_button
	var other := _endless_button if story else _story_button

	var punch := _tween_to(chosen, "scale", Vector2.ONE * 1.02, 0.08)
	punch.tween_property(chosen, "scale", Vector2.ONE, 0.2) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var glow := _tween_to(chosen, "modulate", Color(1.35, 1.35, 1.4), 0.06)
	glow.tween_property(chosen, "modulate", CARD_FOCUS, 0.25)
	_tween_to(other, "modulate", Color(0.5, 0.5, 0.6, 0.0), 0.25)
	_tween_to(other, "scale", Vector2.ONE * 0.9, 0.25)

	await get_tree().create_timer(0.35).timeout

	_tween_to(_mode_panel, "modulate:a", 0.0, 0.3)
	# Title dissolves forward, as if the camera flies through it.
	_tween_to(_judul, "scale", _judul_base_scale * 1.35, 0.7, 0.0, Tween.TRANS_CUBIC, Tween.EASE_IN)
	_tween_to(_judul, "modulate:a", 0.0, 0.55, 0.1)
	_tween_to(_footer, "modulate:a", 0.0, 0.3)
	_tween_to(_starfield, "speed", 0.16, 1.2)
	# The rear-view ship is about to arrive; two views of the same ship on one
	# screen would be confusing, so the side view steps aside.
	_tween_to(_side_ship, "modulate:a", 0.0, 0.5)

	await get_tree().create_timer(0.3).timeout
	_mode_panel.hide()
	await _ship_fly_in()

	_launch_mode.text = ("STORY MODE  -  %s" % GameState.difficulty_name()) if story else "COMBAT MODE"
	_launch_tip.text = TIPS.pick_random()
	_launch_ui.show()
	_launch_ui.modulate.a = 0.0
	_tween_to(_launch_ui, "modulate:a", 1.0, 0.35)
	if _prompt_tween:
		_prompt_tween.kill()
	_launch_prompt.modulate.a = 1.0
	_prompt_tween = create_tween().set_loops()
	_prompt_tween.tween_property(_launch_prompt, "modulate:a", 0.35, 0.7).set_trans(Tween.TRANS_SINE)
	_prompt_tween.tween_property(_launch_prompt, "modulate:a", 1.0, 0.7).set_trans(Tween.TRANS_SINE)
	_phase = Phase.READY


func _ship_rest_position() -> Vector2:
	return size * Vector2(0.5, 0.6) - _ship.size * 0.5


func _ship_fly_in() -> void:
	var rest := _ship_rest_position()
	_ship.show()
	_ship.modulate.a = 1.0
	_ship.position = rest + Vector2(0.0, size.y * 0.75)
	_ship.scale = Vector2.ONE * 1.7
	_ship.thrust = 0.9
	_ship.shake = 0.0
	_ship.bob = 0.0

	var t := _tween_to(_ship, "position", rest, 0.9, 0.0, Tween.TRANS_EXPO)
	_tween_to(_ship, "scale", Vector2.ONE, 0.9, 0.0, Tween.TRANS_EXPO)
	_tween_to(_ship, "thrust", 0.35, 1.0, 0.3)
	_tween_to(_ship, "bob", 1.0, 0.8, 0.6)
	await t.finished


## READY -> back to the mode cards.
func _cancel_launch() -> void:
	if _phase != Phase.READY:
		return
	_phase = Phase.SHIP_IN
	if _prompt_tween:
		_prompt_tween.kill()
	var hide_ui := _tween_to(_launch_ui, "modulate:a", 0.0, 0.2)
	hide_ui.tween_callback(_launch_ui.hide)

	var away := _tween_to(_ship, "position", _ship_rest_position() + Vector2(0.0, size.y * 0.75),
		0.5, 0.0, Tween.TRANS_CUBIC, Tween.EASE_IN)
	_tween_to(_ship, "scale", Vector2.ONE * 1.7, 0.5, 0.0, Tween.TRANS_CUBIC, Tween.EASE_IN)
	_tween_to(_starfield, "speed", _starfield.idle_speed, 0.8)
	_tween_to(_judul, "scale", _judul_base_scale * 0.88, 0.5, 0.15, Tween.TRANS_CUBIC)
	_tween_to(_judul, "modulate:a", 1.0, 0.4, 0.15)
	_tween_to(_footer, "modulate:a", 1.0, 0.4, 0.15)
	_tween_to(_side_ship, "modulate:a", SIDE_SHIP_ALPHA, 0.6, 0.15)
	await away.finished

	_ship.hide()
	_phase = Phase.MODE
	_open_mode_panel()


## The ship charges, then jumps to hyperspace straight into the screen.
func _launch() -> void:
	if _phase != Phase.READY:
		return
	_phase = Phase.LAUNCHING
	if _glitch != null:
		_glitch.stop()
	if _prompt_tween:
		_prompt_tween.kill()
	_tween_to(_launch_ui, "modulate:a", 0.0, 0.2)
	for t in _bg_tweens:
		t.kill()
	# Backsound menu memudar selama pesawat meluncur, hening sebelum loading.
	_fade_out_backsound(2.0)

	# 1) Charge up: engines flare, everything trembles, the stars hold still.
	const CHARGE := 0.7
	_tween_to(_ship, "thrust", 1.6, CHARGE, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	_tween_to(_ship, "shake", 1.3, CHARGE, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	_tween_to(_ship, "bob", 0.0, 0.3)
	_tween_to(_ship, "scale", Vector2.ONE * 1.08, CHARGE)
	_tween_to(_ship, "position", _ship_rest_position() + Vector2(0.0, 4.0), CHARGE)
	_tween_to(self, "_shake", 0.8, CHARGE, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	_tween_to(_starfield, "speed", 0.01, CHARGE)
	await get_tree().create_timer(CHARGE).timeout

	# 2) Jump: ship rockets toward the vanishing point, stars stretch into streaks.
	const JUMP := 1.4
	var vanish := size * _starfield.vanishing_point - _ship.size * 0.5
	_tween_to(_ship, "position", vanish, 0.9, 0.0, Tween.TRANS_QUART)
	_tween_to(_ship, "scale", Vector2.ONE * 0.03, 0.9, 0.0, Tween.TRANS_QUART)
	_tween_to(_ship, "shake", 0.0, 0.2)
	_tween_to(_ship, "thrust", 2.4, 0.15)
	_tween_to(_ship, "modulate:a", 0.0, 0.3, 0.6)

	_tween_to(_starfield, "speed", 6.0, JUMP, 0.0, Tween.TRANS_CUBIC, Tween.EASE_IN)
	_tween_to(_starfield, "warp", 1.0, 0.6)
	_tween_to(_background, "scale", Vector2.ONE * 2.6, JUMP, 0.0, Tween.TRANS_EXPO, Tween.EASE_IN)
	# Darken (not fade) — nothing is drawn behind the background.
	_tween_to(_background, "modulate", Color(0.08, 0.08, 0.16), 1.0, 0.1)
	_tween_to(_shade, "color:a", 0.6, 1.0)
	_tween_to(self, "_shake", 2.2, JUMP, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)

	# Small flash on departure, then a full white-out at the end of the jump.
	var pop := _tween_to(_flash, "color:a", 0.35, 0.05)
	pop.tween_property(_flash, "color:a", 0.0, 0.25)
	pop.tween_interval(JUMP - 0.55)
	pop.tween_property(_flash, "color:a", 1.0, 0.25)
	await pop.finished

	_shake = 0.0
	await get_tree().create_timer(0.1).timeout
	var target := CHAPTER1_SCENE if GameState.story_mode else BATTLE_SCENE
	if GameState.story_mode and _lanjutkan:
		target = BabFlow.scene_simpanan()
	elif GameState.story_mode and _bab_dipilih > 1:
		target = BabFlow.scene_bab(_bab_dipilih)
	await _show_loading(target)
	if GameState.story_mode:
		# Story mode: lanjut dari titik simpan, atau mulai bab pilihan dari awal.
		if _lanjutkan:
			await BabFlow.lanjutkan()
		else:
			await BabFlow.mulai_bab(maxi(_bab_dipilih, 1))
		return
	await SceneManager.change_scene(target)


## White-out -> black loading screen. The side-view ship sits still above the
## bar while the next scene loads in the background.
func _show_loading(path: String) -> void:
	_loading_tip.text = TIPS.pick_random()
	_loading_bar.size.x = 0.0
	_loading.modulate.a = 0.0
	_loading.show()
	_place_loading_ship()
	var t := _tween_to(_fade, "color:a", 1.0, 0.35)
	_tween_to(_loading, "modulate:a", 1.0, 0.3, 0.2)
	await t.finished
	_flash.color.a = 0.0

	var threaded := ResourceLoader.load_threaded_request(path) == OK
	var elapsed := 0.0
	var shown := 0.0
	while true:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		elapsed += dt
		var real := 1.0
		if threaded:
			var progress := []
			var status := ResourceLoader.load_threaded_get_status(path, progress)
			if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				real = progress[0] if progress.size() > 0 else 0.0
			# LOADED or FAILED: let the bar finish; change_scene reports errors.
		# The bar never runs ahead of the real load, nor faster than the minimum time.
		var target := minf(real, elapsed / LOADING_MIN_TIME)
		shown = move_toward(shown, target, dt * 1.5)
		_loading_bar.size.x = _loading_bar_bg.size.x * shown
		if shown >= 1.0:
			break

	if threaded and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED:
		# Keep a reference so change_scene_to_file reuses the cached scene.
		_loaded_scene = ResourceLoader.load_threaded_get(path)
	await get_tree().create_timer(0.25).timeout


func _place_loading_ship() -> void:
	if not _loading_ship.visible:
		return
	var bar := _loading_bar_bg.position
	var w := _loading_bar_bg.size.x
	# Stays still, centred above the bar; only the bar fills up.
	_loading_ship.position = Vector2(
		bar.x + (w - _loading_ship.size.x) * 0.5,
		bar.y - _loading_ship.size.y - 3.0).round()


# ------------------------------------------------------------------ settings

func _on_volume_changed(value: float) -> void:
	var linear := value / 100.0
	AudioServer.set_bus_mute(0, linear <= 0.001)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(linear, 0.001)))


func _on_fullscreen_toggled(on: bool) -> void:
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED
	)


# ------------------------------------------------------------------ setting: tab KONTROL
#
# Tab KONTROL mengubah binding ArenaInput (dipakai semua arena battle-new/).
# Keyboard: 2 slot per aksi. Gamepad: 1 tombol stik per aksi. Perubahan langsung
# tersimpan ke user://battle_new_controls.cfg lewat ArenaInput.

## Aksi yang ditampilkan di panel + nama Indonesia-nya (urut seperti ArenaInput).
const CONTROL_ROWS: Array[StringName] = [
	ArenaInput.LEFT, ArenaInput.RIGHT, ArenaInput.UP, ArenaInput.DOWN,
	ArenaInput.ATTACK, ArenaInput.SKILL1, ArenaInput.ULT, ArenaInput.DASH,
	ArenaInput.GUARD, ArenaInput.SPRINT, ArenaInput.BEAT_LEFT, ArenaInput.BEAT_RIGHT,
	ArenaInput.PAUSE,
]

## true = tab gamepad sedang aktif, false = keyboard.
var _controls_gamepad := false
## Baris yang sedang menunggu tombol baru, atau &"" kalau tidak ada.
var _menunggu_aksi: StringName = &""
## Untuk keyboard: slot (0/1) yang ditunggu. Gamepad abaikan.
var _menunggu_slot := 0
## action -> tombol slot (keyboard: [Button, Button]; gamepad: [Button]).
var _control_tombol := {}
var _keyboard_sub_tab: Button
var _gamepad_sub_tab: Button
var _controls_hint: Label
var _controls_list: VBoxContainer
var _controls_head_utama: Label
var _controls_head_cadangan: Label

## Tata letak tab KONTROL (koordinat panel 280x176).
const CTRL_X := 14.0
const CTRL_W := 252.0
const SLOT_W := 58.0
const SLOT_GAP := 4
const ROW_PAD_L := 4.0
const ROW_PAD_R := 2.0
const SCROLLBAR_W := 3.0
const SCROLLBAR_GAP := 3


func _build_controls_page() -> void:
	ArenaInput.ensure_loaded()
	var pop_med := Bab1Font.font("medium")
	var pop_bold := Bab1Font.font("bold")

	# Sub-tab KEYBOARD / XBOX / GAMEPAD (gaya garis bawah, di bawah tab utama).
	var sub := HBoxContainer.new()
	sub.alignment = BoxContainer.ALIGNMENT_CENTER
	sub.add_theme_constant_override("separation", 6)
	_controls_page.add_child(sub)
	sub.position = Vector2(CTRL_X, 43)
	sub.size = Vector2(CTRL_W, 10)
	_keyboard_sub_tab = _sub_tab("KEYBOARD", pop_med)
	_keyboard_sub_tab.custom_minimum_size = Vector2(58, 10)
	_keyboard_sub_tab.pressed.connect(_show_controls_device.bind(false))
	sub.add_child(_keyboard_sub_tab)
	_gamepad_sub_tab = _sub_tab("XBOX / GAMEPAD", pop_med)
	_gamepad_sub_tab.custom_minimum_size = Vector2(58, 10)
	_gamepad_sub_tab.pressed.connect(_show_controls_device.bind(true))
	sub.add_child(_gamepad_sub_tab)

	# Petunjuk kecil di bawah sub-tab.
	_controls_hint = Label.new()
	_controls_hint.add_theme_font_override("font", pop_med)
	_controls_hint.add_theme_font_size_override("font_size", 5)
	_controls_hint.add_theme_color_override("font_color", Color(0.66, 0.74, 0.88, 0.85))
	_controls_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_controls_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_controls_page.add_child(_controls_hint)
	_controls_hint.position = Vector2(CTRL_X, 54)
	_controls_hint.size = Vector2(CTRL_W, 7)

	# Kartu daftar: latar tipis + header kolom tetap + isi yang bisa di-scroll.
	var kartu := Panel.new()
	kartu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var kartu_sb := StyleBoxFlat.new()
	kartu_sb.bg_color = Color(0.6, 0.75, 1.0, 0.035)
	kartu_sb.set_border_width_all(1)
	kartu_sb.border_color = Color(0.75, 0.88, 1.0, 0.12)
	kartu_sb.set_corner_radius_all(4)
	kartu.add_theme_stylebox_override("panel", kartu_sb)
	_controls_page.add_child(kartu)
	kartu.position = Vector2(CTRL_X, 63)
	kartu.size = Vector2(CTRL_W, 89)

	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", SLOT_GAP)
	_controls_page.add_child(header)
	header.position = Vector2(CTRL_X + 4 + ROW_PAD_L, 64)
	header.size = Vector2(CTRL_W - 8 - ROW_PAD_L, 8)
	var h_aksi := _header_label("AKSI", pop_med, HORIZONTAL_ALIGNMENT_LEFT)
	h_aksi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(h_aksi)
	_controls_head_utama = _header_label("UTAMA", pop_med, HORIZONTAL_ALIGNMENT_CENTER)
	header.add_child(_controls_head_utama)
	_controls_head_cadangan = _header_label("CADANGAN", pop_med, HORIZONTAL_ALIGNMENT_CENTER)
	_controls_head_cadangan.custom_minimum_size.x = SLOT_W
	header.add_child(_controls_head_cadangan)
	# Ruang selebar scrollbar + jaraknya, supaya kolom header lurus dengan isi.
	var spasi := Control.new()
	spasi.custom_minimum_size = Vector2(SCROLLBAR_W + SCROLLBAR_GAP + ROW_PAD_R - SLOT_GAP, 0)
	header.add_child(spasi)

	var garis := ColorRect.new()
	garis.mouse_filter = Control.MOUSE_FILTER_IGNORE
	garis.color = Color(0.75, 0.88, 1.0, 0.12)
	_controls_page.add_child(garis)
	garis.position = Vector2(CTRL_X + 4, 72)
	garis.size = Vector2(CTRL_W - 8, 1)

	# Daftar aksi dalam scroll (13 baris tidak muat tanpa scroll).
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	_gaya_scrollbar(scroll.get_v_scroll_bar())
	_controls_page.add_child(scroll)
	scroll.position = Vector2(CTRL_X + 4, 74)
	scroll.size = Vector2(CTRL_W - 8, 76)
	# Jarak antara isi dan scrollbar.
	var jarak := MarginContainer.new()
	jarak.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	jarak.add_theme_constant_override("margin_right", SCROLLBAR_GAP)
	scroll.add_child(jarak)
	_controls_list = VBoxContainer.new()
	_controls_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_controls_list.add_theme_constant_override("separation", 1)
	jarak.add_child(_controls_list)

	# Tombol "Kembalikan ke awal" (garis tipis, sejajar KEMBALI di kanan).
	var back_rect := Rect2(_settings_back_button.position, _settings_back_button.size)
	var reset := Button.new()
	reset.text = "KEMBALIKAN KE AWAL"
	reset.focus_mode = Control.FOCUS_ALL
	reset.add_theme_font_override("font", pop_med)
	reset.add_theme_font_size_override("font_size", 6)
	reset.add_theme_color_override("font_color", Color(0.9, 0.95, 1, 0.85))
	reset.add_theme_color_override("font_hover_color", Color(1, 1, 1, 1))
	reset.add_theme_color_override("font_focus_color", Color(1, 1, 1, 1))
	reset.add_theme_color_override("font_pressed_color", Color(1, 1, 1, 1))
	reset.add_theme_stylebox_override("normal", _gaya_kotak(Color(0.6, 0.75, 1, 0.04), Color(0.75, 0.88, 1, 0.3)))
	reset.add_theme_stylebox_override("hover", _gaya_kotak(Color(0.6, 0.75, 1, 0.14), Color(0.85, 0.94, 1, 0.6)))
	reset.add_theme_stylebox_override("pressed", _gaya_kotak(Color(0.7, 0.85, 1, 0.24), Color(1, 1, 1, 0.85)))
	reset.add_theme_stylebox_override("focus", _gaya_kotak(Color(0, 0, 0, 0), Color(0.85, 0.95, 1, 0.85)))
	reset.pressed.connect(_on_controls_reset)
	_controls_page.add_child(reset)
	# Ukuran diatur setelah masuk tree (kalau tidak, layout menimpanya).
	reset.position = Vector2(CTRL_X, back_rect.position.y)
	reset.size = Vector2(84, back_rect.size.y)

	_control_tombol.clear()
	var i := 0
	for aksi in CONTROL_ROWS:
		# Baris berbingkai halus, selang-seling supaya mudah dibaca.
		var baris := PanelContainer.new()
		var baris_sb := StyleBoxFlat.new()
		baris_sb.bg_color = Color(0.7, 0.82, 1.0, 0.05 if i % 2 == 0 else 0.0)
		baris_sb.set_corner_radius_all(2)
		baris_sb.content_margin_left = ROW_PAD_L
		baris_sb.content_margin_right = ROW_PAD_R
		baris_sb.content_margin_top = 1
		baris_sb.content_margin_bottom = 1
		baris.add_theme_stylebox_override("panel", baris_sb)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", SLOT_GAP)
		baris.add_child(row)
		var nama := Label.new()
		nama.text = String(ArenaInput.LABELS.get(aksi, aksi))
		nama.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nama.add_theme_font_override("font", pop_med)
		nama.add_theme_font_size_override("font_size", 6)
		nama.add_theme_color_override("font_color", Color(0.9, 0.94, 1, 0.92))
		nama.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(nama)
		# Slot tombol: keyboard 2, gamepad 1.
		var slots: Array[Button] = []
		for slot in 2:
			var b := _binding_button(pop_bold)
			b.pressed.connect(_on_binding_slot.bind(aksi, slot))
			row.add_child(b)
			slots.append(b)
		_control_tombol[aksi] = slots
		_controls_list.add_child(baris)
		i += 1
	_show_controls_device(false)


## Label header kolom (kecil, huruf besar, redup).
func _header_label(text: String, font: Font, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.text = text
	l.custom_minimum_size = Vector2(SLOT_W, 8)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", 5)
	l.add_theme_color_override("font_color", Color(0.62, 0.72, 0.88, 0.75))
	return l


## Kotak sudut membulat dengan bingkai 1 px (dipakai tombol di tab KONTROL).
func _gaya_kotak(bg: Color, border: Color, radius := 3) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_border_width_all(1)
	sb.border_color = border
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 3
	sb.content_margin_right = 3
	sb.content_margin_top = 0
	sb.content_margin_bottom = 0
	return sb


## Scrollbar tipis bergaya kapsul.
func _gaya_scrollbar(bar: VScrollBar) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.75, 0.88, 1.0, 0.08)
	track.set_corner_radius_all(2)
	track.content_margin_left = SCROLLBAR_W * 0.5
	track.content_margin_right = SCROLLBAR_W * 0.5
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color(0.75, 0.88, 1.0, 0.35)
	grab.set_corner_radius_all(2)
	var grab_hi := grab.duplicate() as StyleBoxFlat
	grab_hi.bg_color = Color(0.85, 0.94, 1.0, 0.55)
	var grab_tekan := grab.duplicate() as StyleBoxFlat
	grab_tekan.bg_color = Color(0.92, 0.97, 1.0, 0.75)
	bar.add_theme_stylebox_override("scroll", track)
	bar.add_theme_stylebox_override("scroll_focus", track)
	bar.add_theme_stylebox_override("grabber", grab)
	bar.add_theme_stylebox_override("grabber_highlight", grab_hi)
	bar.add_theme_stylebox_override("grabber_pressed", grab_tekan)
	bar.custom_minimum_size.x = SCROLLBAR_W


## Tombol slot binding (seperti tuts keyboard: gelap, bingkai tipis, Poppins).
func _binding_button(font: Font) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(SLOT_W, 10)
	b.focus_mode = Control.FOCUS_ALL
	b.clip_text = true
	b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", 6)
	b.add_theme_color_override("font_hover_color", Color(1, 1, 1, 1))
	b.add_theme_color_override("font_focus_color", Color(1, 1, 1, 1))
	b.add_theme_color_override("font_pressed_color", Color(1, 1, 1, 1))
	_gaya_slot(b, false)
	return b


## Gaya slot binding: normal, atau "menunggu tombol" (bingkai & teks kuning).
func _gaya_slot(b: Button, menunggu: bool) -> void:
	if menunggu:
		var tunggu := _gaya_kotak(Color(1.0, 0.82, 0.4, 0.14), Color(1.0, 0.84, 0.45, 0.9))
		for st in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(st, tunggu)
		b.add_theme_color_override("font_color", Color(1.0, 0.88, 0.55, 1))
		b.add_theme_color_override("font_hover_color", Color(1.0, 0.88, 0.55, 1))
		b.add_theme_color_override("font_focus_color", Color(1.0, 0.88, 0.55, 1))
		return
	b.add_theme_stylebox_override("normal", _gaya_kotak(Color(0.09, 0.12, 0.19, 0.95), Color(0.62, 0.76, 1, 0.22)))
	b.add_theme_stylebox_override("hover", _gaya_kotak(Color(0.14, 0.19, 0.29, 1), Color(0.8, 0.9, 1, 0.55)))
	b.add_theme_stylebox_override("pressed", _gaya_kotak(Color(0.2, 0.27, 0.4, 1), Color(0.92, 0.97, 1, 0.85)))
	b.add_theme_stylebox_override("focus", _gaya_kotak(Color(0, 0, 0, 0), Color(0.88, 0.96, 1, 0.9)))
	# Slot kosong ("-") tampil redup.
	b.add_theme_color_override("font_color", Color(1, 1, 1, 0.35 if b.text == "-" else 0.92))
	b.add_theme_color_override("font_hover_color", Color(1, 1, 1, 1))
	b.add_theme_color_override("font_focus_color", Color(1, 1, 1, 1))


## Sub-tab bergaya garis bawah (lebih ringan dari tab utama di atasnya).
func _sub_tab(text: String, font: Font) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", 6)
	var kosong := StyleBoxFlat.new()
	kosong.bg_color = Color(0, 0, 0, 0)
	kosong.content_margin_left = 4
	kosong.content_margin_right = 4
	# Garis bawah transparan supaya teks tidak bergeser saat tab aktif.
	kosong.border_width_bottom = 1
	kosong.border_color = Color(0, 0, 0, 0)
	var hover := kosong.duplicate() as StyleBoxFlat
	hover.border_width_bottom = 1
	hover.border_color = Color(0.85, 0.94, 1, 0.3)
	var aktif := kosong.duplicate() as StyleBoxFlat
	aktif.bg_color = Color(0.6, 0.75, 1, 0.1)
	aktif.border_width_bottom = 1
	aktif.border_color = Color(0.9, 0.96, 1, 0.95)
	aktif.corner_radius_top_left = 2
	aktif.corner_radius_top_right = 2
	var fokus := kosong.duplicate() as StyleBoxFlat
	fokus.set_border_width_all(1)
	fokus.border_color = Color(0.85, 0.95, 1, 0.6)
	fokus.set_corner_radius_all(2)
	b.add_theme_stylebox_override("normal", kosong)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", aktif)
	b.add_theme_stylebox_override("hover_pressed", aktif)
	b.add_theme_stylebox_override("focus", fokus)
	b.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	b.add_theme_color_override("font_pressed_color", Color(1, 1, 1, 1))
	b.add_theme_color_override("font_hover_color", Color(1, 1, 1, 0.85))
	b.add_theme_color_override("font_hover_pressed_color", Color(1, 1, 1, 1))
	b.add_theme_color_override("font_focus_color", Color(1, 1, 1, 0.85))
	return b


## Ganti tab besar SUARA & LAYAR <-> KONTROL.
func _show_settings_tab(controls: bool) -> void:
	_batal_tunggu_tombol()
	_audio_page.visible = not controls
	_controls_page.visible = controls
	_audio_tab.button_pressed = not controls
	_controls_tab.button_pressed = controls
	if controls:
		_refresh_controls()


## Ganti sub-tab KEYBOARD <-> GAMEPAD.
func _show_controls_device(gamepad: bool) -> void:
	_batal_tunggu_tombol()
	_controls_gamepad = gamepad
	_keyboard_sub_tab.button_pressed = not gamepad
	_gamepad_sub_tab.button_pressed = gamepad
	_controls_hint.text = (
		"Klik tombol stik untuk ganti. Esc batal."
		if gamepad else
		"Klik slot untuk ganti. Esc batal, Hapus untuk kosongkan."
	)
	_refresh_controls()


## Perbarui teks semua tombol binding sesuai device & binding sekarang.
func _refresh_controls() -> void:
	# Gamepad: 1 tombol selebar dua kolom; keyboard: kolom UTAMA + CADANGAN.
	var lebar_utama := SLOT_W * 2 + SLOT_GAP if _controls_gamepad else SLOT_W
	_controls_head_utama.text = "TOMBOL STIK" if _controls_gamepad else "UTAMA"
	_controls_head_utama.custom_minimum_size.x = lebar_utama
	_controls_head_cadangan.visible = not _controls_gamepad
	for aksi in CONTROL_ROWS:
		var slots: Array = _control_tombol.get(aksi, [])
		for slot in slots.size():
			var b: Button = slots[slot]
			if _controls_gamepad:
				# Gamepad: 1 tombol dipakai (slot 0), slot 1 disembunyikan.
				b.visible = slot == 0
				if slot == 0:
					b.text = ArenaInput.joy_text(aksi)
			else:
				b.visible = true
				b.text = ArenaInput.slot_text(aksi, slot)
			b.custom_minimum_size.x = lebar_utama if slot == 0 else SLOT_W
			_gaya_slot(b, false)
	_tandai_tombol_tunggu()


func _on_binding_slot(aksi: StringName, slot: int) -> void:
	# Pindah slot saat masih menunggu: kembalikan slot lama ke tampilan biasa.
	_batal_tunggu_tombol()
	_menunggu_aksi = aksi
	_menunggu_slot = slot
	_tandai_tombol_tunggu()


func _tandai_tombol_tunggu() -> void:
	if _menunggu_aksi == &"":
		return
	var slots: Array = _control_tombol.get(_menunggu_aksi, [])
	var idx := 0 if _controls_gamepad else _menunggu_slot
	if idx < slots.size():
		var b := slots[idx] as Button
		b.text = "tekan tombol..."
		_gaya_slot(b, true)


func _batal_tunggu_tombol() -> void:
	if _menunggu_aksi == &"":
		return
	_menunggu_aksi = &""
	_refresh_controls()


func _on_controls_reset() -> void:
	ArenaInput.reset_all()
	_batal_tunggu_tombol()
	_refresh_controls()


## Tangkap tombol baru saat satu slot sedang menunggu (dipanggil dari _input).
## Mengembalikan true kalau event dipakai untuk rebinding.
func _controls_tangkap(event: InputEvent) -> bool:
	if _menunggu_aksi == &"":
		return false
	if not event.is_pressed() or event.is_echo() or event is InputEventMouseMotion:
		return false
	# Esc batal; Hapus/Backspace mengosongkan slot (khusus keyboard).
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.physical_keycode == KEY_ESCAPE:
			_batal_tunggu_tombol()
			return true
		if not _controls_gamepad and (k.physical_keycode == KEY_DELETE or k.physical_keycode == KEY_BACKSPACE):
			ArenaInput.set_binding(_menunggu_aksi, _menunggu_slot, null)
			_menunggu_aksi = &""
			_refresh_controls()
			return true
	var desc := ArenaInput.describe_event(event)
	if desc.is_empty():
		return false
	if _controls_gamepad:
		# Tab gamepad hanya menerima tombol stik.
		if String(desc.get("type", "")) != "joy":
			return false
		ArenaInput.set_joy_binding(_menunggu_aksi, desc)
	else:
		# Tab keyboard menolak tombol stik.
		if String(desc.get("type", "")) == "joy":
			return false
		ArenaInput.set_binding(_menunggu_aksi, _menunggu_slot, desc)
	_menunggu_aksi = &""
	_refresh_controls()
	return true


# ------------------------------------------------------------------ input

func _input(event: InputEvent) -> void:
	# Rebinding kontrol di panel SETTING menyerap tombol berikutnya.
	if _settings_panel.visible and _menunggu_aksi != &"":
		if _controls_tangkap(event):
			get_viewport().set_input_as_handled()
		return
	# The launch prompt accepts a click anywhere, so catch it before the GUI.
	if _phase != Phase.READY:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_cancel_launch()
	elif event.is_action_pressed("ui_accept") or (
		event is InputEventMouseButton and event.pressed
		and event.button_index == MOUSE_BUTTON_LEFT
	):
		get_viewport().set_input_as_handled()
		_launch()


func _unhandled_input(event: InputEvent) -> void:
	match _phase:
		Phase.IDLE:
			if event.is_action_pressed("ui_cancel"):
				if _settings_panel.visible:
					_close_panel(_settings_panel)
				elif _credits_panel.visible:
					_close_panel(_credits_panel)
				else:
					return
				get_viewport().set_input_as_handled()
			elif event.is_action_pressed("ui_accept"):
				if _settings_panel.visible or _credits_panel.visible:
					return
				_on_start_pressed()
				get_viewport().set_input_as_handled()
		Phase.MODE:
			if event.is_action_pressed("ui_cancel"):
				var halaman := _extra_open()
				if halaman != null:
					_close_extra_panel(halaman)
				elif _panel_cerita != null and _panel_cerita.visible:
					_tutup_panel_cerita()
				elif _kotak_simpanan != null and _kotak_simpanan.visible:
					_tutup_simpanan()
				else:
					_close_mode_panel()
				get_viewport().set_input_as_handled()


# ------------------------------------------------------------------ titik simpan (Story Mode)

## Kotak kecil di atas kartu mode: LANJUT dari titik simpan, atau MULAI BARU.
## Dibuat lewat kode (gayanya meminjam tombol KEMBALI) supaya MainMenuAwal.tscn
## tidak perlu diubah.
## Buka panel MULAI STORY (kesulitan + pilih bab). `_bab_dipilih` > 0 berarti
## tombol "Chapter N" yang ditekan: bab itu langsung terpilih.
func _buka_panel_cerita() -> void:
	var ring := BabFlow.ringkasan_simpanan()
	if _panel_cerita == null:
		_panel_cerita = PanelCerita.buat(_story_button, _mode_back_button, ring)
		_panel_cerita.dipilih.connect(_panel_cerita_dipilih)
		_panel_cerita.batal.connect(_tutup_panel_cerita)
		_mode_panel.add_child(_panel_cerita)
	_panel_cerita.segarkan(ring)
	if _bab_dipilih > 0:
		_panel_cerita._pilih_bab(_bab_dipilih)
	_panel_cerita.show()
	_panel_cerita.modulate.a = 0.0
	_tween_to(_panel_cerita, "modulate:a", 1.0, 0.15)
	var isi: Control = _panel_cerita.get_node("Isi")
	isi.scale = Vector2.ONE * 0.9
	_tween_to(isi, "scale", Vector2.ONE, 0.25, 0.0, Tween.TRANS_BACK)
	_panel_cerita.fokus()


func _tutup_panel_cerita() -> void:
	if _panel_cerita != null:
		_panel_cerita.hide()
	_bab_dipilih = 0
	_story_button.grab_focus()


## Pemain menekan MULAI di panel: simpan pilihan, lalu lanjut ke animasi kapal.
func _panel_cerita_dipilih(bab: int, lanjut: bool, difficulty: int) -> void:
	GameState.set_difficulty(difficulty)
	_bab_dipilih = bab
	_lanjutkan = lanjut
	_panel_cerita.hide()
	_simpanan_dipilih = true
	_choose_mode(true)
	_simpanan_dipilih = false


func _tanya_simpanan() -> void:
	if _kotak_simpanan == null:
		_kotak_simpanan = _buat_kotak_simpanan()
		_mode_panel.add_child(_kotak_simpanan)
	var info: Label = _kotak_simpanan.get_node("Isi/Bingkai/Baris/Info")
	info.text = BabFlow.ringkasan_simpanan()
	_kotak_simpanan.show()
	_kotak_simpanan.modulate.a = 0.0
	_tween_to(_kotak_simpanan, "modulate:a", 1.0, 0.15)
	# "Isi" ada di titik tengah layar, jadi skalanya membesar dari tengah.
	var isi: Control = _kotak_simpanan.get_node("Isi")
	isi.scale = Vector2.ONE * 0.85
	_tween_to(isi, "scale", Vector2.ONE, 0.25, 0.0, Tween.TRANS_BACK)
	(_kotak_simpanan.get_node("Isi/Bingkai/Baris/Tombol/Lanjut") as Button).grab_focus()


func _tutup_simpanan() -> void:
	if _kotak_simpanan != null:
		_kotak_simpanan.hide()
	_story_button.grab_focus()


func _pilih_simpanan(lanjut: bool) -> void:
	_lanjutkan = lanjut
	_simpanan_dipilih = true
	_kotak_simpanan.hide()
	_choose_mode(true)
	# Kalau pemain nanti kembali ke kartu mode, tanyakan lagi.
	_simpanan_dipilih = false


## Susunan: KotakSimpanan > Dim, Isi (titik tengah) > Bingkai (panel) > Baris
## > Judul, Info, Tombol > Lanjut, Baru.
func _buat_kotak_simpanan() -> Control:
	var root := Control.new()
	root.name = "KotakSimpanan"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP

	var dim := ColorRect.new()
	dim.color = Color(0.005, 0.01, 0.03, 0.6)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)

	# Titik tengah layar; panelnya digeser setengah ukurannya supaya di tengah.
	var isi := Control.new()
	isi.name = "Isi"
	isi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	isi.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	root.add_child(isi)

	var bingkai := PanelContainer.new()
	bingkai.name = "Bingkai"
	bingkai.custom_minimum_size = Vector2(170, 52)
	bingkai.position = Vector2(-85, -26)
	bingkai.add_theme_stylebox_override("panel", _story_button.get_theme_stylebox("normal"))
	isi.add_child(bingkai)

	var baris := VBoxContainer.new()
	baris.name = "Baris"
	baris.alignment = BoxContainer.ALIGNMENT_CENTER
	baris.add_theme_constant_override("separation", 4)
	bingkai.add_child(baris)

	var judul := Label.new()
	judul.text = "TITIK SIMPAN DITEMUKAN"
	judul.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	judul.add_theme_font_size_override("font_size", 7)
	judul.add_theme_color_override("font_color", Color(1, 0.85, 0.5))
	baris.add_child(judul)

	var info := Label.new()
	info.name = "Info"
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_font_size_override("font_size", 6)
	info.add_theme_color_override("font_color", Color(0.78, 0.85, 1.0))
	baris.add_child(info)

	var tombol := HBoxContainer.new()
	tombol.name = "Tombol"
	tombol.alignment = BoxContainer.ALIGNMENT_CENTER
	tombol.add_theme_constant_override("separation", 6)
	baris.add_child(tombol)
	tombol.add_child(_tombol_simpanan("Lanjut", "LANJUT", true))
	tombol.add_child(_tombol_simpanan("Baru", "MULAI BARU", false))
	return root


func _tombol_simpanan(nama: String, teks: String, lanjut: bool) -> Button:
	var b := Button.new()
	b.name = nama
	b.text = teks
	b.custom_minimum_size = Vector2(60, 14)
	b.add_theme_font_size_override("font_size", 7)
	for gaya in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(gaya, _mode_back_button.get_theme_stylebox(gaya))
	for warna in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(warna, _mode_back_button.get_theme_color(warna))
	b.pressed.connect(_pilih_simpanan.bind(lanjut))
	b.mouse_entered.connect(b.grab_focus)
	return b


# ------------------------------------------------------------------ kartu mode

## Mempercantik kedua kartu mode lewat kode (tidak ada aset baru):
## font Poppins, garis aksen tipis di bawah nama mode, dan satu lambang kecil
## per mode yang digambar sendiri — buku terbuka untuk Story, pedang bersilang
## untuk Combat. Panel judul "PILIH MODE" & tombol KEMBALI ikut Poppins.
func _dress_cards() -> void:
	var tebal := Bab1Font.font("bold")
	var sedang := Bab1Font.font("medium")
	var biasa := Bab1Font.font("regular")
	if tebal == null:
		return   # file Poppins belum ada: biarkan tampilan bawaan

	# Judul panel & tombol kembali.
	_mode_title.add_theme_font_override("font", _spaced(sedang, 4))
	_mode_back_button.add_theme_font_override("font", sedang)

	# Desain PilihMode.pdf hanya menampilkan judul serif di kartu.
	# Nama sudah memakai Le Jour Serif dari scene, jadi jangan ditimpa Poppins.
	for card in [_story_button, _endless_button]:
		var desc: Label = card.get_node_or_null("Desc")
		if desc != null:
			desc.hide()


## Poppins dengan jarak antarhuruf (nama mode terasa lebih berkelas).
func _spaced(font: Font, spacing: int) -> Font:
	if font == null:
		return null
	var fv := FontVariation.new()
	fv.base_font = font
	fv.spacing_glyph = spacing
	return fv


## Lambang kartu: 0 = buku terbuka (Story), 1 = dua pedang bersilang (Combat).
func _draw_card_icon(cv: Control, jenis: int) -> void:
	var col := Color(0.92, 0.96, 1.0, 0.85)
	var c := cv.size * 0.5
	if jenis == 0:
		# Buku terbuka: dua halaman miring + punggung di tengah.
		var kiri := PackedVector2Array([
			c + Vector2(-5.5, -3.5), c + Vector2(-0.5, -2.2),
			c + Vector2(-0.5, 4.0), c + Vector2(-5.5, 2.6)])
		var kanan := PackedVector2Array([
			c + Vector2(5.5, -3.5), c + Vector2(0.5, -2.2),
			c + Vector2(0.5, 4.0), c + Vector2(5.5, 2.6)])
		cv.draw_colored_polygon(kiri, Color(col, 0.28))
		cv.draw_colored_polygon(kanan, Color(col, 0.28))
		for poly: PackedVector2Array in [kiri, kanan]:
			var tepi: PackedVector2Array = poly.duplicate()
			tepi.append(poly[0])
			cv.draw_polyline(tepi, col, 1.0)
		cv.draw_line(c + Vector2(0, -2.4), c + Vector2(0, 4.0), col, 1.0)
	else:
		# Dua pedang bersilang: bilah + gagang + pelindung tangan.
		for arah: float in [-1.0, 1.0]:
			var ujung := c + Vector2(arah * 5.0, -4.6)
			var pangkal := c + Vector2(-arah * 3.6, 4.6)
			cv.draw_line(pangkal, ujung, col, 1.6)
			cv.draw_line(ujung, ujung - Vector2(arah * 1.6, -1.6), Color(col, 0.9), 1.0)
			# Pelindung tangan, tegak lurus bilahnya.
			var sisi := (ujung - pangkal).normalized().orthogonal() * 2.2
			var guard := pangkal + (ujung - pangkal) * 0.2
			cv.draw_line(guard - sisi, guard + sisi, col, 1.0)


# ------------------------------------------------------------------ panel tambahan (RemakeTotal.pdf)
#
# Halaman 3 (CRAFTING) & 4 (COLLECTION) di RemakeTotal.pdf. Ukuran PDF 1440x810
# = persis 4,5x viewport 320x180, jadi semua angka di bawah = koordinat PDF / 4,5.
# Teks ditulis di ukuran poin PDF lalu diperkecil 1/4,5 (PDF_SCALE) supaya jarak
# antarhuruf (tracking) sama persis — Godot hanya mendukung spacing bilangan bulat.

const PDF_SCALE := 1.0 / 4.5
const TEX_HEADER := preload("res://asset/RemakeTotal/HeaderBarRound.png")
const TEX_CRAFT_FRAME := preload("res://asset/RemakeTotal/CraftPanelAlpha.png")
const TEX_COLL_FRAME := preload("res://asset/RemakeTotal/CollectionFrame.png")
const TEX_COLL_SLOT := preload("res://asset/RemakeTotal/CollectionSlot.png")
const FONT_OPENSANS := preload("res://asset/Font/OpenSans/OpenSans-Bold.woff")


## Label di ukuran poin PDF, diperkecil ke viewport. `rect` dalam px viewport.
func _pdf_label(text: String, font: Font, pt: int, rect: Rect2,
		align := HORIZONTAL_ALIGNMENT_CENTER, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.position = rect.position
	l.size = rect.size / PDF_SCALE
	l.scale = Vector2.ONE * PDF_SCALE
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", pt)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0.02, 0.05, 0.5))
	l.add_theme_constant_override("outline_size", 4)
	return l


func _tex_rect(tex: Texture2D, rect: Rect2, alpha := 1.0) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	t.position = rect.position
	t.size = rect.size
	t.self_modulate.a = alpha
	return t


## Kerangka bersama halaman 3 & 4: latar Bumi tetap terlihat, tombol BACK abu
## di pojok kiri atas, dan bilah judul di tengah atas.
func _extra_page(title: String, title_rect: Rect2) -> Control:
	var page := Control.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_STOP
	page.hide()
	add_child(page)

	# Bilah judul (HeaderBar.png, pt 496..944 x -17..55).
	page.add_child(_tex_rect(TEX_HEADER, Rect2(110.4, -4.0, 99.6, 16.0), 0.45))
	page.add_child(_pdf_label(title, _mode_tab_font(), 29, title_rect))

	# BACK: kotak abu membulat yang keluar dari tepi kiri atas (pt -22..146 x -25..52).
	var back := Button.new()
	back.name = "Back"
	back.focus_mode = Control.FOCUS_ALL
	back.position = Vector2(-4.9, -5.6)
	back.size = Vector2(37.3, 17.1)
	for st in ["normal", "hover", "pressed", "focus"]:
		back.add_theme_stylebox_override(st, _mode_back_button.get_theme_stylebox(st))
	back.add_child(_pdf_label("BACK", _mode_tab_font(), 23, Rect2(4.9, 6.2, 31.0, 6.4)))
	back.pressed.connect(func(): _close_extra_panel(page))
	back.mouse_entered.connect(back.grab_focus)
	page.add_child(back)
	return page


## Poppins + tracking yang sama dengan tombol BACK / CRAFTING / COLLECTION.
func _mode_tab_font() -> Font:
	var teks: Label = _mode_back_button.get_node_or_null("Teks")
	if teks != null:
		return teks.get_theme_font("font")
	return Bab1Font.font("regular")


func _build_extra_panels() -> void:
	# --- Halaman 3: CRAFTING. Bingkai CraftPanel.png (pt 20..1420 x -68..927);
	# isi mockup di PDF hanya contoh, jadi di atas bingkai kita taruh resep asli.
	_crafting_panel = _extra_page("CRAFTING", Rect2(142.7, 3.3, 34.4, 8.9))
	# Bingkai di bawah bilah judul & BACK (urutan gambar seperti di PDF).
	var bingkai := _tex_rect(TEX_CRAFT_FRAME, Rect2(4.4, -15.1, 311.2, 221.1))
	_crafting_panel.add_child(bingkai)
	_crafting_panel.move_child(bingkai, 0)
	# Tutup isi mockup dengan warna dasar panel, sisakan tepi bingkainya.
	var isi := Panel.new()
	isi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	isi.position = Vector2(24.0, 19.0)
	isi.size = Vector2(272.0, 152.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.063, 0.075, 0.106, 1.0)
	sb.set_corner_radius_all(3)
	isi.add_theme_stylebox_override("panel", sb)
	_crafting_panel.add_child(isi)
	_crafting_panel.move_child(isi, 1)

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(30.0, 24.0)
	scroll.size = Vector2(260.0, 142.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_crafting_panel.add_child(scroll)
	_craft_rows = VBoxContainer.new()
	_craft_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_craft_rows.add_theme_constant_override("separation", 3)
	scroll.add_child(_craft_rows)
	_refresh_crafting_rows()

	# --- Halaman 4: COLLECTION. Kartu kaca kiri (daftar chapter) & kanan (4 kotak).
	_collection_panel = _extra_page("COLLECTION", Rect2(138.2, 2.9, 43.6, 8.9))
	_collection_panel.add_child(_tex_rect(TEX_COLL_FRAME, Rect2(2.0, 21.6, 108.0, 153.1)))
	_collection_panel.add_child(_tex_rect(TEX_COLL_FRAME, Rect2(90.2, 16.2, 232.7, 164.2)))
	var y_bab := [52.4, 77.9, 103.4, 129.0]
	for i in 4:
		var b := Button.new()
		b.name = "Chapter%d" % (i + 1)
		b.position = Vector2(26.0, y_bab[i] - 5.0)
		b.size = Vector2(60.0, 10.0)
		b.flat = true
		b.focus_mode = Control.FOCUS_ALL
		b.add_theme_stylebox_override("focus", _mode_back_button.get_theme_stylebox("focus"))
		b.add_child(_pdf_label("Chapter %d" % (i + 1), FONT_OPENSANS, 35, Rect2(0, 0, 60.0, 10.0)))
		b.pressed.connect(_pilih_bab_koleksi.bind(i + 1))
		b.mouse_entered.connect(b.grab_focus)
		_collection_panel.add_child(b)
	var kotak := [
		Rect2(111.3, 43.3, 90.9, 46.2), Rect2(210.0, 43.3, 90.7, 46.2),
		Rect2(110.4, 108.7, 90.9, 46.4), Rect2(210.0, 108.7, 90.7, 46.4),
	]
	_collection_slots.clear()
	for r: Rect2 in kotak:
		var slot := _tex_rect(TEX_COLL_SLOT, r)
		_collection_panel.add_child(slot)
		_collection_slots.append(slot)
	_refresh_collection()


## Isi 4 kotak COLLECTION per chapter: CUTSCENE epik dulu (terkunci "???" sampai
## pernah dilewati, lalu bisa diklik untuk ditonton ulang), sisa kotak diisi
## barang di tas (hanya Chapter 1; barang belum punya data "dari bab berapa").
func _refresh_collection() -> void:
	var entri: Array = []
	for c: Dictionary in Koleksi.daftar(_collection_chapter):
		entri.append({"cutscene": c})
	if _collection_chapter == 1:
		for id in Inventory.counts:
			entri.append({"barang": id})
	for i in _collection_slots.size():
		var slot := _collection_slots[i]
		for c in slot.get_children():
			c.queue_free()
		if i >= entri.size():
			continue
		var sz := slot.size
		var warna := Color(0.2, 0.22, 0.26, 1.0)
		var rect := Rect2(4.0, 4.0, sz.x - 8.0, sz.y - 8.0)
		if entri[i].has("cutscene"):
			var c: Dictionary = entri[i]["cutscene"]
			var buka := Koleksi.terbuka(int(c["bab"]), String(c["babak"]))
			var teks := ("▶ %s\nTonton ulang" % c["judul"]) if buka else "???\nBelum dilewati"
			slot.add_child(_pdf_label(teks, FONT_OPENSANS, 26, rect,
				HORIZONTAL_ALIGNMENT_CENTER, warna if buka else warna.lightened(0.35)))
			if buka:
				var b := Button.new()
				b.flat = true
				b.focus_mode = Control.FOCUS_ALL
				b.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				b.add_theme_stylebox_override("focus", _mode_back_button.get_theme_stylebox("focus"))
				b.pressed.connect(_tonton_cutscene.bind(c))
				b.mouse_entered.connect(b.grab_focus)
				slot.add_child(b)
		else:
			var id = entri[i]["barang"]
			var it := Inventory.item(id)
			var nama := it.label() if it != null else String(id)
			slot.add_child(_pdf_label("%s\nx%d" % [nama, Inventory.counts[id]], FONT_OPENSANS, 26,
				rect, HORIZONTAL_ALIGNMENT_CENTER, warna))


## Putar ulang satu cutscene dari COLLECTION; selesai -> kembali ke menu utama.
func _tonton_cutscene(c: Dictionary) -> void:
	_play_klik_sfx()
	_fade_out_backsound(0.3)
	Koleksi.putar(c)


func _pilih_bab_koleksi(bab: int) -> void:
	_collection_chapter = bab
	_refresh_collection()


func _refresh_crafting_rows() -> void:
	if _craft_rows == null:
		return
	for c in _craft_rows.get_children():
		c.queue_free()
	var resep := Inventory.all_recipes()
	if resep.is_empty():
		_craft_rows.add_child(_pdf_label("Belum ada resep", FONT_OPENSANS, 29,
			Rect2(0, 0, 260.0, 12.0)))
		return
	for recipe in resep:
		var r: RecipeData = recipe
		# Satu baris = kartu gelap ala slot di mockup: nama, bahan, tombol RAKIT.
		var row := Panel.new()
		row.custom_minimum_size = Vector2(258.0, 22.0)
		var rs := StyleBoxFlat.new()
		rs.bg_color = Color(0.09, 0.1, 0.13, 1.0)
		rs.border_color = Color(0.36, 0.38, 0.44, 0.9)
		rs.set_border_width_all(1)
		rs.set_corner_radius_all(2)
		row.add_theme_stylebox_override("panel", rs)
		row.add_child(_pdf_label(r.label(), FONT_OPENSANS, 28, Rect2(5.0, 2.0, 84.0, 18.0),
			HORIZONTAL_ALIGNMENT_LEFT))
		var mats: PackedStringArray = []
		for it in r.inputs:
			mats.append("%s %d/%d" % [it.label(), Inventory.count(it), r.inputs[it]])
		var bahan := _pdf_label("  ".join(mats), Bab1Font.font("regular"), 22,
			Rect2(92.0, 2.0, 124.0, 18.0), HORIZONTAL_ALIGNMENT_LEFT, Color(0.78, 0.8, 0.86))
		# Resep berbahan banyak: potong teksnya, jangan menimpa tombol RAKIT.
		bahan.clip_text = true
		row.add_child(bahan)
		var cb := Button.new()
		cb.position = Vector2(220.0, 4.0)
		cb.size = Vector2(34.0, 14.0)
		cb.disabled = not Inventory.can_craft(r)
		cb.focus_mode = Control.FOCUS_ALL
		for st in ["normal", "hover", "pressed", "focus"]:
			cb.add_theme_stylebox_override(st, _mode_back_button.get_theme_stylebox(st))
		cb.add_theme_stylebox_override("disabled", _mode_back_button.get_theme_stylebox("normal"))
		cb.modulate.a = 0.45 if cb.disabled else 1.0
		cb.add_child(_pdf_label("RAKIT", _mode_tab_font(), 23, Rect2(0, 0.4, 34.0, 13.2)))
		cb.pressed.connect(func(): Inventory.craft(r); _refresh_crafting_rows())
		row.add_child(cb)
		_craft_rows.add_child(row)


func _open_extra(panel: Control) -> void:
	if _phase != Phase.MODE:
		return
	for p in [_crafting_panel, _collection_panel]:
		p.hide()
	# Halaman 3 & 4 menggantikan kartu mode (latar Bumi tetap).
	_mode_panel.hide()
	panel.show()
	panel.modulate.a = 0.0
	_tween_to(panel, "modulate:a", 1.0, 0.18)
	get_viewport().gui_release_focus()


func _open_crafting_panel() -> void:
	_refresh_crafting_rows()
	_open_extra(_crafting_panel)


func _open_collection_panel() -> void:
	_refresh_collection()
	_open_extra(_collection_panel)


func _close_extra_panel(panel: Control) -> void:
	panel.hide()
	if _phase == Phase.MODE:
		_reset_mode_button_zoom()
		_mode_panel.show()
		_mode_panel.modulate.a = 1.0
		_story_button.grab_focus()


func _extra_open() -> Control:
	for p in [_crafting_panel, _collection_panel]:
		if p != null and p.visible:
			return p
	return null
