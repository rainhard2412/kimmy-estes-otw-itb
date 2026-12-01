# Tiang Dunia sebagai bos (gaya Ramiel) — panduan menganimasikan sendiri

Mesin sudah siap. Kamu membuat animasinya di editor; kode otomatis
memainkannya dan memakai hitbox yang kamu gambar. Tidak perlu menyentuh kode.

## 1. Bentuk & morph (mesh)
Model ada di `battle-new/enemies/TiangDuniaModel.tscn`
(`Aim/Visual/SubViewportContainer/SubViewport/MeshInstance3D`).

- **Silhouette Ramiel (oktahedron):** ganti mesh `MeshInstance3D` dari BoxMesh ke
  **SphereMesh**, set `radial_segments = 4`, `rings = 2`. Itu oktahedron, tanpa aset.
- **Twist / memanjang / memipih:** keyframe `scale` dan `rotation` si
  MeshInstance3D — persis seperti animasi `attack` yang sudah ada (ia menarik
  scale.z jadi 14 untuk membentuk "tombak").
- **"Membelah" (visual):** tambah beberapa `MeshInstance3D` lagi di dalam
  SubViewport, lalu keyframe `transform` + `visible`-nya supaya pecah
  mengelilingi inti. Tetap satu musuh, satu bar HP (sesuai permintaanmu).

## 2. Membuat satu serangan baru
1. Buka `TiangDuniaModel.tscn`, pilih node `Anim` (AnimationPlayer).
2. Buat animasi baru, namai `attack_<sesuatu>` (mis. `attack_spikes`).
3. Animasikan mesh-nya sesukamu.
4. **Hitbox** = node `%Hit` (sudah ada, di bawah `Aim`). Di animasi yang sama,
   keyframe `Hit:position` dan `Hit:scale`:
   - taruh `%Hit` di mana serangan melukai;
   - `scale` menentukan besar lingkaran bahaya: radius = `26 x scale.x` px
     (angka 26 = `ArenaConfig.TIANG_HIT_UNIT`);
   - **`scale = 0` berarti tidak berbahaya.** Jadi set scale ke 0 di bagian
     animasi yang cuma gerakan/telegraf, dan naikkan ke >0 tepat di frame yang
     memukul. Animasi itu sendiri yang menentukan kapan dan di mana kena.
5. Daftarkan ke fase (langkah 3). Selesai — tidak ada kode.

Aturan otomatis: animasi yang **meng-keyframe `%Hit`** memakai lingkaran itu
sebagai hitbox. Animasi yang tidak (termasuk `attack` lama) memakai garis sodok
terukur yang lama. Jadi menambah serangan baru tidak mengubah serangan lama.

## 3. Fase berdasarkan HP
`battle-new/ArenaConfig.gd` → `TIANG_BOSS_PHASES`. Tiap fase =
`{"below": <pecahan HP>, "attacks": [<nama animasi>, ...]}`, urut `below`
menurun. Saat menyerang, bos memilih acak satu nama dari fase sisa-HP sekarang.
Contoh setelah kamu membuat `attack_spikes` dan `attack_split`:

```gdscript
const TIANG_BOSS_PHASES: Array = [
    {"below": 1.0, "attacks": ["attack"]},                      # 100%–60% HP
    {"below": 0.6, "attacks": ["attack", "attack_spikes"]},     # 60%–30%
    {"below": 0.3, "attacks": ["attack_spikes", "attack_split"]}, # 30%–0
]
```

Nama animasi yang belum kamu buat otomatis jatuh ke `attack`, jadi aman mengisi
daftar lebih dulu lalu membuat animasinya belakangan.

## 4. Mencoba
`battle-new/TiangTest.tscn` → F6. Saat ancang-ancang, lingkaran merah samar
menandai serangan bermarker; saat memukul, damage mendarat tepat di lingkaran
`%Hit`. Angka: `ArenaConfig.gd` (`TIANG_*`). Ukuran/skor bos: `ArenaWaves.tiang()`.

## Batas (shortcut)
Hitbox bermarker berupa **lingkaran** saja. Untuk garis panjang-tipis, serangan
`attack` lama masih memakai garis terukur; kalau butuh garis untuk serangan
baru, beri tahu — perlu penanda kedua atau bentuk kapsul.
