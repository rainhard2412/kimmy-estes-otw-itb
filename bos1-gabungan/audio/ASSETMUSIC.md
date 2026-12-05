# assetmusic.md - BGM & SFX Bos 1 (Fase 1 "Good Boy" + Fase 2 "Timira" -> "Sunya")

Dibuat 5 Des 2026, diperbarui 5 Des 2026 (bunyi berat + transformasi). **Semua file di sini DIAMBIL dari internet (OpenGameArt.org), bukan dibuat/di-generate AI.**
Semua berlisensi **CC0** (public domain): bebas dipakai di lomba/game jam, komersial boleh, **tidak wajib kredit**.

## Cek keamanan lisensi
- Lisensi tiap halaman dibaca langsung dari halaman OpenGameArt pada 5 Des 2026 -> semuanya tertulis `License(s): CC0`.
- Salinan halaman sumber (bukti) disimpan di `assetmusic/_bukti_lisensi/*.html`.
- Kredit tidak wajib, tapi **disarankan** mencantumkan nama pembuat di credits game (sopan + aman kalau juri bertanya). Daftar nama ada di tiap baris.
- Kalau juri minta bukti: tunjukkan link halaman + file HTML di `_bukti_lisensi`.

## Yang BELUM saya lakukan / batasan jujur
- Saya **tidak bisa mendengarkan** audio. Pemilihan berdasarkan nama file, deskripsi halaman, dan durasi. **Dengarkan dulu semuanya**, tukar dengan kolom *Cadangan* kalau tidak cocok.
- Kalau mood-nya kurang 'serem': 3 BGM ini adalah tema boss (aksi/epik), bukan horor murni. Opsi lebih horor ada di bagian *BGM cadangan*.
- Loop BGM: halaman Final Stand tidak menyebut titik loop. Cek apakah akhir->awal terdengar mulus; kalau ada jeda, pakai `loop = true` di Godot dan potong senyap di ujung (Audacity), atau pakai cadangan yang tertulis 'loops well'.
- File **belum dihubungkan ke kode Godot** (belum ada yang saya ubah di project). Kode bos sekarang masih pakai bunyi sintetis `ArenaSfx`.

## Struktur folder
```
D:\Claude Work Space\assetmusic\
  bgm\            3 lagu (OGG)
  sfx\fase1\      24 SFX bos fase 1
  sfx\fase2\      24 SFX bos fase 2
  _bukti_lisensi\ salinan halaman sumber (HTML)
```
Pindahkan ke project nanti, misal `asset/Backsound/bos1/` dan `asset/SFX/bos1/` (Godot akan import otomatis).

## 1. BGM (3 lagu)

### BGM 1 - Bos 1 FASE 1 (Good Boy)
- File: `bgm/bgm_1_fase1_si-ramah.ogg`  (85 dtk, 4.9 MB)
- Lagu: **Final Stand - phase 1.3** oleh **Centurion_of_war**
- Halaman: https://opengameart.org/content/final-stand-0
- Link file langsung: https://opengameart.org/sites/default/files/final_stand_phase_1.3_0.ogg
- Lisensi: CC0
- Kenapa: Pembukaan fase: tegang tapi belum all-out, cocok untuk bos yang 'ramah' di luar tapi nyusun senjata dari balok.
- Cadangan: Hunted by the Evil (Umplix, WAV 7MB, lebih horor/pelan) - https://opengameart.org/sites/default/files/hunted_by_evil.wav ; Heavy Boss Battle 1 (omama2026)

### BGM 2 - Bos 1 FASE 2 Bentuk A (Timira, sebelum berubah warna)
- File: `bgm/bgm_2_fase2_anti-spiral.ogg`  (75 dtk, 4.2 MB)
- Lagu: **Final Stand - phase 2.2 (heavy drums)** oleh **Centurion_of_war**
- Halaman: https://opengameart.org/content/final-stand-0
- Link file langsung: https://opengameart.org/sites/default/files/final_stand_phase_2.2.heavy_drums_0.ogg
- Lisensi: CC0
- Kenapa: Drum berat, lebih agresif dari fase 1: pas untuk kurungan/peluru spiral/rudal kotak.
- Cadangan: final_stand_phase_2.2_0.ogg (versi tanpa heavy drums); final_stand_phase_3.3.piano__0.ogg (piano, lebih dramatis)

### BGM 3 - Bos 1 FASE 2 Bentuk B (setelah pecah & bangkit jadi PUTIH, HP < 50%)
- File: `bgm/bgm_3_fase2_bentuk-B_putih.ogg`  (64 dtk, 3.6 MB)
- Lagu: **Final Stand - phase 4.1 final MAX** oleh **Centurion_of_war**
- Halaman: https://opengameart.org/content/final-stand-0
- Link file langsung: https://opengameart.org/sites/default/files/final_stand_phase_4.1finalmax_0.ogg
- Lisensi: CC0
- Kenapa: Versi paling intens di set ini = klimaks. Dipakai saat bos berubah warna.
- Cadangan: final_stand_phase_4.1final_0.ogg (4.1 final, sedikit lebih ringan)

Alasan satu paket: ketiganya dari satu komposisi bertingkat (*multi-phase boss theme*), jadi nada/instrumennya nyambung saat pindah fase 1 -> fase 2 -> bentuk putih, intensitas naik bertahap.

### Kapan ganti lagu (usulan, belum dipasang)
| Momen di game | BGM |
|---|---|
| Bos masuk (X goyang) sampai fase 1 habis | BGM 1 |
| Fase 2 mulai (RISE) sampai HP bos 50% | BGM 2 |
| Pose pecah -> bangkit putih (HP 50%) sampai menang | BGM 3 (crossfade 1 dtk) |

### BGM cadangan lain (CC0, sudah dicek lisensinya, belum diunduh ke folder)
| Lagu | Pembuat | Sifat | Link |
|---|---|---|---|
| Hunted by the Evil | Umplix | ominous, 'loops well' (WAV 7MB) - lebih horor | https://opengameart.org/content/hunted-by-the-evil |
| foreboding theme | pebonius | suram, ringan (OGG 0.9MB) | https://opengameart.org/content/foreboding-theme-0 |
| Heavy Boss Battle 1 | MintoDog | boss berat, loopable (OGG) | https://opengameart.org/content/heavy-boss-battle-1 |
| 8bit Action Final Boss Battle (+ Climax utk bentuk ke-2) | MintoDog | chiptune, loopable | https://opengameart.org/content/8bit-action-final-boss-battle |

## 2. SFX Bos 1 FASE 1 ("Good Boy") - 24 file

| File | Aksi bos | Sumber (pack / file asli) | Cadangan |
|---|---|---|---|
| `f1_pedang_tebas.ogg` (0.6s) | SwordMove - tebasan busur (kena/ayun) | 20 Sword Sound Effects (Attacks and Clashes) / `sword.3.ogg` | sword.4.ogg, rpg blade_01 |
| `f1_pedang_ancang.ogg` (0.4s) | SwordMove - ancang-ancang sebelum menebas | 80 CC0 RPG SFX / `blade_03.ogg` | rpg blade_02 |
| `f1_kapak_hantam.ogg` (0.6s) | AxeMove - hantaman kapak ke tanah | 100 CC0 SFX / `slam_02.ogg` | h100 slam_03 / slam_01 |
| `f1_kapak_gelombang.ogg` (0.6s) | AxeMove - gelombang kejut menyebar | 100 CC0 SFX / `explosion.ogg` | bang bang_02 |
| `f1_tameng_blok.ogg` (0.8s) | ShieldMove - tameng menahan serangan | 20 Sword Sound Effects (Attacks and Clashes) - clash / `sword_clash.2.ogg` | v2 metal_hit_01 |
| `f1_tameng_seruduk.ogg` (0.6s) | ShieldMove - tameng menyeruduk | 80 CC0 RPG SFX / `metal_01.ogg` | rpg metal_02 |
| `f1_kurungan_naik.ogg` (0.9s) | CageMove - rantai/kurungan muncul mengelilingi Bara | 80 CC0 RPG SFX / `chain_03.ogg` | rpg chain_01 |
| `f1_kurungan_tutup.ogg` (1.2s) | CageMove - kurungan menutup/menyempit | 100 CC0 SFX / `gong_02.ogg` | h100 gong_01 |
| `f1_bumerang_lempar.ogg` (1.1s) | ThrowMove - bumerang dilempar (whoosh) | 100 CC0 SFX #2 / `sfx100v2_air_02.ogg` | v2 air_01 |
| `f1_bumerang_pulang.ogg` (2.6s) | ThrowMove - bumerang kembali ke bos | 100 CC0 SFX #2 / `sfx100v2_air_01.ogg` | bang shot_01 |
| `f1_gasing_muter.ogg` (3.1s) | SawMove - gasing/gergaji berputar (potong/loop-kan di Godot) | 50 CC0 Sci-Fi SFX / `loop_machine_01.ogg` | scifi loop_machine_02 |
| `f1_gasing_seruduk.ogg` (2.1s) | SawMove - gasing meluncur menyeruduk | 50 CC0 Sci-Fi SFX / `rocket_01.ogg` | sword sword.1 |
| `f1_anak_lahir.ogg` (0.6s) | BossChild - anak bos lahir (SPAWN) | 80 CC0 RPG SFX / `creature_misc_03.ogg` | rpg creature_misc_04 |
| `f1_anak_muter_tik.ogg` (0.5s) | BossChild - berputar 4 dtk, bunyi tik peringatan (ulang makin cepat) | 50 CC0 Sci-Fi SFX / `retro_beep_03.ogg` | scifi retro_beep_01 |
| `f1_anak_meluncur.ogg` (0.3s) | BossChild - mulai meluncur ke Bara (DASH) | 50 CC0 Sci-Fi SFX / `shoot_01.ogg` | scifi teleport_01 |
| `f1_anak_meledak.ogg` (1.8s) | BossChild - meledak (BOOM) | 50 CC0 Sci-Fi SFX / `explosion_01.ogg` | bang bang_03 |
| `f1_balok_pecah.ogg` (0.8s) | BossBlock - balok dihancurkan Bara | 80 CC0 RPG SFX / `stones_02.ogg` | rpg stones_01/stones_04, h100 glass_01 |
| `f1_bos_masuk_X.ogg` (1.1s) | BossHead ENTER - bentuk X goyang-goyang (1.1 dtk) | 100 CC0 SFX / `weird_04.ogg` | h100 weird_02 |
| `f1_bos_pecah.ogg` (1.1s) | BossHead SPLIT - X pecah jadi kepala + 22 balok | 25 CC0 bang / firework SFX / `bang_03.ogg` | h100 explosion |
| `f1_bos_lumpuh.ogg` (0.7s) | BossHead PARALYZE - bos lumpuh 10 dtk | 80 CC0 RPG SFX / `creature_hurt_02.ogg` | rpg creature_hurt_01 + h100 gong_01 |
| `f1_bos_rakit_ulang.ogg` (1.2s) | BossHead REBUILD - merakit ulang balok | 80 CC0 RPG SFX / `stones_03.ogg` | rpg chain_01 |
| `f1_bos_marah_raung.ogg` (1.2s) | BossHead - marah (HP < 45%) | 80 CC0 RPG SFX / `creature_roar_03.ogg` | rpg creature_roar_02 |
| `f1_bos_ultimate.ogg` (1.9s) | Ultimate bos (AxeMove ult / BossHead) | 80 CC0 RPG SFX / `spell_fire_03.ogg` | rpg spell_fire_04 |
| `f1_bos_mati.ogg` (1.1s) | BossHead DEAD - fase 1 tamat (lalu transisi ke fase 2) | 80 CC0 RPG SFX / `creature_die_01.ogg` | bang cannon_02 |

## 3. SFX Bos 1 FASE 2 ("Timira") - 24 file

| File | Aksi bos | Sumber (pack / file asli) | Cadangan |
|---|---|---|---|
| `f2_bos_bangkit.ogg` (1.0s) | Fase2Head RISE - bos fase 2 muncul | 80 CC0 RPG SFX / `creature_roar_02.ogg` | rpg creature_roar_01 |
| `f2_hantam.ogg` (0.7s) | HantamSkill - hantaman kotak ke tanah | 100 CC0 SFX / `slam_07.ogg` | h100 slam_05 |
| `f2_hujan_kumpul.ogg` (0.5s) | HujanSkill - kotak berkumpul di atas | 80 CC0 RPG SFX / `spell_02.ogg` | rpg spell_01 |
| `f2_hujan_jatuh.ogg` (0.4s) | HujanSkill - kotak jatuh menghantam | 100 CC0 SFX / `hit_03.ogg` | h100 hit_04 |
| `f2_kotak_pecah.ogg` (0.3s) | Fase2Cube - kotak putih dihancurkan | 100 CC0 SFX #2 / `sfx100v2_wood_hit_01.ogg` | h100 glass_02 |
| `f2_tongkat_ayun.ogg` (1.1s) | TongkatSkill - tongkat kotak diayun | 20 Sword Sound Effects (Attacks and Clashes) / `sword.2.ogg` | rpg blade_02 |
| `f2_barisan_tik.ogg` (0.4s) | BarisanSkill - barisan kotak terbentuk (tik) | 50 CC0 Sci-Fi SFX / `retro_beep_02.ogg` | scifi retro_beep_05 |
| `f2_barisan_sapu.ogg` (0.3s) | BarisanSkill - barisan menyapu/maju | 100 CC0 SFX #2 / `sfx100v2_air_03.ogg` | sword sword.4 |
| `f2_summon_panggil.ogg` (0.6s) | SummonSkill - bos memanggil kroco | 80 CC0 RPG SFX / `spell_01.ogg` | rpg spell_fire_07 |
| `f2_kroco_lahir.ogg` (1.0s) | Fase2Minion - kroco muncul (AMBUSH: muncul dekat Bara) | 80 CC0 RPG SFX / `creature_monster_03.ogg` | rpg creature_monster_01 |
| `f2_kroco_banteng_seruduk.ogg` (0.7s) | Minion banteng - ancang lalu seruduk | 80 CC0 RPG SFX / `creature_monster_04.ogg` | rpg creature_roar_01 |
| `f2_kroco_gurita.ogg` (0.7s) | Minion gurita - serangan lengket | 80 CC0 RPG SFX / `creature_slime_02.ogg` | rpg creature_slime_03 |
| `f2_kroco_chimera.ogg` (0.6s) | Minion chimera - meraung/menerjang | 80 CC0 RPG SFX / `creature_roar_01.ogg` | rpg creature_misc_06 |
| `f2_kurungan_putar.ogg` (0.5s) | KurunganSkill - cincin kotak membungkus & menyempit | 80 CC0 RPG SFX / `chain_02.ogg` | rpg chain_01 |
| `f2_kurungan_tutup.ogg` (1.4s) | KurunganSkill - kurungan menutup | 100 CC0 SFX / `gong_01.ogg` | h100 gong_02 |
| `f2_peluru_spiral.ogg` (0.5s) | SpiralSkill - tiap peluru spiral (pitch acak, jangan tiap peluru) | 50 CC0 Sci-Fi SFX / `retro_laser_01.ogg` | scifi shoot_02 |
| `f2_rudal_isi.ogg` (0.7s) | RudalSkill - kotak mengambang + garis incar | 80 CC0 RPG SFX / `spell_fire_07.ogg` | rpg spell_fire_06 |
| `f2_rudal_meluncur.ogg` (2.1s) | RudalSkill - rudal meluncur mengejar | 50 CC0 Sci-Fi SFX / `rocket_01.ogg` | scifi retro_laser_02 |
| `f2_rudal_meledak.ogg` (1.0s) | RudalSkill - rudal kena/lenyap | 25 CC0 bang / firework SFX / `bang_01.ogg` | bang bang_04 |
| `f2_flip_blink.ogg` (0.4s) | Flip-blink - bos berputar + kedip pindah tempat | 50 CC0 Sci-Fi SFX / `teleport_01.ogg` | scifi teleport_02 |
| `f2_bos_tersentak.ogg` (0.6s) | Stagger - pose 07/16 kesakitan parah | 80 CC0 RPG SFX / `creature_hurt_01.ogg` | rpg creature_hurt_02 |
| `f2_transisi_pecah.ogg` (1.2s) | BREAK - pose 08 bos pecah di HP 50% | 50 CC0 Sci-Fi SFX / `explosion_02.ogg` | bang cannon_02 |
| `f2_transisi_bangkit_putih.ogg` (1.2s) | REBIRTH - pose 09 bangkit jadi putih (mulai BGM 3) | 80 CC0 RPG SFX / `spell_fire_05.ogg` | scifi teleport_02 |
| `f2_bos_mati.ogg` (1.8s) | DIE - bos fase 2 kalah (kemenangan) | 25 CC0 bang / firework SFX / `cannon_02.ogg` | rpg creature_die_01 |

## 4. Paket sumber SFX (link ambil)

Semua SFX di atas adalah potongan dari paket di bawah. Nama file di folder `assetmusic` sudah diganti agar mudah dicari; nama asli ada di tabel.

| Paket | Pembuat | Lisensi | Halaman | Unduh ZIP |
|---|---|---|---|---|
| 80 CC0 RPG SFX | rubberduck | CC0 | https://opengameart.org/content/80-cc0-rpg-sfx | https://opengameart.org/sites/default/files/80-CC0-RPG-SFX_0.zip |
| 100 CC0 SFX | rubberduck | CC0 | https://opengameart.org/content/100-cc0-sfx | https://opengameart.org/sites/default/files/100-CC0-SFX_0.zip |
| 100 CC0 SFX #2 | rubberduck | CC0 | https://opengameart.org/content/100-cc0-sfx-2 | https://opengameart.org/sites/default/files/sfx_100_v2.zip |
| 50 CC0 Sci-Fi SFX | rubberduck | CC0 | https://opengameart.org/content/50-cc0-sci-fi-sfx | https://opengameart.org/sites/default/files/sci-fi-sfx.zip |
| 25 CC0 bang / firework SFX | rubberduck | CC0 | https://opengameart.org/content/25-cc0-bang-firework-sfx | https://opengameart.org/sites/default/files/25-CC0-bang-sfx.zip |
| 20 Sword Sound Effects (Attacks and Clashes) | StarNinjas | CC0 | https://opengameart.org/content/20-sword-sound-effects-attacks-and-clashes | https://opengameart.org/sites/default/files/sword_-_starninjas_1.zip |
| 20 Sword Sound Effects (Attacks and Clashes) - clash | StarNinjas | CC0 | https://opengameart.org/content/20-sword-sound-effects-attacks-and-clashes | https://opengameart.org/sites/default/files/sword_clash_-_starninjas_0.zip |

## 5. Catatan teknis untuk Godot
- Format semua OGG Vorbis -> langsung dibaca Godot 4. Untuk BGM nyalakan **Loop** di tab Import (klik file -> Import -> Loop).
- SFX dipakai berulang (peluru spiral, tik anak bos): pasang pitch acak 0.95-1.08 seperti `ArenaSfx.play()` yang sudah ada, dan jangan bunyi tiap peluru (di `SpiralSkill` sudah tiap 3 peluru).
- `f1_gasing_muter` adalah loop mesin: set loop atau potong 1 dtk lalu ulang selama gasing aktif.
- Volume: SFX asli dari beberapa paket berbeda-beda kerasnya. Samakan lewat `volume_offset` di `ArenaSfx.play()` setelah didengar.
- Total ukuran: ~14 MB.

## 7. Bunyi BERAT & TRANSFORMASI (update) - "dum, dum, dengung, dum"

Bunyi pukulan berat dan transformasi bos sekarang adalah **tumpukan beberapa file CC0 yang diputar bersamaan di dalam game** (di `BossSfx.gd`, tabel `RECIPES`). Tidak ada file audio baru yang dibuat atau diedit; file asli dipakai apa adanya, hanya diatur jeda/pitch/volume saat dimainkan.

File tambahan ada di `assetmusic\sfx\shared\` (di project: `bos1-gabungan\audio\sfx\shared\`).

| Nama di game | File | Sumber (pack) | Pembuat | Lisensi | Halaman | Unduh |
|---|---|---|---|---|---|---|
| `dum_1` | `dum_1.wav` = `Impact 8.wav` | Impacts/Gun/sfx | Eldritch Grim | CC0 | https://opengameart.org/content/impactsgunsfx | https://opengameart.org/sites/default/files/impacts.zip |
| `dum_2` | `dum_2.wav` = `Impact 6.wav` | Impacts/Gun/sfx | Eldritch Grim | CC0 | (sama) | (sama) |
| `gemuruh` (dengung) | `gemuruh.ogg` = `deep_rumble.ogg` (84 dtk, dipotong acak saat main) | underwater or space engine rumble | gmason | CC0 | https://opengameart.org/content/underwater-or-space-engine-rumble | https://opengameart.org/sites/default/files/deep_rumble.ogg |
| `raung` | `raung_monster.wav` = `monster_roar.wav` | CC0 Deep Monster Roar | trazzz123 | CC0 | https://opengameart.org/content/cc0-deep-monster-roar | https://opengameart.org/sites/default/files/monster_roar.wav |
| `geram_1`, `geram_4`, `tawa` | `iblis_geram_1.wav` = `DL DEMON GROWL 1.wav`; `iblis_geram_4.wav` = `DL DEMON GROWL 4.wav`; `iblis_tawa.wav` = `DL DEMON MOOHAAA LAUGH.wav` | demon voice | Tim Rockk | CC0 | https://opengameart.org/content/demon-voice | https://opengameart.org/sites/default/files/all_demon_lord_audio_files_0.zip |
| `batu` | `batu_pecah.ogg` = `bfh1_rock_breaking_01.ogg` | 75 CC0 breaking / falling / hit SFX | rubberduck | CC0 | https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx | https://opengameart.org/sites/default/files/sfx_breaking_and_falling.zip |
| `kaca` | `kaca_pecah.ogg` = `bfh1_glass_breaking_01.ogg` | 75 CC0 breaking / falling / hit SFX | rubberduck | CC0 | (sama) | (sama) |

Bukti lisensi (salinan halaman): `_bukti_lisensi\impactsgunsfx.html`, `underwater-or-space-engine-rumble.html`, `cc0-deep-monster-roar.html`, `demon-voice.html`, `75-cc0-breaking-falling-hit-sfx.html`.

### Resep (kapan dipakai)
| Momen | Bunyi | Lapisan |
|---|---|---|
| Kapak hantam, ultimate bos, hantam Timira | `f1_kapak_hantam`, `f1_bos_ultimate`, `f2_hantam` | dum 1 + dum 2 (lebih rendah, telat 0.15 dtk) + dengung + dum 3 (telat 0.4 dtk) |
| Hujan kotak mendarat, tameng seruduk | versi ringan | dum + dengung pelan |
| **Good Boy: X pecah** | `f1_bos_pecah` | dum + batu pecah + kaca pecah + dengung 1.6 dtk + dum susulan 0.45 dtk |
| Good Boy tumbang | `f1_bos_mati` | dum rendah + geraman iblis + dengung 2.2 dtk |
| **Timira bangkit** | `f2_bos_bangkit` | dengung naik 2.4 dtk + dum + raungan monster + dum susulan |
| **Timira pecah (tahap 1 -> Sunya)** | `f2_transisi_pecah` | dum keras + batu + kaca + raungan + dengung 2.6 dtk + dum susulan |
| **Bangkit jadi putih = Sunya (tahap 2)** | `f2_transisi_bangkit_putih` | dum rendah + geraman iblis + tawa iblis + dengung 3 dtk + dum penutup |
| Sunya kalah | `f2_bos_mati` | dum + kaca + dengung 2.8 dtk |
| Bos marah, bos lumpuh, anak bos meledak, kapak gelombang, kurungan tutup | masing-masing | dum + dengung (+ raungan untuk marah) |

### PERLU DICEK SENDIRI (jujur)
- **Suara iblis (`demon voice`, Tim Rockk):** deskripsi halamannya hanya bilang "played around with audacity and did some 60+ demon lord voice overs". Tidak tertulis apakah itu rekaman suara manusia atau suara komputer. **Saya tidak bisa memastikan.** Karena aturan lomba melarang aset buatan AI, kalau kamu ragu, cabut 3 lapisan ini (`geram_1`, `geram_4`, `tawa`) dari `RECIPES` di `BossSfx.gd` dan ganti dengan `raung` atau paket `80 CC0 creature SFX` (rubberduck, https://opengameart.org/content/80-cc0-creature-sfx, `roar_0*.ogg`, `monster_0*.ogg`, `scream_0*.ogg`).
- Pack lain yang saya pakai bilang "I recorded / I made" (rekaman atau dibuat sendiri), tidak ada yang menyebut AI.
- Saya tidak bisa mendengar audio. Rasa "dum dum dengung dum" belum teruji telinga: atur di `BossSfx.gd` -> `HEAVY` (jeda, pitch, dB tiap lapisan).

## 8. Nama bos
Fase 1 = **Good Boy**. Fase 2 = **Timira**, setelah pecah & bangkit putih = **Sunya** (nama di bar HP ikut berubah).

## 6. Folder gabungan bos 1
- Arsip: `D:\Claude Work Space\bos1-gabungan\` (salinan kode saja, untuk dibaca/dibagikan; JANGAN dimasukkan ke project apa adanya).
- Di project Godot: `D:\kimmy-estes-otw-itb\bos1-gabungan\` = kode fase 1 + fase 2 + audio ini, sudah disesuaikan (class_name berawalan G, path diganti). Lihat `BACA_AKU.md` di sana.
- Folder asli `bos1-fase1/` dan `bos1-fase2/` tidak diubah.
