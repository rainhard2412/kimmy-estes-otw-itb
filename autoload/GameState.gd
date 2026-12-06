extends Node
## Global state shared across scenes.

var story_mode := true      # true = HP 0 never means game over (Haikal covers)
var high_score := 0
var unlocked_skills: Array[String] = []

# ------------------------------------------------------------------ tingkat kesulitan

## Tingkat kesulitan Story Mode, dipilih sebelum cerita mulai:
##   NORMAL  seperti biasa
##   BABY    "Baby Mode": damage yang masuk jauh lebih kecil, HP Bara lebih
##           banyak, dan musuh sedikit lebih lemah. Untuk pemain yang mau
##           fokus ke ceritanya saja.
enum Difficulty { NORMAL, BABY }

const DIFFICULTY_NAMES := {
	Difficulty.NORMAL: "NORMAL MODE",
	Difficulty.BABY: "BABY MODE",
}
const DIFFICULTY_DESC := {
	Difficulty.NORMAL: "Pertarungan seperti biasa.",
	Difficulty.BABY: "Damage masuk lebih kecil, HP lebih tebal.\nUntuk yang mau menikmati ceritanya.",
}

## Pengali damage yang MASUK ke Bara di Baby Mode.
const BABY_DAMAGE_MULT := 0.4
## Pengali HP maksimum Bara di Baby Mode.
const BABY_HP_MULT := 1.5
## Pengali HP musuh di Baby Mode.
const BABY_ENEMY_HP_MULT := 0.8

var difficulty: int = Difficulty.NORMAL


func set_difficulty(mode: int) -> void:
	difficulty = clampi(mode, 0, Difficulty.size() - 1)
	print("[GameState] tingkat kesulitan: %s" % DIFFICULTY_NAMES.get(difficulty, "?"))


func is_baby() -> bool:
	return difficulty == Difficulty.BABY


## Nama tingkat kesulitan sekarang (untuk HUD / layar loading).
func difficulty_name() -> String:
	return DIFFICULTY_NAMES.get(difficulty, "NORMAL MODE")


## Damage yang masuk ke Bara setelah dikurangi tingkat kesulitan (minimal 1).
func player_damage(amount: int) -> int:
	if amount <= 0 or not is_baby():
		return amount
	return maxi(int(round(float(amount) * BABY_DAMAGE_MULT)), 1)
