extends Resource
class_name LootEntry
# ============================================================
# ОДНА ЗАПИСЬ В ТАБЛИЦЕ ЛУТА
# Плохая История Игроков — Black Edition v7.0
# ============================================================

@export_group("Предмет")
@export var item: ItemData = null  # ← Сюда перетаскиваешь ItemData.tres
@export_range(1, 99) var min_amount: int = 1
@export_range(1, 99) var max_amount: int = 1

@export_group("Вероятность")
@export_range(0.0, 1.0, 0.05) var chance: float = 1.0
# 1.0 = 100% (всегда выпадает)
# 0.5 = 50%
# 0.1 = 10%
# 0.01 = 1%

@export_group("Дополнительно")
@export var requires_elite: bool = false  # Выпадает только с элитного моба
@export var requires_boss: bool = false   # Выпадает только с босса
@export var comment: String = ""          # Комментарий для себя

# ============================================================
# МЕТОДЫ
# ============================================================
func roll(is_elite: bool = false, is_boss: bool = false) -> Dictionary:
	# Проверяем условия
	if requires_elite and not is_elite:
		return {}
	if requires_boss and not is_boss:
		return {}
	
	# Бросаем кубик вероятности
	if randf() > chance:
		return {}
	
	# Определяем количество
	var amount: int = min_amount
	if max_amount > min_amount:
		amount = randi_range(min_amount, max_amount)
	
	# Бонус для элитных: +50% количества
	if is_elite and amount > 1:
		amount = int(float(amount) * 1.5)
	
	return {"item": item, "amount": amount}

func get_display_text() -> String:
	if not is_instance_valid(item):
		return "[пусто]"
	
	var chance_str: String = "%.0f%%" % (chance * 100.0)
	var amount_str: String = ""
	if min_amount == max_amount:
		amount_str = "x%d" % min_amount
	else:
		amount_str = "x%d-%d" % [min_amount, max_amount]
	
	var suffix: String = ""
	if requires_elite:
		suffix += " [элит]"
	if requires_boss:
		suffix += " [босс]"
	
	return "%s %s (%s)%s" % [item.item_name, amount_str, chance_str, suffix]
