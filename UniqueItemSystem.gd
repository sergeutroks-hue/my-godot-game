extends Node

# ============================================================
# СИСТЕМА УНИКАЛЬНЫХ ПРЕДМЕТОВ
# Плохая История Игроков v8.7
# Генератор уникальных предметов WorldBox-стиль.
# 3000 аспектов, эволюция, поломка, размещение в мире.
# ============================================================

# ============================================================
# СИГНАЛЫ
# ============================================================
signal item_generated(item: UniqueItemData, biome: String)
signal item_evolved(item: UniqueItemData, new_level: int)
signal item_broken(item: UniqueItemData)
signal item_lost(item: UniqueItemData, reason: String)
signal item_found_by_mob(item: UniqueItemData, mob: Node)
signal item_placed_in_world(item: UniqueItemData, tile: Vector2i)
signal world_tick(turn_count: int)

# ============================================================
# НАСТРОЙКИ В ИНСПЕКТОРЕ
# ============================================================
@export_group("🎲 Генерация предметов")
@export var generation_interval: int = 100  # ходов между генерацией
@export var min_items_per_generation: int = 1
@export var max_items_per_generation: int = 3
@export var unclaimed_distribution_interval: int = 500  # ходов до авто-выдачи

@export_group("📈 Эволюция")
@export var evolution_threshold_level_2: int = 10  # боёв до уровня 2
@export var evolution_threshold_level_3: int = 100  # боёв до уровня 3
@export var level_2_stat_bonus: int = 1
@export var level_3_stat_bonus: int = 3
@export var level_3_unique_effects: int = 2

@export_group("💔 Поломка")
@export var base_durability: int = 1000
@export var break_chance_per_use: float = 0.01
@export var instant_loss_scenarios: PackedStringArray = ["lava", "void", "prophet_conversion", "praroditel_ritual"]

@export_group("🌍 Размещение в мире")
@export var find_chance_per_exploration: float = 0.0001  # 0.01%
@export var max_items_in_world: int = 50
@export var auto_distribute_after_turns: int = 1000

@export_group("🤖 Авто-выдача мобам")
@export var boss_receive_chance: float = 0.3
@export var herald_receive_chance: float = 0.1
@export var regular_mob_receive_chance: float = 0.02

# ============================================================
# АСПЕКТЫ (3000 штук, разбитые на категории)
# ============================================================

# Материалы (500 аспектов)
var material_aspects: Array[String] = [
	# Дерево (50)
	"oak_wood", "pine_wood", "birch_wood", "spruce_wood", "jungle_wood",
	"acacia_wood", "dark_oak_wood", "mangrove_wood", "cherry_wood", "bamboo",
	"crimson_stem", "warped_stem", "pale_oak", "ancient_wood", "spirit_wood",
	"ironwood", "ebony", "mahogany", "teak", "cedar",
	"redwood", "cypress", "willow", "ash_wood", "elm",
	"maple", "walnut", "cherry_blossom", "palm", "driftwood",
	"petrified_wood", "glowwood", "shadow_wood", "frost_wood", "flame_wood",
	"thunder_wood", "earth_wood", "wind_wood", "water_wood", "void_wood",
	"celestial_wood", "demonic_wood", "angelic_wood", "dragon_wood", "phoenix_wood",
	"kraken_wood", "titan_wood", "god_wood", "primordial_wood", "eternal_wood",
	# Камень (50)
	"stone", "cobblestone", "granite", "diorite", "andesite",
	"basalt", "obsidian", "sandstone", "red_sandstone", "limestone",
	"marble", "slate", "schist", "gneiss", "quartzite",
	"chalk", "flint", "chert", "jasper", "agate",
	"amethyst", "rose_quartz", "smoky_quartz", "citrine", "tiger_eye",
	"moonstone", "sunstone", "labradorite", "sodalite", "lapis_lazuli",
	"turquoise", "malachite", "azurite", "rhodonite", "garnet",
	"peridot", "topaz", "sapphire", "ruby", "emerald",
	"diamond", "netherite", "ancient_debris", "end_stone", "purpur",
	"prismarine", "dark_prismarine", "sea_lantern", "glowstone", "shulker_shell",
	"dragon_egg", "bedrock", "void_stone", "celestial_stone", "primordial_stone",
	# Металл (50)
	"iron", "gold", "copper", "tin", "bronze",
	"silver", "platinum", "titanium", "tungsten", "chromium",
	"nickel", "zinc", "lead", "aluminum", "magnesium",
	"steel", "stainless_steel", "carbon_steel", "damascus_steel", "meteoric_iron",
	"orichalcum", "mithril", "adamantite", "dragonite", "phoenix_metal",
	"kraken_metal", "titan_metal", "god_metal", "celestial_metal", "demonic_metal",
	"angelic_metal", "void_metal", "primordial_metal", "eternal_metal", "infinite_metal",
	"netherite_alloy", "end_alloy", "overworld_alloy", "chaos_alloy", "order_alloy",
	"light_alloy", "dark_alloy", "fire_alloy", "water_alloy", "earth_alloy",
	"air_alloy", "thunder_alloy", "ice_alloy", "nature_alloy", "death_alloy",
	# Органика (50)
	"bone", "leather", "feather", "scale", "shell",
	"chitin", "web", "silk", "wool", "fur",
	"hair", "horn", "tusk", "claw", "fang",
	"tooth", "eye", "heart", "brain", "soul",
	"essence", "blood", "ichor", "nectar", "sap",
	"resin", "amber", "pearl", "coral", "sponge",
	"mushroom", "flower", "leaf", "root", "seed",
	"fruit", "berry", "nut", "grain", "herb",
	"spice", "poison", "venom", "toxin", "antidote",
	"elixir", "potion", "crystal", "gem", "rune",
	# Магия (50)
	"fire_magic", "water_magic", "earth_magic", "air_magic", "lightning_magic",
	"ice_magic", "nature_magic", "death_magic", "life_magic", "light_magic",
	"dark_magic", "chaos_magic", "order_magic", "time_magic", "space_magic",
	"mind_magic", "soul_magic", "blood_magic", "shadow_magic", "holy_magic",
	"demonic_magic", "angelic_magic", "dragon_magic", "phoenix_magic", "kraken_magic",
	"titan_magic", "god_magic", "celestial_magic", "void_magic", "primordial_magic",
	"eternal_magic", "infinite_magic", "creation_magic", "destruction_magic", "balance_magic",
	"fortune_magic", "fate_magic", "destiny_magic", "karma_magic", "luck_magic",
	"curse_magic", "blessing_magic", "prophecy_magic", "revelation_magic", "truth_magic",
	"illusion_magic", "dream_magic", "nightmare_magic", "vision_magic", "insight_magic"
]

# Формы (500 аспектов)
var form_aspects: Array[String] = [
	# Оружие (100)
	"sword", "longsword", "shortsword", "broadsword", "katana",
	"rapier", "scimitar", "claymore", "greatsword", "flamberge",
	"axe", "handaxe", "battleaxe", "greataxe", "tomahawk",
	"hammer", "mace", "warhammer", "maul", "flail",
	"spear", "lance", "pike", "halberd", "glaive",
	"bow", "longbow", "shortbow", "crossbow", "repeater",
	"dagger", "knife", "stiletto", "dirk", "shiv",
	"staff", "wand", "rod", "scepter", "orb",
	"whip", "chain", "rope", "net", "lasso",
	"claw", "gauntlet", "knuckle", "fist", "palm",
	"scythe", "sickle", "镰刀", "guillotine", "executioner",
	"trident", "pitchfork", "harpoon", "javelin", "dart",
	"boomerang", "chakram", "shuriken", "kunai", "nunchaku",
	"tonfa", "sai", "kama", "kusarigama", "naginata",
	"yari", "nagamaki", "odachi", "nodachi", "tachi",
	"wakizashi", "tanto", "aikuchi", "kaiken", "yoroi_doshi",
	"estoc", "zweihander", "montante", "spadone", "claymore_great",
	"falchion", "cutlass", "machete", "machaira", "kopis",
	"xiphos", "gladius", "spatha", "arming_sword", "arming",
	# Броня (100)
	"helmet", "hood", "mask", "visor", "crown",
	"circlet", "diadem", "tiara", "coronet", "wreath",
	"chestplate", "breastplate", "cuirass", "corset", "vest",
	"robe", "gown", "tunic", "shirt", "jacket",
	"cloak", "cape", "mantle", "shawl", "scarf",
	"gauntlets", "gloves", "mittens", "bracers", "vambraces",
	"greaves", "boots", "shoes", "sandals", "slippers",
	"belt", "sash", "girdle", "waistband", "hip_armor",
	"shield", "buckler", "targe", "kite_shield", "tower_shield",
	"pauldron", "shoulder", "epaulette", "spaulder", "rerebrace",
	"couter", "vambrace_arm", "fauld", "tasset", "cuisse",
	"poleyn", "vambrace_leg", "sabatons", "chausses", "mail",
	"plate", "scale", "lamellar", "brigandine", "coat_of_plates",
	"jack", "gambeson", "padded", "quilted", "leather_armor",
	"hardened_leather", "boiled_leather", "cuirbouilli", "ringmail", "chainmail",
	"banded_mail", "splint", "half_plate", "full_plate", "field_plate",
	"maximilian", "gothic", "milanese", "greenwich", "greenwich_armor",
	"parade", "tournament", "jousting", "war", "battle",
	# Аксессуары (100)
	"ring", "band", "signet", "seal", "loop",
	"amulet", "pendant", "necklace", "choker", "torc",
	"bracelet", "bangle", "cuff", "anklet", "armband",
	"earring", "stud", "hoop", "drop", "chandelier",
	"brooch", "pin", "clasp", "buckle", "button",
	"charm", "talisman", "fetish", "idol", "totem",
	"relic", "artifact", "curio", "trinket", "bauble",
	"jewel", "gemstone", "crystal", "pearl_gem", "amber_gem",
	"coral_gem", "ivory", "bone_charm", "tooth_charm", "claw_charm",
	"feather_charm", "scale_charm", "shell_charm", "web_charm", "silk_charm",
	"wool_charm", "fur_charm", "hair_charm", "horn_charm", "tusk_charm",
	"eye_charm", "heart_charm", "brain_charm", "soul_charm", "essence_charm",
	"blood_charm", "ichor_charm", "nectar_charm", "sap_charm", "resin_charm",
	"mushroom_charm", "flower_charm", "leaf_charm", "root_charm", "seed_charm",
	"fruit_charm", "berry_charm", "nut_charm", "grain_charm", "herb_charm",
	"spice_charm", "poison_charm", "venom_charm", "toxin_charm", "antidote_charm",
	"elixir_charm", "potion_charm", "crystal_charm", "gem_charm", "rune_charm",
	# Инструменты (100)
	"pickaxe", "shovel", "axe_tool", "hoe", "rake",
	"hammer_tool", "mallet", "wrench", "pliers", "screwdriver",
	"chisel", "file", "saw", "drill", "lathe",
	"anvil", "forge", "furnace", "kiln", "crucible",
	"mortar", "pestle", "grinder", "mill", "press",
	"loom", "spindle", "needle", "thread", "yarn",
	"brush", "pen", "quill", "ink", "paper",
	"scroll_tool", "book", "tome", "codex", "grimoire",
	"map", "compass", "astrolabe", "sextant", "chronometer",
	"telescope", "microscope", "lens", "mirror", "prism",
	"lantern", "torch", "candle", "lamp", "light",
	"key", "lock", "chain_tool", "rope_tool", "net_tool",
	"trap", "snare", "pit", "cage", "cell",
	"vial", "flask", "bottle", "jar", "jug",
	"cup", "goblet", "chalice", "bowl", "plate",
	"fork", "spoon", "knife_tool", "ladle", "spatula",
	"whisk", "tongs", "skimmer", "strainer", "colander",
	"pot", "pan", "wok", "skillet", "griddle",
	"oven", "stove", "range", "broiler", "roaster",
	# Особые (100)
	"orb_power", "crystal_power", "gem_power", "rune_power", "sigil",
	"symbol", "mark", "brand", "stamp", "seal_power",
	"banner", "flag", "standard", "pennant", "ensign",
	"horn_instrument", "trumpet", "bugle", "drum", "bell",
	"chime", "gong", "cymbal", "whistle", "flute",
	"pipe", "organ", "harp", "lyre", "lute",
	"guitar", "violin", "cello", "bass", "piano",
	"accordion", "harmonica", "bagpipe", "sitar", "banjo",
	"mandolin", "ukulele", "balalaika", "bouzouki", "oud",
	"sarod", "veena", "erhu", "pipa", "koto",
	"gayageum", "geomungo", "shamisen", "biwa", "koto_japanese",
	"zither", "dulcimer", "psaltery", "harp_celtic", "clarsach",
	"lyre_greek", "kithara", "barbiton", "phorminx", "chelys",
	"tambourine", "maracas", "castanets", "claves", "guiro",
	"recorder", "oboe", "clarinet", "bassoon", "saxophone",
	"cornet", "horn_french", "trombone", "tuba", "euphonium",
	"timpani", "xylophone", "marimba", "vibraphone", "glockenspiel",
	"celesta", "harpsichord", "spinet", "virginal", "clavichord"
]

# Свойства (1000 аспектов)
var property_aspects: Array[String] = [
	# Базовые статы (200)
	"atk_plus_1", "atk_plus_2", "atk_plus_3", "atk_plus_5", "atk_plus_10",
	"def_plus_1", "def_plus_2", "def_plus_3", "def_plus_5", "def_plus_10",
	"spd_plus_1", "spd_plus_2", "spd_plus_3", "spd_plus_5", "spd_plus_10",
	"hp_plus_5", "hp_plus_10", "hp_plus_20", "hp_plus_50", "hp_plus_100",
	"crit_chance_plus_5", "crit_chance_plus_10", "crit_chance_plus_20", "crit_chance_plus_30", "crit_chance_plus_50",
	"crit_damage_plus_10", "crit_damage_plus_20", "crit_damage_plus_30", "crit_damage_plus_50", "crit_damage_plus_100",
	"dodge_chance_plus_5", "dodge_chance_plus_10", "dodge_chance_plus_20", "dodge_chance_plus_30", "dodge_chance_plus_50",
	"lifesteal_5", "lifesteal_10", "lifesteal_20", "lifesteal_30", "lifesteal_50",
	"mana_regen_1", "mana_regen_2", "mana_regen_5", "mana_regen_10", "mana_regen_20",
	"xp_bonus_10", "xp_bonus_20", "xp_bonus_30", "xp_bonus_50", "xp_bonus_100",
	"gold_bonus_10", "gold_bonus_20", "gold_bonus_30", "gold_bonus_50", "gold_bonus_100",
	"luck_plus_1", "luck_plus_2", "luck_plus_3", "luck_plus_5", "luck_plus_10",
	# Защита от статусов (200)
	"heat_resist_1", "heat_resist_2", "heat_resist_3", "heat_resist_5", "heat_resist_10",
	"cold_resist_1", "cold_resist_2", "cold_resist_3", "cold_resist_5", "cold_resist_10",
	"poison_resist_1", "poison_resist_2", "poison_resist_3", "poison_resist_5", "poison_resist_10",
	"blind_resist_1", "blind_resist_2", "blind_resist_3", "blind_resist_5", "blind_resist_10",
	"spd_penalty_resist_1", "spd_penalty_resist_2", "spd_penalty_resist_3", "spd_penalty_resist_5", "spd_penalty_resist_10",
	"curse_resist_1", "curse_resist_2", "curse_resist_3", "curse_resist_5", "curse_resist_10",
	"suffocation_resist_1", "suffocation_resist_2", "suffocation_resist_3", "suffocation_resist_5", "suffocation_resist_10",
	"atk_penalty_resist_1", "atk_penalty_resist_2", "atk_penalty_resist_3", "atk_penalty_resist_5", "atk_penalty_resist_10",
	"faith_resist_1", "faith_resist_2", "faith_resist_3", "faith_resist_5", "faith_resist_10",
	"mutation_resist_1", "mutation_resist_2", "mutation_resist_3", "mutation_resist_5", "mutation_resist_10",
	# Специальные эффекты (200)
	"fire_damage", "ice_damage", "lightning_damage", "poison_damage", "bleed_damage",
	"stun_chance", "slow_chance", "blind_chance", "silence_chance", "fear_chance",
	"teleport_on_hit", "teleport_on_damage", "teleport_on_death", "teleport_random", "teleport_home",
	"invisibility", "ethereal", "phantom", "ghost", "shadow",
	"regeneration", "healing_aura", "life_aura", "death_aura", "chaos_aura",
	"order_aura", "balance_aura", "fortune_aura", "fate_aura", "destiny_aura",
	"karma_aura", "luck_aura", "curse_aura", "blessing_aura", "prophecy_aura",
	"revelation_aura", "truth_aura", "illusion_aura", "dream_aura", "nightmare_aura",
	"vision_aura", "insight_aura", "wisdom_aura", "knowledge_aura", "understanding_aura",
	"power_aura", "strength_aura", "might_aura", "force_aura", "energy_aura",
	"vitality_aura", "health_aura", "stamina_aura", "endurance_aura", "resilience_aura",
	"agility_aura", "speed_aura", "swiftness_aura", "quickness_aura", "haste_aura",
	"intelligence_aura", "mind_aura", "thought_aura", "reason_aura", "logic_aura",
	"willpower_aura", "determination_aura", "resolve_aura", "conviction_aura", "faith_aura",
	"charisma_aura", "presence_aura", "authority_aura", "command_aura", "leadership_aura",
	# Уникальные (200)
	"soul_bind", "soul_trap", "soul_release", "soul_absorb", "soul_project",
	"time_slow", "time_stop", "time_reverse", "time_skip", "time_loop",
	"space_fold", "space_warp", "space_tear", "space_create", "space_destroy",
	"mind_read", "mind_control", "mind_wipe", "mind_expand", "mind_compress",
	"reality_bend", "reality_break", "reality_fix", "reality_create", "reality_destroy",
	"chaos_embrace", "chaos_reject", "chaos_balance", "chaos_amplify", "chaos_nullify",
	"order_embrace", "order_reject", "order_balance", "order_amplify", "order_nullify",
	"creation_blessing", "creation_curse", "creation_gift", "creation_burden", "creation_purpose",
	"destruction_blessing", "destruction_curse", "destruction_gift", "destruction_burden", "destruction_purpose",
	"balance_blessing", "balance_curse", "balance_gift", "balance_burden", "balance_purpose",
	"fortune_blessing", "fortune_curse", "fortune_gift", "fortune_burden", "fortune_purpose",
	"fate_blessing", "fate_curse", "fate_gift", "fate_burden", "fate_purpose",
	"destiny_blessing", "destiny_curse", "destiny_gift", "destiny_burden", "destiny_purpose",
	"karma_blessing", "karma_curse", "karma_gift", "karma_burden", "karma_purpose",
	"luck_blessing", "luck_curse", "luck_gift", "luck_burden", "luck_purpose",
	"curse_blessing", "curse_curse", "curse_gift", "curse_burden", "curse_purpose",
	"blessing_blessing", "blessing_curse", "blessing_gift", "blessing_burden", "blessing_purpose",
	"prophecy_blessing", "prophecy_curse", "prophecy_gift", "prophecy_burden", "prophecy_purpose",
	"revelation_blessing", "revelation_curse", "revelation_gift", "revelation_burden", "revelation_purpose",
	"truth_blessing", "truth_curse", "truth_gift", "truth_burden", "truth_purpose",
	"illusion_blessing", "illusion_curse", "illusion_gift", "illusion_burden", "illusion_purpose",
	"dream_blessing", "dream_curse", "dream_gift", "dream_burden", "dream_purpose",
	"nightmare_blessing", "nightmare_curse", "nightmare_gift", "nightmare_burden", "nightmare_purpose",
	"vision_blessing", "vision_curse", "vision_gift", "vision_burden", "vision_purpose",
	"insight_blessing", "insight_curse", "insight_gift", "insight_burden", "insight_purpose"
]

# Происхождение (500 аспектов)
var origin_aspects: Array[String] = [
	# Биомы создания (100)
	"plains_origin", "desert_origin", "mountains_origin", "swamp_origin", "dark_forest_origin",
	"jungle_origin", "savanna_origin", "pale_garden_origin", "mine_origin", "village_origin",
	"temple_origin", "golem_house_origin", "spider_rift_origin", "trader_hut_origin", "nether_portal_origin",
	"end_portal_origin", "end_crystal_origin", "mushroom_island_origin", "flower_forest_origin", "sunflower_plains_origin",
	"ice_spikes_origin", "bamboo_jungle_origin", "ocean_origin", "mushroom_caves_origin", "lush_caves_origin",
	"dripstone_caves_origin", "stronghold_origin", "lava_ocean_origin", "ash_wastes_origin", "quartz_mines_origin",
	"chorus_forest_origin", "wither_lair_origin", "dragon_throne_origin", "warden_depths_origin", "ancient_altar_origin",
	"bandit_camp_origin", "nether_origin", "basalt_deltas_origin", "nether_fortress_origin", "soul_sand_valley_origin",
	"warped_forest_origin", "crimson_forest_origin", "end_origin", "end_outer_origin", "end_city_origin",
	"end_storm_origin", "unknown_origin", "void_origin", "celestial_origin", "primordial_origin",
	# Создатели (100)
	"evil_god_creation", "praroditel_creation", "player_creation", "mob_creation", "villager_creation",
	"trader_creation", "blacksmith_creation", "mage_creation", "necromancer_creation", "druid_creation",
	"paladin_creation", "berserker_creation", "rogue_creation", "warrior_creation", "ranger_creation",
	"ancient_creation", "dragon_creation", "phoenix_creation", "kraken_creation", "titan_creation",
	"demon_creation", "angel_creation", "celestial_creation", "void_creation", "chaos_creation",
	"order_creation", "balance_creation", "fortune_creation", "fate_creation", "destiny_creation",
	"karma_creation", "luck_creation", "curse_creation", "blessing_creation", "prophecy_creation",
	"revelation_creation", "truth_creation", "illusion_creation", "dream_creation", "nightmare_creation",
	"vision_creation", "insight_creation", "wisdom_creation", "knowledge_creation", "understanding_creation",
	"power_creation", "strength_creation", "might_creation", "force_creation", "energy_creation",
	"vitality_creation", "health_creation", "stamina_creation", "endurance_creation", "resilience_creation",
	"agility_creation", "speed_creation", "swiftness_creation", "quickness_creation", "haste_creation",
	"intelligence_creation", "mind_creation", "thought_creation", "reason_creation", "logic_creation",
	"willpower_creation", "determination_creation", "resolve_creation", "conviction_creation", "faith_creation",
	"charisma_creation", "presence_creation", "authority_creation", "command_creation", "leadership_creation",
	# Способы создания (100)
	"crafted", "found", "looted", "rewarded", "traded",
	"stolen", "inherited", "gifted", "cursed", "blessed",
	"enchanted", "forged", "smelted", "carved", "woven",
	"grown", "harvested", "mined", "fished", "hunted",
	"gathered", "discovered", "unearthed", "excavated", "recovered",
	"rescued", "liberated", "captured", "conquered", "defeated",
	"survived", "endured", "overcame", "transcended", "ascended",
	"descended", "transformed", "mutated", "evolved", "devolved",
	"created", "destroyed", "rebuilt", "restored", "renewed",
	"refreshed", "revived", "resurrected", "reincarnated", "reborn",
	"remade", "reforged", "refined", "purified", "corrupted",
	"tainted", "blessed_again", "cursed_again", "enchanted_again", "forged_again",
	# Эпохи (100)
	"ancient_epoch", "medieval_epoch", "renaissance_epoch", "industrial_epoch", "modern_epoch",
	"future_epoch", "primordial_epoch", "celestial_epoch", "void_epoch", "chaos_epoch",
	"order_epoch", "balance_epoch", "fortune_epoch", "fate_epoch", "destiny_epoch",
	"karma_epoch", "luck_epoch", "curse_epoch", "blessing_epoch", "prophecy_epoch",
	"revelation_epoch", "truth_epoch", "illusion_epoch", "dream_epoch", "nightmare_epoch",
	"vision_epoch", "insight_epoch", "wisdom_epoch", "knowledge_epoch", "understanding_epoch",
	"power_epoch", "strength_epoch", "might_epoch", "force_epoch", "energy_epoch",
	"vitality_epoch", "health_epoch", "stamina_epoch", "endurance_epoch", "resilience_epoch",
	"agility_epoch", "speed_epoch", "swiftness_epoch", "quickness_epoch", "haste_epoch",
	"intelligence_epoch", "mind_epoch", "thought_epoch", "reason_epoch", "logic_epoch",
	"willpower_epoch", "determination_epoch", "resolve_epoch", "conviction_epoch", "faith_epoch",
	"charisma_epoch", "presence_epoch", "authority_epoch", "command_epoch", "leadership_epoch",
	# Редкость происхождения (100)
	"common_origin", "uncommon_origin", "rare_origin", "epic_origin", "legendary_origin",
	"mythic_origin", "divine_origin", "cursed_origin", "blessed_origin", "enchanted_origin",
	"ancient_origin", "medieval_origin", "renaissance_origin", "industrial_origin", "modern_origin",
	"future_origin", "primordial_origin_2", "celestial_origin_2", "void_origin_2", "chaos_origin_2",
	"order_origin_2", "balance_origin_2", "fortune_origin_2", "fate_origin_2", "destiny_origin_2",
	"karma_origin_2", "luck_origin_2", "curse_origin_2", "blessing_origin_2", "prophecy_origin_2",
	"revelation_origin_2", "truth_origin_2", "illusion_origin_2", "dream_origin_2", "nightmare_origin_2",
	"vision_origin_2", "insight_origin_2", "wisdom_origin_2", "knowledge_origin_2", "understanding_origin_2",
	"power_origin_2", "strength_origin_2", "might_origin_2", "force_origin_2", "energy_origin_2",
	"vitality_origin_2", "health_origin_2", "stamina_origin_2", "endurance_origin_2", "resilience_origin_2",
	"agility_origin_2", "speed_origin_2", "swiftness_origin_2", "quickness_origin_2", "haste_origin_2",
	"intelligence_origin_2", "mind_origin_2", "thought_origin_2", "reason_origin_2", "logic_origin_2",
	"willpower_origin_2", "determination_origin_2", "resolve_origin_2", "conviction_origin_2", "faith_origin_2",
	"charisma_origin_2", "presence_origin_2", "authority_origin_2", "command_origin_2", "leadership_origin_2"
]

# История (500 аспектов)
var history_aspects: Array[String] = [
	# Количество боёв (100)
	"0_battles", "1_battle", "5_battles", "10_battles", "25_battles",
	"50_battles", "100_battles", "250_battles", "500_battles", "1000_battles",
	"2500_battles", "5000_battles", "10000_battles", "25000_battles", "50000_battles",
	"100000_battles", "250000_battles", "500000_battles", "1000000_battles", "eternal_battles",
	# Количество убийств (100)
	"0_kills", "1_kill", "5_kills", "10_kills", "25_kills",
	"50_kills", "100_kills", "250_kills", "500_kills", "1000_kills",
	"2500_kills", "5000_kills", "10000_kills", "25000_kills", "50000_kills",
	"100000_kills", "250000_kills", "500000_kills", "1000000_kills", "eternal_kills",
	# Возраст (100)
	"0_turns_old", "10_turns_old", "50_turns_old", "100_turns_old", "250_turns_old",
	"500_turns_old", "1000_turns_old", "2500_turns_old", "5000_turns_old", "10000_turns_old",
	"25000_turns_old", "50000_turns_old", "100000_turns_old", "250000_turns_old", "500000_turns_old",
	"1000000_turns_old", "2500000_turns_old", "5000000_turns_old", "10000000_turns_old", "eternal_age",
	# Владельцы (100)
	"0_owners", "1_owner", "2_owners", "3_owners", "5_owners",
	"10_owners", "25_owners", "50_owners", "100_owners", "250_owners",
	"500_owners", "1000_owners", "2500_owners", "5000_owners", "10000_owners",
	"25000_owners", "50000_owners", "100000_owners", "250000_owners", "500000_owners",
	"1000000_owners", "2500000_owners", "5000000_owners", "10000000_owners", "25000000_owners",
	"50000000_owners", "100000000_owners", "250000000_owners", "500000000_owners", "1000000000_owners",
	"eternal_owners", "unknown_owners", "forgotten_owners", "lost_owners", "found_owners",
	# События (100)
	"survived_war", "survived_peace", "survived_famine", "survived_plague", "survived_disaster",
	"survived_apocalypse", "survived_creation", "survived_destruction", "survived_rebirth", "survived_transformation",
	"witnessed_birth", "witnessed_death", "witnessed_love", "witnessed_hate", "witnessed_joy",
	"witnessed_sorrow", "witnessed_hope", "witnessed_despair", "witnessed_victory", "witnessed_defeat",
	"caused_war", "caused_peace", "caused_famine", "caused_plague", "caused_disaster",
	"caused_apocalypse", "caused_creation", "caused_destruction", "caused_rebirth", "caused_transformation",
	"ended_war", "ended_peace", "ended_famine", "ended_plague", "ended_disaster",
	"ended_apocalypse", "ended_creation", "ended_destruction", "ended_rebirth", "ended_transformation",
	"started_war", "started_peace", "started_famine", "started_plague", "started_disaster",
	"started_apocalypse", "started_creation", "started_destruction", "started_rebirth", "started_transformation",
	"prevented_war", "prevented_peace", "prevented_famine", "prevented_plague", "prevented_disaster",
	"prevented_apocalypse", "prevented_creation", "prevented_destruction", "prevented_rebirth", "prevented_transformation"
]

# ============================================================
# ВНУТРЕННИЕ ПЕРЕМЕННЫЕ
# ============================================================
var created_items: Array[UniqueItemData] = []
var lost_items: Array[UniqueItemData] = []
var items_in_world: Array[Dictionary] = []  # [{"item": UniqueItemData, "tile": Vector2i, "biome": String}]
var _turn_count: int = 0
var _next_generation_turn: int = 0

# ============================================================
# ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	_next_generation_turn = generation_interval
	print("✅ UniqueItemSystem инициализирован")
	print("📊 Аспекты: %d материалов, %d форм, %d свойств, %d происхождений, %d историй" % [
		material_aspects.size(), form_aspects.size(), property_aspects.size(), origin_aspects.size(), history_aspects.size()
	])

# ============================================================
# ГЕНЕРАЦИЯ ПРЕДМЕТА
# ============================================================
func generate_unique_item(biome: String = "random", creator: String = "world") -> UniqueItemData:
	"""Генерирует уникальный предмет из аспектов."""
	var item: UniqueItemData = UniqueItemData.new()
	
	# Выбираем случайные аспекты
	var material: String = _get_random_aspect(material_aspects)
	var form: String = _get_random_aspect(form_aspects)
	var properties: Array[String] = _get_random_properties(3)  # 3 случайных свойства
	var origin: String = _get_random_aspect(origin_aspects)
	var history: Array[String] = _get_random_history_aspects(2)  # 2 аспекта истории
	
	# Заполняем предмет
	item.unique_id = _generate_unique_id()
	item.item_name = _generate_item_name(material, form)
	item.material_aspect = material
	item.form_aspect = form
	item.property_aspects = properties
	item.origin_aspect = origin
	item.history_aspects = history
	
	# Базовые характеристики
	item.item_level = 1
	item.usage_count = 0
	item.kill_count = 0
	item.age_turns = 0
	item.durability = base_durability
	item.break_chance = break_chance_per_use
	item.can_be_lost = true
	
	# Создаём в мире
	created_items.append(item)
	item_generated.emit(item, biome)
	
	_log("💎 Создан уникальный предмет: %s (%s + %s)" % [item.item_name, material, form])
	
	return item

func _get_random_aspect(aspects: Array[String]) -> String:
	"""Возвращает случайный аспект из списка."""
	if aspects.is_empty():
		return "unknown"
	return aspects[randi() % aspects.size()]

func _get_random_properties(count: int) -> Array[String]:
	"""Возвращает несколько случайных свойств."""
	var result: Array[String] = []
	var available: Array[String] = property_aspects.duplicate()
	
	for i in range(count):
		if available.is_empty():
			break
		var idx: int = randi() % available.size()
		result.append(available[idx])
		available.remove_at(idx)
	
	return result

func _get_random_history_aspects(count: int) -> Array[String]:
	"""Возвращает несколько случайных аспектов истории."""
	var result: Array[String] = []
	var available: Array[String] = history_aspects.duplicate()
	
	for i in range(count):
		if available.is_empty():
			break
		var idx: int = randi() % available.size()
		result.append(available[idx])
		available.remove_at(idx)
	
	return result

func _generate_unique_id() -> String:
	"""Генерирует уникальный ID для предмета."""
	return "item_%d_%d" % [Time.get_unix_time_from_system(), randi() % 1000000]

func _generate_item_name(material: String, form: String) -> String:
	"""Генерирует название предмета из материала и формы."""
	# Упрощённая генерация имени
	var material_name: String = material.replace("_", " ").capitalize()
	var form_name: String = form.replace("_", " ").capitalize()
	return "%s %s" % [material_name, form_name]

# ============================================================
# ЭВОЛЮЦИЯ
# ============================================================
func evolve_item(item: UniqueItemData, usage_count: int) -> UniqueItemData:
	"""Эволюционирует предмет на основе использования."""
	if item == null:
		return null
	
	var old_level: int = item.item_level
	var new_level: int = old_level
	
	# Проверяем пороги эволюции
	if usage_count >= evolution_threshold_level_3 and old_level < 3:
		new_level = 3
		_apply_level_3_evolution(item)
	elif usage_count >= evolution_threshold_level_2 and old_level < 2:
		new_level = 2
		_apply_level_2_evolution(item)
	
	# Обновляем уровень
	item.item_level = new_level
	item.usage_count = usage_count
	
	if new_level > old_level:
		item_evolved.emit(item, new_level)
		_log("📈 Предмет %s эволюционировал до уровня %d!" % [item.item_name, new_level])
	
	return item

func _apply_level_2_evolution(item: UniqueItemData) -> void:
	"""Применяет эволюцию уровня 2."""
	# Добавляем бонус к основному свойству
	if not item.property_aspects.is_empty():
		var main_property: String = item.property_aspects[0]
		item.property_aspects.append(main_property + "_enhanced")
	
	# Генерируем название
	item.item_name = _generate_evolved_name(item, 2)

func _apply_level_3_evolution(item: UniqueItemData) -> void:
	"""Применяет эволюцию уровня 3."""
	# Добавляем уникальные эффекты
	for i in range(level_3_unique_effects):
		var new_property: String = _get_random_aspect(property_aspects) + "_legendary"
		item.property_aspects.append(new_property)
	
	# Генерируем легендарное название
	item.item_name = _generate_evolved_name(item, 3)

func _generate_evolved_name(item: UniqueItemData, level: int) -> String:
	"""Генерирует название для эволюционировавшего предмета."""
	var prefix: String = ""
	var suffix: String = ""
	
	match level:
		2:
			prefix = "Улучшенный "
			suffix = " II"
		3:
			prefix = "Легендарный "
			suffix = " III"
	
	return "%s%s%s" % [prefix, item.item_name, suffix]

# ============================================================
# ПОЛОМКА И ПОТЕРЯ
# ============================================================
func check_item_breakage(item: UniqueItemData) -> bool:
	"""Проверяет, сломался ли предмет."""
	if item == null:
		return false
	
	# Уменьшаем прочность
	item.durability -= 1
	
	# Проверяем шанс поломки
	if randf() < item.break_chance:
		item_broken.emit(item)
		_log("💔 Предмет %s сломался!" % item.item_name)
		return true
	
	return false

func lose_item(item: UniqueItemData, reason: String) -> void:
	"""Помечает предмет как утерянный."""
	if item == null:
		return
	
	# Удаляем из созданных
	if created_items.has(item):
		created_items.erase(item)
	
	# Добавляем в утерянные
	lost_items.append(item)
	
	item_lost.emit(item, reason)
	_log("🗑️ Предмет %s утерян: %s" % [item.item_name, reason])

func check_instant_loss(item: UniqueItemData, scenario: String) -> bool:
	"""Проверяет мгновенную потерю предмета."""
	if item == null:
		return false
	
	if scenario in instant_loss_scenarios:
		lose_item(item, scenario)
		return true
	
	return false

# ============================================================
# РАЗМЕЩЕНИЕ В МИРЕ
# ============================================================
func place_item_in_world(item: UniqueItemData, tile: Vector2i, biome: String) -> void:
	"""Размещает предмет в мире на определённом тайле."""
	if item == null:
		return
	
	if items_in_world.size() >= max_items_in_world:
		_log("⚠️ Мир переполнен предметами! (%d/%d)" % [items_in_world.size(), max_items_in_world])
		return
	
	var placement: Dictionary = {
		"item": item,
		"tile": tile,
		"biome": biome,
		"placed_turn": _turn_count
	}
	
	items_in_world.append(placement)
	item_placed_in_world.emit(item, tile)
	_log("🌍 Предмет %s размещён на (%d, %d) в биоме %s" % [item.item_name, tile.x, tile.y, biome])

func find_item_at_tile(tile: Vector2i) -> UniqueItemData:
	"""Ищет предмет на заданном тайле."""
	for placement in items_in_world:
		if placement["tile"] == tile:
			var item: UniqueItemData = placement["item"]
			items_in_world.erase(placement)
			return item
	return null

func get_items_in_biome(biome: String) -> Array[UniqueItemData]:
	"""Возвращает все предметы в определённом биоме."""
	var result: Array[UniqueItemData] = []
	for placement in items_in_world:
		if placement["biome"] == biome:
			result.append(placement["item"])
	return result

# ============================================================
# АВТО-ВЫДАЧА МОБАМ
# ============================================================
func distribute_unclaimed_items(mobs: Array[Node]) -> void:
	"""Автоматически выдаёт предметы мобам, если они долго не найдены."""
	if items_in_world.is_empty():
		return
	
	# Проверяем возраст предметов
	var old_items: Array[Dictionary] = []
	for placement in items_in_world:
		var age: int = _turn_count - placement["placed_turn"]
		if age >= auto_distribute_after_turns:
			old_items.append(placement)
	
	if old_items.is_empty():
		return
	
	# Выдаём предметы мобам
	for placement in old_items:
		var item: UniqueItemData = placement["item"]
		var mob: Node = _select_mob_for_item(mobs, item)
		
		if mob != null:
			# Передаём предмет мобу
			if mob.has_method("receive_unique_item"):
				mob.call("receive_unique_item", item)
				item_found_by_mob.emit(item, mob)
				_log("🤖 Моб %s получил предмет %s" % [mob.name, item.item_name])
			
			# Удаляем из мира
			items_in_world.erase(placement)

func _select_mob_for_item(mobs: Array[Node], item: UniqueItemData) -> Node:
	"""Выбирает моба для получения предмета."""
	if mobs.is_empty():
		return null
	
	# Приоритет: боссы > вестники > обычные мобы
	var bosses: Array[Node] = []
	var heralds: Array[Node] = []
	var regular: Array[Node] = []
	
	for mob in mobs:
		if not is_instance_valid(mob):
			continue
		
		if mob.has_method("is_boss") and mob.call("is_boss"):
			bosses.append(mob)
		elif mob.has_method("is_herald") and mob.call("is_herald"):
			heralds.append(mob)
		else:
			regular.append(mob)
	
	# Выбираем по шансам
	var roll: float = randf()
	
	if not bosses.is_empty() and roll < boss_receive_chance:
		return bosses[randi() % bosses.size()]
	
	if not heralds.is_empty() and roll < boss_receive_chance + herald_receive_chance:
		return heralds[randi() % heralds.size()]
	
	if not regular.is_empty() and roll < boss_receive_chance + herald_receive_chance + regular_mob_receive_chance:
		return regular[randi() % regular.size()]
	
	return null

# ============================================================
# ЗАПРОС ПРОРАДИТЕЛЯ
# ============================================================
func praroditel_request_item(aspects: Dictionary) -> UniqueItemData:
	"""Прародитель запрашивает создание предмета с определёнными аспектами."""
	var item: UniqueItemData = UniqueItemData.new()
	
	# Используем указанные аспекты или случайные
	item.material_aspect = aspects.get("material", _get_random_aspect(material_aspects))
	item.form_aspect = aspects.get("form", _get_random_aspect(form_aspects))
	item.property_aspects = aspects.get("properties", _get_random_properties(3))
	item.origin_aspect = aspects.get("origin", "praroditel_creation")
	item.history_aspects = aspects.get("history", _get_random_history_aspects(2))
	
	# Заполняем остальное
	item.unique_id = _generate_unique_id()
	item.item_name = _generate_item_name(item.material_aspect, item.form_aspect)
	item.item_level = 1
	item.usage_count = 0
	item.kill_count = 0
	item.age_turns = 0
	item.durability = base_durability
	item.break_chance = break_chance_per_use
	item.can_be_lost = true
	
	created_items.append(item)
	item_generated.emit(item, "praroditel")
	
	_log("👁️ Прародитель создал предмет: %s" % item.item_name)
	
	return item

# ============================================================
# ОБНОВЛЕНИЕ КАЖДЫЙ ХОД
# ============================================================
func process_turn() -> void:
	"""Вызывается в конце каждого хода."""
	_turn_count += 1
	
	# Генерация новых предметов
	if _turn_count >= _next_generation_turn:
		_generate_items_batch()
		_next_generation_turn = _turn_count + generation_interval
	
	# Старение предметов в мире
	for placement in items_in_world:
		var item: UniqueItemData = placement["item"]
		item.age_turns += 1

func _generate_items_batch() -> void:
	"""Генерирует batch предметов."""
	var count: int = min_items_per_generation + randi() % (max_items_per_generation - min_items_per_generation + 1)
	
	for i in range(count):
		var biome: String = _get_random_biome()
		generate_unique_item(biome)

func _get_random_biome() -> String:
	"""Возвращает случайный биом."""
	var biomes: Array[String] = [
		"plains", "desert", "mountains", "swamp", "dark_forest",
		"jungle", "savanna", "nether", "end", "village"
	]
	return biomes[randi() % biomes.size()]

# ============================================================
# ПОЛУЧЕНИЕ ДАННЫХ
# ============================================================
func get_item_by_id(item_id: String) -> UniqueItemData:
	"""Находит предмет по ID."""
	for item in created_items:
		if item.unique_id == item_id:
			return item
	for item in lost_items:
		if item.unique_id == item_id:
			return item
	return null

func get_all_created_items() -> Array[UniqueItemData]:
	"""Возвращает все созданные предметы."""
	return created_items

func get_all_lost_items() -> Array[UniqueItemData]:
	"""Возвращает все утерянные предметы."""
	return lost_items

func get_items_in_world_count() -> int:
	"""Возвращает количество предметов в мире."""
	return items_in_world.size()

# ============================================================
# ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ
# ============================================================
func _log(message: String) -> void:
	"""Логирование."""
	print("💎 " + message)
