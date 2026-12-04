# CATATAN — Bos 1 Fase 1 "SI RAMAH"

Catatan serah-terima. Kalau sesi Claude hilang, bilang:
**"lanjutin bos 1 fase 1 di folder bos1-fase1, baca CATATAN.md"**

## Cara main / cek

| Apa | Cara |
|---|---|
| Main bosnya | Buka `bos1-fase1/BossArena.tscn` di Godot, tekan **F6** |
| Tes otomatis (86 cek) | `godot --headless --path . res://bos1-fase1/tests/TestBoss.tscn` |
| Foto layar 14 momen | `godot --path . res://bos1-fase1/tests/ShotBoss.tscn` → hasil di `bos1-fase1/tests/_shots/` |

Godot di laptop ini: `C:\Users\HP\OneDrive\Desktop\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe`

## Aturan yang tidak boleh dilanggar

- **Tidak ada aset buatan AI** (gambar/audio). Semua gambar dari `asset/FelixArea/`, efek digambar lewat kode, bunyi pakai `ArenaSfx` dari `battle-new/`.
- **`battle-new/` tidak diubah sama sekali.** Bos dibuat sebagai turunan (`BossArena extends BattleArena`, `BossHead extends ArenaEnemy`).
- Semua angka tuning ada di **`BossConfig.gd`** saja.

## Keputusan desain (sudah dipilih pemilik)

- **22 balok, 3 pukulan per balok** (HP balok 14, serangan dasar 5). Damage per serangan ke balok dibatasi 9, jadi ultimate tidak menghapus semua balok sekaligus. (Awalnya 14, dinaikkan jadi 22 atas permintaan pemilik.)
- **Dua kreasi sekaligus** (`MAX_MOVES = 2`). Kreasi kedua dimulai paling cepat 0.55 dtk setelah yang pertama, hanya kalau balok hidup ≥ 50% dan cadangan tersisa ≥ 3. Pasangan yang bentrok dilarang lewat `MOVE_CONFLICTS` (mis. gasing+tameng, kurungan+kapak). Tidak selalu dobel: ada peluang bos memilih fokus satu kreasi.
- **Lumpuh 10 detik** saat **semua balok dari salah satu kreasi yang sedang dipakai** hancur (kreasi lainnya ikut batal). Saat lumpuh, damage ke kepala ×1.3 dan auto-aim hanya ke kepala. Setelah itu bos merakit ulang semua balok.
- **Hanya kepala senyum yang punya HP** (700). Memecah balok tidak mengurangi HP bos.
- Bos **marah** di HP < 45%: jeda berpikir lebih pendek, ancang-ancang lebih cepat, balok tumbuh lebih cepat.
- Masuk: **bentuk X goyang-goyang** (2.2 dtk, kebal) → **pecah** jadi kepala + 22 balok.
- **Anak bos** (peledak berjalan, `BossChild.gd`): lahir di antara bos dan Bara, **menghadap Bara → berputar 4 detik → meluncur (175 px/dtk, auto-aim) → meledak** (18 damage, Bara HP 60). Maksimal **2 sekaligus**. Dipecah sebelum tiba = Bara aman + skor 60. Lahir tiap 5–8 dtk, tapi tiap **1.6–2.6 dtk saat bos LUMPUH**, supaya lumpuh tidak jadi hadiah gratis.

## Isi folder

| File | Isi |
|---|---|
| `BossArena.gd/.tscn` | Arena bos (turunan `BattleArena`). Sinyal `battle_finished` sama dengan arena biasa. |
| `BossHead.gd` | Kepala: fase ENTER → SPLIT → FIGHT ⇄ PARALYZE → REBUILD → DEAD |
| `BossBlock.gd` | Satu balok: HP, ikut formasi, terbang bebas (bumerang), terkapar saat lumpuh |
| `BossChild.gd` | Anak bos (peledak berjalan): SPAWN → AIM → SPIN → DASH → BOOM |
| `BossBrain.gd` | "Otak bot": menilai keadaan, belajar dari kreasi yang kena, memilih acak-berbobot, tidak mengulang |
| `BossMove.gd` | Kelas dasar kreasi |
| `moves/` | 6 kreasi: **Pedang** (tebasan busur), **Kapak** (hantaman + gelombang kejut), **Tameng** (blok damage dari depan), **Kurungan** (mengelilingi pemain), **Bumerang** (lempar & pulang), **Gasing** (gergaji + seruduk) |
| `BossArt.gd` | Potongan sprite dari aset FelixArea (AtlasTexture, file aset tidak diubah) |
| `BossHud.gd` | HUD arena bos sesuai mockup (semua digambar kode): nama + bilah HP bos berduri di atas, teks HUD dibagi 3 peran dengan font tebal-miring dari font SISTEM (Impact/Bahnschrift/Arial Black, fallback font bawaan Godot — bukan file aset baru): **sorotan** sesaat di tengah-bawah (banner arena / kreasi baru, ukuran 15→9 ikut panjang teks, pita gelap + garis kecepatan + animasi muncul), **chip status** menetap di bawah bar bos (kreasi aktif / LUMPUH + bar mundur), dan **petunjuk** tutorial satu baris di bawah sorotan, 2 tabung HP & mana + skor di kiri bawah, 4 slot skill + potret Bara di kanan bawah. HUD lama `ArenaHud` disembunyikan, datanya tetap dibaca. |
| `BossFx.gd` | Efek garis tanda/gelombang (digambar kode) |
| `BossConfig.gd` | **Semua angka** |
| `BossData.gd` | Nama bos untuk HUD |
| `tests/` | Tes otomatis + skrip foto layar |

## Status (30 Nov 2026)

**Sudah jadi & terverifikasi:**
- Semua 6 kreasi jalan, otak memakai keenamnya (tes: ~31 kreasi dalam 70 dtk).
- 2 kreasi sekaligus: 8 macam pasangan muncul dalam 60 dtk, tidak ada pasangan terlarang, dobel ~68% waktu.
- Anak bos jalan penuh: putar 4.1 dtk (nyaris tidak bergerak = mudah ditembak), meluncur 175 px/dtk, ledakan 18 damage; dipecah dulu = 0 damage + skor.
- Masuk X → pecah → bertarung → lumpuh → rakit ulang → menang. 86 cek otomatis lulus.
- Kamera saat bos masuk sekarang fokus ke bos supaya X utuh kelihatan (sebelumnya kepotong di atas).

**Belum / bisa dilanjut:**
1. **Main-tes manual oleh manusia** — tuning rasa (terlalu susah/gampang?) belum dicoba orang. Ubah di `BossConfig.gd` (fase 1) & `bos1-fase2/Fase2Config.gd` (fase 2).
2. **Fase 2 SUDAH ADA** (Anti-Spiral). Saat kepala fase 1 HP 0, langsung lanjut fase 2 di arena yang sama. Lihat `bos1-fase1/RENCANA_FASE2.md` + folder `bos1-fase2/`. Matikan dengan `arena.phase2_enabled = false` (dipakai tes fase 1).
3. **Belum disambung ke alur game** (Management/peta). Cara panggil ada di komentar atas `BossArena.gd`.
4. Saat bertarung bos bisa berada di luar layar (layar 320×180, arena 960×540); panah penunjuk HUD lama yang menunjuk arahnya.
5. Frame "kena damage" (`Bos 1 fase 1 when get damaged`) dipakai untuk pose `hurt`, `dizzy` (lumpuh), dan `die`.

## Aset yang mungkin perlu kamu gambar sendiri (opsional)

Sekarang semuanya sudah jalan pakai aset yang ada. Kalau mau lebih bagus:
- **SFX**: balok pecah, bos lumpuh, bos merakit ulang, tebasan pedang, hantaman kapak, **anak bos berputar & meledak** (sekarang pakai bunyi `ArenaSfx` lama).
- **Sprite**: kepala saat lumpuh/pusing (sekarang pakai frame "kena damage" + goyang).
- Kalau kamu menambah file, taruh di `asset/FelixArea/` lalu ganti path-nya di `BossArt.gd` (untuk gambar).
