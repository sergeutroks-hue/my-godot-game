extends Node

# ============================================================
# ШИНА СИГНАЛОВ
# Плохая История Игроков v8.7
# Централизованный хаб для сигналов между системами.
# Уменьшает связность: системы не знают друг о друге,
# но общаются через SignalBus.
# ============================================================

# ============================================================
# СИГНАЛЫ ИГРЫ
# ============================================================

# --- Ходы и фазы ---
signal turn_started(turn_number: int)
signal turn_ended(turn_number: int)
signal phase_changed(phase: int, phase_name: String)

# --- Игрок ---
signal player_moved(player_name: String, from_tile: Vector2i, to_tile: Vector2i)
signal player_action(player_name: String, action: String)
signal player_died(player_name: String, tile: Vector2i, cause: String)
signal player_revived(player_name: String, tile: Vector2i)
signal player_entered_biome(player_name: String, biome: String)

# --- Бой ---
signal combat_started(combat_id: int, participants: Array)
signal combat_ended(combat_id: int, winner: String, rewards: Dictionary)
signal unit_attacked(attacker: Node, target: Node, damage: int)
signal unit_died(unit: Node, killer: Node)

# --- Инвентарь ---
signal item_acquired(player_name: String, item: Resource, count: int)
signal item_used(player_name: String, item: Resource)
signal item_dropped(player_name: String, item: Resource)
signal satiety_changed(player_name: String, current: int, max: int)

# --- Деревни ---
signal village_claimed(village_id: int, player_name: String)
signal village_upgraded(village_id: int, new_level: int)
signal district_built(village_id: int, district_type: String, tile: Vector2i)
signal village_attacked(village_id: int, wave: int)

# --- Мобы ---
signal mob_spawned(mob: Node, tile: Vector2i, biome: String)
signal mob_died(mob: Node, killer: Node)
signal mob_became_believer(mob: Node, faith_stage: int)
signal mob_mutated(mob: Node)
signal mob_received_item(mob: Node, item: Resource)

# --- Боссы ---
signal boss_spawned(boss_name: String, biome: String)
signal boss_died(boss_name: String, rewards: Dictionary)
signal boss_minion_summoned(boss_name: String, minion_name: String)

# --- Экономика ---
signal trader_arrived(trader_type: int, tile: Vector2i)
signal trader_left(trader_type: int, tile: Vector2i)
signal auction_created(auction_id: int)
signal auction_won(auction_id: int, winner: String)
signal price_changed(item_type: String, new_price: int)

# --- Мир ---
signal season_changed(old_season: int, new_season: int)
signal event_triggered(event_type: int, biome: String)
signal biome_status_applied(biome: String, status: String, target: Node)
signal unique_item_generated(item: Resource, biome: String)

# --- Репутация ---
signal reputation_changed(player_name: String, new_score: int, new_status: int)

# --- Наследие ---
signal echo_created(tile: Vector2i, player_name: String)
signal legacy_mob_spawned(player_name: String)

# --- Прародитель ---
signal praroditel_action(action: String, target: Variant)
signal praroditel_dialogue(dialogue_id: String)

# ============================================================
# ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ
# ============================================================

func emit_turn_started(turn: int) -> void:
	turn_started.emit(turn)

func emit_turn_ended(turn: int) -> void:
	turn_ended.emit(turn)

func emit_player_died(player_name: String, tile: Vector2i, cause: String) -> void:
	player_died.emit(player_name, tile, cause)

func emit_combat_ended(combat_id: int, winner: String, rewards: Dictionary) -> void:
	combat_ended.emit(combat_id, winner, rewards)

func emit_season_changed(old_season: int, new_season: int) -> void:
	season_changed.emit(old_season, new_season)

# ============================================================
# ОТЛАДКА
# ============================================================

func _ready() -> void:
	print("✅ SignalBus готов. Сигналов: %d" % _count_signals())

func _count_signals() -> int:
	"""Подсчитывает количество сигналов (для отладки)."""
	var count: int = 0
	for signal_info in get_signal_list():
		count += 1
	return count

func debug_list_signals() -> void:
	"""Выводит список всех сигналов в консоль."""
	print("📡 Сигналы SignalBus:")
	for signal_info in get_signal_list():
		print("  - %s" % signal_info["name"])
