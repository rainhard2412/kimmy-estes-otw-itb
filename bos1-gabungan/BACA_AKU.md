# bos1-gabungan (di dalam project Godot)

Bos 1 Fase 1 "Good Boy" + Fase 2 "Timira" dalam SATU folder, plus audio CC0.
Folder asli `bos1-fase1/` dan `bos1-fase2/` tetap ada dan TIDAK diubah.

| Isi | Keterangan |
|---|---|
| `fase1/`, `fase2/` | salinan kode bos (tanpa `_shots`) |
| `audio/bgm/` | 3 BGM (fase 1, fase 2 bentuk A, fase 2 bentuk B putih) |
| `audio/sfx/fase1/`, `audio/sfx/fase2/` | 24 + 24 SFX |
| `audio/ASSETMUSIC.md` | sumber, pembuat, lisensi CC0, link unduh |

## Main (dengan BGM + SFX)
Buka **`res://bos1-gabungan/MAINKAN_BOS1.tscn`**, tekan F6. Fase 1 lanjut ke fase 2 otomatis.

BGM ganti sendiri: fase 1 -> fase 2 bentuk A -> bentuk B (setelah bos pecah & bangkit putih) -> berhenti saat menang/kalah.

## Tes (sudah dijalankan, lulus)
- `godot --headless --path . res://bos1-gabungan/fase1/tests/TestBoss.tscn` -> 86 cek
- `godot --headless --path . res://bos1-gabungan/fase2/tests/TestFase2.tscn` -> 66 cek

## Beda dari folder asli (supaya bisa hidup berdampingan)
- Semua `class_name` diberi awalan **G**: `GBossHead`, `GFase2Head`, `GBossConfig`, dst. Kalau tidak, Godot error "hides global class".
- Semua path `res://bos1-fase1/` & `res://bos1-fase2/` di dalam salinan ini diganti ke `res://bos1-gabungan/...`.
- `.uid` dibuang agar Godot membuat uid baru (tidak bentrok dengan asli).
- Aset gambar tetap dibaca dari `asset/FelixArea/` (tidak disalin).

## Catatan
- Audio SUDAH disambung: `fase1/BossSfx.gd` (48 SFX, nama = nama file tanpa .ogg) dan `fase1/BossMusic.gd` (3 BGM, crossfade). Bunyi Bara tetap `ArenaSfx` sintetis bawaan.
- Atur keras-pelan SFX di `BossSfx.gd` -> `TRIM` (dB). Volume BGM di `BossMusic.gd` -> `VOLUME_DB`.
- Tambah bunyi di kode bos: `GBossSfx.cue(arena, "f1_pedang_tebas")` (di move/skill cukup `cue("nama")`).
- Cek audio: `godot --headless --path . --script res://bos1-gabungan/fase1/tests/test_audio.gd`
- Jangan edit dua tempat sekaligus: pilih satu (asli ATAU gabungan) sebagai sumber utama, supaya tidak menyimpang.
- Kalau nanti gabungan jadi yang utama, hapus folder asli lalu hilangkan awalan G.

## Update 5 Des 2026
- Nama bos: Good Boy -> Timira -> Sunya (bentuk putih).
- Bunyi berat & transformasi = tumpukan file CC0 (resep di `fase1/BossSfx.gd` -> `RECIPES`). Sumber: `audio/ASSETMUSIC.md` bagian 7.
- Tes tambahan: `fase1/tests/test_audio_runtime.gd` (semua resep diputar, cek tidak bocor).
