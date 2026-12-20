extends Resource
class_name FateCardData

# ============================================================
# КИРПИЧИК: КАРТА СУДЬБЫ
# Описывает одну карту из колоды Прародителя
# ============================================================

# ============================================================
# ТИПЫ ЭФФЕКТОВ
# ============================================================
enum EffectType {
	SPAWN_MOB,           # Спавн моба
	TELEPORT_MOBS,       # Телепортация мобов
	GIVE_LOOT,           # Дать лут
	DEBUFF_EQUIPMENT,    # Ослабить экипировку
	HEAL_PLAYERS,        # Лечение игроков
	REVEAL_CHUNKS,       # Открыть тайлы
	SPAWN_MERCHANT,      # Спавн торговца
	BLOCK_CRAFTING,      # Блокировать крафт
	TRANSFORM_ITEMS,     # Трансформировать предметы
	MODIFY_MOB_STATS,    # Изменить статы мобов
	REVEAL_AND_DAMAGE,   # Открыть тайл + урон
	LIMIT_MOVEMENT,      # Ограничить движение
	REDUCE_CRAFT_COST,   # Снизить стоимость крафта
	SPAWN_ALLIES         # Спавн союзников
}

# ============================================================
# ОСНОВНЫЕ ДАННЫЕ
# ============================================================
@export_group("🎴 Основное")
@export var card_name: String = "Неизвестная карта"
@export_multiline var description: String = ""
@export_multiline var flavor_text: String = ""

@export_group("🎨 Визуал")
@export var card_texture: Texture2D = null
@export var card_color: Color = Color(0.5, 0.5, 0.5, 1)

@export_group("✨ Эффект")
@export var effect_type: EffectType = EffectType.SPAWN_MOB
@export_range(-100, 100) var effect_value: int = 1
@export_range(0, 100) var effect_duration: int = 0

@export_group("🎯 Параметры")
@export var target_mob: MobData = null
@export var target_item: ItemData = null
@export var target_biome: CardData.BiomeType = CardData.BiomeType.PLAINS
@export_range(1, 100) var target_amount: int = 1

@export_group("⚠️ Условия")
@export_range(1, 100) var min_round: int = 1
@export_range(1, 1000) var max_round: int = 999
@export var requires_night: bool = false
@export var requires_day: bool = false

@export_group("💰 Стоимость")
@export_range(0.0, 100.0, 0.5) var influence_cost: float = 5.0
@export_range(0.1, 10.0, 0.1) var draw_weight: float = 1.0

@export_group("📊 Метаданные")
@export var is_positive: bool = false
@export var is_negative: bool = true
@export var show_in_bestiary: bool = true

# ============================================================
# ПУБЛИЧНЫЕ МЕТОДЫ
# ============================================================

func get_effect_name() -> String:
	match effect_type:
		EffectType.SPAWN_MOB: return "Спавн моба"
		EffectType.TELEPORT_MOBS: return "Телепортация мобов"
		EffectType.GIVE_LOOT: return "Дать лут"
		EffectType.DEBUFF_EQUIPMENT: return "Ослабить экипировку"
		EffectType.HEAL_PLAYERS: return "Лечение игроков"
		EffectType.REVEAL_CHUNKS: return "Открыть тайлы"
		EffectType.SPAWN_MERCHANT: return "Спавн торговца"
		EffectType.BLOCK_CRAFTING: return "Блокировать крафт"
		EffectType.TRANSFORM_ITEMS: return "Трансформировать предметы"
		EffectType.MODIFY_MOB_STATS: return "Изменить статы мобов"
		EffectType.REVEAL_AND_DAMAGE: return "Открыть тайл + урон"
		EffectType.LIMIT_MOVEMENT: return "Ограничить движение"
		EffectType.REDUCE_CRAFT_COST: return "Снизить стоимость крафта"
		EffectType.SPAWN_ALLIES: return "Спавн союзников"
		_: return "Неизвестно"

func can_activate(current_round: int, is_night: bool) -> bool:
	if current_round < min_round or current_round > max_round:
		return false
	if requires_night and not is_night:
		return false
	if requires_day and is_night:
		return false
	return true

func get_bestiary_description() -> String:
	var desc: String = "[b][color=%s]%s[/color][/b]\n" % [card_color.to_html(), card_name]
	desc += "Эффект: %s\n" % get_effect_name()
	
	if not description.is_empty():
		desc += "\n%s\n" % description
	
	if not flavor_text.is_empty():
		desc += "\n[i]%s[/i]\n" % flavor_text
	
	desc += "\n[b]Параметры:[/b]\n"
	desc += "• Значение: %d\n" % effect_value
	if effect_duration > 0:
		desc += "• Длительность: %d кругов\n" % effect_duration
	
	if is_instance_valid(target_mob):
		desc += "• Моб: %s\n" % target_mob.mob_name
	if is_instance_valid(target_item):
		desc += "• Предмет: %s\n" % target_item.item_name
	
	desc += "\n[b]Условия:[/b]\n"
	desc += "• Круги: %d-%d\n" % [min_round, max_round]
	if requires_night:
		desc += "• Только ночью\n"
	if requires_day:
		desc += "• Только днём\n"
	
	desc += "\n[color=#f39c12]💰 Стоимость: %.1f очков влияния[/color]\n" % influence_cost
	
	if is_positive:
		desc += "[color=#2ecc71]✓ Положительная карта[/color]\n"
	elif is_negative:
		desc += "[color=#e74c3c]✗ Отрицательная карта[/color]\n"
	
	return desc
