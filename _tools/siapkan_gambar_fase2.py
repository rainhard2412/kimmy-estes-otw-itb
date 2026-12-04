# -*- coding: utf-8 -*-
"""Siapkan gambar Bos 1 Fase 2: hapus latar hijau + potong, lalu simpan ke
asset/FelixArea/bos1-fase2/.

Gambar mentah (gambaran pemilik repo, latar hijau 1024x1024) TIDAK diubah.

CARA HAPUS HIJAU
Latar tiap file warnanya beda-beda, (0,255,0) sampai (135,255,0), dan kroco
23/25 punya asap hijau tua. Semua itu hijau-CHROMA: G jauh di atas R, dan B
rendah. Patokannya warna, bukan sambungan ke tepi, supaya hijau yang terkurung
di dalam figur (lutut pose 02, "sayap" pose 17, patch pose 10-13 yang cuma latar
terjebak lingkaran outline) ikut hilang.

Yang WAJIB selamat: permata TEAL di dahi pose 05 (0,255,182). Bedanya dari latar
= B tinggi. Jadi aturan buang: (G - max(R,B) > HIJAU) DAN (B < TEAL_B). Permata
teal B=182 lolos; latar & asap hijau B~0 dibuang. Kuning kubus (255,255,0) aman
karena G == R.

Sisa semburat hijau di pinggiran (anti-alias) dibersihkan pada pixel sisa yang
menempel ke bagian yang sudah transparan.

POTONGAN
Pose bos 01-19 dipotong dengan SATU kotak yang sama (gabungan semua isi),
supaya pose tidak melompat waktu berganti frame. Kroco & kotak putih
dipotong sendiri-sendiri.

Jalankan:  python -I _tools/siapkan_gambar_fase2.py
"""
import sys
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image

SRC = Path(r"D:\Claude Work Space\anti spiral (version me) prompt for gemini\_HASIL")
DST = Path(__file__).resolve().parent.parent / "asset" / "FelixArea" / "bos1-fase2"

# nama tujuan -> nama file mentah
# Catatan: nomor 02 tidak ada; file "0-5_...100134" isinya pose 02 (bangkit).
POSE_BOS = [
    ("01_A_idle", "bos 1fase 2 0-1.png"),
    ("02_A_bangkit", "bos 1 fase 2 0-5_20261204100134.png"),
    ("03_A_ancang", "bos 1 fase 2 0-3_20261204100150.png"),
    ("04_A_hantam", "bos 1 fase 2 0-4_20261204100202.png"),
    ("05_A_memanggil", "Bos 1 fase 2 0-5_20261204100254.png"),
    ("06_A_sakit", "bos 1 fase 2 0-6_20261204100337.png"),
    ("07_A_lemas", "bos 1 fase 2 0-7_20261204100342.png"),
    ("08_T_pecah", "bos 1 fae 2 0-8_20261204100351.png"),
    ("09_T_bangkit", "bos 1 fase 2 B 0-9_20261204100359.png"),
    ("10_B_idle", "Bos fase 2 b 10_20261204100403.png"),
    ("11_B_bangkit", "bos 1 fade 2B 11_20261204100419.png"),
    ("12_B_ancang", "bos 1 fase 2b 12_20261204100424.png"),
    ("13_B_hantam", "bos 1 fase 2b 13_20261204100435.png"),
    ("14_B_memanggil", "bos 1 fase 2b 14_20261204100440.png"),
    ("15_B_sakit", "bos 1 fase 2b 15_20261204100534.png"),
    ("16_B_lemas", "bos 1 fase 2b 16_20261204100503.png"),
    ("17_B_nekat", "bos 1 fase 2b 17_20261204100630.png"),
    ("18_D_terurai", "bos 1 fase 2b 18_20261204100706.png"),
    ("19_D_ending", "bos 1 fase 2b 19_20261204100728.png"),
]

POSE_LAIN = [
    ("20_banteng_diam", "bos 1 fase 2b 20_20261204100739.png"),
    ("21_banteng_seruduk", "bos 1 fase 2b 21_20261204100743.png"),
    ("22_gurita_diam", "bos 1 fase 2b 22_20261204100749.png"),
    ("23_gurita_sambar", "bos 1 fase 2b 23_20261204100753.png"),
    ("24_chimera_diam", "bos 1 fase 2b 24_20261204100758.png"),
    ("25_chimera_serang", "bos 1 fase 2b 25_20261204100803.png"),
]

KOTAK = ("kotak_putih", "balok putih_20261204113407.png")

## Seberapa jauh G harus di atas R & B supaya dihitung "hijau".
HIJAU = 14
## Permata teal dahi pose 05 punya B tinggi; latar/asap hijau B rendah.
## Hijau dibuang hanya kalau B di bawah ini -> teal (B=182) selamat.
TEAL_B = 110
## Ambang pembersih semburat di pinggiran.
SISA = 8
## Margin kosong di sekeliling potongan (pixel).
MARGIN = 8


def muat(nama: str) -> Image.Image:
    p = SRC / nama
    if not p.exists():
        sys.exit("TIDAK ADA: %s" % p)
    return Image.open(p).convert("RGBA")


def _isi_dari_tepi(mask: np.ndarray) -> np.ndarray:
    """Kembalikan bagian `mask` yang nyambung ke tepi gambar (4-arah).
    Dipakai hanya untuk latar HITAM gambar kotak putih."""
    h, w = mask.shape
    keluar = np.zeros_like(mask)
    q: deque = deque()
    for x in range(w):
        for y in (0, h - 1):
            if mask[y, x] and not keluar[y, x]:
                keluar[y, x] = True
                q.append((y, x))
    for y in range(h):
        for x in (0, w - 1):
            if mask[y, x] and not keluar[y, x]:
                keluar[y, x] = True
                q.append((y, x))
    while q:
        y, x = q.popleft()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and not keluar[ny, nx]:
                keluar[ny, nx] = True
                q.append((ny, nx))
    return keluar


def hapus_latar(im: Image.Image, hitam=False) -> Image.Image:
    """Latar -> transparan. Hijau (hijau-chroma, B rendah) di mana pun dibuang;
    permata teal (B tinggi) selamat. Untuk kotak putih: latar hitam dibuang."""
    a = np.array(im, dtype=np.int16)
    r, g, b = a[:, :, 0], a[:, :, 1], a[:, :, 2]
    if hitam:
        mask = (r < 40) & (g < 40) & (b < 40)
        buang = _isi_dari_tepi(mask)
    else:
        hijau = (g - np.maximum(r, b)) > HIJAU
        buang = hijau & (b < TEAL_B)
    a[buang] = 0
    # Bersihkan semburat hijau di pixel sisa yang menempel ke bagian transparan.
    if not hitam:
        tepi = np.zeros_like(buang)
        tepi[1:, :] |= buang[:-1, :]
        tepi[:-1, :] |= buang[1:, :]
        tepi[:, 1:] |= buang[:, :-1]
        tepi[:, :-1] |= buang[:, 1:]
        tepi &= ~buang
        r2, g2, b2 = a[:, :, 0], a[:, :, 1], a[:, :, 2]
        semburat = tepi & ((g2 - np.maximum(r2, b2)) > SISA) & (b2 < TEAL_B)
        a[:, :, 1] = np.where(semburat, np.maximum(r2, b2), g2)
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def kotak_isi(im: Image.Image):
    bb = im.getbbox()
    if bb is None:
        sys.exit("gambar kosong setelah hapus latar")
    return bb


def gabung(a, b):
    return (min(a[0], b[0]), min(a[1], b[1]), max(a[2], b[2]), max(a[3], b[3]))


def beri_margin(bb, w, h):
    return (
        max(bb[0] - MARGIN, 0), max(bb[1] - MARGIN, 0),
        min(bb[2] + MARGIN, w), min(bb[3] + MARGIN, h),
    )


def main() -> None:
    DST.mkdir(parents=True, exist_ok=True)

    print("membersihkan %d pose bos..." % len(POSE_BOS))
    bersih = {}
    bb_all = None
    for nama, asal in POSE_BOS:
        im = hapus_latar(muat(asal))
        bersih[nama] = im
        bb = kotak_isi(im)
        bb_all = bb if bb_all is None else gabung(bb_all, bb)
        print("   %-16s isi=%s" % (nama, bb))
    bb_all = beri_margin(bb_all, 1024, 1024)
    print("kotak bersama: %s -> %dx%d" % (bb_all, bb_all[2] - bb_all[0], bb_all[3] - bb_all[1]))
    for nama, im in bersih.items():
        im.crop(bb_all).save(DST / (nama + ".png"))

    print("kroco + kotak putih...")
    for nama, asal in POSE_LAIN + [KOTAK]:
        im = hapus_latar(muat(asal), hitam=(nama == "kotak_putih"))
        bb = beri_margin(kotak_isi(im), im.size[0], im.size[1])
        im.crop(bb).save(DST / (nama + ".png"))
        print("   %-18s -> %dx%d" % (nama, bb[2] - bb[0], bb[3] - bb[1]))

    print("\nselesai -> %s" % DST)


main()
