class_name GBossData
extends ArenaEnemyData
## Data Good Boy dalam bentuk ArenaEnemyData, supaya HUD bos yang sudah ada di
## battle-new/ArenaHud.gd bisa membaca namanya (`data.label()`) tanpa diubah.
##
## Angka sebenarnya TIDAK diambil dari sini — GBossHead memakai GBossConfig.
## Data ini hanya "kartu nama" bos: label di bar HP dan skor.


## Kartu nama kepala bos.
static func head() -> GBossData:
	var d := GBossData.new()
	d.display_name = "Good Boy"
	d.short_name = GBossConfig.BOSS_NAME
	d.max_hp = GBossConfig.HEAD_HP
	d.attack_name = "Kreasi Balok"
	d.attack_damage = GBossConfig.SWORD_DAMAGE
	d.color = Color(1.0, 0.82, 0.1)
	d.score = GBossConfig.HEAD_SCORE
	d.telegraphs = true
	d.windup_text = "merakit sesuatu..."
	d.behavior = ArenaEnemyData.Behavior.CHASER
	d.size_scale = 1.0
	d.knockback_taken = GBossConfig.HEAD_KNOCKBACK_TAKEN
	d.is_boss = true
	return d


## Kartu nama balok (dipakai kalau nanti balok perlu ditampilkan di UI).
static func block() -> GBossData:
	var d := GBossData.new()
	d.display_name = "Balok Kreasi"
	d.short_name = "Balok"
	d.max_hp = GBossConfig.BLOCK_HP
	d.attack_name = "Hantam"
	d.attack_damage = GBossConfig.CAGE_DAMAGE
	d.color = Color(0.9, 0.3, 0.3)
	d.score = GBossConfig.BLOCK_SCORE
	d.behavior = ArenaEnemyData.Behavior.CHASER
	d.is_boss = false
	return d
