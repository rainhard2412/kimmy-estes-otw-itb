# battle-new — Pertarungan Real-Time (uji)

Sistem pertarungan **real-time** sebagai pengganti `battle/` yang turn-based.
Folder lama **tidak diubah sama sekali** — keduanya bisa hidup berdampingan.

**Cara coba:** buka `battle-new/BattleArena.tscn` di Godot, tekan **F6**.

---

## Kontrol (default — semuanya bisa diganti pemain)

| Aksi | Mouse + WASD | Keyboard saja |
|---|---|---|
| Gerak (8 arah, zero-g) | `W A S D` / panah | sama |
| Serang (auto-aim, boleh ditahan) | **Klik kiri** / `J` | `J` / `Z` |
| Skill 1 — Tendangan (bidik manual) | **Klik kanan** / `K` | `K` / `1` |
| Ultimate — minigame drum | `L` / `2` | sama |
| Dash | `Spasi` | `Spasi` / `X` |
| Guard (tahan) | `Shift` / `Ctrl` | sama |
| Drum kiri / kanan | `A` / `D` | sama |
| Jeda | `Esc` / `P` | sama |
| Panel kontrol | `F1` / `C` | sama |
| Ulang (setelah menang/kalah) | `R` | sama |

Tekan `F1` kapan saja: panel kontrol, ganti tombol per slot (utama + cadangan),
pilih preset, dan pilih cara bidik (Otomatis / Mouse / Arah gerak). Semua
tersimpan ke `user://battle_new_controls.cfg`.

Catatan: `A`/`D` sengaja dipakai untuk gerak **dan** drum. Saat minigame drum
aktif, Bara mengambang diam, jadi tidak bentrok.

---

## Isi folder

| File | Tugas |
|---|---|
| `ArenaConfig.gd` | **Semua angka tuning** (kecepatan, damage, mana, cooldown, radius). Mulai dari sini kalau mau mengubah "rasa". |
| `ArenaInput.gd` | Daftar action `rt_*` ke `InputMap` saat runtime + rebind pemain. **`project.godot` tidak tersentuh.** |
| `ArenaArt.gd` | Satu-satunya file yang menyebut path gambar. Pose = urutan texture + skala + pivot. |
| `PoseAnimator.gd` | Inti aturan 3-frame: memutar pose + "juice" prosedural (lunge, squash, rotasi, getar, kedip). |
| `ArenaActor.gd` | Dasar aktor: HP, knockback, kebal sesaat, gerak + tabrakan, batas arena. |
| `ArenaPlayer.gd` | Bara: gerak, dash, serang auto-aim, skill 1, guard, ultimate, mana. |
| `ArenaEnemy.gd` | AI semua musuh: pengejar (Kapak), pemanah (Panah), Tiang Dunia, Dukun Penyembuh, Tombak (serudukan prediktif), Mbah Bagas (bola api membesar). |
| `ArenaEnemyData.gd` | `EnemyData` + field khusus arena (ukuran, kecepatan, bos, jumlah panah) + penimpa per-musuh: `heal_radius`, `prediction`, `charge_time`, ... (0 = pakai default `ArenaConfig`). |
| `TiangRig.gd` | Pembungkus model 3D Tiang Dunia supaya diperlakukan seperti rig sprite. |
| `MandateRig.gd` / `MandateGlass.gd(shader)` | Mandate of Heaven (bos retakan): gambar retakan/lubang/pupil, dan VFX kaca pecah (shader). AI-nya di `ArenaEnemy.gd` (`_process_mandate`), angka di `ArenaConfig.gd` (`MANDATE_*`). Coba: `MandateTest.tscn` (F6). |
| `MandateBatch.gd` / `MandateFracture.gd` | Retakan kecil Mandate setelah pecah: rentetan LASER (8-12, inti hitam, pakai `CradleLaser`) atau TENTAKEL (4 penjuru, bergiliran searah jarum jam). Murni visual + logika serang; angka di `MANDATE_*`. |
| `MbahFireball.gd` | Bola api Mbah Bagas saat diisi: membesar di ujung tongkat, lalu dilepas sebagai proyektil. |
| `ArenaProjectile.gd` | Peluru & panah (tabrakan swept: peluru cepat tidak menembus). |
| `ArenaWaves.gd` | 5 gelombang + varian bos. Memakai `data/enemies/*.tres` yang sudah ada. |
| `WaveSpawner.gd` | Memunculkan musuh bertahap, jauh dari Bara, tidak di dalam asteroid. |
| `RhythmUltimate.gd` | Minigame drum (A/D), penilaian Miss/Good/Perfect → pengali damage. |
| `RhythmConfig.gd` | Pengaturan minigame drum (BPM, jumlah not). |
| `ArenaHud.gd` | HUD: HP, mana, slot skill + cooldown, panah penunjuk musuh, bar bos, banner. |
| `ControlsPanel.gd` | Panel pengaturan tombol. |
| `ArenaBackdrop.gd` | Latar parallax (nebula + starfield) & asteroid rintangan. |
| `ArenaFx.gd` | Efek tabrakan prosedural (berarah, tanpa aset). |
| `ArenaSfx.gd` | Semua bunyi dibangkitkan lewat kode (`AudioStreamWAV`). |
| `BattleArena.gd` / `.tscn` | Perekat semuanya. API sama dengan battle lama. |
| `../data/WeaponData.gd` / `WeaponAction.gd` | Senjata = barang (`data/items/*.tres`) yang mengganti LMB, RMB, atau keduanya. Satu script aksi per senjata (`data/weapons/`), semua angka tuning di `.tres` senjatanya. Dipasang di menu kapal (tab tas). |
| `tests/` | Tes otomatis + alat screenshot. |

---

## Aset: tidak ada yang baru

Semua gambar & bunyi memakai yang **sudah ada di proyek** (syarat lomba: no AI
generated asset):

- **Bara** — `asset/Char/GundamBaru.png` (sprite sheet Gundam baru: diam, pukul,
  tendang, perisai, pukulan api, terbang — 1 gambar per gerakan, dihaluskan kode)
- **Kapak** — `asset/enemy/Kapak_prepare…`, `kapak meluncur`, `kapak finish`
- **Panah** — `asset/enemy/panah-prepare`, `panah-wind-1`, `panah-wind-2`
- **Dukun Penyembuh** — `asset/enemy/healer-idle`, `healer-casting`, `healer-spread`
- **Tombak** — `asset/enemy/tombak-idle` (menghadap kiri), `tombak-charge`
- **Mbah Bagas** — `asset/enemy/mbah-bagas-idle`, `mbah-bagas-cast`, `mbah-bagas-fireball`
- **Asteroid** — `asset/asteroids/{small,medium}/` (16 frame rotasi per batu)
- **Latar** — `asset/SBS - Seamless Space Backgrounds…` (Purple Nebula + Starfield)

Efek tabrakan, peluru, HUD, overlay drum, dan **semua bunyi** digambar/dibangkitkan
lewat kode. Lihat `HANDOFF.md` → "Aset yang bikin ini lebih bagus" untuk daftar
gambar yang bisa kamu buat nanti supaya ultimate drum terasa lebih mantap.

---

## Tes

```bash
# tes otomatis (tanpa jendela)
godot --headless --path . res://battle-new/tests/TestArena.tscn        # inti arena
godot --headless --path . res://battle-new/tests/TestTiang.tscn        # Tiang Dunia
godot --headless --path . res://battle-new/tests/TestNewEnemies.tscn   # Dukun, Tombak, Mbah
godot --headless --path . res://battle-new/tests/TestWeapons.tscn      # senjata, pasang/lepas, status, Masamura

# screenshot otomatis (butuh jendela) -> %TEMP%/*.png
godot --path . res://battle-new/tests/ShotArena.tscn
godot --path . res://battle-new/tests/ShotTiang.tscn
godot --path . res://battle-new/tests/ShotEnemies.tscn
```

## Coba satu musuh saja (F6)

| Scene | Isi |
|---|---|
| `TiangTest.tscn` | Tiang Dunia |
| `HealerTest.tscn` | Dukun Penyembuh + pengawal (lukai kawannya, lihat dia datang menyembuhkan) |
| `TombakTest.tscn` | Tombak: menyeruduk ke titik tebakan |
| `MbahTest.tscn` | Mbah Bagas: bola api membesar |
| `TrioTest.tscn` | ketiganya sekaligus |
| `MasamuraTest.tscn` | Masamura langsung terpasang di RMB, lawan 4 Kapak, Bara kebal. Atur `fx_scale_override` / `reach_override` / `lawan` di Inspector. Tas asli tidak berubah. |
| `LanceTest.tscn` | A Certain Lance langsung terpasang di LMB (boleh ditahan): ancang-ancang lalu menusuk sambil menerjang, kelopak dari ujung tombak. |

Angka tiap musuh ada di `ArenaConfig.gd` (`HEALER_*`, `TOMBAK_*`, `MBAH_*`), dan
bisa ditimpa per-varian di Inspector lewat `ArenaEnemyData` (0 = pakai default).

---

## Menyambungkan ke game (nanti)

API-nya sengaja dibuat sama dengan `battle/BattleManager.gd`, jadi cukup ganti
satu baris `preload` di `management/Management.gd`:

```gdscript
const BattleScene := preload("res://battle-new/BattleArena.tscn")   # dulu: res://battle/Battle.tscn
```

Pemakaiannya tidak berubah: isi `waves` (`Array[WaveData]`), set `pace`, lalu
`await battle.battle_finished`. Detail & peringatannya ada di `HANDOFF.md`.
