class_name KreditGame
extends RefCounted
## Isi layar KREDIT: tim, font, musik & bunyi (semua bebas lisensi / CC0).
##
## Daftar font dan audio DIISI DARI TEMPAT YANG SAMA dengan kode yang memakainya
## (GameFont, Bab4Bgm, ...), jadi kalau lagu diganti kreditnya tinggal ikut di
## sini. Rincian lengkap + tautan + bukti lisensi ada di berkas catatan
## (asset/Font/KREDIT_FONT.md, kimmy-estes-otw-itb chapter 4/ASET_AUDIO_CHAPTER4.md,
## dan assetFelix.md milik tim).

const TIM := "Sebuah game oleh\nteam KimmyEstes"

const FONT := [
	["Inter", "The Inter Project Authors"],
	["Aileron", "Sora Sagano"],
	["Pixelify Sans", "Stefie Justprince"],
	["Rajdhani", "Indian Type Foundry"],
	["Oxanium", "Severin Meyer"],
	["Orbitron", "Matt McInerney"],
	["VT323", "Peter Hull"],
	["Jersey 10", "Sarah Cadigan-Fried"],
	["Poppins", "Indian Type Foundry"],
]
const FONT_LISENSI := "Font: SIL Open Font License 1.1 (Aileron: CC0, domain publik)."

## Musik Chapter 4 (OpenGameArt, CC0). Nama berkas di asset/Backsound/bab4/.
const MUSIK := [
	["Transformation", "(OpenGameArt)", "judul"],
	["Battle Theme A", "JaidynReiman", "duel Gundam"],
	["Lament of the War", "System G6", "klimaks duel"],
	["Deep Choir", "zodik", "Kalpataru hancur"],
	["Boss Battle Theme", "CleytonRX / Ge0", "Amora"],
	["Emotional Piano Loop", "LifeDisarmoniA", "epilog"],
	["Musik Bab 1-3", "lihat assetFelix.md", "Bab 1-3"],
]
const SFX_SUMBER := "Efek suara: rubberduck, Kenney, blacklodgegames, gmason, EZduzziteh, yd, dan lainnya (OpenGameArt, CC0)."
const LISENSI_AUDIO := "Semua audio berlisensi CC0 (public domain), diunduh apa adanya."


## Teks kredit lengkap (satu string, baris dipisah \n) untuk ditampilkan menggulir.
static func teks() -> String:
	var b: PackedStringArray = []
	b.append(TIM)
	b.append("")
	b.append("— FONT —")
	for f: Array in FONT:
		b.append("%s  -  %s" % [f[0], f[1]])
	b.append(FONT_LISENSI)
	b.append("")
	b.append("— MUSIK (CHAPTER 4) —")
	for m: Array in MUSIK:
		b.append("\"%s\"  -  %s  (%s)" % [m[0], m[1], m[2]])
	b.append("")
	b.append("— EFEK SUARA —")
	b.append(SFX_SUMBER)
	b.append(LISENSI_AUDIO)
	b.append("")
	b.append("Terima kasih sudah bermain!")
	return "\n".join(b)
