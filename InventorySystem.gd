extends Node

# ============================================================
# СИСТЕМА ИНВЕНТАРЯ
# Плохая История Игроков v8.7
# Управляет всеми предметами игрока: экипировка, ресурсы,
# артефакты, свитки, пайки, эссенции, изумруды.
# ============================================================

# ============================================================
# СИГНАЛЫ
# ============================================================
signal item_added(item: Resource, count: int)
signal item_removed(item: Resource, count: int)
signal item_equipped(item: Resource, slot: String)
signal item_unequipped(item: Resource, slot: String)
signal ration_eaten(ration: RationData)
signal scroll_used(scroll: ScrollData, target: Node)
signal potion_used(potion: ItemData, target: Node)
signal inventory_changed
signal satiety_changed(current: int, max: int)
signal emeralds_changed(amount: int)
signal heaviness_applied(duration: int)

# ============================================================
# НАСТРОЙКИ ИНВЕНТАРЯ (настраивается в инспекторе)
# ============================================================
@export_group("📦 Лимиты слотов")
@export var max_potions: int = 4
@export var max_scrolls: int = 3
@export var max_artifacts: int = 5
@export var max_rations: int = 10
@export var max_unique_items: int = 3
@export var max_emeralds: int = 999

@export_group("📊 Лимиты ресурсов (макс. стаков)")
@export var max_resource_stack: int = 99
@export var max_essence_stack: int = 99

@export_group("🍖 Сытость")
@export var default_max_satiety: int = 10
@export var default_start_satiety: int = 10
@export var satiety_per_move: int = 1
@export var satiety_per_action: int = 1
@export var satiety_per_attack: int = 1
@export var satiety_per_build: int = 2
@export var satiety_loss_per_turn: int = 1

@export_group("🍔 Пайки")
@export var max_rations_per_turn: int = 2
@export var overeat_heaviness_duration: int = 1
@export var heaviness_spd_penalty: int = 1

# ============================================================
# ВНУТРЕННИЕ ПЕРЕМЕННЫЕ
# ============================================================
var _weapon: ItemData = null
var _armor: ItemData = null
var _potions: Array[ItemData] = []
var _scrolls: Array[ScrollData] = []
var _artifacts: Array[ItemData] = []
var _rations: Array[RationData] = []
var _resources: Dictionary = {}  # {resource_name: count}
var _essences: Dictionary = {}   # {essence_type: count}
var _unique_items: Array[Resource] = []
var _emeralds: int = 0

var _max_satiety: int = 0
var _current_satiety: int = 0
var _rations_eaten_this_turn: int = 0
var _has_heaviness: bool = false

# ============================================================
# ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	reset_inventory()
	print("✅ InventorySystem инициализирован")

func reset_inventory() -> void:
	"""Сбрасывает инвентарь к начальным значениям."""
	_max_satiety = default_max_satiety
	_current_satiety = default_start_satiety
	_resources.clear()
	_essences.clear()
	_potions.clear()
	_scrolls.clear()
	_artifacts.clear()
	_rations.clear()
	_unique_items.clear()
	_emeralds = 0
	_weapon = null
	_armor = null
	_rations_eaten_this_turn = 0
	_has_heaviness = false
	inventory_changed.emit()
	satiety_changed.emit(_current_satiety, _max_satiety)
	emeralds_changed.emit(_emeralds)

# ============================================================
# ОСНОВНЫЕ МЕТОДЫ: ДОБАВЛЕНИЕ/УДАЛЕНИЕ
# ============================================================

func add_item(item: Resource, count: int = 1) -> bool:
	"""Добавляет предмет в инвентарь. Возвращает true если успешно."""
	if not is_instance_valid(item):
		push_warning("InventorySystem: попытка добавить невалидный предмет")
		return false
	
	if count <= 0:
		push_warning("InventorySystem: count должен быть > 0")
		return false
	
	# Определяем тип предмета и добавляем в нужный слот
	if item is ItemData:
		return _add_item_data(item as ItemData, count)
	elif item is ScrollData:
		return _add_scroll(item as ScrollData, count)
	elif item is RationData:
		return _add_ration(item as RationData, count)
	elif item is EssenceData:
		return _add_essence(item as EssenceData, count)
	else:
		push_warning("InventorySystem: неизвестный тип предмета: " + item.get_class())
		return false

func remove_item(item: Resource, count: int = 1) -> bool:
	"""Удаляет предмет из инвентаря. Возвращает true если успешно."""
	if not is_instance_valid(item):
		return false
	
	if count <= 0:
		return false
	
	if item is ItemData:
		return _remove_item_data(item as ItemData, count)
	elif item is ScrollData:
		return _remove_scroll(item as ScrollData, count)
	elif item is RationData:
		return _remove_ration(item as RationData, count)
	elif item is EssenceData:
		return _remove_essence(item as EssenceData, count)
	else:
		return false

# ============================================================
# ВНУТРЕННИЕ МЕТОДЫ: ItemData (оружие, броня, зелья, артефакты, ресурсы)
# ============================================================

func _add_item_data(item: ItemData, count: int) -> bool:
	"""Добавляет ItemData в зависимости от категории."""
	match item.category:
		0:  # Ресурс
			return _add_resource(item, count)
		1:  # Оружие
			return _equip_weapon(item)
		2:  # Броня
			return _equip_armor(item)
		3:  # Еда (пайки обрабатываются отдельно)
			return _add_ration_from_item(item, count)
		4:  # Артефакт
			return _add_artifact(item, count)
		5:  # Зелье
			return _add_potion(item, count)
		_:
			push_warning("InventorySystem: неизвестная категория предмета: " + str(item.category))
			return false

func _remove_item_data(item: ItemData, count: int) -> bool:
	"""Удаляет ItemData в зависимости от категории."""
	match item.category:
		0:  # Ресурс
			return _remove_resource(item.item_name, count)
		1:  # Оружие
			if _weapon == item:
				_weapon = null
				item_unequipped.emit(item, "weapon")
				inventory_changed.emit()
				return true
			return false
		2:  # Броня
			if _armor == item:
				_armor = null
				item_unequipped.emit(item, "armor")
				inventory_changed.emit()
				return true
			return false
		3:  # Еда
			return _remove_ration_from_item(item, count)
		4:  # Артефакт
			return _remove_artifact(item, count)
		5:  # Зелье
			return _remove_potion(item, count)
		_:
			return false

# ============================================================
# РЕСУРСЫ
# ============================================================

func _add_resource(resource: ItemData, count: int) -> bool:
	"""Добавляет ресурс в инвентарь."""
	var resource_name: String = resource.item_name
	
	if _resources.has(resource_name):
		var current_count: int = _resources[resource_name]
		var new_count: int = current_count + count
		
		if new_count > max_resource_stack:
			push_warning("InventorySystem: превышен лимит стака для " + resource_name)
			return false
		
		_resources[resource_name] = new_count
	else:
		if count > max_resource_stack:
			push_warning("InventorySystem: превышен лимит стака для " + resource_name)
			return false
		_resources[resource_name] = count
	
	item_added.emit(resource, count)
	inventory_changed.emit()
	return true

func _remove_resource(resource_name: String, count: int) -> bool:
	"""Удаляет ресурс из инвентаря."""
	if not _resources.has(resource_name):
		return false
	
	var current_count: int = _resources[resource_name]
	if current_count < count:
		return false
	
	_resources[resource_name] = current_count - count
	if _resources[resource_name] == 0:
		_resources.erase(resource_name)
	
	inventory_changed.emit()
	return true

func get_resource_count(resource_name: String) -> int:
	"""Возвращает количество ресурса."""
	return _resources.get(resource_name, 0)

# ============================================================
# ОРУЖИЕ
# ============================================================

func _equip_weapon(weapon: ItemData) -> bool:
	"""Экипирует оружие. Если уже есть — заменяет."""
	if _weapon != null:
		# Возвращаем старое оружие в инвентарь (если возможно)
		push_warning("InventorySystem: замена оружия: " + _weapon.item_name + " → " + weapon.item_name)
	
	_weapon = weapon
	item_equipped.emit(weapon, "weapon")
	inventory_changed.emit()
	return true

func get_equipped_weapon() -> ItemData:
	"""Возвращает экипированное оружие."""
	return _weapon

func unequip_weapon() -> ItemData:
	"""Снимает оружие. Возвращает снятое оружие."""
	if _weapon == null:
		return null
	
	var old_weapon: ItemData = _weapon
	_weapon = null
	item_unequipped.emit(old_weapon, "weapon")
	inventory_changed.emit()
	return old_weapon

# ============================================================
# БРОНЯ
# ============================================================

func _equip_armor(armor: ItemData) -> bool:
	"""Экипирует броню. Если уже есть — заменяет."""
	if _armor != null:
		push_warning("InventorySystem: замена брони: " + _armor.item_name + " → " + armor.item_name)
	
	_armor = armor
	item_equipped.emit(armor, "armor")
	inventory_changed.emit()
	return true

func get_equipped_armor() -> ItemData:
	"""Возвращает экипированную броню."""
	return _armor

func unequip_armor() -> ItemData:
	"""Снимает броню. Возвращает снятую броню."""
	if _armor == null:
		return null
	
	var old_armor: ItemData = _armor
	_armor = null
	item_unequipped.emit(old_armor, "armor")
	inventory_changed.emit()
	return old_armor

# ============================================================
# ЗЕЛЬЯ
# ============================================================

func _add_potion(potion: ItemData, count: int) -> bool:
	"""Добавляет зелье в инвентарь."""
	if _potions.size() + count > max_potions:
		push_warning("InventorySystem: превышен лимит зелий (макс. " + str(max_potions) + ")")
		return false
	
	for i in range(count):
		_potions.append(potion)
	
	item_added.emit(potion, count)
	inventory_changed.emit()
	return true

func _remove_potion(potion: ItemData, count: int) -> bool:
	"""Удаляет зелье из инвентаря."""
	var removed: int = 0
	for i in range(_potions.size() - 1, -1, -1):
		if _potions[i] == potion:
			_potions.remove_at(i)
			removed += 1
			if removed >= count:
				break
	
	if removed > 0:
		item_removed.emit(potion, removed)
		inventory_changed.emit()
		return true
	
	return false

func get_potions() -> Array[ItemData]:
	"""Возвращает список зелий."""
	return _potions

func use_potion(potion: ItemData, target: Node) -> bool:
	"""Использует зелье на цели."""
	if not _potions.has(potion):
		push_warning("InventorySystem: зелье не найдено в инвентаре")
		return false
	
	_potions.erase(potion)
	potion_used.emit(potion, target)
	inventory_changed.emit()
	return true

# ============================================================
# СВИТКИ
# ============================================================

func _add_scroll(scroll: ScrollData, count: int) -> bool:
	"""Добавляет свиток в инвентарь."""
	if _scrolls.size() + count > max_scrolls:
		push_warning("InventorySystem: превышен лимит свитков (макс. " + str(max_scrolls) + ")")
		return false
	
	for i in range(count):
		_scrolls.append(scroll)
	
	item_added.emit(scroll, count)
	inventory_changed.emit()
	return true

func _remove_scroll(scroll: ScrollData, count: int) -> bool:
	"""Удаляет свиток из инвентаря."""
	var removed: int = 0
	for i in range(_scrolls.size() - 1, -1, -1):
		if _scrolls[i] == scroll:
			_scrolls.remove_at(i)
			removed += 1
			if removed >= count:
				break
	
	if removed > 0:
		item_removed.emit(scroll, removed)
		inventory_changed.emit()
		return true
	
	return false

func get_scrolls() -> Array[ScrollData]:
	"""Возвращает список свитков."""
	return _scrolls

func use_scroll(scroll: ScrollData, target: Node) -> bool:
	"""Использует свиток на цели."""
	if not _scrolls.has(scroll):
		push_warning("InventorySystem: свиток не найден в инвентаре")
		return false
	
	_scrolls.erase(scroll)
	scroll_used.emit(scroll, target)
	inventory_changed.emit()
	return true

# ============================================================
# АРТЕФАКТЫ
# ============================================================

func _add_artifact(artifact: ItemData, count: int) -> bool:
	"""Добавляет артефакт в инвентарь."""
	if _artifacts.size() + count > max_artifacts:
		push_warning("InventorySystem: превышен лимит артефактов (макс. " + str(max_artifacts) + ")")
		return false
	
	for i in range(count):
		_artifacts.append(artifact)
	
	item_added.emit(artifact, count)
	inventory_changed.emit()
	return true

func _remove_artifact(artifact: ItemData, count: int) -> bool:
	"""Удаляет артефакт из инвентаря."""
	var removed: int = 0
	for i in range(_artifacts.size() - 1, -1, -1):
		if _artifacts[i] == artifact:
			_artifacts.remove_at(i)
			removed += 1
			if removed >= count:
				break
	
	if removed > 0:
		item_removed.emit(artifact, removed)
		inventory_changed.emit()
		return true
	
	return false

func get_artifacts() -> Array[ItemData]:
	"""Возвращает список артефактов."""
	return _artifacts

# ============================================================
# ПАЙКИ
# ============================================================

func _add_ration(ration: RationData, count: int) -> bool:
	"""Добавляет паёк в инвентарь."""
	if _rations.size() + count > max_rations:
		push_warning("InventorySystem: превышен лимит пайков (макс. " + str(max_rations) + ")")
		return false
	
	for i in range(count):
		_rations.append(ration)
	
	item_added.emit(ration, count)
	inventory_changed.emit()
	return true

func _add_ration_from_item(item: ItemData, count: int) -> bool:
	"""Добавляет паёк из ItemData (если категория = 3)."""
	# Здесь нужна конвертация ItemData → RationData
	# Пока заглушка
	push_warning("InventorySystem: конвертация ItemData → RationData не реализована")
	return false

func _remove_ration(ration: RationData, count: int) -> bool:
	"""Удаляет паёк из инвентаря."""
	var removed: int = 0
	for i in range(_rations.size() - 1, -1, -1):
		if _rations[i] == ration:
			_rations.remove_at(i)
			removed += 1
			if removed >= count:
				break
	
	if removed > 0:
		item_removed.emit(ration, removed)
		inventory_changed.emit()
		return true
	
	return false

func _remove_ration_from_item(item: ItemData, count: int) -> bool:
	"""Удаляет паёк из ItemData."""
	push_warning("InventorySystem: конвертация ItemData → RationData не реализована")
	return false

func get_rations() -> Array[RationData]:
	"""Возвращает список пайков."""
	return _rations

func eat_ration(ration: RationData) -> bool:
	"""Съедает паёк. Восстанавливает сытость."""
	if not _rations.has(ration):
		push_warning("InventorySystem: паёк не найден в инвентаре")
		return false
	
	if _rations_eaten_this_turn >= max_rations_per_turn:
		push_warning("InventorySystem: превышен лимит пайков за ход (макс. " + str(max_rations_per_turn) + ")")
		return false
	
	_rations.erase(ration)
	_rations_eaten_this_turn += 1
	
	# Восстанавливаем сытость
	var satiety_restore: int = ration.satiety_restore
	_current_satiety = min(_current_satiety + satiety_restore, _max_satiety)
	
	# Проверяем переедание
	if _rations_eaten_this_turn >= max_rations_per_turn:
		_has_heaviness = true
		heaviness_applied.emit(overeat_heaviness_duration)
	
	ration_eaten.emit(ration)
	satiety_changed.emit(_current_satiety, _max_satiety)
	inventory_changed.emit()
	return true

# ============================================================
# ЭССЕНЦИИ
# ============================================================

func _add_essence(essence: EssenceData, count: int) -> bool:
	"""Добавляет эссенцию в инвентарь."""
	var essence_type: int = essence.essence_type
	
	if _essences.has(essence_type):
		var current_count: int = _essences[essence_type]
		var new_count: int = current_count + count
		
		if new_count > max_essence_stack:
			push_warning("InventorySystem: превышен лимит стака эссенций")
			return false
		
		_essences[essence_type] = new_count
	else:
		if count > max_essence_stack:
			push_warning("InventorySystem: превышен лимит стака эссенций")
			return false
		_essences[essence_type] = count
	
	item_added.emit(essence, count)
	inventory_changed.emit()
	return true

func _remove_essence(essence: EssenceData, count: int) -> bool:
	"""Удаляет эссенцию из инвентаря."""
	var essence_type: int = essence.essence_type
	
	if not _essences.has(essence_type):
		return false
	
	var current_count: int = _essences[essence_type]
	if current_count < count:
		return false
	
	_essences[essence_type] = current_count - count
	if _essences[essence_type] == 0:
		_essences.erase(essence_type)
	
	item_removed.emit(essence, count)
	inventory_changed.emit()
	return true

func get_essence_count(essence_type: int) -> int:
	"""Возвращает количество эссенций определённого типа."""
	return _essences.get(essence_type, 0)

func get_all_essences() -> Dictionary:
	"""Возвращает все эссенции."""
	return _essences

# ============================================================
# ИЗУМРУДЫ
# ============================================================

func add_emeralds(amount: int) -> bool:
	"""Добавляет изумруды."""
	if amount <= 0:
		return false
	
	var new_amount: int = _emeralds + amount
	if new_amount > max_emeralds:
		push_warning("InventorySystem: превышен лимит изумрудов")
		return false
	
	_emeralds = new_amount
	emeralds_changed.emit(_emeralds)
	inventory_changed.emit()
	return true

func remove_emeralds(amount: int) -> bool:
	"""Удаляет изумруды."""
	if amount <= 0:
		return false
	
	if _emeralds < amount:
		return false
	
	_emeralds -= amount
	emeralds_changed.emit(_emeralds)
	inventory_changed.emit()
	return true

func get_emeralds() -> int:
	"""Возвращает количество изумрудов."""
	return _emeralds

# ============================================================
# СЫТОСТЬ
# ============================================================

func consume_satiety(amount: int) -> bool:
	"""Тратит сытость. Возвращает true если достаточно."""
	if _current_satiety < amount:
		push_warning("InventorySystem: недостаточно сытости (нужно: " + str(amount) + ", есть: " + str(_current_satiety) + ")")
		return false
	
	_current_satiety -= amount
	satiety_changed.emit(_current_satiety, _max_satiety)
	
	# Проверяем голод
	if _current_satiety <= 0:
		push_warning("InventorySystem: голод! Игрок теряет HP")
	
	return true

func get_satiety() -> int:
	"""Возвращает текущую сытость."""
	return _current_satiety

func get_max_satiety() -> int:
	"""Возвращает максимальную сытость."""
	return _max_satiety

func has_heaviness() -> bool:
	"""Проверяет, есть ли статус 'Тяжесть'."""
	return _has_heaviness

func remove_heaviness() -> void:
	"""Убирает статус 'Тяжесть'."""
	_has_heaviness = false

func reset_turn_rations() -> void:
	"""Сбрасывает счётчик пайков за ход (вызывается в конце хода)."""
	_rations_eaten_this_turn = 0

# ============================================================
# МОЩНОСТЬ (для UI)
# ============================================================

func get_power() -> int:
	"""Рассчитывает общую мощность экипировки (для отображения в UI)."""
	var power: int = 0
	
	if _weapon != null:
		power += _weapon.trade_value  # Используем trade_value как базовую мощность
	
	if _armor != null:
		power += _armor.trade_value
	
	for artifact in _artifacts:
		power += artifact.trade_value
	
	return power

# ============================================================
# ПОЛУЧЕНИЕ ДАННЫХ ИНВЕНТАРЯ (для UI)
# ============================================================

func get_inventory_data() -> Dictionary:
	"""Возвращает все данные инвентаря для отображения в UI."""
	return {
		"weapon": _weapon,
		"armor": _armor,
		"potions": _potions,
		"scrolls": _scrolls,
		"artifacts": _artifacts,
		"rations": _rations,
		"resources": _resources,
		"essences": _essences,
		"unique_items": _unique_items,
		"emeralds": _emeralds,
		"current_satiety": _current_satiety,
		"max_satiety": _max_satiety,
		"power": get_power()
	}

# ============================================================
# СОХРАНЕНИЕ/ЗАГРУЗКА
# ============================================================

func save_inventory() -> Dictionary:
	"""Сохраняет инвентарь в Dictionary (для сохранения игры)."""
	var potion_paths: Array[String] = []
	for p in _potions:
		if is_instance_valid(p):
			potion_paths.append(p.resource_path)
	
	var scroll_paths: Array[String] = []
	for s in _scrolls:
		if is_instance_valid(s):
			scroll_paths.append(s.resource_path)
	
	var artifact_paths: Array[String] = []
	for a in _artifacts:
		if is_instance_valid(a):
			artifact_paths.append(a.resource_path)
	
	var ration_paths: Array[String] = []
	for r in _rations:
		if is_instance_valid(r):
			ration_paths.append(r.resource_path)
	
	return {
		"weapon": _weapon.resource_path if _weapon != null else "",
		"armor": _armor.resource_path if _armor != null else "",
		"potions": potion_paths,
		"scrolls": scroll_paths,
		"artifacts": artifact_paths,
		"rations": ration_paths,
		"resources": _resources,
		"essences": _essences,
		"emeralds": _emeralds,
		"current_satiety": _current_satiety,
		"max_satiety": _max_satiety
	}

func load_inventory(data: Dictionary) -> void:
	"""Загружает инвентарь из Dictionary (при загрузке игры)."""
	reset_inventory()
	
	# Загрузка экипировки
	if data.has("weapon") and data["weapon"] != "":
		_weapon = load(data["weapon"])
	if data.has("armor") and data["armor"] != "":
		_armor = load(data["armor"])
	
	# Загрузка массивов
	if data.has("potions"):
		for path in data["potions"]:
			_potions.append(load(path))
	if data.has("scrolls"):
		for path in data["scrolls"]:
			_scrolls.append(load(path))
	if data.has("artifacts"):
		for path in data["artifacts"]:
			_artifacts.append(load(path))
	if data.has("rations"):
		for path in data["rations"]:
			_rations.append(load(path))
	
	# Загрузка словарей
	if data.has("resources"):
		_resources = data["resources"]
	if data.has("essences"):
		_essences = data["essences"]
	
	# Загрузка изумрудов и сытости
	if data.has("emeralds"):
		_emeralds = data["emeralds"]
	if data.has("current_satiety"):
		_current_satiety = data["current_satiety"]
	if data.has("max_satiety"):
		_max_satiety = data["max_satiety"]
	
	inventory_changed.emit()
	satiety_changed.emit(_current_satiety, _max_satiety)
	emeralds_changed.emit(_emeralds)
