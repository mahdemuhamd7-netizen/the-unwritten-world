class_name BossRewardSystem
extends Node
## Rewards tied to the boss's identity (GDD 8): the inversion relation and an original line.

var boss_id := ""
var unlock_kind := -1
var reward_text := ""


func grant() -> void:
	var first_time := not GameState.bosses_defeated.has(boss_id)
	if unlock_kind >= 0:
		GameState.unlock_kind(unlock_kind)
	if first_time:
		GameState.original_lines += 1
	GameState.record_boss(boss_id)
	EventBus.boss_defeated.emit(boss_id)
	if unlock_kind == SurfaceResolver.Kind.INVERSION:
		var info := ItemCatalog.info("seal_inversion")
		EventBus.item_collected.emit("seal_inversion", String(info["title"]), String(info["text"]))
	EventBus.message.emit(reward_text, 5.0)
