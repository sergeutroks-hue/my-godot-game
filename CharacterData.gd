extends Resource
class_name CharacterData

# ============================================================
# КИРПИЧИК: ПЕРСОНАЖ ИГРОКА
# ============================================================

enum CharacterClass {
	WARRIOR,
	ROGUE,
	ARCHER,
	SORCERER,
	NECROMANCER,
	DRUID,
	BLACKSMITH,
	ALCHEMIST,
	PALADIN,
	SHADOW_HUNTER,
	MONK,
	ENGINEER
}

# ============================================================
# ОСНОВНЫЕ ДАННЫЕ
# ============================================================
@export_group("👤 Основное")
@export var character_name: String = "Неизвестный герой"
@export var character_class: CharacterClass = CharacterClass.WARRIOR

@export_group("🎨 Визуал")
@export var portrait: Texture2D = null
@export var pawn_color: Color = Color(1, 1, 1, 1)
@export var custom_model: PackedScene = null

@export_group("📊 Базовые статы")
@export_range(1, 100) var max_hp: int = 10
@export_range(0, 20) var atk: int = 2
@export_range(0, 20) var defense: int = 1
@export_range(1, 10) var spd: int = 3
@export_range(1, 5) var max_actions_per_turn: int = 2
@export_range(0, 1000) var starting_xp: int = 0

@export_group("🎒 Стартовое снаряжение")
@export var starting_items: Array[ItemData] = []
@export var starting_resources: Dictionary = {}

@export_group("✨ Способности класса")
@export var passive_ability_1_name: String = ""
@export_multiline var passive_ability_1_description: String = ""
@export var passive_ability_2_name: String = ""
@export_multiline var passive_ability_2_description: String = ""
@export var active_ability_name: String = ""
@export_multiline var active_ability_description: String = ""
@export_range(0, 20) var active_ability_cooldown: int = 1

@export_group("📖 Предыстория")
@export var backstory_name: String = ""
@export_multiline var backstory_description: String = ""
@export var backstory_buff: String = ""
@export var backstory_debuff: String = ""

@export_group("📊 Метаданные")
@export var show_in_bestiary: bool = true
@export var is_unlocked: bool = true

# ============================================================
# ПУБЛИЧНЫЕ МЕТОДЫ
# ============================================================

func get_class_name() -> String:
	match character_class:
		CharacterClass.WARRIOR: return "Воин"
		CharacterClass.ROGUE: return "Разбойник"
		CharacterClass.ARCHER: return "Лучник"
		CharacterClass.SORCERER: return "Чародей"
		CharacterClass.NECROMANCER: return "Некромант"
		CharacterClass.DRUID: return "Друид"
		CharacterClass.BLACKSMITH: return "Кузнец"
		CharacterClass.ALCHEMIST: return "Алхимик"
		CharacterClass.PALADIN: return "Паладин"
		CharacterClass.SHADOW_HUNTER: return "Охотник на Теней"
		CharacterClass.MONK: return "Монах"
		CharacterClass.ENGINEER: return "Инженер"
		_: return "Неизвестный класс"

func get_class_description() -> String:
	match character_class:
		CharacterClass.WARRIOR: return "Мастер ближнего боя. Защищает союзников."
		CharacterClass.ROGUE: return "Быстрый и ловкий. Бьёт в спину."
		CharacterClass.ARCHER: return "Стреляет точно и далеко."
		CharacterClass.SORCERER: return "Владеет магией. Бьёт по площади."
		CharacterClass.NECROMANCER: return "Призывает мёртвых."
		CharacterClass.DRUID: return "Превращается в зверя. Универсал."
		CharacterClass.BLACKSMITH: return "Мастер крафта."
		CharacterClass.ALCHEMIST: return "Варит зелья. Поддержка."
		CharacterClass.PALADIN: return "Святой воин. Силён против нежити."
		CharacterClass.SHADOW_HUNTER: return "Видит скрытое. Разведчик."
		CharacterClass.MONK: return "Мастер вихря. Бьёт всех вокруг."
		CharacterClass.ENGINEER: return "Строит механизмы."
		_: return ""

func get_display_name() -> String:
	if backstory_name.is_empty():
		return character_name
	return "%s (%s)" % [character_name, backstory_name]

func get_power_rating() -> float:
	var hp_score: float = float(max_hp) / 2.0
	var atk_score: float = float(atk) * 1.5
	var def_score: float = float(defense) * 1.2
	var spd_score: float = float(spd) * 0.8
	var actions_score: float = float(max_actions_per_turn) * 2.0
	
	var passive_bonus: float = 0.0
	if not passive_ability_1_name.is_empty():
		passive_bonus += 1.5
	if not passive_ability_2_name.is_empty():
		passive_bonus += 1.5
	var active_bonus: float = 0.0
	if not active_ability_name.is_empty():
		active_bonus = 2.0
	
	return hp_score + atk_score + def_score + spd_score + actions_score + passive_bonus + active_bonus

func create_variant(new_color: Color, new_name: String) -> CharacterData:
	var variant: CharacterData = duplicate() as CharacterData
	variant.pawn_color = new_color
	variant.character_name = new_name
	return variant

func get_bestiary_description() -> String:
	var desc: String = "[b][color=%s]%s[/color][/b]\n" % [pawn_color.to_html(), character_name]
	desc += "Класс: %s\n" % get_class_name()
	desc += "\n[b]Статы:[/b]\n"
	desc += "❤ HP: %d | ⚔ ATK: %d | 🛡 DEF: %d | 👟 SPD: %d\n" % [max_hp, atk, defense, spd]
	desc += "🎯 ОД: %d за ход\n" % max_actions_per_turn
	
	if not starting_items.is_empty():
		desc += "\n[b]Стартовые предметы:[/b]\n"
		for item: ItemData in starting_items:
			if is_instance_valid(item):
				desc += "• %s\n" % item.item_name
	
	if not starting_resources.is_empty():
		desc += "\n[b]Стартовые ресурсы:[/b]\n"
		for key: Variant in starting_resources.keys():
			var amount: int = int(starting_resources[key])
			desc += "• %s: %d\n" % [str(key), amount]
	
	if not backstory_name.is_empty():
		desc += "\n[b]Предыстория:[/b] %s\n" % backstory_name
		if not backstory_description.is_empty():
			desc += "%s\n" % backstory_description
		if not backstory_buff.is_empty():
			desc += "[color=#2ecc71]• %s[/color]\n" % backstory_buff
		if not backstory_debuff.is_empty():
			desc += "[color=#e74c3c]• %s[/color]\n" % backstory_debuff
	
	desc += "\n[b]Способности:[/b]\n"
	if not passive_ability_1_name.is_empty():
		desc += "🔵 [b]%s[/b]: %s\n" % [passive_ability_1_name, passive_ability_1_description]
	if not passive_ability_2_name.is_empty():
		desc += "🔵 [b]%s[/b]: %s\n" % [passive_ability_2_name, passive_ability_2_description]
	if not active_ability_name.is_empty():
		desc += "🔴 [b]%s[/b]: %s (перезарядка: %d)\n" % [
			active_ability_name, active_ability_description, active_ability_cooldown
		]
	
	return desc
