extends Node
## Tes sistem senjata & perlengkapan (battle-new).
##   godot --headless --path . res://battle-new/tests/TestWeapons.tscn
##
## Yang diperiksa:
##   - aturan tas senjata: paling banyak 1, jatuhan TIDAK dibagi empat, resep
##     mati kalau sudah punya
##   - aturan pasang: LMB + RMB boleh bareng, BOTH sendirian, pasang di tombol
##     yang sudah terpakai melepas yang lama, senjata hilang dari tas = lepas
##   - simpanan: senjata terpasang ikut tersimpan & kembali; id palsu dibuang
##   - status: DOT melukai sesuai waktu, SLOW memperlambat, STUN membekukan AI,
##     bos menolak STUN tapi tetap kena SLOW, kena lagi = durasi diperbarui
##   - A Certain Lance: ancang-ancang menahan frame 1 lalu menusuk & menerjang,
##     menembus beberapa musuh dan mengenai tiap musuh BERULANG (multi-hit),
##     lifesteal RATA 1 HP hanya di ketukan pertama tiap musuh, LMB boleh ditahan (repeat_on_hold), kelopak lahir di ujung tombak
##   - Masamura: kedua tebasan kena, lifesteal menyembuhkan (tebasan kedua
##     lebih banyak), satu musuh kena sekali per tebasan, tidak bisa ditahan,
##     frame 7 tidak melukai, cooldown dihitung sejak ditekan
##   - Cold Line: satu tekan = 3 pancaran es membuka seperti kipas, tiap
##     pancaran 3 damage

const ArenaScene := preload("res://battle-new/BattleArena.tscn")
const MASAMURA := "res://data/items/masamura.tres"

var failures := 0
var checks := 0
var sections_done := 0
const EXPECTED_SECTIONS := 9


func check(cond: bool, msg: String) -> void:
	checks += 1
	if cond:
		print("  ok   ", msg)
	else:
		failures += 1
		printerr("  FAIL ", msg)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	await get_tree().physics_frame
	print("\n=== Data senjata ===")
	test_data(); sections_done += 1
	print("\n=== Tas: aturan senjata ===")
	test_bag(); sections_done += 1
	print("\n=== Pasang / lepas ===")
	test_equip(); sections_done += 1
	print("\n=== Simpanan ===")
	test_save(); sections_done += 1
	print("\n=== Status (DOT / SLOW / STUN) ===")
	await test_status(); sections_done += 1
	print("\n=== Masamura di arena ===")
	await test_masamura(); sections_done += 1
	print("
=== A Certain Lance di arena ===")
	await test_lance(); sections_done += 1
	print("
=== Cold Line di arena ===")
	await test_cold_line(); sections_done += 1
	print("
=== Tebasan Seribu (ultimate) di arena ===")
	await test_slash_ult(); sections_done += 1
	check(sections_done == EXPECTED_SECTIONS, "setiap bagian tes selesai sampai akhir")
	print("\n%d pemeriksaan, %s" % [checks, "SEMUA LULUS" if failures == 0 else "%d GAGAL" % failures])
	get_tree().quit(1 if failures else 0)


func masamura() -> WeaponData:
	return Inventory.item("masamura") as WeaponData


## Senjata buatan tes (tanpa file .tres) untuk menguji aturan slot.
func fake(id: String, slot: int) -> WeaponData:
	var w := WeaponData.new()
	w.id = id
	w.display_name = id
	w.slot = slot
	w.action = MasamuraAction.new()
	Inventory._items[id] = w   # daftar sementara, dibersihkan di akhir bagian
	return w


func forget(w: WeaponData) -> void:
	Inventory._items.erase(w.id)


# ------------------------------------------------------------------ data

func test_data() -> void:
	var w := masamura()
	check(w != null, "data/items/masamura.tres terbaca")
	check(w is WeaponData, "masamura.tres = WeaponData")
	check(w.slot == WeaponData.Slot.RMB, "Masamura memakai RMB")
	check(w.buttons() == ["rmb"], "buttons() = [rmb]")
	check(w.kind == ItemData.Kind.ITEM, "dihitung barang jadi (bukan bahan)")
	check(w.action is MasamuraAction, "action = MasamuraAction")
	# Angka di .tres boleh diubah tim untuk balancing; yang diuji di sini adalah
	# ATURAN-nya, memakai angka bawaan script (cooldown 1 dtk, 11 frame, ...).
	var act := MasamuraAction.new()
	act.cooldown = 1.0
	check(is_zero_approx(act.mana_cost), "tanpa mana")
	check(act.frame_times.size() == 11, "11 frame (%d)" % act.frame_times.size())

	# Pembagian frame: 1-6 tebasan 1, 7 tidak kena, 8-11 tebasan 2.
	for f in [1, 3, 6]:
		check(act.slash_at(f) == 0, "frame %d = tebasan 1" % f)
	check(act.slash_at(7) == -1, "frame 7 tidak melukai (ancang-ancang)")
	for f in [8, 11]:
		check(act.slash_at(f) == 1, "frame %d = tebasan 2" % f)
	check(act.slash2_lifesteal > act.slash1_lifesteal, "tebasan kedua menyembuhkan lebih banyak")

	# Waktu -> frame. 1-5 cepat (0.05), frame 6 & 7 lebih lama (0.1).
	check(act.frame_at(0.0) == 1, "t=0 -> frame 1")
	check(act.frame_at(0.26) == 6, "t=0.26 -> frame 6 (mulai melambat)")
	check(act.frame_at(0.36) == 7, "t=0.36 -> frame 7")
	check(act.frame_at(0.46) == 8, "t=0.46 -> frame 8 (tebasan 2 kena)")
	check(act.frame_at(0.66) == -1, "setelah 0.65 detik animasi selesai")
	var total := 0.0
	for t: float in act.frame_times:
		total += t
	check(absf(total - 0.65) < 0.001, "lama animasi 0.65 detik (%.2f)" % total)
	check(act.cooldown >= total, "cooldown tidak lebih pendek dari animasinya")

	# Potongan sprite: 11 frame dari kisi 3x4.
	var f0 := ArenaArt.masamura_frame(0)
	var f10 := ArenaArt.masamura_frame(10)
	check(f0.region == Rect2(0, 0, 112, 67), "frame 1 dipotong di pojok kiri atas")
	check(f10.region == Rect2(112, 201, 112, 67), "frame 11 = kolom 2, baris 4")
	check(ArenaArt.masamura_frame(99) == f10, "index di luar batas dijepit (tidak crash)")


# ------------------------------------------------------------------ tas

func test_bag() -> void:
	Inventory.clear()
	var w := masamura()
	check(Inventory.cap(w) == 1, "batas senjata = 1")
	check(Inventory.cap(Inventory.item("mata_kapak")) == Inventory.STACK_MAX, "bahan tetap 30")
	check(Inventory.add(w, 1) == 1, "dapat 1 Masamura")
	check(Inventory.add(w, 5) == 0, "tambah lagi tidak menambah apa pun")
	check(Inventory.count(w) == 1, "isinya tetap 1")

	# Jatuhan senjata tidak dibagi empat (1 drop = 1 senjata).
	Inventory.clear()
	Inventory.add_pending(w, 1)
	var gained := Inventory.commit_pending()
	check(gained.get("masamura", 0) == 1, "jatuhan 1 senjata -> masuk 1 (tanpa dibagi 4)")
	check(Inventory.count(w) == 1, "senjata ada di tas")
	# Bahan biasa tetap dibagi empat.
	var bahan := Inventory.item("mata_kapak")
	Inventory.add_pending(bahan, 8)
	Inventory.commit_pending()
	check(Inventory.count(bahan) == 2, "bahan 8 -> masuk 2 (tetap dibagi 4)")

	# Resep: mati kalau senjatanya sudah dipunya.
	var resep: RecipeData = null
	for r in Inventory.all_recipes():
		if r.output == w:
			resep = r
	check(resep != null, "resep Masamura ada")
	check(not Inventory.can_craft(resep), "sudah punya -> tidak bisa dirakit lagi")
	Inventory.clear()
	for it: ItemData in resep.inputs:
		Inventory.add(it, resep.inputs[it])
	check(Inventory.can_craft(resep), "bahan lengkap & belum punya -> bisa dirakit")
	check(Inventory.craft(resep), "merakit berhasil")
	check(Inventory.count(w) == 1, "dapat 1 Masamura dari meja rakit")
	for it: ItemData in resep.inputs:
		check(Inventory.count(it) == 0, "bahan %s habis dipakai" % it.id)


# ------------------------------------------------------------------ pasang / lepas

func test_equip() -> void:
	Inventory.clear()
	var rmb := masamura()
	var lmb := fake("uji_lmb", WeaponData.Slot.LMB)
	var both := fake("uji_both", WeaponData.Slot.BOTH)

	check(not Inventory.equip(rmb), "tidak bisa memasang senjata yang tidak dipunya")
	Inventory.add(rmb, 1)
	Inventory.add(lmb, 1)
	Inventory.add(both, 1)

	check(Inventory.equip(rmb), "pasang Masamura (RMB)")
	check(Inventory.weapon_on("rmb") == rmb, "RMB = Masamura")
	check(Inventory.weapon_on("lmb") == null, "LMB masih bawaan")
	check(Inventory.is_equipped(rmb), "is_equipped true")

	check(Inventory.equip(lmb), "pasang senjata LMB juga")
	check(Inventory.weapon_on("lmb") == lmb and Inventory.weapon_on("rmb") == rmb,
		"LMB + RMB bisa dipakai bersamaan")

	# BOTH mengambil dua tombol: dua senjata lama otomatis lepas.
	check(Inventory.equip(both), "pasang senjata LMB+RMB")
	check(Inventory.weapon_on("lmb") == both and Inventory.weapon_on("rmb") == both,
		"senjata LMB+RMB memegang dua tombol")
	check(not Inventory.is_equipped(lmb) and not Inventory.is_equipped(rmb),
		"senjata lama otomatis dilepas")

	# Sebaliknya: senjata satu tombol melepas senjata BOTH seluruhnya.
	check(Inventory.equip(rmb), "pasang Masamura lagi")
	check(not Inventory.is_equipped(both), "senjata LMB+RMB dilepas seluruhnya")
	check(Inventory.weapon_on("lmb") == null, "tombol LMB kembali ke bawaan")

	# Lepas manual & senjata yang hilang dari tas.
	Inventory.unequip(rmb)
	check(not Inventory.is_equipped(rmb) and Inventory.equipped.is_empty(), "LEPAS mengosongkan tombol")
	Inventory.equip(rmb)
	Inventory.add(rmb, -1)
	check(Inventory.count(rmb) == 0 and not Inventory.is_equipped(rmb),
		"senjata yang hilang dari tas ikut terlepas")
	Inventory.add(rmb, 1)
	Inventory.equip(rmb)
	Inventory.clear()
	check(Inventory.equipped.is_empty(), "KOSONGKAN tas juga melepas senjata")
	forget(lmb)
	forget(both)


# ------------------------------------------------------------------ simpanan

func test_save() -> void:
	Inventory.clear()
	var w := masamura()
	Inventory.add(w, 1)
	Inventory.add(Inventory.item("mata_kapak"), 4)
	Inventory.equip(w)
	var tas := Inventory.to_save()
	var pasang := Inventory.equipment_to_save()
	check(pasang.get("rmb", "") == "masamura", "senjata terpasang masuk simpanan")

	Inventory.clear()
	Inventory.load_save(tas, pasang)
	check(Inventory.count(w) == 1, "senjata kembali dari simpanan")
	check(Inventory.weapon_on("rmb") == w, "senjata terpasang kembali ke RMB")
	check(Inventory.count(Inventory.item("mata_kapak")) == 4, "bahan juga kembali")

	# Simpanan lama (tanpa bagian equipment) tetap terbaca: tidak pakai senjata.
	Inventory.load_save(tas)
	check(Inventory.count(w) == 1 and Inventory.equipped.is_empty(),
		"simpanan lama tanpa equipment -> tas utuh, tanpa senjata terpasang")
	# Isi simpanan yang tidak masuk akal dibuang dengan rapi.
	Inventory.load_save(tas, {"rmb": "barang_hantu"})
	check(Inventory.equipped.is_empty(), "id senjata yang tidak ada dibuang")
	Inventory.load_save(tas, {"lmb": "masamura"})
	check(Inventory.equipped.is_empty(), "senjata RMB di tombol LMB ditolak")
	Inventory.load_save({}, pasang)
	check(Inventory.equipped.is_empty(), "senjata terpasang tanpa barangnya di tas ditolak")
	Inventory.clear()


# ------------------------------------------------------------------ status

func test_status() -> void:
	var out := await arena_with([load("res://data/enemies/kapak.tres")])
	var a: BattleArena = out[0]
	var e: ArenaEnemy = out[2]
	park(e)
	e.max_hp = 1000   # cukup tebal supaya tidak mati di tengah tes status
	e.hp = 1000

	# DOT: 10 damage/detik selama 1 detik.
	var hp0 := e.hp
	check(e.apply_status(ArenaActor.Status.DOT, 1.0, 10.0), "DOT menempel")
	check(e.has_status(ArenaActor.Status.DOT), "has_status true")
	e._tick_statuses(0.5)
	check(e.hp == hp0 - 5, "0.5 detik DOT 10/s -> 5 damage (%d)" % (hp0 - e.hp))
	e._tick_statuses(0.5)
	check(e.hp == hp0 - 10, "1 detik penuh -> 10 damage (%d)" % (hp0 - e.hp))
	check(not e.has_status(ArenaActor.Status.DOT), "DOT habis setelah durasinya")
	# Damage pecahan tidak hilang: 0.1 detik x 10 kali = tetap 10 damage.
	var hp1 := e.hp
	e.apply_status(ArenaActor.Status.DOT, 1.0, 10.0)
	for i in 10:
		e._tick_statuses(0.1)
	check(hp1 - e.hp == 10, "damage pecahan dikumpulkan, tidak hilang (%d)" % (hp1 - e.hp))
	e._statuses.clear()   # sisa pecahan waktu float jangan bocor ke tes berikut

	# SLOW: pengali kecepatan.
	check(is_equal_approx(e.move_speed_mult(), 1.0), "tanpa SLOW pengali 1.0")
	e.apply_status(ArenaActor.Status.SLOW, 1.0, 0.25)
	check(is_equal_approx(e.move_speed_mult(), 0.25), "SLOW 0.25 -> pengali 0.25")
	e.apply_status(ArenaActor.Status.SLOW, 1.0, 0.0)
	check(is_zero_approx(e.move_speed_mult()), "SLOW 0.0 = beku total")
	# Kena lagi = durasi diperbarui (yang lebih panjang menang), nilai diganti.
	e.apply_status(ArenaActor.Status.SLOW, 5.0, 0.5)
	e._tick_statuses(1.5)
	check(e.has_status(ArenaActor.Status.SLOW), "durasi diperbarui saat kena lagi")
	check(is_equal_approx(e.move_speed_mult(), 0.5), "nilainya ikut yang terbaru")

	# STUN: AI berhenti (state & waktunya tidak maju).
	e.state = ArenaEnemy.State.MOVE
	e._state_time = 0.0
	e.apply_status(ArenaActor.Status.STUN, 5.0, 0.0)
	check(e.is_stunned(), "musuh pingsan")
	await frames(10)
	check(e.state == ArenaEnemy.State.MOVE, "selama pingsan state tidak berubah")
	check(e._state_time <= 0.001, "waktu state tidak maju (%.2f)" % e._state_time)
	check(e.velocity == Vector2.ZERO, "pingsan = berhenti bergerak")
	await kill_arena(a)

	# Bos: kebal STUN, tetap kena SLOW & DOT.
	var out2 := await arena_with([ArenaWaves.tiang()])
	var a2: BattleArena = out2[0]
	var bos: ArenaEnemy = out2[2]
	check(bos.is_boss, "Tiang Dunia = bos")
	check(not bos.apply_status(ArenaActor.Status.STUN, 2.0, 0.0), "bos menolak STUN")
	check(not bos.is_stunned(), "bos tidak pingsan")
	check(bos.apply_status(ArenaActor.Status.SLOW, 2.0, 0.3), "bos tetap kena SLOW")
	check(is_equal_approx(bos.move_speed_mult(), 0.3), "SLOW bos berlaku (termasuk beku)")
	check(bos.apply_status(ArenaActor.Status.DOT, 2.0, 5.0), "bos tetap kena DOT")
	await kill_arena(a2)

	# Status tidak menempel ke yang sudah mati, dan hilang saat mati.
	var out3 := await arena_with([load("res://data/enemies/kapak.tres")])
	var a3: BattleArena = out3[0]
	var e3: ArenaEnemy = out3[2]
	e3._invuln = 0.0   # kebal sesaat setelah muncul
	e3.apply_status(ArenaActor.Status.SLOW, 9.0, 0.1)
	e3.hurt(99999, Vector2.RIGHT, 0.0)
	check(not e3.is_alive(), "musuh mati")
	check(not e3.has_status(ArenaActor.Status.SLOW), "status dibersihkan saat mati")
	check(not e3.apply_status(ArenaActor.Status.DOT, 1.0, 5.0), "yang sudah mati tidak bisa kena status")
	await kill_arena(a3)


# ------------------------------------------------------------------ Masamura di arena

func test_masamura() -> void:
	Inventory.clear()
	var w := masamura()
	Inventory.add(w, 1)
	Inventory.equip(w)
	# Senjata dibaca saat Bara dibuat, jadi arena dibuat SETELAH memasangnya.
	var out := await arena_with([load("res://data/enemies/kapak.tres")])
	var a: BattleArena = out[0]
	var pl: ArenaPlayer = out[1]
	var e: ArenaEnemy = out[2]
	check(pl.weapon("rmb") == w, "Bara memakai Masamura di RMB")
	check(pl.weapon("lmb") == null, "LMB tetap bawaan")
	var act := pl.weapon_action("rmb") as MasamuraAction
	check(act != null and act != w.action, "aksi disalin (state tidak dibagi dengan .tres)")
	# Angka uji tetap (bukan angka balancing di .tres): cooldown lebih lama dari
	# animasinya, busur standar, hitbox tidak diperbesar.
	act.cooldown = 1.0
	act.reach = 45.0
	act.arc_degrees = 150.0
	act.slash1_reach = 0.0
	act.slash2_reach = 0.0
	act.slash1_arc_degrees = 0.0
	act.slash2_arc_degrees = 0.0
	act.slash1_damage = 8
	act.slash2_damage = 8
	act.slash1_lifesteal = 0.1
	act.slash2_lifesteal = 0.3
	act.show_hitbox = false
	var info := pl.weapon_slot_info("rmb")
	check(info.size() == 3 and String(info[0]) == "Masamura", "slot HUD memakai nama senjata")
	check(is_equal_approx(float(info[1]), act.cooldown), "slot HUD memakai cooldown senjata")

	# Musuh tepat di depan Bara (kanan), diparkir & tidak kebal. Bidikan dikunci
	# ke arah hadap supaya tes tidak bergantung pada posisi mouse.
	ArenaInput.aim_mode = ArenaInput.Aim.FACING
	pl.facing = Vector2.RIGHT
	park(e)
	e.max_hp = 5000   # tebal: tes ini menebasnya berkali-kali
	e.hp = 5000
	place_in_front(pl, e, 20.0)
	e._invuln = 0.0
	pl.hp = pl.max_hp - 30
	var hp_before := pl.hp
	var e_hp := e.hp
	var dmg: Array[int] = []
	e.damaged.connect(func(_who: ArenaActor, n: int) -> void: dmg.append(n))

	check(pl.try_skill1(), "RMB memakai senjata")
	check(act.is_running(), "aksi berjalan")
	check(is_equal_approx(pl.cd_skill1, act.cooldown), "cooldown dihitung sejak ditekan")
	check(dmg.size() == 1, "tebasan 1 langsung kena sekali (%d)" % dmg.size())
	check(a.fx_layer().get_children().any(func(n: Node) -> bool:
		return n is AudioStreamPlayer and n.stream == MasamuraAction.SFX_HIT),
		"bunyi murasama-hit diputar saat musuh kena")
	# Batas bunyi "kena": tebasan yang mengenai banyak musuh tidak menumpuk.
	act.max_hit_sounds = 2
	for i in 5:
		act._play_hit_sfx(pl)
	check(act._hit_sounds_playing(pl) == 2, "5x kena bersamaan -> cuma 2 bunyi (%d)" % act._hit_sounds_playing(pl))
	check(a.fx_layer().get_children().any(func(n: Node) -> bool:
		return n is AudioStreamPlayer and n.stream == MasamuraAction.SFX_SLASH1),
		"bunyi tebasan 1 diputar saat ditekan")
	check(dmg[0] == act.slash1_damage, "damage tebasan 1 = %d" % act.slash1_damage)
	check(pl.hp > hp_before, "lifesteal tebasan 1 menyembuhkan Bara")
	var heal1 := pl.hp - hp_before
	# Ditahan / ditekan lagi saat cooldown: tidak ada tebasan tambahan.
	check(not pl.try_skill1(), "tidak bisa dipakai lagi selama cooldown (tidak bisa ditahan)")
	check(dmg.size() == 1, "menekan lagi tidak menambah tebasan")

	# Tunggu sampai animasi (0.7 detik) selesai: tebasan kedua harus ikut kena.
	var hp_mid := pl.hp
	var guard := 0
	while act.is_running() and guard < 300:
		guard += 1
		await get_tree().physics_frame
	check(not act.is_running(), "aksi berhenti sendiri setelah frame terakhir")
	check(dmg.size() == 2, "satu tekan = dua tebasan (%d kali kena)" % dmg.size())
	check(e.hp == e_hp - act.slash1_damage - act.slash2_damage,
		"total damage dua tebasan = %d" % (act.slash1_damage + act.slash2_damage))
	var heal2 := pl.hp - hp_mid
	check(heal2 > 0, "lifesteal tebasan 2 menyembuhkan")
	check(heal2 > heal1, "tebasan 2 menyembuhkan lebih banyak (%d > %d)" % [heal2, heal1])
	check(a.fx_layer().get_children().all(func(n: Node) -> bool: return not (n is Sprite2D and n.texture == null)),
		"VFX dibersihkan setelah selesai")

	# Musuh di belakang Bara (di luar busur) tidak kena.
	await frames(70)   # tunggu cooldown
	place_in_front(pl, e, 20.0, Vector2.LEFT)
	e._invuln = 0.0
	var before_back := e.hp
	pl.facing = Vector2.RIGHT
	check(pl.try_skill1(), "tebas lagi setelah cooldown")
	await frames(60)
	check(e.hp == before_back, "musuh di belakang (di luar busur) tidak kena")

	# Musuh yang terlalu jauh juga tidak kena.
	await frames(70)
	place_in_front(pl, e, maxf(act.reach_of(0), act.reach_of(1)) + e.radius + 25.0)
	e._invuln = 0.0
	var before_far := e.hp
	pl.facing = Vector2.RIGHT
	check(pl.try_skill1(), "tebas ke arah musuh jauh")
	await frames(60)
	check(e.hp == before_far, "musuh di luar jangkauan tidak kena")

	# Hitbox per tebasan: tebasan 1 dipendekkan, musuh di antara dua jangkauan
	# hanya kena tebasan 2. Penanda debug muncul kalau show_hitbox nyala.
	await frames(70)
	act.reach = 40.0
	act.arc_degrees = 150.0
	act.slash1_reach = 15.0
	act.slash2_reach = 0.0
	act.show_hitbox = true
	check(is_equal_approx(act.reach_of(0), 15.0), "tebasan 1 memakai jangkauannya sendiri")
	check(is_equal_approx(act.reach_of(1), 40.0), "tebasan 2 (0 = umum) memakai reach umum")
	act.slash2_arc_degrees = 30.0
	check(is_equal_approx(act.arc_of(1), 30.0) and is_equal_approx(act.arc_of(0), 150.0),
		"lebar busur juga bisa diatur per tebasan")
	act.slash2_arc_degrees = 0.0
	place_in_front(pl, e, 15.0 + e.radius + 10.0)
	e._invuln = 0.0
	pl.facing = Vector2.RIGHT
	var hits_split: Array[int] = []
	var on_dmg := func(_who: ArenaActor, n: int) -> void: hits_split.append(n)
	e.damaged.connect(on_dmg)
	check(pl.try_skill1(), "tebas dengan hitbox berbeda per tebasan")
	var dbg_seen := a.fx_layer().get_children().any(func(n: Node) -> bool: return n is WeaponHitboxDebug)
	check(dbg_seen, "show_hitbox = true -> penanda hitbox muncul")
	await frames(60)
	e.damaged.disconnect(on_dmg)
	check(hits_split.size() == 1 and hits_split[0] == act.slash2_damage,
		"musuh di luar jangkauan tebasan 1 hanya kena tebasan 2 (%s)" % str(hits_split))
	await frames(2)
	check(not a.fx_layer().get_children().any(func(n: Node) -> bool: return n is WeaponHitboxDebug),
		"penanda hitbox dibersihkan setelah tebasan selesai")
	act.show_hitbox = false
	ArenaInput.aim_mode = ArenaInput.Aim.AUTO

	# Bara mati di tengah tebasan: aksi dibatalkan, VFX ikut hilang.
	await frames(70)
	place_in_front(pl, e, 20.0)
	e._invuln = 0.0
	pl.facing = Vector2.RIGHT
	check(pl.try_skill1(), "tebas sekali lagi")
	check(act.is_running(), "aksi berjalan sebelum Bara mati")
	pl.hurt(99999, Vector2.LEFT, 0.0)
	await frames(3)
	check(not act.is_running(), "Bara mati -> aksi senjata dibatalkan")

	await kill_arena(a)
	Inventory.clear()


# ------------------------------------------------------------------ A Certain Lance

func test_lance() -> void:
	Inventory.clear()
	var w := Inventory.item("a_certain_lance") as WeaponData
	check(w != null and w is WeaponData, "data/items/a_certain_lance.tres terbaca")
	check(w.slot == WeaponData.Slot.LMB, "A Certain Lance memakai LMB")
	check(w.action is LanceAction, "action = LanceAction")
	# Potongan sprite: 7 frame dari kisi 2x4 (128x64 per sel).
	check(ArenaArt.lance_frame(0).region == Rect2(0, 0, 128, 64), "frame 1 di pojok kiri atas")
	check(ArenaArt.lance_frame(6).region == Rect2(0, 192, 128, 64), "frame 7 = kolom 1, baris 4")
	check(ArenaArt.lance_frame(99) == ArenaArt.lance_frame(6), "index di luar batas dijepit")

	Inventory.add(w, 1)
	Inventory.equip(w)
	# Dua Kapak sejajar: menguji tembus (dua-duanya kena sekali).
	var kapak: EnemyData = load("res://data/enemies/kapak.tres")
	var out := await arena_with([kapak, kapak])
	var a: BattleArena = out[0]
	var pl: ArenaPlayer = out[1]
	var e1: ArenaEnemy = out[2]
	var e2: ArenaEnemy = out[3]
	check(pl.weapon("lmb") == w, "Bara memakai tombak di LMB")
	check(pl.weapon("rmb") == null, "RMB tetap bawaan (tendangan)")
	var act := pl.weapon_action("lmb") as LanceAction
	check(act != null, "aksi tombak ada")
	# Angka uji tetap, bukan angka balancing di .tres.
	act.cooldown = 2.0
	act.windup_time = 0.2
	act.damage = 10
	act.hit_interval = 0.05
	act.lifesteal_flat = 1
	act.reach = 60.0
	act.arc_degrees = 70.0
	act.dash_speed = 300.0
	act.petals_enabled = true
	act.show_hitbox = false

	# Bidikan manual ke kanan; auto-aim dimatikan supaya arahnya pasti.
	var auto_before := ArenaInput.auto_aim
	ArenaInput.auto_aim = false
	ArenaInput.aim_mode = ArenaInput.Aim.FACING
	pl.facing = Vector2.RIGHT
	park(e1); park(e2)
	for e: ArenaEnemy in [e1, e2]:
		e.max_hp = 500
		e.hp = 500
		e._invuln = 0.0
	# Dua musuh berurutan di jalur terjangan, di luar jangkauan awal.
	place_in_front(pl, e1, 70.0)
	place_in_front(pl, e2, 120.0)
	var start_x := pl.center().x
	pl.hp = pl.max_hp - 20
	var hp_before := pl.hp

	check(pl.try_attack(), "LMB memakai tombak")
	check(act.is_running(), "aksi berjalan (ancang-ancang)")
	check(is_equal_approx(pl.cd_attack, act.cooldown), "cooldown dihitung sejak ditekan")
	check(not pl.try_attack(), "selama cooldown LMB tidak memicu tusukan baru")
	check(pl.weapon_repeats("lmb"), "tombak boleh ditahan (repeat_on_hold)")
	check(pl.weapon_has_own_sfx("lmb"), "tombak berbunyi sendiri (arena tidak menimpa)")
	check(a.fx_layer().get_children().any(func(n: Node) -> bool: return n is AudioStreamPlayer),
		"bunyi ancang-ancang diputar")
	check(not Inventory.item("masamura").action.repeat_on_hold, "Masamura tetap sekali-tekan")
	# Ancang-ancang: Bara belum bergerak & belum melukai.
	await frames(6)
	check(e1.hp == 500 and e2.hp == 500, "selama ancang-ancang belum ada yang kena")
	check(absf(pl.center().x - start_x) < 6.0, "selama ancang-ancang Bara belum menerjang")
	check(pl.state == ArenaPlayer.State.FREE, "ancang-ancang: Bara masih bebas bergerak")

	# Tusukan: Bara menerjang, dua musuh kena masing-masing sekali.
	var guard := 0
	var saw_weapon_state := false
	var saw_petals := false
	while act.is_running() and guard < 300:
		guard += 1
		if pl.state == ArenaPlayer.State.WEAPON:
			saw_weapon_state = true
		if a.fx_layer().get_children().any(func(n: Node) -> bool: return n is GPUParticles2D):
			saw_petals = true
		await get_tree().physics_frame
	check(saw_weapon_state, "selama menusuk gerak Bara dipegang senjata (State.WEAPON)")
	check(saw_petals, "kelopak dipancarkan saat menusuk")
	check(pl.center().x > start_x + 20.0, "Bara menerjang maju (%.0f px)" % (pl.center().x - start_x))
	check(e1.hp <= 500 - 2 * act.damage, "musuh 1 kena berulang: multi-hit (%d dmg)" % (500 - e1.hp))
	check(e2.hp < 500, "musuh 2 juga kena: tusukan menembus (%d dmg)" % (500 - e2.hp))
	check(a.fx_layer().get_children().any(func(n: Node) -> bool:
		return n is Polygon2D and n.polygon.size() == 8),
		"bintang 4 sudut muncul saat musuh kena tombak")
	# Ukuran bintang ikut star_length / star_width (bentuk polygon, sebelum mengecil).
	act.star_length = 200.0
	act.star_width = 80.0
	act._spawn_star(pl, pl.center())
	var big: Polygon2D = a.fx_layer().get_children().filter(func(n: Node) -> bool:
		return n is Polygon2D).back()
	check(is_equal_approx(big.polygon[0].x, 100.0) and is_equal_approx(big.polygon[2].y, -40.0),
		"star_length & star_width mengubah ukuran bintang (%s)" % str(big.polygon))
	check((500 - e1.hp) % act.damage == 0, "tiap ketukan = damage penuh")
	check(pl.hp == hp_before + 2 * act.lifesteal_flat,
		"lifesteal hanya ketukan pertama: 2 musuh = 2 HP walau kena berkali-kali (%d)" % (pl.hp - hp_before))
	check(pl.state == ArenaPlayer.State.FREE, "setelah menusuk Bara bebas lagi")
	check(not a.fx_layer().get_children().any(func(n: Node) -> bool: return n is Sprite2D and n.texture != null and n.texture is AtlasTexture),
		"gambar tombak dibersihkan setelah selesai")

	# Auto-aim: menusuk ke musuh TERDEKAT walau Bara menghadap arah lain.
	await frames(130)   # tunggu cooldown
	ArenaInput.auto_aim = true
	place_in_front(pl, e1, 60.0, Vector2.UP)
	place_in_front(pl, e2, 400.0, Vector2.RIGHT)
	e1._invuln = 0.0
	var e1_hp := e1.hp
	pl.facing = Vector2.RIGHT   # menghadap kanan, tapi musuh terdekat di atas
	check(pl.try_attack(), "menusuk dengan auto-aim")
	await frames(60)
	check(e1.hp < e1_hp, "auto-aim: tusukan diarahkan ke musuh terdekat")
	ArenaInput.auto_aim = auto_before
	ArenaInput.aim_mode = ArenaInput.Aim.AUTO

	# Bara mati di tengah tusukan: aksi & gambarnya dibatalkan.
	await frames(130)
	place_in_front(pl, e2, 60.0)
	pl.facing = Vector2.RIGHT
	check(pl.try_attack(), "menusuk sekali lagi")
	await frames(20)
	check(act.is_running(), "aksi berjalan sebelum Bara mati")
	pl.hurt(99999, Vector2.LEFT, 0.0)
	await frames(3)
	check(not act.is_running(), "Bara mati -> tusukan dibatalkan")

	await kill_arena(a)
	Inventory.clear()


func test_cold_line() -> void:
	Inventory.clear()
	var w := Inventory.item("cold_line") as WeaponData
	check(w != null and w.slot == WeaponData.Slot.LMB, "Cold Line terbaca & memakai LMB")
	check(w.action is ColdLineAction, "action = ColdLineAction")
	var act := w.action as ColdLineAction
	check(act.damage == 3 and act.count == 3, "3 pancaran, 3 damage tiap pancaran")
	Inventory.add(w, 1)
	Inventory.equip(w)
	var kapak: EnemyData = load("res://data/enemies/kapak.tres")
	var out := await arena_with([kapak])
	var a: BattleArena = out[0]
	var pl: ArenaPlayer = out[1]
	var e: ArenaEnemy = out[2]
	var auto_before := ArenaInput.auto_aim
	ArenaInput.auto_aim = false
	ArenaInput.aim_mode = ArenaInput.Aim.FACING
	pl.facing = Vector2.RIGHT
	park(e)
	place_in_front(pl, e, 400.0, Vector2.UP)   # jauh dari jalur: hitung peluru dulu

	var before := a.projectile_layer().get_child_count()
	check(pl.try_attack(), "LMB menembak Cold Line")
	var shots: Array = a.projectile_layer().get_children().slice(before)
	check(shots.size() == 3, "3 pancaran keluar (%d)" % shots.size())
	var angles: Array[float] = []
	for p: ArenaProjectile in shots:
		angles.append(rad_to_deg(p.velocity.angle()))
		check(p.damage == 3 and p.sprite_texture == ColdLineAction.FROST, "pancaran 3 damage + gambar es")
	angles.sort()
	check(absf(angles[1]) < 0.01 and is_equal_approx(angles[2] - angles[1], angles[1] - angles[0])
		and angles[2] - angles[0] > 1.0, "membuka seperti kipas simetris (%s)" % str(angles))
	check(a.fx_layer().get_children().any(func(n: Node) -> bool:
		return n is AudioStreamPlayer and n.stream == ColdLineAction.SFX_SHOOT and n.playing),
		"bunyi arrow-shoot diputar")
	check(is_equal_approx(pl.cd_attack, act.cooldown), "cooldown dari .tres")
	check(not pl.try_attack(), "masih cooldown -> tidak menembak")
	check(is_equal_approx((shots[0] as ArenaProjectile).max_life, act.lifetime), "umur peluru dari .tres")

	# Satu pancaran (yang tengah) kena musuh di depan: 3 damage.
	await frames(60)
	place_in_front(pl, e, 50.0)
	e._invuln = 0.0
	var dmg: Array[int] = []
	var tap := func(_who: ArenaActor, n: int) -> void: dmg.append(n)
	e.damaged.connect(tap)
	check(pl.try_attack(), "tembak lagi ke musuh di depan")
	await frames(30)
	check(dmg.size() >= 1 and dmg[0] == 3, "pancaran yang kena = 3 damage (%s)" % str(dmg))
	# Peluru yang masih terbang jangan memanggil lambda ini setelah tes bubar.
	e.damaged.disconnect(tap)

	ArenaInput.auto_aim = auto_before
	ArenaInput.aim_mode = ArenaInput.Aim.AUTO
	await kill_arena(a)
	Inventory.clear()


# ------------------------------------------------------------------ bantu

## Arena dengan satu gelombang berisi `datas`; mengembalikan [arena, Bara, musuh...].
func arena_with(datas: Array) -> Array:
	var wd := WaveData.new()
	var list: Array[EnemyData] = []
	for d in datas:
		list.append(d)
	wd.enemies = list
	var wl: Array[WaveData] = [wd]
	var a: BattleArena = ArenaScene.instantiate()
	a.waves = wl
	a.pace = 0.01
	a.obstacle_count = 0
	a.rng_seed = 909
	a.invincible = false
	add_child(a)
	var guard := 0
	while a.living_enemies().size() < datas.size() and guard < 1200:
		guard += 1
		await get_tree().physics_frame
	var out: Array = [a, a.player_actor()]
	for e in a.living_enemies():
		out.append(e)
	return out


func kill_arena(a: Node) -> void:
	a.queue_free()
	await frames(2)


## Musuh "diparkir": tidak mengejar Bara selama tes.
func park(e: ArenaEnemy) -> void:
	e.state = ArenaEnemy.State.RECOVER
	e._state_time = -100000.0
	e.velocity = Vector2.ZERO


## Taruh musuh persis di `dist` pixel dari tengah badan Bara, ke arah `dir`.
func place_in_front(pl: ArenaPlayer, e: ArenaEnemy, dist: float, dir := Vector2.RIGHT) -> void:
	e.global_position = pl.center() + dir * dist - ArenaActor.CENTER_OFFSET
	e.velocity = Vector2.ZERO
	e.knock = Vector2.ZERO


# ------------------------------------------------------------------ Tebasan Seribu (ultimate)

## Senjata slot ULT mengganti drum: tiap sabetan = hitbox garis dengan damage
## yang menyusut, lalu satu pukulan selayar. Yang diuji: slot & pasang, damage
## menyusut, hitbox garis kena/tidak kena, dan Bara terkunci + kebal.
func test_slash_ult() -> void:
	var w := load("res://data/items/tebasan_seribu.tres") as WeaponData
	check(w != null and w.slot == WeaponData.Slot.ULT, "tebasan_seribu.tres = senjata slot ULT")
	check(w.buttons() == ["ult"], "buttons() = [ult]")
	Inventory.clear()
	Inventory._items[w.id] = w
	Inventory.add(w, 1)
	check(Inventory.equip(w), "bisa dipasang")
	check(Inventory.weapon_on("ult") == w, "terpasang di slot ULT")
	check(Inventory.weapon_on("lmb") == null and Inventory.weapon_on("rmb") == null,
		"slot ULT tidak memakai LMB/RMB")
	# Simpanan: slot ULT ikut tersimpan & kembali.
	var eq := Inventory.equipment_to_save()
	Inventory.load_save(Inventory.to_save(), eq)
	check(Inventory.weapon_on("ult") == w, "slot ULT ikut tersimpan & termuat kembali")

	var out := await arena_with([load("res://data/enemies/kapak.tres")])
	var a: BattleArena = out[0]
	var pl: ArenaPlayer = out[1]
	var e: ArenaEnemy = out[2]
	var act := pl.weapon_action("ult") as SlashUltAction
	check(act != null and act != w.action, "aksi disalin")
	act.first_damage = 12.0
	act.decay = 0.5
	act.min_damage = 1
	act.hit_width = 10.0
	check([act.slash_damage(0), act.slash_damage(1), act.slash_damage(2), act.slash_damage(9)] == [12, 6, 3, 1],
		"damage menyusut 12 -> 6 -> 3 -> ... -> min 1")

	park(e)
	e.max_hp = 9000
	e.hp = 9000
	e._invuln = 0.0
	place_in_front(pl, e, 40.0)
	var dmg: Array[int] = []
	e.damaged.connect(func(_who: ArenaActor, n: int) -> void: dmg.append(n))

	check(pl.try_ult_weapon(), "tombol ULT memakai senjata ini")
	check(act.is_running(), "urutan berjalan")
	check(is_equal_approx(pl.cd_ult, act.cooldown), "cooldown ULT dihitung sejak ditekan")
	check(pl.state == ArenaPlayer.State.CASTING, "Bara terkunci saat urutan")
	check(pl.is_invulnerable(), "Bara kebal saat urutan")

	# Sabetan pertama VFX asli langsung muncul saat ditekan (posisinya acak).
	check(dmg.size() <= 1, "sabetan pertama VFX asli langsung jalan (%s)" % str(dmg))
	dmg.clear()
	# Hitbox garis: garis lewat musuh = kena, garis menjauh = tidak.
	var streak := Node2D.new()
	a.fx_layer().add_child(streak)
	streak.global_position = pl.center()
	streak.global_rotation = (e.center() - pl.center()).angle()
	act._count = 0
	act._hit_line(pl, streak)
	check(dmg == [12], "garis menembus musuh = kena damage sabetan pertama (%s)" % str(dmg))
	streak.global_position = pl.center() + Vector2(0.0, 400.0)   # jauh dari musuh
	act._hit_line(pl, streak)
	check(dmg == [12], "garis jauh dari musuh = tidak kena (%s)" % str(dmg))
	streak.global_position = pl.center()
	act._hit_line(pl, streak)
	check(dmg == [12, 3], "sabetan ke-3 kena 3 damage, bukan 12 (%s)" % str(dmg))
	streak.queue_free()

	act.slash_duck_db = 3.0
	check(is_equal_approx(act.slash_duck(0), 0.0), "sabetan sendirian = keras penuh")
	check(is_equal_approx(act.slash_duck(1), -3.0) and is_equal_approx(act.slash_duck(3), -6.0),
		"makin banyak sabetan bertumpuk, makin pelan (-3 dB tiap berlipat dua)")
	act.stop(pl)
	check(not act.is_running(), "dibatalkan = berhenti")
	check(pl.state == ArenaPlayer.State.FREE, "Bara bebas lagi setelah urutan")
	check(not a.frozen, "dunia tidak tertinggal beku")
	Inventory._items.erase(w.id)
	await kill_arena(a)
