class_name LastBossData
extends ArenaEnemyData
## "Kartu nama" Bos Terakhir dalam bentuk ArenaEnemyData, supaya bar HP bos di
## battle-new/ArenaHud.gd bisa membaca namanya (`data.label()`) tanpa diubah.
## Angka sebenarnya ada di LastBossConfig.


static func make() -> LastBossData:
	var d := LastBossData.new()
	d.display_name = LastBossConfig.BOSS_NAME
	d.short_name = LastBossConfig.BOSS_NAME
	d.max_hp = LastBossConfig.HP
	d.attack_name = "Batu Planet"
	d.attack_damage = LastBossConfig.ROCK_DAMAGE
	d.color = Color(1.0, 0.85, 0.35)
	d.score = LastBossConfig.SCORE
	d.telegraphs = true
	d.windup_text = "mengumpulkan kekuatan..."
	d.behavior = ArenaEnemyData.Behavior.CHASER
	d.size_scale = 1.0
	d.knockback_taken = LastBossConfig.KNOCKBACK_TAKEN
	d.is_boss = true
	return d
