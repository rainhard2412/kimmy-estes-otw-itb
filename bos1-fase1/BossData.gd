class_name BossData
extends ArenaEnemyData
## Data Si Ramah dalam bentuk ArenaEnemyData, supaya HUD bos yang sudah ada di
## battle-new/ArenaHud.gd bisa membaca namanya (`data.label()`) tanpa diubah.
##
## Angka sebenarnya TIDAK diambil dari sini — BossHead memakai BossConfig.
## Data ini hanya "kartu nama" bos: label di bar HP dan skor.


## Kartu nama kepala bos.
static func head() -> BossData:
	var d := BossData.new()
	d.display_name = "Batara Kala Balok"
	d.short_name = BossConfig.BOSS_NAME
	d.max_hp = BossConfig.HEAD_HP
	d.attack_name = "Kreasi Balok"
	d.attack_damage = BossConfig.SWORD_DAMAGE
	d.color = Color(1.0, 0.82, 0.1)
	d.score = BossConfig.HEAD_SCORE
	d.telegraphs = true
	d.windup_text = "merakit sesuatu..."
	d.behavior = ArenaEnemyData.Behavior.CHASER
	d.size_scale = 1.0
	d.knockback_taken = BossConfig.HEAD_KNOCKBACK_TAKEN
	d.is_boss = true
	return d


## Kartu nama balok (dipakai kalau nanti balok perlu ditampilkan di UI).
static func block() -> BossData:
	var d := BossData.new()
	d.display_name = "Balok Kreasi"
	d.short_name = "Balok"
	d.max_hp = BossConfig.BLOCK_HP
	d.attack_name = "Hantam"
	d.attack_damage = BossConfig.CAGE_DAMAGE
	d.color = Color(0.9, 0.3, 0.3)
	d.score = BossConfig.BLOCK_SCORE
	d.behavior = ArenaEnemyData.Behavior.CHASER
	d.is_boss = false
	return d
