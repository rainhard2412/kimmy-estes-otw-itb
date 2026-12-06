# -*- coding: utf-8 -*-
"""Siapkan gambar Roiyan: hapus latar PUTIH solid, potong rapat, perkecil.

Gambar mentah (asset/roiyan muah_20261206092638.png, 1536x2752, latar putih
opak) TIDAK diubah. Hasilnya ke asset/Char/roiyan/Roiyan.png.

CARA: latar = piksel nyaris putih yang TERSAMBUNG ke tepi gambar (flood fill),
jadi jas lab putih Roiyan (terkurung garis hitam) tetap utuh. Piksel pinggiran
yang terang diberi alpha sebagian supaya tidak ada halo putih. Perkecilan pakai
alpha ter-premultiply (RGBa) supaya tidak ada pinggiran putih.

Jalankan:  python -I _tools/siapkan_roiyan.py
"""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "asset" / "roiyan muah_20261206092638.png"
DST = ROOT / "asset" / "Char" / "roiyan" / "Roiyan.png"
TINGGI = 144          # sprite di ruangan (tampil ~30 px)
POTRET = 256          # foto kepala untuk kotak dialog
AMBANG = 240

im = Image.open(SRC).convert("RGBA")
a = np.array(im)
rgb = a[:, :, :3].astype(int)
dekat_putih = rgb.min(axis=2) >= AMBANG
lab, _ = ndimage.label(dekat_putih)
tepi = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
latar = np.isin(lab, list(tepi))

alpha = np.where(latar, 0, 255).astype(np.float32)
# Pinggiran: piksel non-latar dalam 2 px dari latar & terang -> alpha sebagian.
dekat = ndimage.binary_dilation(latar, iterations=2) & ~latar
lum = rgb.mean(axis=2)
parsial = np.clip((255.0 - lum) * 255.0 / 120.0, 0, 255)
alpha = np.where(dekat, np.minimum(alpha, parsial), alpha)
a[:, :, 3] = alpha.astype(np.uint8)
a[latar, :3] = 0   # RGB latar hitam: tidak membocorkan putih saat diperkecil

ys, xs = np.where(a[:, :, 3] > 0)
kotak = (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)
out = Image.fromarray(a).crop(kotak)
out = out.copy()   # ukuran penuh; sprite & potret dibuat di bawah
DST.parent.mkdir(parents=True, exist_ok=True)
sprite = out.convert("RGBa").resize((round(out.width * TINGGI / out.height), TINGGI), Image.LANCZOS).convert("RGBA")
sprite.save(DST)
# Foto dialog: kepala + bahu (bagian atas ~30% tinggi badan, tengah-kiri lebar).
w, h = out.size
foto = out.crop((round(w * 0.07), 0, round(w * 0.65), round(h * 0.30)))
sisi = max(foto.size)
kanvas = Image.new("RGBA", (sisi, sisi), (0, 0, 0, 0))
kanvas.alpha_composite(foto, ((sisi - foto.width) // 2, 0))
kanvas.convert("RGBa").resize((POTRET, POTRET), Image.LANCZOS).convert("RGBA").save(DST.with_name("Roiyan_potret.png"))
print("tersimpan", DST, sprite.size, "dan potret", POTRET)
