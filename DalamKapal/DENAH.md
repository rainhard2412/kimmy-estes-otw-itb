# Denah Dalam Kapal

Tiap ruangan punya scene sendiri. Koordinat semua ruangan ada di
`Shared/ShipLayout.gd` (satu-satunya sumber), dan `KapalUtama.tscn` menampilkan
gabungannya untuk dicek di editor. **KapalUtama tidak dimainkan**; yang dimainkan
adalah scene ruangan, mulai dari `KamarKru/KamarKru.tscn`.

Satu kotak = 1 tile (32 px). Ruangan yang bersebelahan berbagi satu baris dinding.
`D` = pintu.

```
 x:  0    5    10   15   20   25   30   35   40   45
     .    .    .    .    .    .    .    .    .    .
 -9                              +-------------+
 -8               +----------+   |   RUANG     |
 -7               |   LAB    |   |  KENDALI    |
 -6   +----------+|  BENIH   |   | (rencana)   |
 -5   |  KAMAR   ||(rencana) |   |             |
 -4   |   KRU    ||          |   |             |
 -3   |          ||          |   |             |
 -2   |          ||          |   |             |
 -1   |          ||          |   |             |
  0  +-----D-----------------D-----------------D--------+
  1  |                  LORONG KAPAL                     |
  2  |  (kamera mengikuti Bara di lorong)                |
  3  |                                                   |
  4  +---------D---------------D----------D---------------+
  5       |  RUANG       |    BENGKEL     | CAFE-   |KIT- |
  6       | VENTILASI    |   W.A.H.A.N.A  | TERIA   |CHEN |
  7       |              |   (rencana)    |(rencana)D(ren)|
  8       |              |                |         |     |
  9       |              |                |         |     |
 10       |              |                |         |     |
 11       |              |                +---------+-----+
 12       +--------------+                |
 13                      +----------------+
```

| Ruangan | Scene | Origin (tile) | Ukuran | Pintu (tile lokal) | Status |
|---|---|---|---|---|---|
| LorongKapal | `LorongKapal/LorongKapal.tscn` | (0, 0) | 44×5 | 6 pintu | dibuat |
| KamarKru | `KamarKru/KamarKru.tscn` | (1, -6) | 12×7 | (5, 6) ke lorong | dibuat |
| RuangVentilasi | `RuangVentilasi/RuangVentilasi.tscn` | (6, 4) | 14×9 | (4, 0) ke lorong | dibuat |
| BengkelWahana | `BengkelWahana/BengkelWahana.tscn` | (20, 4) | 14×10 | (6, 0) ke lorong | dibuat, terbuka setelah Haikal memanggil |
| LabBenih | `LabBenih/LabBenih.tscn` | (14, -8) | 12×9 | (5, 8) ke lorong | rencana, terkunci |
| RuangKendali | `RuangKendali/RuangKendali.tscn` | (29, -9) | 14×10 | (6, 9) ke lorong | rencana, terkunci |
| Cafeteria | `Cafeteria/Cafeteria.tscn` | (34, 4) | 10×8 | (3, 0) ke lorong | rencana, terkunci |
| Kitchen | `Kitchen/Kitchen.tscn` | (43, 4) | 6×8 | (0, 4) ke Cafeteria | rencana |

## Menambah ruangan baru

1. Buat scene di path yang ada di tabel. Dinding luar (Hull) mulai dari tile (0, 0),
   ukurannya sesuai tabel, dan lubang pintunya di tile "Pintu".
2. Struktur node minimal (contek dari `KamarKru.tscn`):
   - root `Node2D` dengan script turunan `ShipRoom`
   - `SpaceBackground`, `Ship` (Floor/Hull/Props + perabot), `Actors/Player`
     (instance `Shared/PlayerBara.tscn`), `Camera2D` (`ShipCamera`)
   - `Spawns/DariLorong` (Marker2D tempat Bara muncul)
   - `Exits/KeLorong` (`ExitDoor`, target_room = "LorongKapal", target_spawn = "Dari<NamaRuangan>")
   - opsional `PeekLorong` (`RoomPeek`) supaya lorong kelihatan sedikit di balik pintu
3. Di `LorongKapal`, pintu dan exit ke ruangan itu sudah ada. Tinggal matikan
   `locked` di `Doors/Pintu...` dan `Exits/Ke...` (atau lewat kode cerita).

## Alur Bab 1

1. **KamarKru**: Bara bangun di samping kasur (spawn `Kasur`). `Triggers/IntroReyhan`
   langsung aktif (cutscene Reyhan dobrak pintu, posisi Reyhan di `Markers/PosisiReyhan`).
2. **LorongKapal**: lewat pintu kamar, turun ke pintu ventilasi.
3. **RuangVentilasi**: tekan E di `Interaksi/ZonaBersihkan` (minigame bersih-bersih).
4. **LorongKapal**: setelah ventilasi bersih, `Triggers/HaikalPanggil` aktif begitu Bara
   keluar ke lorong (Haikal di `Markers/PosisiHaikal`), lalu pintu Bengkel terbuka.
5. **BengkelWahana**: bicara ke Felix (`Interaksi/Felix`), lalu perbaiki
   `Interaksi/PerbaikiTangan` (puzzle 1, kabel nyetrum) dan `Interaksi/PerbaikiKaki`
   (puzzle 2, kabel ketuker). Setelah keduanya beres: alarm darurat -> battle (belum dibuat).
   Prop yang masih digambar (meja kerja, toolbox, rak perkakas, gulungan kabel) ada di
   `Ship/Furniture/*/Sprite` (`PropSlot`): tinggal isi `texture` di Inspector.

Progres cerita yang dibawa antar ruangan ada di `Shared/ShipStory.gd`.
