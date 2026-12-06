"""Buat PDF daftar dubbing (nama file -> teks dialog) untuk tiap chapter.

Jalankan:  python _tools/buat_pdf_dubbing.py          (semua chapter)
           python _tools/buat_pdf_dubbing.py 3        (chapter 3 saja)
Hasil:     dubbing/DUBBING_CHAPTER<N>.pdf  (dibuat lewat Chrome headless)

Sumber teks = dialog di scene tiap chapter. Kalau dialog di game berubah,
ubah juga daftar CHAPTERS di bawah lalu jalankan ulang.

Chapter 1 masih direvisi tim: cek ulang teksnya sebelum merekam.
"""
import html
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "dubbing"
CHROME = Path(r"C:\Program Files\Google\Chrome\Application\chrome.exe")

# Karakter
B, R, H, F, RO = "Bara", "Reyhan", "Haikal", "Felix", "Roiyan"

# Jenis suara -> keterangan yang ditampilkan.
JENIS = {
    "normal": "Suara biasa",
    "pikiran": "Suara hati (tampil miring di game)",
    "radio": "Lewat radio kapal",
    "pusat": "Transmisi pusat",
    "gundam": "Antar-Gundam (mecha)",
    "bersama": "Serempak",
}

# ------------------------------------------------------------------ data

CHAPTERS = [
    # =========================================================== CHAPTER 1
    {
        "num": 1,
        "judul": "Mulai dari Dasar",
        "catatan": "Chapter 1 sedang direvisi. Daftar ini mengikuti isi dialog di game per 6 Desember 2026. Cek ulang sebelum merekam kalau ada perubahan naskah.",
        "scene": [
            {
                "kode": "mimpi",
                "judul": "Babak 2 — Mimpi pertarungan",
                "sumber": "MimpiBab1.gd",
                "intro": "Bara langsung bertarung melawan satu Batara Kala. Setelah menang, ia bergumam, lalu layar berkedip dan gelap: ternyata cuma mimpi.",
                "grup": [
                    ("Setelah musuh kalah", [
                        (B, "normal", "Aku tak akan kalah dari kalian..", "Napas berat, tekad, setengah bergumam."),
                    ]),
                ],
            },
            {
                "kode": "kamar",
                "judul": "Babak 3 — Kamar kru (bangun dari mimpi)",
                "sumber": "KamarBab1.gd",
                "intro": "Reyhan mendobrak pintu kamar. Bara bangun linglung. Lalu monolog batin Bara memperkenalkan dunia ceritanya.",
                "grup": [
                    ("Reyhan membangunkan Bara", [
                        (R, "normal", "BAR! BANGUN BAR!", "Berteriak keras sambil mendobrak pintu."),
                        (R, "normal", "Masih tidur aja! Ventilasi kapal udah kotor dan berdebu, tuh. Bersihin sana!", "Cerewet, kesal bercanda."),
                        (B, "normal", "Iya, iya... aku bersihin sekarang.", "Setengah ngantuk, kaget, menurut."),
                    ]),
                    ("Monolog batin Bara", [
                        (B, "pikiran", "Hhh... mimpi tadi terasa nyata sekali.", "Pelan, masih terbayang."),
                        (B, "pikiran", "Aku Bara, teknisi tim Wijayakusuma. Tim ke-4 dari Korps Bathara Wisnu.", "Datar, memperkenalkan diri. Nada narasi."),
                        (B, "pikiran", "Korps kami dibentuk untuk menyelamatkan Kalpataru, pohon kehidupan abadi yang terus memberi kehidupan baru.", "Nada narasi, penuh makna."),
                        (B, "pikiran", "Tapi sekarang planet itu mendekati kehancuran...", "Turun, muram."),
                        (B, "pikiran", "Karena itu tugas kami menjaga benihnya. Supaya kalau Kalpataru runtuh, kehidupan bisa tumbuh lagi.", "Bertekad, penuh harap."),
                    ]),
                ],
            },
            {
                "kode": "ventilasi",
                "judul": "Babak 4 — Ruang ventilasi",
                "sumber": "VentilasiBab1.gd",
                "intro": "Bara masuk ruang ventilasi untuk membersihkannya. Pikirannya masih tertinggal di mimpi.",
                "grup": [
                    ("Begitu masuk ruangan", [
                        (B, "pikiran", "Mimpi apa aku barusan... Masa Kalpataru bakal jadi separah itu?", "Gelisah, bertanya pada diri sendiri."),
                        (B, "pikiran", "Nggak mungkin, lah. Pasti cuma mimpi.", "Menenangkan diri, mencoba santai."),
                    ]),
                ],
            },
            {
                "kode": "lorong",
                "judul": "Babak 5 — Lorong kapal (Haikal memanggil Bara)",
                "sumber": "LorongBab1.gd",
                "intro": "Setelah ventilasi bersih, Haikal muncul di lorong dan memanggil Bara ke bengkel.",
                "grup": [
                    ("Haikal memanggil Bara", [
                        (H, "normal", "Bara, kamu dipanggil Felix untuk ke bengkel sekarang.", "Tenang, berwibawa."),
                        (H, "normal", "Oh ya, tim Garuda Yaksa masih mengintai di luar sana. Sampai mereka kembali, kita yang menjaga rumah.", "Santai tapi serius."),
                        (H, "normal", "Ingat, Bara. Kita tim yang menjaga masa depan Kalpataru. Kita tidak boleh tumbang.", "Dalam, tegas, menyentuh."),
                        (B, "normal", "Okeee, siap capt!", "Semangat, ceria."),
                    ]),
                ],
            },
            {
                "kode": "bengkel",
                "judul": "Babak 6 — Bengkel W.A.H.A.N.A (Felix & alarm darurat)",
                "sumber": "BengkelBab1.gd",
                "intro": "Felix memberi tugas memperbaiki WAHANA. Setelah dua puzzle kabel selesai, alarm darurat berbunyi dan Haikal menugaskan Bara bertarung.",
                "grup": [
                    ("Felix memberi tugas", [
                        (F, "normal", "Bar, tolong ya. Sistem listrik di tangan WAHANA lagi bermasalah.", "Santai, minta tolong."),
                        (F, "normal", "Sekalian cek sirkuit kabel kakinya juga. Ada yang konslet.", "Biasa."),
                        (F, "normal", "WAHANA itu War-Armor & Heavy Autonomous Neural Apparatus. Robot raksasa andalan kita.", "Bangga, menjelaskan. Eja nama WAHANA dengan jelas."),
                        (F, "normal", "Kamu teknisinya, Bar. Kalau darurat, ya kamu sendiri yang harus mengendalikannya.", "Serius, memberi tanggung jawab."),
                        (B, "normal", "Iya, iya. Aku periksa dan perbaiki sekarang.", "Menurut, santai."),
                        (F, "normal", "Oke, tenkyu Bar! Aku ada urusan sebentar, kabari kalau sudah beres.", "Ceria, buru-buru pergi."),
                    ]),
                    ("Pengumuman alarm darurat", [
                        ("Pengumuman", "pusat", "Perhatian seluruh anggota WIJAYAKUSUMA! Waspada! Kawanan Batara Kala telah masuk ke area kita!", "Suara pengumuman kapal, lantang dan mendesak. Beri efek speaker belakangan."),
                        ("Pengumuman", "pusat", "Tim Garuda Yaksa terakhir terdeteksi di sektor luar, lalu hilang kontak. Ulangi, hilang kontak!", "Suara yang sama, lebih tegang."),
                    ]),
                    ("Haikal menugaskan Bara", [
                        (H, "normal", "Bara, Felix sedang membersihkan Batara Kala di tempat lain yang lebih ramai. Kamu bersihkan yang di sekitar kapal. Ini darurat!", "Tegas, cepat, memberi komando."),
                        (B, "normal", "Tapi, Capt... aku hanya menguasai dasarnya. Aku belum mahir.", "Ragu, takut, jujur."),
                        (H, "normal", "Aku percaya padamu, Bara. Aku dan Reyhan akan membantu dari kapal perang. Cukup lawan yang sulit dijangkau saja.", "Menguatkan, hangat tapi tegas."),
                        (B, "normal", "Siap, dimengerti, Kapten!", "Tekad baru, mantap. Ini momen kamera mendekat ke wajah Bara."),
                    ]),
                ],
            },
            {
                "kode": "perang",
                "judul": "Babak 7 — Pertarungan di luar kapal",
                "sumber": "PerangBab1.gd",
                "intro": "Tiga gelombang Batara Kala. Reyhan menembakkan meriam kapal di gelombang terakhir.",
                "grup": [
                    ("Awal gelombang 1", [
                        (B, "pikiran", "Sama seperti di mimpi tadi...", "Pelan, déjà vu."),
                        (B, "pikiran", "Fokus, Bara. Mulai dari dasar.", "Menyemangati diri sendiri."),
                    ]),
                    ("Meriam Reyhan (gelombang 3)", [
                        (R, "normal", "BAR, MENYINGKIRLAH!", "Berteriak lantang, mendesak."),
                    ]),
                    ("Bara ditolong saat HP habis (muncul kalau terjadi)", [
                        (H, "normal", "Bara, mundur! Bantuan segera datang!", "Tegas, cemas."),
                    ]),
                ],
            },
            {
                "kode": "penutup",
                "judul": "Babak 8 — Pulang (penutup)",
                "sumber": "PenutupBab1.gd",
                "intro": "WAHANA mendarat di kapal. Kru menyambut Bara, tapi Garuda Yaksa belum menjawab panggilan.",
                "grup": [
                    ("Bara pulang", [
                        (B, "normal", "Aku pulang...", "Lelah, lega."),
                        ("SEMUA", "bersama", "Selamat pulang!", "Teriakan serempak Haikal, Reyhan, dan Felix. Hangat, gembira."),
                        (H, "normal", "Kerja bagus, Bara. Hanya saja... Garuda Yaksa belum juga menjawab panggilan kita.", "Memuji, lalu turun jadi cemas di kalimat kedua."),
                    ]),
                ],
            },
        ],
    },
    # =========================================================== CHAPTER 2
    {
        "num": 2,
        "judul": "Apa Memang Harus Seperti Ini",
        "scene": [
            {
                "kode": "kewalahan",
                "judul": "Babak 2 — Pertarungan \"Aku masih bisa!\"",
                "sumber": "KewalahanBab2.gd",
                "intro": "Dialog muncul di tengah pertarungan. Nada Reyhan & Haikal makin khawatir, Bara makin ngotot lalu mulai kelelahan.",
                "grup": [
                    ("Gelombang 1 (muncul Dukun & Mbah Bagas)", [
                        (B, "pikiran", "Dua musuh baru... yang hijau itu nyembuhin kawannya?", "Heran, bergumam."),
                        (R, "radio", "Bar, itu Dukun. Bunuh dukunnya dulu, baru yang lain!", "Cepat, memberi instruksi."),
                    ]),
                    ("Gelombang 2", [
                        (H, "radio", "Bara, jumlahnya nambah terus. Mundur, biar kami bantu.", "Tenang tapi mulai khawatir."),
                        (B, "normal", "Ga perlu capt! Aku masih bisa!", "Semangat, menolak."),
                    ]),
                    ("Gelombang 3", [
                        (R, "radio", "BAR! Mundur! Kamu belum selevel segini!", "Berteriak, panik."),
                        (B, "normal", "Dikit lagi! Aku bisa, Han!", "Ngotot, napas mulai berat."),
                        (B, "pikiran", "Tangan ku... udah mulai berat.", "Lirih, capek."),
                    ]),
                    ("Gelombang 4 dan seterusnya", [
                        (B, "pikiran", "Kok... ga habis-habis?", "Bingung, mulai takut."),
                    ]),
                    ("Bara ditolong saat HP habis (muncul kalau terjadi)", [
                        (H, "radio", "BARA! Mundur sekarang, kami tembak dari kapal!", "Tegas, panik. Dipakai pada pertolongan pertama."),
                        (R, "radio", "Bar, kamu hampir mati! Ngeyel banget sih!", "Marah karena khawatir. Dipakai pada pertolongan kedua."),
                    ]),
                    ("Cerita mengambil alih, kapal kena serangan", [
                        (B, "pikiran", "Haa... haa... masih... ada lagi?", "Terengah-engah."),
                        (H, "radio", "CUKUP, BARA! Felix, Reyhan — turun sekarang.", "Perintah keras sebagai kapten."),
                        (F, "radio", "Sisanya aku yang urus. Bar, jangan gerak dulu.", "Tenang, melindungi."),
                        (B, "pikiran", "Aku... bisa sendiri, kok.", "Lirih, keras kepala tapi sudah goyah."),
                        (R, "radio", "KAPAL KENA! Lambung sektor 3 bocor!", "Panik, ada suara alarm di latar kalau mau."),
                        (H, "radio", "Semua kembali ke kapal. SEKARANG.", "Dingin, tegas."),
                        (B, "pikiran", "...aku cuma pengen bantu.", "Sedih, menyesal."),
                    ]),
                ],
            },
            {
                "kode": "lorong",
                "judul": "Babak 3 — Lorong kapal (dimarahi & menambal lambung)",
                "sumber": "LorongBab2.gd",
                "intro": "Lampu darurat merah. Felix & Reyhan memarahi Bara, Haikal melerai. (Di game ada satu baris Bara \"...\" di antara Reyhan dan Haikal. Tidak perlu direkam.)",
                "grup": [
                    ("Bara dimarahi", [
                        (F, "normal", "Bar! kamu ngapain sih maksa banget, berujung malah bikin kita repot.", "Kesal, nada tinggi."),
                        (R, "normal", "Gara-gara kamu Bar, kapal ini jadi rusak, gimana sekarang? Lain kali jangan gegabah lagi.", "Marah tapi tertahan."),
                        (H, "normal", "Udah, gausah berantem kalian semua.", "Melerai, tenang."),
                        (H, "normal", "Bara, sana kamu benerin bagian kapal yang rusak, habis itu pergi ke bengkel. Felix mau memberitahumu cara merakit senjata dan kemampuan WAHANA.", "Kalimat panjang, tenang dan jelas."),
                        (B, "normal", "...siap, capt.", "Pelan, patuh, masih murung."),
                    ]),
                    ("Dua lubang lambung selesai ditambal", [
                        (H, "normal", "Tekanan kabin normal lagi. Kerja bagus, Bar.", "Lega, hangat."),
                        (H, "normal", "Sekarang ke bengkel, Felix sudah nunggu.", "Biasa saja."),
                    ]),
                ],
            },
            {
                "kode": "bengkel",
                "judul": "Babak 4 — Bengkel (merakit senjata & pengumuman pusat)",
                "sumber": "BengkelBab2.gd, minigame/RakitSenjata.gd",
                "intro": "Felix mengajari Bara merakit senjata. Setelah itu ada transmisi dari pusat (POV Haikal) dan briefing.",
                "grup": [
                    ("Felix menjelaskan cara merakit", [
                        (F, "normal", "Nah, udah dateng. Lambungnya udah beres?", "Santai, ramah."),
                        (B, "normal", "Udah, Lix. Maaf ya soal tadi...", "Canggung, merasa bersalah."),
                        (F, "normal", "Yaudah, yang penting belajar. Kamu kewalahan tadi karena WAHANA cuma pakai tangan kosong.", "Bijak, tidak menyalahkan."),
                        (F, "normal", "WAHANA bisa pakai SENJATA. Senjata dirakit dari bagian-bagian, dan tiap senjata ngasih kemampuan baru.", "Semangat menjelaskan."),
                        (F, "normal", "Di meja kerja ada cetak birunya. Pasang bagiannya SESUAI NOMOR, terus kunci satu-satu. Salah urut bisa nyetrum, ya.", "Beri tekanan di \"SESUAI NOMOR\", sedikit bercanda di akhir."),
                        (F, "normal", "Habis jadi, pasang senjatanya dari TAS (tombol I). Tombol kiri atau kanan, tergantung senjatanya.", "Biasa, informatif."),
                        (B, "normal", "Oke, aku coba!", "Mulai semangat lagi."),
                    ]),
                    ("Teguran Felix saat salah urutan di minigame (muncul kalau terjadi)", [
                        (F, "normal", "Pegangannya dulu, Bar. Tanpa gagang, mau dipegang pakai apa?", "Teguran 1: salah pasang sebelum gagang."),
                        (F, "normal", "Inti energi dipasang setelah gagang, nyambung ke tangan WAHANA.", "Teguran 2: salah pasang inti energi."),
                        (F, "normal", "Bilahnya nanti, intinya belum kepasang. Bisa nyetrum kamu.", "Teguran 3: salah pasang bilah."),
                        (F, "normal", "Pengunci paling akhir, buat ngunci semuanya biar ga copot.", "Teguran 4: salah pasang pengunci."),
                        (F, "normal", "Urutannya, Bar. Lihat nomornya.", "Teguran umum (cadangan)."),
                    ]),
                    ("Senjata selesai dirakit", [
                        (F, "normal", "Mantap, Bar! Rapi juga rakitanmu.", "Memuji, senang."),
                        (F, "normal", "Jangan lupa pasang dari TAS ya, sebelum turun lagi.", "Mengingatkan."),
                    ]),
                    ("Transmisi dari pusat (POV Haikal)", [
                        ("Pusat", "pusat", "PERHATIAN, team Haikal. Team 4 membutuhkan bantuan.", "Suara petugas pusat, datar, resmi. Beri efek radio/statis."),
                        ("Pusat", "pusat", "Team 1 dan Team 5 sudah dihancurkan oleh makhluk tak dikenal.", "Suara yang sama, lebih berat."),
                        ("Pusat", "pusat", "Makhluk tersebut telah pergi, tetapi meninggalkan beberapa potong BALOK BERWARNA di lokasi.", "Suara yang sama."),
                        ("Pusat", "pusat", "Segera periksa area tersebut dan laporkan keadaannya!", "Suara yang sama, mendesak."),
                    ]),
                    ("Briefing Haikal di bengkel", [
                        (H, "normal", "Semuanya! Kita disuruh menyelidiki area dimana team 1 dan 5 telah dihancurkan.", "Serius, lantang."),
                        (H, "normal", "Jika ada yang berbahaya kita harus kembali, ini adalah perintah. Pulanglah dengan selamat.", "Tegas tapi peduli."),
                        ("SEMUA", "bersama", "Siap captain!", "Teriakan serempak Haikal, Reyhan, Felix, dan Bara. Rekam sendiri-sendiri lalu tumpuk, atau rekam bareng."),
                    ]),
                ],
            },
            {
                "kode": "bos",
                "judul": "Babak 5 — Bos pertama di area team 1 & 5",
                "sumber": "BosBab2.gd",
                "intro": "Bara menemukan balok berwarna, bos bangkit, Bara memaksa bertarung sendirian. Di antara fase 1 dan 2 Reyhan datang melindungi.",
                "grup": [
                    ("Pembuka (balok berserakan)", [
                        (B, "pikiran", "Balok berwarna... ini yang dibilang pusat?", "Bergumam, penasaran."),
                        (B, "radio", "Captain, objek telah ditemukan, menunggu perintah.", "Laporan resmi lewat radio."),
                        (H, "radio", "Felix dan Reyhan akan segera menuju lokasi, jangan mengambil tindakan sendirian.", "Tenang, memperingatkan."),
                    ]),
                    ("Bos bangkit dan menyerang", [
                        (B, "radio", "Captain, objek menyerang saya!", "Kaget, napas cepat."),
                        (H, "radio", "Kembali! Kapal kita segera menyusul.", "Tegas, cemas."),
                        (B, "radio", "Tenang saja capt, ini lawan yang mudah bagiku.", "Percaya diri berlebihan."),
                        (H, "radio", "BARA! Segera kembali, ini perintah!", "Membentak, kehabisan sabar."),
                        (B, "pikiran", "Maaf capt. Aku bisa sendiri.", "Lirih, keras kepala."),
                    ]),
                    ("Fase 1 kalah, kapal Reyhan melindungi Bara", [
                        (R, "radio", "BAR! Kamu ga papa?! Untung aku keburu!", "Lega bercampur panik."),
                        (B, "pikiran", "Han... makasih.", "Pelan, tulus."),
                        (R, "radio", "Kapalnya kena lagi, nih. Sana, beresin cepet!", "Menggerutu bercanda."),
                    ]),
                    ("Bara ditolong saat HP habis (muncul kalau terjadi)", [
                        (H, "radio", "BARA! Bertahan, kami hampir sampai!", "Cemas, mendesak."),
                    ]),
                ],
            },
            {
                "kode": "penutup",
                "judul": "Babak 6 — Penutup di luar angkasa",
                "sumber": "PenutupBab2.gd",
                "intro": "Kapal melayang rusak dan berasap. Suasana tenang setelah pertarungan.",
                "grup": [
                    ("Dialog penutup", [
                        (H, "normal", "Bar, kamu ngapain sih! Maksa banget, untung aja kamu ga kenapa-napa.", "Lega tapi masih menegur."),
                        (R, "normal", "Bar-bar, kapale makin parah ini. Kamu ini ngeyelan banget sih. Keras kepala.", "Logat Jawa santai, menggoda."),
                        (B, "normal", "Maaf ya teman-teman, aku ga bermaksud kaya gitu..", "Menyesal, pelan."),
                        (H, "normal", "Yaudah iya gapapa, jangan diulang lagi, jadikan pembelajaran.", "Memaafkan, hangat."),
                        (H, "normal", "Felix mana ya? Kok ga keliatan.", "Bertanya sambil celingukan."),
                        (F, "normal", "Hai semuanya, maaf ya aku habis ada urusan di pusat tadiii.", "Ceria, agak terlambat datang."),
                        (B, "normal", "Ah iya gapapa, udah aman kok ini.", "Lega, tersenyum."),
                    ]),
                ],
            },
        ],
    },
    # =========================================================== CHAPTER 3
    {
        "num": 3,
        "judul": "Tuhan, Apakah Ini Takdirnya?",
        "scene": [
            {
                "kode": "anjungan",
                "judul": "Babak 2 — Anjungan (Roiyan keluar & menitipkan benih)",
                "sumber": "AnjunganBab3.gd",
                "intro": "Kapal pasca-Bab 2, temaram dan rusak. Roiyan (kru ke-5) keluar dari lab bawah membawa benih Kalpataru. Lalu alarm Batara Kala.",
                "grup": [
                    ("Roiyan muncul dari palka", [
                        (H, "normal", "SIAPA ITU?!", "Membentak kaget, waspada."),
                        (RO, "normal", "E-eh... maaf... aku... aku baru keluar...", "Takut, gugup, terbata-bata."),
                        (B, "normal", "KAMU SIAPA?!", "Kaget, setengah berteriak."),
                        (H, "normal", "Oh... Bara, Felix, kenalin. Ini Roiyan.", "Melunak, mengenali."),
                        (F, "normal", "Roiyan?", "Bingung, mengulang nama."),
                        (H, "normal", "Roiyan tuh kru ke-5 kita. Dari awal dia emang jarang kelihatan. Dia diam di lab bawah kapal buat ngurusin benih Loraspirant. Makanya kalian nggak pernah liat dia.", "Menjelaskan, tenang."),
                        (RO, "normal", "I-iya... aku Roiyan... aku peneliti benih... aku adalah peneliti ternama terkait benih dan juga monster luar angkasa, Batara Kala... aku dari awal ada di lab aja. Maaf ya aku baru keluar sekarang... lab aku hancur kena serangan tadi...", "Gugup panjang, pelan, sedih di akhir."),
                        (B, "normal", "Jadi selama ini ada orang di lab bawah... dan aku nggak tau...", "Lirih, tak percaya."),
                        (RO, "normal", "Iya... Kapten Haikal yang nyuruh aku diam di bawah biar benihnya aman. Kapten bilang, 'Kalo kita semua mati di atas, minimal benihnya masih ada di bawah'.", "Pelan, menirukan ucapan kapten di bagian kutipan."),
                    ]),
                    ("Roiyan menitipkan benih", [
                        (RO, "normal", "Bara... ini benih terakhir Kalpataru. Kalo benih ini hancur, Kalpataru nggak bisa tumbuh lagi. aku peneliti benih, tapi aku nggak bisa bertarung. Jadi aku titip benih ini ke kamu ya.", "Hangat, tulus, sedikit getar."),
                        (B, "normal", "Roiyan... kamu kenapa ngomong kayak mau pergi?", "Curiga, khawatir."),
                        (RO, "normal", "Nggak... aku cuma pengen kamu tau aja kalo benih ini lebih penting dari kita semua.", "Menghindar, pelan."),
                    ]),
                    ("Alarm — Batara Kala mengejar", [
                        (F, "normal", "Alarm jarak dekat! Ada yang ngedeketin kapal kita, cepet banget!", "Panik, cepat."),
                        (H, "normal", "Radar belakang... sinyalnya gede banget...", "Tegang, pelan."),
                        (H, "normal", "Semua dengerin! BATARA KALA ngejar kita dari belakang!", "Berteriak memberi komando."),
                        (R, "normal", "Dia bangkit lagi?! Kapal kita masih rusak, capt!", "Kaget, cemas."),
                        (H, "normal", "Kita nggak bisa ngelawan dia sekarang. Kita kabur lewat sabuk asteroid!", "Tegas, memutuskan."),
                        (H, "normal", "Bara, kamu pegang kemudi darurat. Roiyan, balik ke bawah, amankan dirimu!", "Komando cepat."),
                        (B, "normal", "Siap, capt!", "Mantap."),
                    ]),
                ],
            },
            {
                "kode": "pelarian",
                "judul": "Babak 3 — Pengejaran di sabuk asteroid",
                "sumber": "PelarianBab3.gd",
                "intro": "Semua dialog lewat radio saat Bara mengemudikan kapal, dikejar Batara Kala selama 90 detik.",
                "grup": [
                    ("Pembuka pengejaran", [
                        (H, "radio", "Bara, gas terus! Jangan biarin dia nyusul kita!", "Mendesak, keras."),
                        (R, "radio", "Kalo dia nyiapin terjangan, bakal ada GARIS MERAH mendatar. Itu jalurnya — naik atau turun dari situ!", "Cepat, memberi instruksi."),
                        (F, "radio", "Pecahan asteroid dari depan. Tembak pake meriam haluan, atau hindarin!", "Memberi instruksi."),
                        (H, "radio", "Bertahan 90 detik sampai kita masuk tarikan gravitasi sektor berikutnya!", "Tegas, memberi semangat."),
                    ]),
                    ("Lambung kritis, Reyhan menambal (muncul kalau terjadi)", [
                        (R, "radio", "BAR! Lambungnya bolong! Tahan dulu, aku tambal dari dalam!", "Panik, sibuk."),
                        (H, "radio", "Bara, bertahan! Sektor berikutnya udah deket!", "Mendorong semangat."),
                    ]),
                    ("Lolos", [
                        (F, "radio", "Kita masuk tarikan gravitasi sektor berikutnya! Asteroidnya mulai jarang!", "Lega."),
                        (H, "radio", "Bagus, Bar. Tapi Batara Kala masih di belakang kita...", "Lega tapi was-was."),
                    ]),
                ],
            },
            {
                "kode": "bos",
                "judul": "Babak 4 — Tekad Bara & bos Batara Kala",
                "sumber": "BosBab3.gd",
                "intro": "Mesin kapal meledak, Bara memilih berkorban melawan Batara Kala sendirian. Semua dialog lewat radio kecuali suara hati Bara.",
                "grup": [
                    ("Pembuka (mesin meledak)", [
                        (F, "radio", "Mesin samping kita meledak! Kita nggak bisa kabur dari tarikan asteroid ini!", "Panik."),
                        (R, "radio", "Bar... situasinya jelek banget.", "Putus asa, pelan."),
                        (B, "pikiran", "Benihnya aman di kompartemen setelan.", "Pelan, menenangkan diri."),
                        (B, "radio", "Kapten, izinkan aku berkorban untuk menebus kesalahanku. Kalian kaburlah!", "Mantap, pasrah, berani."),
                        (H, "radio", "Jangan, Bara!!", "Berteriak mencegah."),
                        (B, "pikiran", "Maaf, capt.", "Lirih."),
                    ]),
                    ("Bos siapkan laser (HP bos 15%)", [
                        (F, "radio", "Dia ngumpulin energi! Itu... itu laser pemusnah!", "Ngeri, panik."),
                        (H, "radio", "Sasarannya KAPAL! Semua bersiap!", "Komando, tegang."),
                        (B, "radio", "Kapten, MINGGIR! Dia ngincer kapal!", "Berteriak memperingatkan."),
                        (H, "radio", "Mesin kita mati, Bar! Kita nggak bisa gerak!", "Putus asa."),
                    ]),
                    ("Bara ditolong saat HP habis (muncul kalau terjadi)", [
                        (H, "radio", "BARA! Bertahan! Jangan mati di sana!", "Cemas, mendesak."),
                    ]),
                ],
            },
            {
                "kode": "pengorbanan",
                "judul": "Babak 5 — Pengorbanan Reyhan",
                "sumber": "PengorbananBab3.gd",
                "intro": "Klimaks: Reyhan menabrakkan kapal kargonya ke Batara Kala. Momen hening dan emosional.",
                "grup": [
                    ("POV Bara di kokpit", [
                        (B, "pikiran", "Napasku... berat. Tenagaku habis.", "Terengah, lemah."),
                        (B, "pikiran", "Objek sekunder? Itu... itu kapal kargo Reyhan!", "Kaget, sadar."),
                    ]),
                    ("Reyhan melesat", [
                        (R, "radio", "Bara, minggir!", "Berteriak tegas."),
                        (B, "normal", "Reyhan, jangan!", "Berteriak panik."),
                        (H, "radio", "Reyhan, kembali! Ini perintah, jangan mengorbankan diri!", "Putus asa, memerintah."),
                    ]),
                    ("Di dalam kokpit Reyhan (slow-motion)", [
                        (R, "pikiran", "Titip Wijayakusuma, ya.", "Tenang, tersenyum, ikhlas. Pelan dan hangat."),
                    ]),
                    ("Ledakan", [
                        (B, "normal", "REYHAAAN!!", "Jeritan pilu sekuat tenaga."),
                    ]),
                ],
            },
            {
                "kode": "epilog",
                "judul": "Babak 6 — Epilog, jaket Reyhan",
                "sumber": "EpilogBab3.gd",
                "intro": "Anjungan sunyi pasca-ledakan. Bara memeriksa jaket Reyhan yang tersampir di kursi.",
                "grup": [
                    ("Masuk anjungan", [
                        (B, "pikiran", "...sunyi sekali.", "Lirih, kosong."),
                        (H, "radio", "Bara... kamu nggak apa-apa?", "Lembut, khawatir."),
                        (B, "pikiran", "Aku... aku ke anjungan dulu, capt.", "Pelan, letih."),
                    ]),
                    ("Memeriksa jaket", [
                        (B, "normal", "Jaket Reyhan... masih hangat.", "Pecah, menahan tangis."),
                    ]),
                ],
            },
        ],
    },
    # =========================================================== CHAPTER 4
    {
        "num": 4,
        "judul": "End of Wijayakusuma",
        "scene": [
            {
                "kode": "anjungan",
                "judul": "Babak 2 — Pengkhianatan Felix terungkap",
                "sumber": "AnjunganBab4.gd",
                "intro": "Anjungan temaram, radar mengirim transmisi rahasia keluar kapal. Felix membuka kedoknya sebagai mata-mata.",
                "grup": [
                    ("Kecurigaan di anjungan", [
                        (B, "normal", "Benih Loraspirant sudah aku kunci di kapsul cadangan. Tapi sistem navigasi kita terus mengirim sinyal keluar sejak ledakan tadi... Siapa yang menyalakan pemancar jarak jauh?", "Serius, curiga."),
                        (H, "normal", "Pemancar itu tidak rusak, Bara. Ada yang sengaja membukanya secara manual dari dalam anjungan ini.", "Berat, penuh firasat."),
                        (RO, "normal", "Tunggu... frekuensi gelombang ini... Ini bukan kode armada Wijayakusuma! Ini gelombang pemandu milik kawanan Batara Kala!", "Kaget, ngeri."),
                        (F, "normal", "Terlambat. Sinyalnya sudah terkirim penuh.", "Dingin, datar, tenang."),
                    ]),
                    ("Felix membuka kedok", [
                        (B, "normal", "Felix?! Apa maksud kamu?!", "Syok, tak percaya."),
                        (F, "normal", "Kalian pikir serangan di Chapter 1 sampai gugurnya Reyhan barusan cuma kebetulan? Setiap rute pelarian Wijayakusuma, setiap titik lemah lambung kapal... aku yang mengirim semuanya ke Batara Kala.", "Dingin, mengaku tanpa penyesalan."),
                        (H, "normal", "Jadi selama ini... pengkhianat di dalam kapal kita sendiri adalah kamu, Felix?!", "Marah bercampur luka."),
                        (F, "normal", "Aku bukan pengkhianat. Aku memang mata-mata yang ditanam sejak awal. Tugas utamaku cuma dua: memastikan koordinat Planet Kalpataru bocor ke tangan Yang Mulia Amora, dan membawa pulang Benih Loraspirant yang tersisa di kapal ini.", "Tenang, meyakinkan, sedikit meremehkan."),
                    ]),
                    ("Felix kabur ke hanggar", [
                        (H, "normal", "FELIX!! Dia menuju hanggar! Dia mau membajak Gundam!", "Berteriak panik."),
                    ]),
                ],
            },
            {
                "kode": "duel",
                "judul": "Babak 3 — Duel Gundam Haikal vs Felix",
                "sumber": "DuelBab4.gd",
                "intro": "Duel mecha di luar kapal. Dialog antar-Gundam (radio mecha). Amora muncul tanpa bersuara. Haikal gugur.",
                "grup": [
                    ("Pembuka duel", [
                        (H, "gundam", "Bara, Roiyan, kunci anjungan dan amankan Benih Loraspirant! Urusan pengkhianat ini biar aku yang selesaikan di luar!", "Komando tegas, berat."),
                        (F, "gundam", "Percuma mengejarku dengan unit rusak itu, Kapten! Kamu tidak akan sanggup menahan seranganku!", "Sombong, mengejek."),
                    ]),
                    ("Di tengah pertarungan", [
                        (F, "gundam", "Kamu makin lambat, Kapten. Kapsul itu akan jadi milik Yang Mulia Amora!", "Mengejek, percaya diri."),
                        (H, "gundam", "Selama aku masih bernapas, kamu tidak akan menyentuhnya!", "Geram, gigih."),
                    ]),
                    ("Tangan Haikal copot", [
                        (F, "gundam", "Satu tangan sudah hilang. Menyerahlah, Kapten!", "Menekan, dingin."),
                        (H, "gundam", "Satu tangan... masih cukup untuk menghajarmu.", "Menahan sakit, tetap gigih."),
                    ]),
                    ("Kaki Haikal copot", [
                        (H, "gundam", "Tangan dan kakiku boleh hilang... tapi kamu tidak akan lewat!", "Lemah tapi keras kepala, heroik."),
                    ]),
                    ("Amora tiba", [
                        (F, "gundam", "Yang Mulia Amora...!", "Gentar, nyaris takut."),
                    ]),
                    ("Haikal gugur", [
                        (B, "normal", "KAPTEN! HAIKAL!", "Jeritan pilu."),
                        (H, "radio", "Jaga... benihnya... Bara... jangan biarkan... Kalpataru... mati...", "Terputus-putus, sekarat, wasiat terakhir."),
                        (RO, "normal", "Kapten Haikal... gugur... dan Felix... dia berhasil kabur...", "Hancur, tak percaya."),
                    ]),
                ],
            },
            {
                "kode": "kehancuran",
                "judul": "Babak 4 — Kehancuran Planet Kalpataru",
                "sumber": "KehancuranBab4.gd",
                "intro": "Hologram menampilkan Amora menghancurkan Planet Kalpataru. Amora tidak bersuara (dia dewa).",
                "grup": [
                    ("Planet hancur", [
                        (RO, "normal", "Tidak... tidak mungkin... Koordinat yang dibocorkan Felix... Planet Kalpataru... hancur... semuanya musnah dalam sekejap...", "Syok, suara bergetar."),
                        (B, "normal", "Kalau Kalpataru sudah hancur... berarti benih Loraspirant ini satu-satunya harapan yang tersisa di alam semesta untuk menumbuhkan Kalpataru kembali.", "Berat, bertekad."),
                    ]),
                    ("Amora menuju kapal", [
                        (B, "normal", "Roiyan, aktifkan seluruh perisai cadangan kapal. Aku tidak akan membiarkan dia mengambil benih ini.", "Tegas, memerintah."),
                    ]),
                ],
            },
            {
                "kode": "portal",
                "judul": "Babak 6 — Siasat & pengorbanan Roiyan",
                "sumber": "PortalBab4.gd",
                "intro": "Roiyan memancing Amora dengan pot umpan dan mengorbankan diri lewat portal kecil, agar Bara lolos membawa benih asli. (Babak 5 / pertarungan Amora tidak ada dialog.)",
                "grup": [
                    ("Siasat Roiyan", [
                        (RO, "radio", "Bara... dengar aku baik-baik. Benih Loraspirant yang asli tetap ada di dalam kapsul kapal besarmu. Aku sudah menyiapkan satu portal raksasa tepat di depan haluan Wijayakusuma menuju koordinat abstrak. Begitu portalnya terbuka penuh, langsung tancap gas masuk ke sana. Jangan pernah menoleh ke belakang.", "Tenang, mantap, menyembunyikan niat berkorban."),
                        (B, "normal", "Roiyan?! Apa yang kamu lakukan di dalam pesawat evakuasi kecil itu?! Keluar sekarang!", "Panik, mencegah."),
                        (RO, "radio", "Aku ini peneliti benih, Bara. Aku nggak bisa bertarung kayak kamu, Kapten Haikal, atau Reyhan. Tapi setidaknya... aku masih bisa menipu monster itu. Biar aku yang bawa umpannya keluar.", "Tenang, ikhlas, sedikit tersenyum."),
                    ]),
                ],
            },
            {
                "kode": "epilog",
                "judul": "Babak 7 — Epilog, penjaga benih",
                "sumber": "EpilogBab4.gd",
                "intro": "Bara sendirian di ruang observasi, menjaga benih Loraspirant. Monolog penutup (suara hati).",
                "grup": [
                    ("Monolog penutup", [
                        (B, "pikiran", "Reyhan... Kapten Haikal... Roiyan... semuanya sudah pergi. Planet Kalpataru memang sudah hancur, tapi selama benih Loraspirant ini masih hidup di tanganku... Kalpataru belum benar-benar mati. Aku akan menjaganya di sini, sampai tiba waktunya dunia kita bangkit kembali.", "Monolog panjang, lirih, melankolis tapi penuh harap. Rekam pelan dan dalam."),
                    ]),
                ],
            },
        ],
    },
]

# ------------------------------------------------------------------ bangun


def slug(nama: str) -> str:
    return nama.lower().replace(" ", "_")


def bangun(chap: dict):
    num = chap["num"]
    folder = "asset/Dubbing/Bab%d/" % num
    total = 0
    per_karakter: dict[str, int] = {}
    bagian = []
    for sc in chap["scene"]:
        n = 0
        baris_html = []
        for judul_grup, baris in sc["grup"]:
            baris_html.append(
                f'<tr class="grup"><td colspan="5">{html.escape(judul_grup)}</td></tr>')
            for who, jenis, teks, cat in baris:
                n += 1
                total += 1
                per_karakter[who] = per_karakter.get(who, 0) + 1
                nama_file = f"bab{num}_{sc['kode']}_{n:02d}_{slug(who)}.ogg"
                baris_html.append(
                    "<tr>"
                    '<td class="cek">&#9744;</td>'
                    f'<td class="file">{nama_file}</td>'
                    f'<td class="who">{html.escape(who)}<br><span class="jenis">{html.escape(JENIS[jenis])}</span></td>'
                    f'<td class="teks">{html.escape(teks)}</td>'
                    f'<td class="cat">{html.escape(cat)}</td>'
                    "</tr>")
        bagian.append(f"""
<section>
  <h2>{html.escape(sc['judul'])}</h2>
  <p class="meta">Sumber di game: <code>{html.escape(sc['sumber'])}</code> &middot; {n} file</p>
  <p class="intro">{html.escape(sc['intro'])}</p>
  <table>
    <thead><tr><th>Rekam</th><th>Nama file</th><th>Karakter</th><th>Teks yang diucapkan</th><th>Catatan arahan</th></tr></thead>
    <tbody>{''.join(baris_html)}</tbody>
  </table>
</section>""")

    ringkas = "".join(
        f"<tr><td>{html.escape(k)}</td><td>{v}</td></tr>"
        for k, v in sorted(per_karakter.items(), key=lambda x: -x[1]))
    ringkas_scene = "".join(
        f"<tr><td><code>bab{num}_{sc['kode']}_*</code></td><td>{html.escape(sc['judul'])}</td></tr>"
        for sc in chap["scene"])

    catatan_html = ""
    if chap.get("catatan"):
        catatan_html = f'<div class="peringatan">{html.escape(chap["catatan"])}</div>'

    doc = f"""<!doctype html>
<html lang="id"><head><meta charset="utf-8">
<title>Daftar Dubbing Chapter {num}</title>
<style>
  @page {{ size: A4 landscape; margin: 14mm 12mm; }}
  body {{ font-family: "Segoe UI", Arial, sans-serif; font-size: 10.5pt; color: #1b1b1f; }}
  h1 {{ font-size: 22pt; margin: 0 0 2mm; }}
  h2 {{ font-size: 14pt; margin: 0 0 1mm; color: #23406e; }}
  section {{ page-break-before: always; }}
  .sub {{ color: #555; margin-bottom: 6mm; }}
  .peringatan {{ background: #fff4d6; border-left: 4px solid #e0a100; padding: 3mm 4mm; margin: -2mm 0 5mm; font-size: 10pt; }}
  .meta {{ color: #666; margin: 0 0 1mm; font-size: 9.5pt; }}
  .intro {{ margin: 0 0 3mm; }}
  code {{ background: #eef0f4; padding: 0 3px; border-radius: 3px; font-size: 9.5pt; }}
  table {{ border-collapse: collapse; width: 100%; }}
  th {{ background: #23406e; color: #fff; text-align: left; padding: 4px 6px; font-size: 9.5pt; }}
  td {{ border-bottom: 1px solid #d5d8de; padding: 5px 6px; vertical-align: top; }}
  tr {{ page-break-inside: avoid; }}
  tr.grup td {{ background: #e8edf6; font-weight: 600; color: #23406e; border-bottom: 1px solid #b8c3da; }}
  td.cek {{ width: 9mm; text-align: center; font-size: 13pt; }}
  td.file {{ width: 62mm; font-family: Consolas, "Courier New", monospace; font-size: 9pt; word-break: break-all; }}
  td.who {{ width: 32mm; font-weight: 600; }}
  td.who .jenis {{ font-weight: 400; font-size: 8.5pt; color: #666; }}
  td.teks {{ font-size: 11.5pt; }}
  td.cat {{ width: 50mm; color: #555; font-size: 9.5pt; }}
  .kotak {{ display: flex; gap: 12mm; }}
  .kotak > div {{ flex: 1; }}
  .kotak table td {{ padding: 3px 6px; }}
  ul {{ margin: 1mm 0 3mm 5mm; padding: 0; }}
  li {{ margin-bottom: 1mm; }}
</style></head><body>

<h1>Daftar Dubbing &mdash; Chapter {num}</h1>
<div class="sub">&ldquo;{html.escape(chap['judul'])}&rdquo; &middot; kimmy-estes-otw-itb &middot; {total} file suara</div>
{catatan_html}

<h2>Cara pakai</h2>
<ul>
  <li>Satu baris = satu file suara. Rekam <b>teks persis seperti tertulis</b>, lalu simpan dengan <b>nama file di kolom &ldquo;Nama file&rdquo;</b>.</li>
  <li>Taruh semua file di folder <code>{folder}</code>. Jangan ubah nama file, supaya nanti bisa disambungkan ke dialog di game.</li>
  <li>Format yang disarankan: <b>.ogg</b> (sama seperti musik di game). Boleh .wav, tinggal ganti ekstensinya.</li>
  <li><b>Suara hati</b> = dialog yang di game tampil miring (batin). Rekam lebih pelan, seperti bergumam.</li>
  <li><b>Lewat radio</b>, <b>transmisi pusat</b>, dan <b>antar-Gundam</b>: rekam suara biasa tanpa efek. Efek radio dipasang belakangan.</li>
  <li>Centang kotak di kolom &ldquo;Rekam&rdquo; setelah satu baris selesai direkam.</li>
  <li>Baris yang ditandai <i>muncul kalau terjadi</i> (pertolongan saat HP habis dll.) tetap perlu direkam, karena pemain bisa memicunya.</li>
</ul>

<div class="kotak">
  <div>
    <h2>Daftar scene</h2>
    <table><thead><tr><th>Awalan file</th><th>Scene</th></tr></thead><tbody>{ringkas_scene}</tbody></table>
  </div>
  <div>
    <h2>Jumlah baris per karakter</h2>
    <table><thead><tr><th>Karakter</th><th>Jumlah file</th></tr></thead><tbody>{ringkas}</tbody></table>
  </div>
</div>
{''.join(bagian)}
</body></html>"""
    return total, doc


def main() -> int:
    OUT_DIR.mkdir(exist_ok=True)
    pilih = set(int(a) for a in sys.argv[1:] if a.isdigit())
    if not CHROME.exists():
        print("Chrome tidak ditemukan:", CHROME)
        return 1
    for chap in CHAPTERS:
        if pilih and chap["num"] not in pilih:
            continue
        total, doc = bangun(chap)
        out_html = OUT_DIR / f"DUBBING_CHAPTER{chap['num']}.html"
        out_pdf = OUT_DIR / f"DUBBING_CHAPTER{chap['num']}.pdf"
        out_html.write_text(doc, encoding="utf-8")
        subprocess.run([
            str(CHROME), "--headless=new", "--disable-gpu", "--no-pdf-header-footer",
            f"--print-to-pdf={out_pdf}", out_html.as_uri(),
        ], check=True, timeout=120)
        out_html.unlink(missing_ok=True)
        print(f"OK: {out_pdf} ({total} file suara)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
