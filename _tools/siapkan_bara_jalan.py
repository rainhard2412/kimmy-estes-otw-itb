# -*- coding: utf-8 -*-
"""Siapkan frame jalan Bara: potong rapat tiap gambar & perkecil.

Gambar mentah di asset/Char/baraOrang/ (4096x4096, tubuh kecil di tengah)
TIDAK diubah. Hasilnya ke asset/Char/bara_jalan/ — satu faktor perkecil yang
sama untuk semua frame, jadi ukuran relatif antar arah tetap seperti gambar
aslinya. Perkecilan pakai alpha ter-premultiply (tanpa halo).

Jalankan:  python -I _tools/siapkan_bara_jalan.py
"""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "asset" / "Char" / "baraOrang"
DST = ROOT / "asset" / "Char" / "bara_jalan"
FAKTOR = 0.02
FRAME = {
    "depan1": "BaraHadapdepan1", "depan2": "BaraHarapdepan2", "depan3": "BaraHadapdepan3",
    "belakang1": "BaraHadapBelakang1", "belakang2": "BaraHadapbelakang2", "belakang3": "BaraHadapBelakang3",
    "samping_idle": "BaraIdlesamping", "samping_jalan1": "BaraJalanSamping", "samping_jalan2": "baraJalanSampinglagi",
}
DST.mkdir(parents=True, exist_ok=True)
for nama, berkas in FRAME.items():
    im = Image.open(SRC / (berkas + ".png")).convert("RGBA")
    kotak = im.split()[3].getbbox()
    c = im.crop(kotak)
    kecil = c.convert("RGBa").resize((max(round(c.width * FAKTOR), 1), max(round(c.height * FAKTOR), 1)), Image.LANCZOS).convert("RGBA")
    kecil.save(DST / (nama + ".png"))
    print(nama, kecil.size)
