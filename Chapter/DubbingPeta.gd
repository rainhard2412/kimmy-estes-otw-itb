extends RefCounted
## DIBUAT OTOMATIS oleh _tools/pasang_dubbing.py (jangan sunting tangan).
## Peta  "pembicara|teks ternormalisasi" -> [path rekaman .ogg, koreksi volume dB].
## Dipakai Dubbing.gd. 152 baris dialog punya rekaman.

const PETA := {
	"bara|ah iya gapapa udah aman kok ini": ["res://asset/Dubbing/bab2_penutup_07_bara.ogg", 2.7],  # Ah iya, gapapa, udah aman kok ini.
	"bara|aku aku ke anjungan dulu capt": ["res://asset/Dubbing/voice_261206_200824.ogg", 4.0],  # Aku... aku ke anjungan dulu, capt.
	"bara|aku bara teknisi tim wijayakusuma tim ke4 dari korps bathara wisnu": ["res://asset/Dubbing/bab1_kamar_05_bara.ogg", 3.6],  # Aku Bara, teknisi tim Wijayakusuma. Tim ke-4 dari 
	"bara|aku bisa sendiri kok": ["res://asset/Dubbing/bab2_kewalahan_14_bara.ogg", -2.4],  # Aku... bisa sendiri, kok.
	"bara|aku cuma pengen bantu": ["res://asset/Dubbing/bab2_kewalahan_17_bara.ogg", 6.6],  # ...aku cuma pengen bantu.
	"bara|aku tak akan kalah dari kalian": ["res://asset/Dubbing/bab1_mimpi_01_bara.ogg", 1.1],  # Aku tak akan kalah dari kalian..
	"bara|balok berwarna ini yang dibilang pusat": ["res://asset/Dubbing/bab2_bos_01_bara.ogg", 1.6],  # Balok berwarna... ini yang dibilang pusat?
	"bara|benih loraspirant sudah aku kunci di kapsul cadangan tapi sistem navigasi kita terus mengirim sinyal keluar sejak ledakan tadi siapa yang menyalakan pemancar jarak jauh": ["res://asset/Dubbing/voice_261206_201011.ogg", -0.6],  # Benih Loraspirant sudah aku kunci di kapsul cadang
	"bara|benihnya aman di kompartemen setelan": ["res://asset/Dubbing/voice_261206_200608.ogg", -3.2],  # Benihnya aman di kompartemen setelan.
	"bara|captain objek menyerang saya": ["res://asset/Dubbing/bab2_bos_04_bara.ogg", -2.8],  # Captain, objek menyerang saya!
	"bara|captain objek telah ditemukan menunggu perintah": ["res://asset/Dubbing/bab2_bos_02_bara.ogg", -1.7],  # Captain, objek telah ditemukan, menunggu perintah.
	"bara|dua musuh baru yang hijau itu menyembuhkan kawannya": ["res://asset/Dubbing/bab2_kewalahan_01_bara.ogg", -2.7],  # Dua musuh baru... yang hijau itu menyembuhkan kawa
	"bara|felix apa maksud kamu": ["res://asset/Dubbing/voice_261206_201037.ogg", -5.8],  # Felix?! Apa maksud kamu?!
	"bara|fokus bara mulai dari dasar": ["res://asset/Dubbing/voice_261206_200421.ogg", 1.2],  # Fokus, Bara. Mulai dari dasar.
	"bara|haa haa masih ada lagi": ["res://asset/Dubbing/bab2_kewalahan_11_bara.ogg", -1.9],  # Haa... haa... masih... ada lagi?
	"bara|han makasih ya": ["res://asset/Dubbing/bab2_bos_10_bara.ogg", 1.1],  # Han... makasih, ya.
	"bara|hhh mimpi tadi terasa nyata sekali": ["res://asset/Dubbing/bab1_kamar_04_bara.ogg", -1.2],  # Hhh... mimpi tadi terasa nyata sekali.
	"bara|iya iya aku bersihin sekarang": ["res://asset/Dubbing/bab1_kamar_03_bara.ogg", -2.6],  # Iya, iya... aku bersihin sekarang.
	"bara|iya iya aku periksa dan perbaiki sekarang": ["res://asset/Dubbing/bab1_bengkel_05_bara.ogg", -4.9],  # Iya, iya. Aku periksa dan perbaiki sekarang.
	"bara|jadi selama ini ada orang di lab bawah dan aku nggak tau": ["res://asset/Dubbing/voice_261206_200529.ogg", -1.0],  # Jadi selama ini ada orang di lab bawah... dan aku 
	"bara|jaket reyhan masih hangat": ["res://asset/Dubbing/voice_261206_200850.ogg", 8.6],  # Jaket Reyhan... masih hangat.
	"bara|kalau kalpataru sudah hancur berarti benih loraspirant ini satusatunya harapan yang tersisa di alam semesta untuk menumbuhkan kalpataru kembali": ["res://asset/Dubbing/voice_261206_201300.ogg", 2.7],  # Kalau Kalpataru sudah hancur... berarti benih Lora
	"bara|kamu siapa": ["res://asset/Dubbing/voice_261206_200518.ogg", -7.3],  # KAMU SIAPA?!
	"bara|kapten izinkan aku berkorban untuk menebus kesalahanku kalian kaburlah": ["res://asset/Dubbing/voice_261206_200614.ogg", -4.2],  # Kapten, izinkan aku berkorban untuk menebus kesala
	"bara|kapten minggir dia ngincer kapal": ["res://asset/Dubbing/voice_261206_200644.ogg", -8.1],  # Kapten, MINGGIR! Dia ngincer kapal!
	"bara|karena itu tugas kami menjaga benihnya supaya kalau kalpataru runtuh kehidupan bisa tumbuh lagi": ["res://asset/Dubbing/bab1_kamar_08_bara.ogg", 2.8],  # Karena itu tugas kami menjaga benihnya. Supaya kal
	"bara|kok nggak habishabis": ["res://asset/Dubbing/bab2_kewalahan_08_bara.ogg", -0.7],  # Kok... nggak habis-habis?
	"bara|korps kami dibentuk untuk menyelamatkan kalpataru pohon kehidupan abadi yang terus memberi kehidupan baru": ["res://asset/Dubbing/bab1_kamar_06_bara.ogg", 1.0],  # Korps kami dibentuk untuk menyelamatkan Kalpataru,
	"bara|maaf capt": ["res://asset/Dubbing/voice_261206_200632.ogg", 3.6],  # Maaf, capt.
	"bara|maaf capt aku bisa sendiri": ["res://asset/Dubbing/bab2_bos_08_bara.ogg", -2.3],  # Maaf, Capt. Aku bisa sendiri.
	"bara|maaf ya temanteman aku nggak bermaksud begitu": ["res://asset/Dubbing/bab2_penutup_03_bara.ogg", 1.0],  # Maaf ya, teman-teman. Aku nggak bermaksud begitu.
	"bara|mimpi apa aku barusan masa kalpataru bakal jadi separah itu": ["res://asset/Dubbing/bab1_ventilasi_01_bara.ogg", -4.7],  # Mimpi apa aku barusan... Masa Kalpataru bakal jadi
	"bara|napasku berat tenagaku habis": ["res://asset/Dubbing/voice_261206_200702.ogg", 6.3],  # Napasku... berat. Tenagaku habis.
	"bara|nggak mungkin lah pasti cuma mimpi": ["res://asset/Dubbing/bab1_ventilasi_02_bara.ogg", -2.3],  # Nggak mungkin, lah. Pasti cuma mimpi.
	"bara|nggak perlu capt aku masih bisa": ["res://asset/Dubbing/bab2_kewalahan_04_bara.ogg", -2.0],  # Nggak perlu, Capt! Aku masih bisa!
	"bara|objek sekunder itu itu kapal kargo reyhan": ["res://asset/Dubbing/voice_261206_200710.ogg", -3.5],  # Objek sekunder? Itu... itu kapal kargo Reyhan!
	"bara|oke aku coba": ["res://asset/Dubbing/bab2_bengkel_07_bara.ogg", 0.2],  # Oke, aku coba!
	"bara|okeee siap capt": ["res://asset/Dubbing/bab1_lorong_04_bara.ogg", -6.9],  # Okeee, siap capt!
	"bara|reyhan jangan": ["res://asset/Dubbing/voice_261206_200739.ogg", -9.0],  # Reyhan, jangan!
	"bara|reyhan kapten haikal roiyan semuanya sudah pergi planet kalpataru memang sudah hancur tapi selama benih loraspirant ini masih hidup di tanganku kalpataru belum benarbenar mati aku akan menjaganya di sini sampai tiba waktunya dunia kita bangkit kembali": ["res://asset/Dubbing/voice_261206_201433.ogg", 1.1],  # Reyhan... Kapten Haikal... Roiyan... semuanya suda
	"bara|roiyan aktifkan seluruh perisai cadangan kapal aku tidak akan membiarkan dia mengambil benih ini": ["res://asset/Dubbing/voice_261206_201353.ogg", -3.7],  # Roiyan, aktifkan seluruh perisai cadangan kapal. A
	"bara|roiyan apa yang kamu lakukan di dalam pesawat evakuasi kecil itu keluar sekarang": ["res://asset/Dubbing/voice_261206_201409.ogg", -7.1],  # Roiyan?! Apa yang kamu lakukan di dalam pesawat ev
	"bara|roiyan kamu kenapa ngomong kayak mau pergi": ["res://asset/Dubbing/voice_261206_200540.ogg", 0.9],  # Roiyan... kamu kenapa ngomong kayak mau pergi?
	"bara|sama seperti di mimpi tadi": ["res://asset/Dubbing/voice_261206_200415.ogg", 2.5],  # Sama seperti di mimpi tadi...
	"bara|sedikit lagi aku bisa han": ["res://asset/Dubbing/bab2_kewalahan_06_bara.ogg", -6.4],  # Sedikit lagi! Aku bisa, Han!
	"bara|siap capt": ["res://asset/Dubbing/bab2_lorong_05_bara.ogg", 0.1],  # Siap, capt!
	"bara|siap dimengerti kapten": ["res://asset/Dubbing/voice_261206_200407.ogg", -7.2],  # Siap, dimengerti, Kapten!
	"bara|sudah lix maaf ya soal tadi": ["res://asset/Dubbing/bab2_bengkel_02_bara.ogg", 3.3],  # Sudah, Lix. Maaf ya soal tadi...
	"bara|sunyi sekali": ["res://asset/Dubbing/voice_261206_200814.ogg", 9.0],  # ...sunyi sekali.
	"bara|tangan ku udah mulai berat": ["res://asset/Dubbing/bab2_kewalahan_07_bara.ogg", 0.3],  # Tangan ku... udah mulai berat.
	"bara|tapi capt aku hanya menguasai dasarnya aku belum mahir": ["res://asset/Dubbing/voice_261206_200349.ogg", -3.1],  # Tapi, Capt... aku hanya menguasai dasarnya. Aku be
	"bara|tapi sekarang planet itu mendekati kehancuran": ["res://asset/Dubbing/bab1_kamar_07_bara.ogg", 2.7],  # Tapi sekarang planet itu mendekati kehancuran...
	"bara|tenang saja capt ini lawan yang mudah bagiku": ["res://asset/Dubbing/bab2_bos_06_bara.ogg", 0.8],  # Tenang saja, Capt. Ini lawan yang mudah bagiku.
	"felix|aku bukan pengkhianat aku memang matamata yang ditanam sejak awal tugas utamaku cuma dua memastikan koordinat planet kalpataru bocor ke tangan yang mulia amora dan membawa pulang benih loraspirant yang tersisa di kapal ini": ["res://asset/Dubbing/voice_261206_201827.ogg", -5.9],  # Aku bukan pengkhianat. Aku memang mata-mata yang d
	"felix|alarm jarak dekat ada yang ngedeketin kapal kita cepet banget": ["res://asset/Dubbing/voice_261206_202016.ogg", -7.7],  # Alarm jarak dekat! Ada yang ngedeketin kapal kita,
	"felix|bar kamu ngapain sih maksa banget berujung malah bikin kita repot": ["res://asset/Dubbing/bab2_lorong_01_felix.ogg", -7.5],  # Bar! Kamu ngapain sih, maksa banget, berujung mala
	"felix|bar tolong ya sistem listrik di tangan wahana lagi bermasalah": ["res://asset/Dubbing/bab1_bengkel_01_felix.ogg", -6.8],  # Bar, tolong ya. Sistem listrik di tangan WAHANA la
	"felix|di meja kerja ada cetak birunya pasang bagiannya sesuai nomor terus kunci satusatu salah urut bisa nyetrum ya": ["res://asset/Dubbing/bab2_bengkel_05_felix.ogg", -5.8],  # Di meja kerja ada cetak birunya. Pasang bagiannya 
	"felix|dia ngumpulin energi itu itu laser pemusnah": ["res://asset/Dubbing/voice_261206_202326.ogg", -7.2],  # Dia ngumpulin energi! Itu... itu laser pemusnah!
	"felix|hai semuanya maaf ya aku habis ada urusan di pusat tadi": ["res://asset/Dubbing/bab2_penutup_06_felix.ogg", -6.0],  # Hai semuanya, maaf ya. Aku habis ada urusan di pus
	"felix|jangan lupa pasang dari tas ya sebelum turun lagi": ["res://asset/Dubbing/bab2_bengkel_14_felix.ogg", -6.0],  # Jangan lupa pasang dari TAS ya, sebelum turun lagi
	"felix|kalau sudah jadi pasang senjatanya lewat tas tombol i tombol kiri atau kanan tergantung senjatanya": ["res://asset/Dubbing/bab2_bengkel_06_felix.ogg", -5.9],  # Kalau sudah jadi, pasang senjatanya lewat TAS (tom
	"felix|kalian pikir serangan dari awal sampai gugurnya reyhan barusan cuma kebetulan setiap rute pelarian wijayakusuma setiap titik lemah lambung kapal aku yang mengirim semuanya ke batara kala": ["res://asset/Dubbing/voice_261206_201757.ogg", -7.0],  # Kalian pikir serangan dari awal sampai gugurnya Re
	"felix|kamu makin lambat kapten kapsul itu akan jadi milik yang mulia amora": ["res://asset/Dubbing/voice_261206_201906.ogg", -6.7],  # Kamu makin lambat, Kapten. Kapsul itu akan jadi mi
	"felix|kamu teknisinya bar kalau darurat ya kamu sendiri yang harus mengendalikannya": ["res://asset/Dubbing/bab1_bengkel_04_felix.ogg", -6.2],  # Kamu teknisinya, Bar. Kalau darurat, ya kamu sendi
	"felix|kita masuk tarikan gravitasi sektor berikutnya asteroidnya mulai jarang": ["res://asset/Dubbing/voice_261206_202036.ogg", -7.8],  # Kita masuk tarikan gravitasi sektor berikutnya! As
	"felix|mantap bar rapi juga rakitanmu": ["res://asset/Dubbing/bab2_bengkel_13_felix.ogg", -7.2],  # Mantap, Bar! Rapi juga rakitanmu.
	"felix|mesin samping kita meledak kita nggak bisa kabur dari tarikan asteroid ini": ["res://asset/Dubbing/voice_261206_202050.ogg", -7.6],  # Mesin samping kita meledak! Kita nggak bisa kabur 
	"felix|nah sudah datang lambungnya sudah beres": ["res://asset/Dubbing/bab2_bengkel_01_felix.ogg", -6.5],  # Nah, sudah datang. Lambungnya sudah beres?
	"felix|oke tenkyu bar aku ada urusan sebentar kabari kalau sudah beres": ["res://asset/Dubbing/bab1_bengkel_06_felix.ogg", -6.4],  # Oke, tenkyu Bar! Aku ada urusan sebentar, kabari k
	"felix|pecahan asteroid dari depan tembak pake meriam haluan atau hindarin": ["res://asset/Dubbing/voice_261206_202027.ogg", -6.6],  # Pecahan asteroid dari depan. Tembak pake meriam ha
	"felix|percuma mengejarku dengan unit rusak itu kapten kamu tidak akan sanggup menahan seranganku": ["res://asset/Dubbing/voice_261206_201853.ogg", -6.9],  # Percuma mengejarku dengan unit rusak itu, Kapten! 
	"felix|roiyan": ["res://asset/Dubbing/voice_261206_201958.ogg", -8.0],  # Roiyan?
	"felix|satu tangan sudah hilang menyerahlah kapten": ["res://asset/Dubbing/voice_261206_201918.ogg", -7.4],  # Satu tangan sudah hilang. Menyerahlah, Kapten!
	"felix|sekalian cek sirkuit kabel kakinya juga ada yang konslet": ["res://asset/Dubbing/bab1_bengkel_02_felix.ogg", -6.8],  # Sekalian cek sirkuit kabel kakinya juga. Ada yang 
	"felix|sisanya aku yang urus bar jangan gerak dulu": ["res://asset/Dubbing/bab2_kewalahan_13_felix.ogg", -6.3],  # Sisanya aku yang urus. Bar, jangan gerak dulu.
	"felix|sudahlah yang penting kamu belajar tadi kamu kewalahan karena wahana cuma bertangan kosong": ["res://asset/Dubbing/bab2_bengkel_03_felix.ogg", -5.3],  # Sudahlah, yang penting kamu belajar. Tadi kamu kew
	"felix|terlambat sinyalnya sudah terkirim penuh": ["res://asset/Dubbing/voice_261206_201737.ogg", -6.0],  # Terlambat. Sinyalnya sudah terkirim penuh.
	"felix|wahana bisa pakai senjata senjata dirakit dari bagianbagian dan tiap senjata memberi kemampuan baru": ["res://asset/Dubbing/bab2_bengkel_04_felix.ogg", -7.3],  # WAHANA bisa pakai SENJATA. Senjata dirakit dari ba
	"felix|wahana itu wararmor heavy autonomous neural apparatus robot raksasa andalan kita": ["res://asset/Dubbing/bab1_bengkel_03_felix.ogg", -6.9],  # WAHANA itu War-Armor & Heavy Autonomous Neural App
	"felix|yang mulia amora": ["res://asset/Dubbing/voice_261206_201928.ogg", -9.0],  # Yang Mulia Amora...!
	"haikal|aku percaya padamu bara aku dan reyhan akan membantu dari kapal perang cukup lawan yang sulit dijangkau saja": ["res://asset/Dubbing/bab1_bengkel_11_haikal.ogg", -4.8],  # Aku percaya padamu, Bara. Aku dan Reyhan akan memb
	"haikal|bagus bar tapi batara kala masih di belakang kita": ["res://asset/Dubbing/bab3_pelarian_08_haikal.ogg", -5.9],  # Bagus, Bar. Tapi Batara Kala masih di belakang kit
	"haikal|bar kamu ngapain sih maksa banget untung aja kamu ga kenapanapa": ["res://asset/Dubbing/bab2_penutup_01_haikal.ogg", -4.2],  # Bar, kamu ngapain sih! Maksa banget, untung aja ka
	"haikal|bara bertahan jangan mati di sana": ["res://asset/Dubbing/bab3_bos_11_haikal.ogg", -8.1],  # BARA! Bertahan! Jangan mati di sana!
	"haikal|bara bertahan kami hampir sampai": ["res://asset/Dubbing/bab2_bos_12_haikal.ogg", -8.1],  # BARA! Bertahan, kami hampir sampai!
	"haikal|bara bertahan sektor berikutnya udah deket": ["res://asset/Dubbing/bab3_pelarian_06_haikal.ogg", -8.0],  # Bara, bertahan! Sektor berikutnya udah deket!
	"haikal|bara felix sedang membersihkan batara kala di tempat lain yang lebih ramai kamu bersihkan yang di sekitar kapal ini darurat": ["res://asset/Dubbing/bab1_bengkel_09_haikal.ogg", -5.5],  # Bara, Felix sedang membersihkan Batara Kala di tem
	"haikal|bara gas terus jangan biarin dia nyusul kita": ["res://asset/Dubbing/bab3_pelarian_01_haikal.ogg", -7.9],  # Bara, gas terus! Jangan biarin dia nyusul kita!
	"haikal|bara jumlahnya nambah terus mundur biar kami bantu": ["res://asset/Dubbing/bab2_kewalahan_03_haikal.ogg", -6.9],  # Bara, jumlahnya nambah terus. Mundur, biar kami ba
	"haikal|bara kamu dipanggil felix untuk ke bengkel sekarang": ["res://asset/Dubbing/bab1_lorong_01_haikal.ogg", -5.1],  # Bara, kamu dipanggil Felix untuk ke bengkel sekara
	"haikal|bara kamu nggak apaapa": ["res://asset/Dubbing/bab3_epilog_02_haikal.ogg", -7.0],  # Bara... kamu nggak apa-apa?
	"haikal|bara kamu pegang kemudi darurat roiyan balik ke bawah amankan dirimu": ["res://asset/Dubbing/bab3_anjungan_18_haikal.ogg", -6.8],  # Bara, kamu pegang kemudi darurat. Roiyan, balik ke
	"haikal|bara mundur bantuan segera datang": ["res://asset/Dubbing/bab1_perang_04_haikal.ogg", -7.4],  # Bara, mundur! Bantuan segera datang!
	"haikal|bara mundur sekarang kami tembak dari kapal": ["res://asset/Dubbing/bab2_kewalahan_09_haikal.ogg", -5.1],  # BARA! Mundur sekarang, kami tembak dari kapal!
	"haikal|bara roiyan kunci anjungan dan amankan benih loraspirant urusan pengkhianat ini biar aku yang selesaikan di luar": ["res://asset/Dubbing/bab4_duel_01_haikal.ogg", -6.8],  # Bara, Roiyan, kunci anjungan dan amankan Benih Lor
	"haikal|bara sana kamu benerin bagian kapal yang rusak habis itu pergi ke bengkel felix mau memberitahumu cara merakit senjata dan kemampuan wahana": ["res://asset/Dubbing/bab2_lorong_04_haikal.ogg", -0.8],  # Bara, sana kamu benerin bagian kapal yang rusak, h
	"haikal|bara segera kembali ini perintah": ["res://asset/Dubbing/bab2_bos_07_haikal.ogg", -7.4],  # BARA! Segera kembali, ini perintah!
	"haikal|bertahan 90 detik sampai kita masuk tarikan gravitasi sektor berikutnya": ["res://asset/Dubbing/bab3_pelarian_04_haikal.ogg", -6.8],  # Bertahan 90 detik sampai kita masuk tarikan gravit
	"haikal|cukup bara felix reyhan turun sekarang": ["res://asset/Dubbing/bab2_kewalahan_12_haikal.ogg", -6.3],  # CUKUP, BARA! Felix, Reyhan — turun sekarang.
	"haikal|felix dan reyhan akan segera menuju lokasi jangan mengambil tindakan sendirian": ["res://asset/Dubbing/bab2_bos_03_haikal.ogg", -5.2],  # Felix dan Reyhan akan segera menuju lokasi, jangan
	"haikal|felix dia menuju hanggar dia mau membajak gundam": ["res://asset/Dubbing/bab4_anjungan_09_haikal.ogg", -8.6],  # FELIX!! Dia menuju hanggar! Dia mau membajak Gunda
	"haikal|felix mana ya kok tidak kelihatan": ["res://asset/Dubbing/bab2_penutup_05_haikal.ogg", -6.6],  # Felix mana, ya? Kok tidak kelihatan.
	"haikal|ingat bara kita tim yang menjaga masa depan kalpataru kita tidak boleh tumbang": ["res://asset/Dubbing/bab1_lorong_03_haikal.ogg", -6.3],  # Ingat, Bara. Kita tim yang menjaga masa depan Kalp
	"haikal|jadi selama ini pengkhianat di dalam kapal kita sendiri adalah kamu felix": ["res://asset/Dubbing/bab4_anjungan_07_haikal.ogg", -7.4],  # Jadi selama ini... pengkhianat di dalam kapal kita
	"haikal|jaga benihnya bara jangan biarkan kalpataru mati": ["res://asset/Dubbing/bab4_duel_10_haikal.ogg", -2.7],  # Jaga... benihnya... Bara... jangan biarkan... Kalp
	"haikal|jangan bara": ["res://asset/Dubbing/bab3_bos_05_haikal.ogg", -9.0],  # Jangan, Bara!!
	"haikal|kalau ada yang berbahaya kita harus kembali ini perintah pulanglah dengan selamat": ["res://asset/Dubbing/bab2_bengkel_20_haikal.ogg", -6.2],  # Kalau ada yang berbahaya, kita harus kembali. Ini 
	"haikal|kembali kapal kita segera menyusul": ["res://asset/Dubbing/bab2_bos_05_haikal.ogg", -7.3],  # Kembali! Kapal kita segera menyusul.
	"haikal|kerja bagus bara hanya saja garuda yaksa belum juga menjawab panggilan kita": ["res://asset/Dubbing/bab1_penutup_03_haikal.ogg", -4.3],  # Kerja bagus, Bara. Hanya saja... Garuda Yaksa belu
	"haikal|kita nggak bisa ngelawan dia sekarang kita kabur lewat sabuk asteroid": ["res://asset/Dubbing/bab3_anjungan_17_haikal.ogg", -6.7],  # Kita nggak bisa ngelawan dia sekarang. Kita kabur 
	"haikal|mesin kita mati bar kita nggak bisa gerak": ["res://asset/Dubbing/bab3_bos_10_haikal.ogg", -7.1],  # Mesin kita mati, Bar! Kita nggak bisa gerak!
	"haikal|oh bara felix kenalin ini roiyan": ["res://asset/Dubbing/bab3_anjungan_04_haikal.ogg", -7.2],  # Oh... Bara, Felix, kenalin. Ini Roiyan.
	"haikal|oh ya tim garuda yaksa masih mengintai di luar sana sampai mereka kembali kita yang menjaga rumah": ["res://asset/Dubbing/bab1_lorong_02_haikal.ogg", -3.1],  # Oh ya, tim Garuda Yaksa masih mengintai di luar sa
	"haikal|pemancar itu tidak rusak bara ada yang sengaja membukanya secara manual dari dalam anjungan ini": ["res://asset/Dubbing/bab4_anjungan_02_haikal.ogg", -3.6],  # Pemancar itu tidak rusak, Bara. Ada yang sengaja m
	"haikal|radar belakang sinyalnya gede banget": ["res://asset/Dubbing/bab3_anjungan_14_haikal.ogg", -7.3],  # Radar belakang... sinyalnya gede banget...
	"haikal|reyhan kembali ini perintah jangan mengorbankan diri": ["res://asset/Dubbing/bab3_pengorbanan_05_haikal.ogg", -7.3],  # Reyhan, kembali! Ini perintah, jangan mengorbankan
	"haikal|roiyan tuh kru ke5 kita dari awal dia emang jarang kelihatan dia diam di lab bawah kapal buat ngurusin benih loraspirant makanya kalian nggak pernah liat dia": ["res://asset/Dubbing/bab3_anjungan_06_haikal.ogg", -5.6],  # Roiyan tuh kru ke-5 kita. Dari awal dia emang jara
	"haikal|sasarannya kapal semua bersiap": ["res://asset/Dubbing/bab3_bos_08_haikal.ogg", -7.4],  # Sasarannya KAPAL! Semua bersiap!
	"haikal|satu tangan masih cukup untuk menghajarmu": ["res://asset/Dubbing/bab4_duel_06_haikal.ogg", -7.2],  # Satu tangan... masih cukup untuk menghajarmu.
	"haikal|sekarang ke bengkel ya felix sudah menunggu": ["res://asset/Dubbing/bab2_lorong_07_haikal.ogg", -3.9],  # Sekarang ke bengkel, ya. Felix sudah menunggu.
	"haikal|selama aku masih bernapas kamu tidak akan menyentuhnya": ["res://asset/Dubbing/bab4_duel_04_haikal.ogg", -6.6],  # Selama aku masih bernapas, kamu tidak akan menyent
	"haikal|semua dengerin batara kala ngejar kita dari belakang": ["res://asset/Dubbing/bab3_anjungan_15_haikal.ogg", -6.8],  # Semua dengerin! BATARA KALA ngejar kita dari belak
	"haikal|semua kembali ke kapal sekarang": ["res://asset/Dubbing/bab2_kewalahan_16_haikal.ogg", -7.3],  # Semua kembali ke kapal. SEKARANG.
	"haikal|semuanya kita disuruh menyelidiki area di mana tim 1 dan 5 telah dihancurkan": ["res://asset/Dubbing/bab2_bengkel_19_haikal.ogg", -4.9],  # Semuanya! Kita disuruh menyelidiki area di mana ti
	"haikal|siapa itu": ["res://asset/Dubbing/bab3_anjungan_01_haikal.ogg", -9.0],  # SIAPA ITU?!
	"haikal|tangan dan kakiku boleh hilang tapi kamu tidak akan lewat": ["res://asset/Dubbing/bab4_duel_07_haikal.ogg", -7.1],  # Tangan dan kakiku boleh hilang... tapi kamu tidak 
	"haikal|tekanan kabin normal lagi kerja bagus bar": ["res://asset/Dubbing/bab2_lorong_06_haikal.ogg", -3.1],  # Tekanan kabin normal lagi. Kerja bagus, Bar.
	"haikal|yaudah iya gapapa jangan diulang lagi jadikan pembelajaran": ["res://asset/Dubbing/bab2_penutup_04_haikal.ogg", -4.2],  # Yaudah iya gapapa, jangan diulang lagi, jadikan pe
	"reyhan|bar bangun bar": ["res://asset/Dubbing/bar_bangun_bar_rehan_ch_01.ogg", -8.1],  # BAR! BANGUN BAR!
	"reyhan|bar itu dukun kalahkan dukunnya dulu baru yang lain": ["res://asset/Dubbing/bab2_kewalahan_02_reyhan.ogg", -4.3],  # Bar, itu Dukun! Kalahkan dukunnya dulu, baru yang 
	"reyhan|bar kamu hampir mati ngeyel banget sih": ["res://asset/Dubbing/bab2_kewalahan_10_reyhan.ogg", -6.3],  # Bar, kamu hampir mati! Ngeyel banget sih!
	"reyhan|bar lambungnya bolong tahan dulu aku tambal dari dalam": ["res://asset/Dubbing/voice_261206_202503.ogg", -6.7],  # BAR! Lambungnya bolong! Tahan dulu, aku tambal dar
	"reyhan|bar menyingkirlah": ["res://asset/Dubbing/bar_menyingkirlah_rehan.ogg", -7.0],  # BAR, MENYINGKIRLAH!
	"reyhan|bar mundur kemampuanmu belum cukup": ["res://asset/Dubbing/bab2_kewalahan_05_reyhan.ogg", -6.3],  # Bar, mundur! Kemampuanmu belum cukup!
	"reyhan|bar situasinya jelek banget": ["res://asset/Dubbing/voice_261206_202513.ogg", -6.7],  # Bar... situasinya jelek banget.
	"reyhan|bara minggir": ["res://asset/Dubbing/voice_261206_202528.ogg", -8.1],  # Bara, minggir!
	"reyhan|dia bangkit lagi kapal kita masih rusak capt": ["res://asset/Dubbing/voice_261206_202358.ogg", -7.3],  # Dia bangkit lagi?! Kapal kita masih rusak, capt!
	"reyhan|garagara itu kapal ini jadi rusak bar lain kali jangan gegabah ya": ["res://asset/Dubbing/bab2_lorong_02_reyhan.ogg", -7.1],  # Gara-gara itu kapal ini jadi rusak, Bar. Lain kali
	"reyhan|kalo dia nyiapin terjangan bakal ada garis merah mendatar itu jalurnya naik atau turun dari situ": ["res://asset/Dubbing/voice_261206_202451.ogg", -7.4],  # Kalo dia nyiapin terjangan, bakal ada GARIS MERAH 
	"reyhan|kapal kena lambung sektor 3 bocor": ["res://asset/Dubbing/bab2_kewalahan_15_reyhan.ogg", -6.4],  # KAPAL KENA! Lambung sektor 3 bocor!
	"reyhan|masih tidur aja ventilasi kapal udah kotor dan berdebu tuh bersihin sana": ["res://asset/Dubbing/rehan_ventilasi_kapal_bersihin.ogg", -6.2],  # Masih tidur aja! Ventilasi kapal udah kotor dan be
	"reyhan|titip wijayakusuma ya": ["res://asset/Dubbing/voice_261206_202605.ogg", -4.1],  # Titip Wijayakusuma, ya.
	"roiyan|aku ini peneliti benih bara aku nggak bisa bertarung kayak kamu kapten haikal atau reyhan tapi setidaknya aku masih bisa menipu monster itu biar aku yang bawa umpannya keluar": ["res://asset/Dubbing/bab4_portal_03_roiyan.ogg", -1.9],  # Aku ini peneliti benih, Bara. Aku nggak bisa berta
	"roiyan|bara dengar aku baikbaik benih loraspirant yang asli tetap ada di dalam kapsul kapal besarmu aku sudah menyiapkan satu portal raksasa tepat di depan haluan wijayakusuma menuju koordinat abstrak begitu portalnya terbuka penuh langsung tancap gas masuk ke sana jangan pernah menoleh ke belakang": ["res://asset/Dubbing/bab4_portal_01_roiyan.ogg", -4.8],  # Bara... dengar aku baik-baik. Benih Loraspirant ya
	"roiyan|eeh maaf aku aku baru keluar": ["res://asset/Dubbing/bab3_02_roiyan.ogg", 0.9],  # E-eh... maaf... aku... aku baru keluar...
	"roiyan|iiya aku roiyan aku peneliti benih aku adalah peneliti ternama terkait benih dan juga monster luar angkasa batara kala aku dari awal ada di lab aja maaf ya aku baru keluar sekarang lab aku hancur kena serangan tadi": ["res://asset/Dubbing/bab3_07_roiyan.ogg", -3.8],  # I-iya... aku Roiyan... aku peneliti benih... aku a
	"roiyan|iya kapten haikal yang nyuruh aku diam di bawah biar benihnya aman kapten bilang kalo kita semua mati di atas minimal benihnya masih ada di bawah": ["res://asset/Dubbing/bab3_10_roiyan.ogg", -3.8],  # Iya... Kapten Haikal yang nyuruh aku diam di bawah
	"roiyan|kapten haikal gugur dan felix dia berhasil kabur": ["res://asset/Dubbing/bab4_11_roiyan.ogg", -4.0],  # Kapten Haikal... gugur... dan Felix... dia berhasi
	"roiyan|nggak aku cuma pengen kamu tau aja kalo benih ini lebih penting dari kita semua": ["res://asset/Dubbing/bab3_12_roiyan.ogg", -5.0],  # Nggak... aku cuma pengen kamu tau aja kalo benih i
	"roiyan|tidak tidak mungkin koordinat yang dibocorkan felix planet kalpataru hancur semuanya musnah dalam sekejap": ["res://asset/Dubbing/bab4_kehancuran_01_roiyan.ogg", -6.5],  # Tidak... tidak mungkin... Koordinat yang dibocorka
	"roiyan|tunggu frekuensi gelombang ini ini bukan kode armada wijayakusuma ini gelombang pemandu milik kawanan batara kala": ["res://asset/Dubbing/bab4_03_roiyan.ogg", -6.3],  # Tunggu... frekuensi gelombang ini... Ini bukan kod
}
