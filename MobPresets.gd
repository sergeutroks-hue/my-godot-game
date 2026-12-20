extends Node
class_name MobPresets
# ============================================================
# ПРЕСЕТЫ МОБОВ — ПОЛНАЯ ВЕРСИЯ
# Плохая История Игроков — Black Edition v7.0
# 21 моб × 10 предысторий = 210 уникальных историй
# ============================================================

enum MobType {
	ZOMBIE, SKELETON, CREEPER, SPIDER, ENDERMAN,
	SLIME, MAGMA_SLIME, BLAZE, PIGLIN, WITCH, PHANTOM,
	COW, PIG, CHICKEN, SHEEP, IRON_GOLEM,
	WARDEN, SCULK_CRAWLER, SPIDER_MOTHER, GOLEM_GUARDIAN, ENDER_DRAGON
}

static func get_preset(mob_type: MobType) -> Dictionary:
	match mob_type:
		MobType.ZOMBIE: return _zombie_preset()
		MobType.SKELETON: return _skeleton_preset()
		MobType.CREEPER: return _creeper_preset()
		MobType.SPIDER: return _spider_preset()
		MobType.ENDERMAN: return _enderman_preset()
		MobType.SLIME: return _slime_preset()
		MobType.MAGMA_SLIME: return _magma_slime_preset()
		MobType.BLAZE: return _blaze_preset()
		MobType.PIGLIN: return _piglin_preset()
		MobType.WITCH: return _witch_preset()
		MobType.PHANTOM: return _phantom_preset()
		MobType.COW: return _cow_preset()
		MobType.PIG: return _pig_preset()
		MobType.CHICKEN: return _chicken_preset()
		MobType.SHEEP: return _sheep_preset()
		MobType.IRON_GOLEM: return _iron_golem_preset()
		MobType.WARDEN: return _warden_preset()
		MobType.SCULK_CRAWLER: return _sculk_crawler_preset()
		MobType.SPIDER_MOTHER: return _spider_mother_preset()
		MobType.GOLEM_GUARDIAN: return _golem_guardian_preset()
		MobType.ENDER_DRAGON: return _ender_dragon_preset()
		_: return {}

static func get_all_mob_types() -> Array:
	return [
		MobType.ZOMBIE, MobType.SKELETON, MobType.CREEPER, MobType.SPIDER,
		MobType.ENDERMAN, MobType.SLIME, MobType.MAGMA_SLIME, MobType.BLAZE,
		MobType.PIGLIN, MobType.WITCH, MobType.PHANTOM, MobType.COW,
		MobType.PIG, MobType.CHICKEN, MobType.SHEEP, MobType.IRON_GOLEM,
		MobType.WARDEN, MobType.SCULK_CRAWLER, MobType.SPIDER_MOTHER,
		MobType.GOLEM_GUARDIAN, MobType.ENDER_DRAGON
	]

static func get_mob_type_name(mob_type: MobType) -> String:
	match mob_type:
		MobType.ZOMBIE: return "Зомби"
		MobType.SKELETON: return "Скелет"
		MobType.CREEPER: return "Крипер"
		MobType.SPIDER: return "Паук"
		MobType.ENDERMAN: return "Эндермен"
		MobType.SLIME: return "Слайм"
		MobType.MAGMA_SLIME: return "Огненный слайм"
		MobType.BLAZE: return "Ифрит"
		MobType.PIGLIN: return "Пиглин"
		MobType.WITCH: return "Ведьма"
		MobType.PHANTOM: return "Фантом"
		MobType.COW: return "Корова"
		MobType.PIG: return "Свинья"
		MobType.CHICKEN: return "Курица"
		MobType.SHEEP: return "Овца"
		MobType.IRON_GOLEM: return "Железный голем"
		MobType.WARDEN: return "Варден"
		MobType.SCULK_CRAWLER: return "Скрипун"
		MobType.SPIDER_MOTHER: return "Мать Пауков"
		MobType.GOLEM_GUARDIAN: return "Голем-Хранитель"
		MobType.ENDER_DRAGON: return "Дракон Края"
		_: return "Неизвестно"

# ============================================================
# ПРЕСЕТЫ: БАЗОВЫЕ СТАТЫ
# ============================================================
static func _zombie_preset() -> Dictionary:
	return {"max_hp": 10, "atk": 2, "defense": 0, "spd": 2, "xp_reward": 3, "faction": MobData.MobFaction.HOSTILE, "special_ability": MobData.SpecialAbility.NONE, "pawn_color": Color("#4a7c59"), "backstories": _get_zombie_backstories()}

static func _skeleton_preset() -> Dictionary:
	return {"max_hp": 8, "atk": 3, "defense": 0, "spd": 2, "xp_reward": 4, "faction": MobData.MobFaction.HOSTILE, "special_ability": MobData.SpecialAbility.SHOOT, "pawn_color": Color("#e8e8e8"), "backstories": _get_skeleton_backstories()}

static func _creeper_preset() -> Dictionary:
	return {"max_hp": 6, "atk": 6, "defense": 0, "spd": 2, "xp_reward": 5, "faction": MobData.MobFaction.HOSTILE, "special_ability": MobData.SpecialAbility.EXPLODE, "pawn_color": Color("#4caf50"), "backstories": _get_creeper_backstories()}

static func _spider_preset() -> Dictionary:
	return {"max_hp": 12, "atk": 3, "defense": 0, "spd": 3, "xp_reward": 4, "faction": MobData.MobFaction.NEUTRAL, "special_ability": MobData.SpecialAbility.SPIDER_CLIMB, "pawn_color": Color("#3d2817"), "backstories": _get_spider_backstories()}

static func _enderman_preset() -> Dictionary:
	return {"max_hp": 20, "atk": 5, "defense": 0, "spd": 3, "xp_reward": 6, "faction": MobData.MobFaction.NEUTRAL, "special_ability": MobData.SpecialAbility.TELEPORT, "pawn_color": Color("#1a1a2e"), "backstories": _get_enderman_backstories()}

static func _slime_preset() -> Dictionary:
	return {"max_hp": 8, "atk": 2, "defense": 1, "spd": 2, "xp_reward": 3, "faction": MobData.MobFaction.HOSTILE, "special_ability": MobData.SpecialAbility.SPLIT, "pawn_color": Color("#4caf50"), "backstories": _get_slime_backstories()}

static func _magma_slime_preset() -> Dictionary:
	return {"max_hp": 10, "atk": 3, "defense": 1, "spd": 2, "xp_reward": 4, "faction": MobData.MobFaction.HOSTILE, "special_ability": MobData.SpecialAbility.SPLIT, "pawn_color": Color("#ff5722"), "backstories": _get_magma_slime_backstories()}

static func _blaze_preset() -> Dictionary:
	return {"max_hp": 15, "atk": 4, "defense": 0, "spd": 3, "xp_reward": 6, "faction": MobData.MobFaction.HOSTILE, "special_ability": MobData.SpecialAbility.SHOOT, "pawn_color": Color("#ff9800"), "backstories": _get_blaze_backstories()}

static func _piglin_preset() -> Dictionary:
	return {"max_hp": 12, "atk": 3, "defense": 1, "spd": 2, "xp_reward": 5, "faction": MobData.MobFaction.NEUTRAL, "special_ability": MobData.SpecialAbility.NONE, "pawn_color": Color("#8d6e63"), "backstories": _get_piglin_backstories()}

static func _witch_preset() -> Dictionary:
	return {"max_hp": 10, "atk": 2, "defense": 0, "spd": 2, "xp_reward": 5, "faction": MobData.MobFaction.HOSTILE, "special_ability": MobData.SpecialAbility.POISON, "pawn_color": Color("#6a1b9a"), "backstories": _get_witch_backstories()}

static func _phantom_preset() -> Dictionary:
	return {"max_hp": 10, "atk": 3, "defense": 0, "spd": 4, "xp_reward": 4, "faction": MobData.MobFaction.HOSTILE, "special_ability": MobData.SpecialAbility.TELEPORT, "pawn_color": Color("#37474f"), "backstories": _get_phantom_backstories()}

static func _cow_preset() -> Dictionary:
	return {"max_hp": 10, "atk": 0, "defense": 0, "spd": 2, "xp_reward": 1, "faction": MobData.MobFaction.PEACEFUL, "special_ability": MobData.SpecialAbility.NONE, "pawn_color": Color("#8d6e63"), "backstories": _get_cow_backstories()}

static func _pig_preset() -> Dictionary:
	return {"max_hp": 8, "atk": 0, "defense": 0, "spd": 2, "xp_reward": 1, "faction": MobData.MobFaction.PEACEFUL, "special_ability": MobData.SpecialAbility.NONE, "pawn_color": Color("#f48fb1"), "backstories": _get_pig_backstories()}

static func _chicken_preset() -> Dictionary:
	return {"max_hp": 4, "atk": 0, "defense": 0, "spd": 2, "xp_reward": 1, "faction": MobData.MobFaction.PEACEFUL, "special_ability": MobData.SpecialAbility.NONE, "pawn_color": Color("#ffffff"), "backstories": _get_chicken_backstories()}

static func _sheep_preset() -> Dictionary:
	return {"max_hp": 8, "atk": 0, "defense": 0, "spd": 2, "xp_reward": 1, "faction": MobData.MobFaction.PEACEFUL, "special_ability": MobData.SpecialAbility.NONE, "pawn_color": Color("#eceff1"), "backstories": _get_sheep_backstories()}

static func _iron_golem_preset() -> Dictionary:
	return {"max_hp": 50, "atk": 8, "defense": 3, "spd": 2, "xp_reward": 15, "faction": MobData.MobFaction.NEUTRAL, "special_ability": MobData.SpecialAbility.KNOCKBACK, "pawn_color": Color("#9e9e9e"), "backstories": _get_iron_golem_backstories()}

static func _warden_preset() -> Dictionary:
	return {"max_hp": 100, "atk": 15, "defense": 5, "spd": 3, "xp_reward": 50, "faction": MobData.MobFaction.BOSS, "special_ability": MobData.SpecialAbility.SUMMON_MINIONS, "pawn_color": Color("#1a237e"), "backstories": _get_warden_backstories()}

static func _sculk_crawler_preset() -> Dictionary:
	return {"max_hp": 30, "atk": 6, "defense": 2, "spd": 4, "xp_reward": 20, "faction": MobData.MobFaction.BOSS, "special_ability": MobData.SpecialAbility.TELEPORT, "pawn_color": Color("#0d47a1"), "backstories": _get_sculk_crawler_backstories()}

static func _spider_mother_preset() -> Dictionary:
	return {"max_hp": 60, "atk": 8, "defense": 2, "spd": 3, "xp_reward": 30, "faction": MobData.MobFaction.BOSS, "special_ability": MobData.SpecialAbility.SUMMON_MINIONS, "pawn_color": Color("#4a148c"), "backstories": _get_spider_mother_backstories()}

static func _golem_guardian_preset() -> Dictionary:
	return {"max_hp": 80, "atk": 10, "defense": 4, "spd": 2, "xp_reward": 40, "faction": MobData.MobFaction.BOSS, "special_ability": MobData.SpecialAbility.SHIELD, "pawn_color": Color("#4caf50"), "backstories": _get_golem_guardian_backstories()}

static func _ender_dragon_preset() -> Dictionary:
	return {"max_hp": 200, "atk": 20, "defense": 5, "spd": 4, "xp_reward": 100, "faction": MobData.MobFaction.BOSS, "special_ability": MobData.SpecialAbility.TELEPORT, "pawn_color": Color("#4a148c"), "backstories": _get_ender_dragon_backstories()}

# ============================================================
# ПРЕДЫСТОРИИ: ЗОМБИ (10)
# ============================================================
static func _get_zombie_backstories() -> Array[Dictionary]:
	return [
		{"name": "Бывший крестьянин", "description": "Пахал землю, теперь ищет пищу.", "chance": 0.15, "hp_mod": 2, "atk_mod": 0, "def_mod": 0, "spd_mod": -1},
		{"name": "Голодный бегун", "description": "Одержим голодом, быстр.", "chance": 0.1, "hp_mod": -1, "atk_mod": 1, "def_mod": 0, "spd_mod": 1},
		{"name": "Гниющий труп", "description": "Почти разложился.", "chance": 0.1, "hp_mod": 1, "atk_mod": 0, "def_mod": 1, "spd_mod": -1},
		{"name": "Обычный зомби", "description": "Стандартная нежить.", "chance": 0.2, "hp_mod": 0, "atk_mod": 0, "def_mod": 0, "spd_mod": 0},
		{"name": "Бывший солдат", "description": "Помнит боевые приёмы.", "chance": 0.1, "hp_mod": 0, "atk_mod": 1, "def_mod": 1, "spd_mod": 0},
		{"name": "Тихий крадущийся", "description": "Двигается бесшумно.", "chance": 0.1, "hp_mod": -1, "atk_mod": 0, "def_mod": 0, "spd_mod": 2},
		{"name": "Раздувшийся", "description": "Крепкий, но медленный.", "chance": 0.1, "hp_mod": 3, "atk_mod": 0, "def_mod": 1, "spd_mod": -2},
		{"name": "Бывший охотник", "description": "Знает, как выследить.", "chance": 0.1, "hp_mod": 0, "atk_mod": 1, "def_mod": 0, "spd_mod": 1},
		{"name": "Заражённый чумой", "description": "Прикосновение несёт болезнь.", "chance": 0.05, "hp_mod": -2, "atk_mod": 2, "def_mod": 0, "spd_mod": 0},
		{"name": "Древний нежить", "description": "Существует века.", "chance": 0.05, "hp_mod": 2, "atk_mod": 1, "def_mod": 1, "spd_mod": -1}
	]

# ============================================================
# ПРЕДЫСТОРИИ: СКЕЛЕТ (10)
# ============================================================
static func _get_skeleton_backstories() -> Array[Dictionary]:
	return [
		{"name": "Лучник-ветеран", "description": "Десятилетия оттачивал стрельбу.", "chance": 0.15, "hp_mod": -1, "atk_mod": 1, "def_mod": 0, "spd_mod": 1},
		{"name": "Хрупкий костяк", "description": "Почти рассыпался.", "chance": 0.1, "hp_mod": -2, "atk_mod": 1, "def_mod": -1, "spd_mod": 1},
		{"name": "Закалённый в бою", "description": "Выжил в сотнях сражений.", "chance": 0.15, "hp_mod": 1, "atk_mod": 0, "def_mod": 1, "spd_mod": 0},
		{"name": "Обычный скелет", "description": "Стандартный костяной воин.", "chance": 0.2, "hp_mod": 0, "atk_mod": 0, "def_mod": 0, "spd_mod": 0},
		{"name": "Бывший лучник", "description": "Помнит технику стрельбы.", "chance": 0.1, "hp_mod": 0, "atk_mod": 2, "def_mod": 0, "spd_mod": -1},
		{"name": "Танцующий с костями", "description": "Уклоняется от ударов.", "chance": 0.1, "hp_mod": -1, "atk_mod": 0, "def_mod": 2, "spd_mod": 1},
		{"name": "Снайпер", "description": "Никогда не промахивается.", "chance": 0.05, "hp_mod": -2, "atk_mod": 2, "def_mod": 0, "spd_mod": 0},
		{"name": "Древний воин", "description": "Сражался при королях.", "chance": 0.05, "hp_mod": 2, "atk_mod": 1, "def_mod": 1, "spd_mod": -1},
		{"name": "Быстроногий", "description": "Кости лёгкие, бегает быстро.", "chance": 0.05, "hp_mod": -1, "atk_mod": 0, "def_mod": 0, "spd_mod": 2},
		{"name": "Проклятый стрелок", "description": "Стрелы несут проклятие.", "chance": 0.05, "hp_mod": 0, "atk_mod": 1, "def_mod": 0, "spd_mod": 1}
	]

# ============================================================
# ПРЕДЫСТОРИИ: КРИПЕР (10)
# ============================================================
static func _get_creeper_backstories() -> Array[Dictionary]:
	return [
		{"name": "Нестабильный", "description": "Взрывается сильнее, но хрупкий.", "chance": 0.15, "hp_mod": -2, "atk_mod": 2, "def_mod": 0, "spd_mod": 0},
		{"name": "Тихий крадущийся", "description": "Подкрадывается бесшумно.", "chance": 0.15, "hp_mod": 0, "atk_mod": 0, "def_mod": 1, "spd_mod": 1},
		{"name": "Обычный крипер", "description": "Стандартный взрывной моб.", "chance": 0.2, "hp_mod": 0, "atk_mod": 0, "def_mod": 0, "spd_mod": 0},
		{"name": "Заряженный", "description": "Удар молнии сделал мощнее.", "chance": 0.1, "hp_mod": 2, "atk_mod": 3, "def_mod": 1, "spd_mod": -1},
		{"name": "Быстрый подрывник", "description": "Взрывается раньше.", "chance": 0.1, "hp_mod": -1, "atk_mod": 1, "def_mod": 0, "spd_mod": 2},
		{"name": "Толстокожий", "description": "Выживает после взрыва.", "chance": 0.1, "hp_mod": 3, "atk_mod": 0, "def_mod": 2, "spd_mod": -1},
		{"name": "Пугливый", "description": "Боится, но взрывается.", "chance": 0.1, "hp_mod": -1, "atk_mod": 0, "def_mod": 0, "spd_mod": 1},
		{"name": "Мстительный", "description": "Преследует обидчиков.", "chance": 0.05, "hp_mod": 0, "atk_mod": 1, "def_mod": 0, "spd_mod": 1},
		{"name": "Древний взрыватель", "description": "Существует века.", "chance": 0.05, "hp_mod": 1, "atk_mod": 2, "def_mod": 1, "spd_mod": -1},
		{"name": "Самоуничтожитель", "description": "Готов взорваться в любой момент.", "chance": 0.05, "hp_mod": -3, "atk_mod": 4, "def_mod": 0, "spd_mod": 0}
	]

# ============================================================
# ПРЕДЫСТОРИИ: ПАУК (10)
# ============================================================
static func _get_spider_backstories() -> Array[Dictionary]:
	return [
		{"name": "Ядовитый паук", "description": "Укус несёт смертельный яд.", "chance": 0.15, "hp_mod": 0, "atk_mod": 1, "def_mod": 0, "spd_mod": 1},
		{"name": "Охотник в тени", "description": "Нападает внезапно.", "chance": 0.15, "hp_mod": -1, "atk_mod": 1, "def_mod": 0, "spd_mod": 2},
		{"name": "Гигантский паук", "description": "Огромных размеров.", "chance": 0.1, "hp_mod": 3, "atk_mod": 1, "def_mod": 1, "spd_mod": -1},
		{"name": "Обычный паук", "description": "Стандартный.", "chance": 0.2, "hp_mod": 0, "atk_mod": 0, "def_mod": 0, "spd_mod": 0},
		{"name": "Ловчий сетей", "description": "Плетёт ловушки.", "chance": 0.1, "hp_mod": 0, "atk_mod": 0, "def_mod": 2, "spd_mod": 0},
		{"name": "Быстроногий", "description": "Бегает по стенам.", "chance": 0.1, "hp_mod": -1, "atk_mod": 0, "def_mod": 0, "spd_mod": 3},
		{"name": "Толстокожий", "description": "Хитиновый панцирь.", "chance": 0.1, "hp_mod": 2, "atk_mod": 0, "def_mod": 2, "spd_mod": -1},
		{"name": "Королева улья", "description": "Командует пауками.", "chance": 0.05, "hp_mod": 2, "atk_mod": 1, "def_mod": 1, "spd_mod": 0},
		{"name": "Древний паук", "description": "Существует столетия.", "chance": 0.05, "hp_mod": 3, "atk_mod": 1, "def_mod": 1, "spd_mod": -1},
		{"name": "Призрачный паук", "description": "Почти невидим.", "chance": 0.05, "hp_mod": -2, "atk_mod": 2, "def_mod": 0, "spd_mod": 2}
	]

# ============================================================
# ПРЕДЫСТОРИИ: ЭНДЕРМЕН (10)
# ============================================================
static func _get_enderman_backstories() -> Array[Dictionary]:
	return [
		{"name": "Фазовый странник", "description": "Телепортируется чаще.", "chance": 0.15, "hp_mod": -1, "atk_mod": 0, "def_mod": 0, "spd_mod": 2},
		{"name": "Теневой охотник", "description": "Нападает из тени.", "chance": 0.15, "hp_mod": 0, "atk_mod": 1, "def_mod": 1, "spd_mod": -1},
		{"name": "Обычный эндермен", "description": "Стандартный житель Края.", "chance": 0.2, "hp_mod": 0, "atk_mod": 0, "def_mod": 0, "spd_mod": 0},
		{"name": "Древний страж", "description": "Охраняет порталы века.", "chance": 0.1, "hp_mod": 3, "atk_mod": 1, "def_mod": 2, "spd_mod": -1},
		{"name": "Быстрый телепортёр", "description": "Исчезает раньше удара.", "chance": 0.1, "hp_mod": -2, "atk_mod": 0, "def_mod": 0, "spd_mod": 3},
		{"name": "Сильный воин", "description": "Сокрушительные удары.", "chance": 0.1, "hp_mod": 1, "atk_mod": 2, "def_mod": 0, "spd_mod": -1},
		{"name": "Крепкий как камень", "description": "Кожа тверже обсидиана.", "chance": 0.1, "hp_mod": 2, "atk_mod": 0, "def_mod": 3, "spd_mod": -2},
		{"name": "Разведчик", "description": "Изучает игроков.", "chance": 0.05, "hp_mod": 0, "atk_mod": 1, "def_mod": 1, "spd_mod": 1},
		{"name": "Проклятый странник", "description": "Оставляет следы проклятия.", "chance": 0.05, "hp_mod": 0, "atk_mod": 2, "def_mod": 0, "spd_mod": 1},
		{"name": "Повелитель Края", "description": "Командует эндерменами.", "chance": 0.05, "hp_mod": 3, "atk_mod": 2, "def_mod": 2, "spd_mod": 0}
	]

# ============================================================
# ПРЕДЫСТОРИИ: СЛАЙМ (10)
# ============================================================
static func _get_slime_backstories() -> Array[Dictionary]:
	return [
		{"name": "Большой сгусток", "description": "Огромный, но медленный.", "chance": 0.15, "hp_mod": 3, "atk_mod": 1, "def_mod": 1, "spd_mod": -1},
		{"name": "Маленький прыгун", "description": "Быстрый, но хрупкий.", "chance": 0.15, "hp_mod": -2, "atk_mod": 0, "def_mod": 0, "spd_mod": 2},
		{"name": "Ядовитый слайм", "description": "Его слизь токсична.", "chance": 0.1, "hp_mod": 0, "atk_mod": 2, "def_mod": 0, "spd_mod": 0},
		{"name": "Обычный слайм", "description": "Стандартный.", "chance": 0.2, "hp_mod": 0, "atk_mod": 0, "def_mod": 0, "spd_mod": 0},
		{"name": "Липкий", "description": "Замедляет врагов.", "chance": 0.1, "hp_mod": 1, "atk_mod": 0, "def_mod": 2, "spd_mod": -1},
		{"name": "Прыгучий", "description": "Прыгает дальше обычного.", "chance": 0.1, "hp_mod": -1, "atk_mod": 0, "def_mod": 0, "spd_mod": 2},
		{"name": "Кислотный", "description": "Разъедает броню.", "chance": 0.1, "hp_mod": -1, "atk_mod": 2, "def_mod": 0, "spd_mod": 0},
		{"name": "Старый слайм", "description": "Существует давно.", "chance": 0.05, "hp_mod": 2, "atk_mod": 1, "def_mod": 1, "spd_mod": -1},
		{"name": "Королевский слайм", "description": "Командует другими.", "chance": 0.05, "hp_mod": 3, "atk_mod": 1, "def_mod": 1, "spd_mod": 0},
		{"name": "Прозрачный", "description": "Почти невидим.", "chance": 0.05, "hp_mod": -2, "atk_mod": 1, "def_mod": 0, "spd_mod": 2}
	]

# ============================================================
# ПРЕДЫСТОРИИ: ОГНЕННЫЙ СЛАЙМ (10)
# ============================================================
static func _get_magma_slime_backstories() -> Array[Dictionary]:
	return [
		{"name": "Раскалённый", "description": "Обжигает при касании.", "chance": 0.15, "hp_mod": 0, "atk_mod": 2, "def_mod": 0, "spd_mod": 0},
		{"name": "Лава-сгусток", "description": "Почти жидкая лава.", "chance": 0.15, "hp_mod": 2, "atk_mod": 1, "def_mod": 1, "spd_mod": -1},
		{"name": "Маленький уголёк", "description": "Быстрый, но слабый.", "chance": 0.1, "hp_mod": -2, "atk_mod": 0, "def_mod": 0, "spd_mod": 2},
		{"name": "Обычный магма", "description": "Стандартный.", "chance": 0.2, "hp_mod": 0, "atk_mod": 0, "def_mod": 0, "spd_mod": 0},
		{"name": "Взрывной", "description": "Взрывается при смерти.", "chance": 0.1, "hp_mod": -1, "atk_mod": 3, "def_mod": 0, "spd_mod": 0},
		{"name": "Твёрдый как камень", "description": "Застывшая лава.", "chance": 0.1, "hp_mod": 2, "atk_mod": 0, "def_mod": 3, "spd_mod": -2},
		{"name": "Прыгающий уголь", "description": "Прыгает очень высоко.", "chance": 0.1, "hp_mod": 0, "atk_mod": 1, "def_mod": 0, "spd_mod": 2},
		{"name": "Древнее пламя", "description": "Горит уже века.", "chance": 0.05, "hp_mod": 3, "atk_mod": 1, "def_mod": 1, "spd_mod": -1},
		{"name": "Король магмы", "description": "Командует другими.", "chance": 0.05, "hp_mod": 3, "atk_mod": 2, "def_mod": 1, "spd_mod": 0},
		{"name": "Синее пламя", "description": "Очень горячий.", "chance": 0.05, "hp_mod": -1, "atk_mod": 3, "def_mod": 0, "spd_mod": 1}
	]

# ============================================================
# ПРЕДЫСТОРИИ: ИФРИТ (10)
# ============================================================
static func _get_blaze_backstories() -> Array[Dictionary]:
	return [
		{"name": "Старый ифрит", "description": "Существует века.", "chance": 0.15, "hp_mod": 3, "atk_mod": 1, "def_mod": 1, "spd_mod": -1},
		{"name": "Молодой огонь", "description": "Быстрый, но неопытный.", "chance": 0.15, "hp_mod": -1, "atk_mod": 0, "def_mod": 0, "spd_mod": 2},
		{"name": "Огненный стрелок", "description": "Метко кидает огненные шары.", "chance": 0.1, "hp_mod": 0, "atk_mod": 2, "def_mod": 0, "spd_mod": 0},
		{"name": "Обычный ифрит", "description": "Стандартный.", "chance": 0.2, "hp_mod": 0, "atk_mod": 0, "def_mod": 0, "spd_mod": 0},
		{"name": "Вращающийся", "description": "Кружится, уклоняясь.", "chance": 0.1, "hp_mod": -1, "atk_mod": 0, "def_mod": 2, "spd_mod": 1},
		{"name": "Яростный", "description": "Атакует без остановки.", "chance": 0.1, "hp_mod": 1, "atk_mod": 2, "def_mod": -1, "spd_mod": 0},
		{"name": "Крепкий как уголь", "description": "Твёрдая оболочка.", "chance": 0.1, "hp_mod": 2, "atk_mod": 0, "def_mod": 2, "spd_mod": -1},
		{"name": "Командир крепости", "description": "Ведёт за собой пиглинов.", "chance": 0.05, "hp_mod": 2, "atk_mod": 1, "def_mod": 1, "spd_mod": 0},
		{"name": "Белое пламя", "description": "Очень горячий.", "chance": 0.05, "hp_mod": -2, "atk_mod": 3, "def_mod": 0, "spd_mod": 1},
		{"name": "Древний страж крепости", "description": "Охраняет веками.", "chance": 0.05, "hp_mod": 4, "atk_mod": 1, "def_mod": 2, "spd_mod": -2}
	]

# ============================================================
# ПРЕДЫСТОРИИ: ПИГЛИН (10)
# ============================================================
static func _get_piglin_backstories() -> Array[Dictionary]:
	return [
		{"name": "Торговец", "description": "Любит золото, торгуется.", "chance": 0.15, "hp_mod": 0, "atk_mod": 0, "def_mod": 1, "spd_mod": 1},
		{"name": "Воин крепости", "description": "Закалён в боях.", "chance": 0.15, "hp_mod": 2, "atk_mod": 1, "def_mod": 1, "spd_mod": 0},
		{"name": "Жадный", "description": "Набрасывается на золото.", "chance": 0.1, "hp_mod": 0, "atk_mod": 2, "def_mod": 0, "spd_mod": 0},
		{"name": "Обычный пиглин", "description": "Стандартный.", "chance": 0.2, "hp_mod": 0, "atk_mod": 0, "def_mod": 0, "spd_mod": 0},
		{"name": "Охотник", "description": "Выслеживает добычу.", "chance": 0.1, "hp_mod": 0, "atk_mod": 1, "def_mod": 0, "spd_mod": 2},
		{"name": "Бронированный", "description": "Носит золотую броню.", "chance": 0.1, "hp_mod": 1, "atk_mod": 0, "def_mod": 3, "spd_mod": -1},
		{"name": "Быстроногий", "description": "Бегает очень быстро.", "chance": 0.1, "hp_mod": -1, "atk_mod": 0, "def_mod": 0, "spd_mod": 3},
		{"name": "Бывший зомби-пиглин", "description": "Помнит прошлую жизнь.", "chance": 0.05, "hp_mod": 2, "atk_mod": 1, "def_mod": 1, "spd_mod": -1},
		{"name": "Капитан отряда", "description": "Командует другими.", "chance": 0.05, "hp_mod": 3, "atk_mod": 2, "def_mod": 1, "spd_mod": 0},
		{"name": "Хитрый", "description": "Избегает прямых боёв.", "chance": 0.05, "hp_mod": -1, "atk_mod": 0, "def_mod": 2, "spd_mod": 2}
	]

# ============================================================
# ПРЕДЫСТОРИИ: ВЕДЬМА (10)
# ============================================================
static func _get_witch_backstories() -> Array[Dictionary]:
	return [
		{"name": "Зельевар", "description": "Варит зелья постоянно.", "chance": 0.15, "hp_mod": 0, "atk_mod": 1, "def_mod": 0, "spd_mod": 1},
		{"name": "Отшельница", "description": "Живёт одна в болоте.", "chance": 0.15, "hp_mod": 2, "atk_mod": 0, "def_mod": 1, "spd_mod": -1},
		{"name": "Проклинающая", "description": "Её проклятия сильны.", "chance": 0.1, "hp_mod": 0, "atk_mod": 2, "def_mod": 0, "spd_mod": 0},
		{"name": "Обычная ведьма", "description": "Стандартная.", "chance": 0.2, "hp_mod": 0, "atk_mod": 0, "def_mod": 0, "spd_mod": 0},
		{"name": "Целительница тьмы", "description": "Лечит себя зельями.", "chance": 0.1, "hp_mod": 3, "atk_mod": 0, "def_mod": 0, "spd_mod": -1},
		{"name": "Быстрая колдунья", "description": "Увертлива в бою.", "chance": 0.1, "hp_mod": -1, "atk_mod": 0, "def_mod": 0, "spd_mod": 3},
		{"name": "Ядовитая", "description": "Все её зелья ядовиты.", "chance": 0.1, "hp_mod": 0, "atk_mod": 2, "def_mod": 0, "spd_mod": 0},
		{"name": "Древняя ведунья", "description": "Знает древнюю магию.", "chance": 0.05, "hp_mod": 2, "atk_mod": 2, "def_mod": 1, "spd_mod": -1},
		{"name": "Ученица", "description": "Ещё учится магии.", "chance": 0.05, "hp_mod": -2, "atk_mod": 1, "def_mod": 0, "spd_mod": 1},
		{"name": "Королева шабаша", "description": "Ведёт других ведьм.", "chance": 0.05, "hp_mod": 3, "atk_mod": 1, "def_mod": 2, "spd_mod": 0}
	]

# ============================================================
# ПРЕДЫСТОРИИ: ФАНТОМ (10)
# ============================================================
static func _get_phantom_backstories() -> Array[Dictionary]:
	return [
		{"name": "Ночной кошмар", "description": "Приходит к невыспавшимся.", "chance": 0.15, "hp_mod": 0, "atk_mod": 1, "def_mod": 0, "spd_mod": 2},
		{"name": "Призрак забытого", "description": "Почти невидим.", "chance": 0.15, "hp_mod": -2, "atk_mod": 0, "def_mod": 0, "spd_mod": 3},
		{"name": "Крепкий дух", "description": "Сложно убить.", "chance": 0.1, "hp_mod": 3, "atk_mod": 0, "def_mod": 1, "spd_mod": -1},
		{"name": "Обычный фантом", "description": "Стандартный.", "chance": 0.2, "hp_mod": 0, "atk_mod": 0, "def_mod": 0, "spd_mod": 0},
		{"name": "Быстрый как ветер", "description": "Летает очень быстро.", "chance": 0.1, "hp_mod": -1, "atk_mod": 0, "def_mod": 0, "spd_mod": 3},
		{"name": "Агрессивный", "description": "Атакует без остановки.", "chance": 0.1, "hp_mod": 0, "atk_mod": 2, "def_mod": 0, "spd_mod": 0},
		{"name": "Теневой", "description": "Скрывается в тенях.", "chance": 0.1, "hp_mod": 0, "atk_mod": 1, "def_mod": 1, "spd_mod": 1},
		{"name": "Древний дух", "description": "Существует века.", "chance": 0.05, "hp_mod": 3, "atk_mod": 1, "def_mod": 1, "spd_mod": 0},
		{"name": "Мстительный", "description": "Помнит обиды.", "chance": 0.05, "hp_mod": 1, "atk_mod": 2, "def_mod": 0, "spd_mod": 0},
		{"name": "Повелитель снов", "description": "Командует другими.", "chance": 0.05, "hp_mod": 2, "atk_mod": 2, "def_mod": 1, "spd_mod": 1}
	]

# ============================================================
# ПРЕДЫСТОРИИ: КОРОВА (10)
# ============================================================
static func _get_cow_backstories() -> Array[Dictionary]:
	return [
		{"name": "Спокойная", "description": "Медленно жуёт траву.", "chance": 0.15, "hp_mod": 1, "atk_mod": 0, "def_mod": 0, "spd_mod": -1},
		{"name": "Бодливая", "description": "Может ударить рогами.", "chance": 0.15, "hp_mod": 0, "atk_mod": 1, "def_mod": 0, "spd_mod": 0},
		{"name": "Молочная", "description": "Даёт много молока.", "chance": 0.1, "hp_mod": 2, "atk_mod": 0, "def_mod": 0, "spd_mod": -1},
		{"name": "Обычная корова", "description": "Стандартная.", "chance": 0.2, "hp_mod": 0, "atk_mod": 0, "def_mod": 0, "spd_mod": 0},
		{"name": "Быстрая", "description": "Бегает быстрее других.", "chance": 0.1, "hp_mod": -1, "atk_mod": 0, "def_mod": 0, "spd_mod": 2},
		{"name": "Толстая", "description": "Много весит.", "chance": 0.1, "hp_mod": 3, "atk_mod": 0, "def_mod": 1, "spd_mod": -2},
		{"name": "Пугливая", "description": "Боится всего.", "chance": 0.1, "hp_mod": -1, "atk_mod": 0, "def_mod": 0, "spd_mod": 1},
		{"name": "Старая", "description": "Живёт давно.", "chance": 0.05, "hp_mod": 2, "atk_mod": 0, "def_mod": 1, "spd_mod": -1},
		{"name": "Молодая", "description": "Полна энергии.", "chance": 0.05, "hp_mod": -1, "atk_mod": 0, "def_mod": 0, "spd_mod": 2},
		{"name": "Воожак стада", "description": "Ведёт за собой.", "chance": 0.05, "hp_mod": 2, "atk_mod": 1, "def_mod": 1, "spd_mod": 0}
	]

# ============================================================
# ПРЕДЫСТОРИИ: СВИНЬЯ (10)
# ============================================================
static func _get_pig_backstories() -> Array[Dictionary]:
	return [
		{"name": "Упитанная", "description": "Много ест.", "chance": 0.15, "hp_mod": 2, "atk_mod": 0, "def_mod": 0, "spd_mod": -1},
		{"name": "Шустрая", "description": "Быстро бегает.", "chance": 0.15, "hp_mod": -1, "atk_mod": 0, "def_mod": 0, "spd_mod": 2},
		{"name": "Грязная", "description": "Всегда в грязи.", "chance": 0.1, "hp_mod": 1, "atk_mod": 0, "def_mod": 1, "spd_mod": 0},
		{"name": "Обычная свинья", "description": "Стандартная.", "chance": 0.2, "hp_mod": 0, "atk_mod": 0, "def_mod": 0, "spd_mod": 0},
		{"name": "Любопытная", "description": "Сует нос везде.", "chance": 0.1, "hp_mod": 0, "atk_mod": 0, "def_mod": 0, "spd_mod": 1},
		{"name": "Ленивая", "description": "Почти не двигается.", "chance": 0.1, "hp_mod": 2, "atk_mod": 0, "def_mod": 0, "spd_mod": -2},
		{"name": "Пугливая", "description": "Убегает при опасности.", "chance": 0.1, "hp_mod": -1, "atk_mod": 0, "def_mod": 0, "spd_mod": 2},
		{"name": "Старая", "description": "Мудрая.", "chance": 0.05, "hp_mod": 2, "atk_mod": 0, "def_mod": 1, "spd_mod": -1},
		{"name": "Поросёнок", "description": "Маленькая.", "chance": 0.05, "hp_mod": -2, "atk_mod": 0, "def_mod": 0, "spd_mod": 2},
		{"name": "Вожак стада", "description": "Ведёт свиней.", "chance": 0.05, "hp_mod": 2, "atk_mod": 1, "def_mod": 1, "spd_mod": 0}
	]

# ============================================================
# ПРЕДЫСТОРИИ: КУРИЦА (10)
# ============================================================
static func _get_chicken_backstories() -> Array[Dictionary]:
	return [
		{"name": "Яркая", "description": "Красивые перья.", "chance": 0.15, "hp_mod": 0, "atk_mod": 0, "def_mod": 1, "spd_mod": 0},
		{"name": "Быстрая", "description": "Бегает очень быстро.", "chance": 0.15, "hp_mod": -1, "atk_mod": 0, "def_mod": 0, "spd_mod": 2},
		{"name": "Яичная", "description": "Несёт много яиц.", "chance": 0.1, "hp_mod": 1, "atk_mod": 0, "def_mod": 0, "spd_mod": -1},
		{"name": "Обычная курица", "description": "Стандартная.", "chance": 0.2, "hp_mod": 0, "atk_mod": 0, "def_mod": 0, "spd_mod": 0},
		{"name": "Пугливая", "description": "Боится всего.", "chance": 0.1, "hp_mod": -1, "atk_mod": 0, "def_mod": 0, "spd_mod": 2},
		{"name": "Толстая", "description": "Много весит.", "chance": 0.1, "hp_mod": 2, "atk_mod": 0, "def_mod": 0, "spd_mod": -1},
		{"name": "Петух", "description": "Гордый и громкий.", "chance": 0.1, "hp_mod": 0, "atk_mod": 1, "def_mod": 0, "spd_mod": 1},
		{"name": "Старая наседка", "description": "Высиживает яйца.", "chance": 0.05, "hp_mod": 1, "atk_mod": 0, "def_mod": 1, "spd_mod": -1},
		{"name": "Цыплёнок", "description": "Маленькая.", "chance": 0.05, "hp_mod": -2, "atk_mod": 0, "def_mod": 0, "spd_mod": 2},
		{"name": "Корова курятника", "description": "Главная.", "chance": 0.05, "hp_mod": 1, "atk_mod": 1, "def_mod": 1, "spd_mod": 0}
	]

# ============================================================
# ПРЕДЫСТОРИИ: ОВЦА (10)
# ============================================================
static func _get_sheep_backstories() -> Array[Dictionary]:
	return [
		{"name": "Пушистая", "description": "Много шерсти.", "chance": 0.15, "hp_mod": 1, "atk_mod": 0, "def_mod": 1, "spd_mod": -1},
		{"name": "Быстрая", "description": "Бегает быстро.", "chance": 0.15, "hp_mod": -1, "atk_mod": 0, "def_mod": 0, "spd_mod": 2},
		{"name": "Спокойная", "description": "Медленно жуёт.", "chance": 0.1, "hp_mod": 2, "atk_mod": 0, "def_mod": 0, "spd_mod": -1},
		{"name": "Обычная овца", "description": "Стандартная.", "chance": 0.2, "hp_mod": 0, "atk_mod": 0, "def_mod": 0, "spd_mod": 0},
		{"name": "Пугливая", "description": "Убегает при опасности.", "chance": 0.1, "hp_mod": -1, "atk_mod": 0, "def_mod": 0, "spd_mod": 2},
		{"name": "Толстая", "description": "Много весит.", "chance": 0.1, "hp_mod": 3, "atk_mod": 0, "def_mod": 1, "spd_mod": -2},
		{"name": "Бодливая", "description": "Может ударить.", "chance": 0.1, "hp_mod": 0, "atk_mod": 1, "def_mod": 0, "spd_mod": 0},
		{"name": "Старая", "description": "Мудрая.", "chance": 0.05, "hp_mod": 2, "atk_mod": 0, "def_mod": 1, "spd_mod": -1},
		{"name": "Ягнёнок", "description": "Маленькая.", "chance": 0.05, "hp_mod": -2, "atk_mod": 0, "def_mod": 0, "spd_mod": 2},
		{"name": "Вожак стада", "description": "Ведёт овец.", "chance": 0.05, "hp_mod": 2, "atk_mod": 1, "def_mod": 1, "spd_mod": 0}
	]

# ============================================================
# ПРЕДЫСТОРИИ: ЖЕЛЕЗНЫЙ ГОЛЕМ (10)
# ============================================================
static func _get_iron_golem_backstories() -> Array[Dictionary]:
	return [
		{"name": "Защитник деревни", "description": "Охраняет жителей.", "chance": 0.15, "hp_mod": 5, "atk_mod": 0, "def_mod": 1, "spd_mod": 0},
		{"name": "Старый голем", "description": "Существует века.", "chance": 0.15, "hp_mod": 10, "atk_mod": 1, "def_mod": 1, "spd_mod": -1},
		{"name": "Яростный", "description": "Атакует без остановки.", "chance": 0.1, "hp_mod": 0, "atk_mod": 3, "def_mod": 0, "spd_mod": 0},
		{"name": "Обычный голем", "description": "Стандартный.", "chance": 0.2, "hp_mod": 0, "atk_mod": 0, "def_mod": 0, "spd_mod": 0},
		{"name": "Быстрый", "description": "Двигается быстро для голема.", "chance": 0.1, "hp_mod": -5, "atk_mod": 0, "def_mod": 0, "spd_mod": 2},
		{"name": "Тяжёлый", "description": "Очень тяжёлый.", "chance": 0.1, "hp_mod": 10, "atk_mod": 0, "def_mod": 2, "spd_mod": -2},
		{"name": "Ржавый", "description": "Старая конструкция.", "chance": 0.1, "hp_mod": -5, "atk_mod": 1, "def_mod": -1, "spd_mod": 0},
		{"name": "Новый", "description": "Только что создан.", "chance": 0.05, "hp_mod": 5, "atk_mod": 1, "def_mod": 1, "spd_mod": 0},
		{"name": "Легендарный", "description": "Из чистого железа.", "chance": 0.05, "hp_mod": 15, "atk_mod": 2, "def_mod": 2, "spd_mod": 0},
		{"name": "Страж портала", "description": "Охраняет важные места.", "chance": 0.05, "hp_mod": 10, "atk_mod": 2, "def_mod": 2, "spd_mod": -1}
	]

# ============================================================
# ПРЕДЫСТОРИИ: ВАРДЕН (10)
# ============================================================
static func _get_warden_backstories() -> Array[Dictionary]:
	return [
		{"name": "Древний страж", "description": "Спит века.", "chance": 0.15, "hp_mod": 20, "atk_mod": 2, "def_mod": 1, "spd_mod": -1},
		{"name": "Голодный", "description": "Ищет жертв.", "chance": 0.15, "hp_mod": 0, "atk_mod": 5, "def_mod": 0, "spd_mod": 1},
		{"name": "Яростный", "description": "В ярости от шума.", "chance": 0.1, "hp_mod": 0, "atk_mod": 3, "def_mod": 0, "spd_mod": 1},
		{"name": "Обычный варден", "description": "Стандартный.", "chance": 0.2, "hp_mod": 0, "atk_mod": 0, "def_mod": 0, "spd_mod": 0},
		{"name": "Слепой охотник", "description": "Чует по звуку.", "chance": 0.1, "hp_mod": -10, "atk_mod": 3, "def_mod": 0, "spd_mod": 2},
		{"name": "Тяжёлый", "description": "Очень тяжёлый.", "chance": 0.1, "hp_mod": 20, "atk_mod": 0, "def_mod": 3, "spd_mod": -2},
		{"name": "Пробудившийся", "description": "Только что проснулся.", "chance": 0.1, "hp_mod": -5, "atk_mod": 2, "def_mod": 0, "spd_mod": 1},
		{"name": "Король глубин", "description": "Самый сильный.", "chance": 0.05, "hp_mod": 30, "atk_mod": 5, "def_mod": 2, "spd_mod": 0},
		{"name": "Старый как мир", "description": "Существует с начала времён.", "chance": 0.05, "hp_mod": 40, "atk_mod": 3, "def_mod": 3, "spd_mod": -2},
		{"name": "Проклятый скриптом", "description": "Связан со скрипом.", "chance": 0.05, "hp_mod": 10, "atk_mod": 4, "def_mod": 1, "spd_mod": 1}
	]

# ============================================================
# ПРЕДЫСТОРИИ: СКРИПУН (10)
# ============================================================
static func _get_sculk_crawler_backstories() -> Array[Dictionary]:
	return [
		{"name": "Быстрый ползун", "description": "Ползает очень быстро.", "chance": 0.15, "hp_mod": -5, "atk_mod": 0, "def_mod": 0, "spd_mod": 3},
		{"name": "Толстокожий", "description": "Твёрдая оболочка.", "chance": 0.15, "hp_mod": 5, "atk_mod": 0, "def_mod": 2, "spd_mod": -1},
		{"name": "Ядовитый", "description": "Его укус ядовит.", "chance": 0.1, "hp_mod": 0, "atk_mod": 2, "def_mod": 0, "spd_mod": 0},
		{"name": "Обычный скрипун", "description": "Стандартный.", "chance": 0.2, "hp_mod": 0, "atk_mod": 0, "def_mod": 0, "spd_mod": 0},
		{"name": "Большой", "description": "Огромных размеров.", "chance": 0.1, "hp_mod": 10, "atk_mod": 2, "def_mod": 1, "spd_mod": -2},
		{"name": "Маленький", "description": "Компактный.", "chance": 0.1, "hp_mod": -5, "atk_mod": 0, "def_mod": 0, "spd_mod": 3},
		{"name": "Агрессивный", "description": "Атакует без остановки.", "chance": 0.1, "hp_mod": 0, "atk_mod": 3, "def_mod": 0, "spd_mod": 1},
		{"name": "Древний", "description": "Существует века.", "chance": 0.05, "hp_mod": 10, "atk_mod": 2, "def_mod": 2, "spd_mod": 0},
		{"name": "Король скрипа", "description": "Командует другими.", "chance": 0.05, "hp_mod": 15, "atk_mod": 3, "def_mod": 2, "spd_mod": 0},
		{"name": "Теневой", "description": "Скрывается в тенях.", "chance": 0.05, "hp_mod": -3, "atk_mod": 2, "def_mod": 0, "spd_mod": 3}
	]

# ============================================================
# ПРЕДЫСТОРИИ: МАТЬ ПАУКОВ (10)
# ============================================================
static func _get_spider_mother_backstories() -> Array[Dictionary]:
	return [
		{"name": "Плодовитая", "description": "Призывает много детей.", "chance": 0.15, "hp_mod": 10, "atk_mod": 0, "def_mod": 0, "spd_mod": 0},
		{"name": "Ядовитая королева", "description": "Её яд смертелен.", "chance": 0.15, "hp_mod": 0, "atk_mod": 3, "def_mod": 0, "spd_mod": 0},
		{"name": "Толстокожая", "description": "Твёрдый панцирь.", "chance": 0.1, "hp_mod": 10, "atk_mod": 0, "def_mod": 2, "spd_mod": -1},
		{"name": "Обычная мать", "description": "Стандартная.", "chance": 0.2, "hp_mod": 0, "atk_mod": 0, "def_mod": 0, "spd_mod": 0},
		{"name": "Быстрая", "description": "Двигается быстро.", "chance": 0.1, "hp_mod": -5, "atk_mod": 0, "def_mod": 0, "spd_mod": 2},
		{"name": "Огромная", "description": "Гигантских размеров.", "chance": 0.1, "hp_mod": 20, "atk_mod": 2, "def_mod": 1, "spd_mod": -2},
		{"name": "Хитрая", "description": "Плетёт сложные сети.", "chance": 0.1, "hp_mod": 0, "atk_mod": 1, "def_mod": 2, "spd_mod": 1},
		{"name": "Древняя", "description": "Существует века.", "chance": 0.05, "hp_mod": 15, "atk_mod": 2, "def_mod": 2, "spd_mod": -1},
		{"name": "Королева улья", "description": "Командует всеми пауками.", "chance": 0.05, "hp_mod": 20, "atk_mod": 3, "def_mod": 2, "spd_mod": 0},
		{"name": "Проклятая", "description": "Несёт проклятие.", "chance": 0.05, "hp_mod": 5, "atk_mod": 4, "def_mod": 0, "spd_mod": 1}
	]

# ============================================================
# ПРЕДЫСТОРИИ: ГОЛЕМ-ХРАНИТЕЛЬ (10)
# ============================================================
static func _get_golem_guardian_backstories() -> Array[Dictionary]:
	return [
		{"name": "Страж дома", "description": "Охраняет Дом Голема.", "chance": 0.15, "hp_mod": 15, "atk_mod": 0, "def_mod": 2, "spd_mod": 0},
		{"name": "Яростный", "description": "Атакует без остановки.", "chance": 0.15, "hp_mod": 0, "atk_mod": 3, "def_mod": 0, "spd_mod": 1},
		{"name": "Крепкий", "description": "Очень крепкий.", "chance": 0.1, "hp_mod": 20, "atk_mod": 0, "def_mod": 3, "spd_mod": -1},
		{"name": "Обычный хранитель", "description": "Стандартный.", "chance": 0.2, "hp_mod": 0, "atk_mod": 0, "def_mod": 0, "spd_mod": 0},
		{"name": "Быстрый", "description": "Двигается быстро.", "chance": 0.1, "hp_mod": -10, "atk_mod": 0, "def_mod": 0, "spd_mod": 2},
		{"name": "Тяжёлый", "description": "Очень тяжёлый.", "chance": 0.1, "hp_mod": 25, "atk_mod": 0, "def_mod": 2, "spd_mod": -2},
		{"name": "Старый", "description": "Существует века.", "chance": 0.1, "hp_mod": 15, "atk_mod": 2, "def_mod": 1, "spd_mod": -1},
		{"name": "Новый", "description": "Только что пробудился.", "chance": 0.05, "hp_mod": 5, "atk_mod": 2, "def_mod": 1, "spd_mod": 1},
		{"name": "Легендарный", "description": "Из чистого изумруда.", "chance": 0.05, "hp_mod": 30, "atk_mod": 3, "def_mod": 3, "spd_mod": 0},
		{"name": "Пробуждённый", "description": "Проснулся от шума.", "chance": 0.05, "hp_mod": 10, "atk_mod": 3, "def_mod": 2, "spd_mod": 0}
	]

# ============================================================
# ПРЕДЫСТОРИИ: ДРАКОН КРАЯ (10)
# ============================================================
static func _get_ender_dragon_backstories() -> Array[Dictionary]:
	return [
		{"name": "Древний дракон", "description": "Существует с начала времён.", "chance": 0.15, "hp_mod": 50, "atk_mod": 5, "def_mod": 2, "spd_mod": 0},
		{"name": "Яростный", "description": "В ярости от вторжения.", "chance": 0.15, "hp_mod": 0, "atk_mod": 10, "def_mod": 0, "spd_mod": 1},
		{"name": "Крепкий", "description": "Чешуя твёрже обсидиана.", "chance": 0.1, "hp_mod": 30, "atk_mod": 0, "def_mod": 3, "spd_mod": -1},
		{"name": "Обычный дракон", "description": "Стандартный.", "chance": 0.2, "hp_mod": 0, "atk_mod": 0, "def_mod": 0, "spd_mod": 0},
		{"name": "Быстрый", "description": "Летает очень быстро.", "chance": 0.1, "hp_mod": -20, "atk_mod": 0, "def_mod": 0, "spd_mod": 3},
		{"name": "Огромный", "description": "Гигантских размеров.", "chance": 0.1, "hp_mod": 50, "atk_mod": 5, "def_mod": 2, "spd_mod": -2},
		{"name": "Дыхание тьмы", "description": "Его дыхание убивает.", "chance": 0.1, "hp_mod": 0, "atk_mod": 8, "def_mod": 0, "spd_mod": 0},
		{"name": "Молодой", "description": "Ещё не вырос.", "chance": 0.05, "hp_mod": -30, "atk_mod": 3, "def_mod": 0, "spd_mod": 2},
		{"name": "Король Края", "description": "Повелитель всего Края.", "chance": 0.05, "hp_mod": 80, "atk_mod": 10, "def_mod": 3, "spd_mod": 0},
		{"name": "Проклятый", "description": "Несёт проклятие Края.", "chance": 0.05, "hp_mod": 20, "atk_mod": 8, "def_mod": 2, "spd_mod": 1}
	]
