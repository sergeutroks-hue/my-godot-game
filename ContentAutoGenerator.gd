extends Node

# ============================================================
# АВТОГЕНЕРАТОР КОНТЕНТА
# Создаёт все .tres файлы при первом запуске
# ============================================================

const CONTENT_FLAG: String = "user://content_generated.flag"

func _ready() -> void:
	# Проверяем, генерировался ли уже контент
	if FileAccess.file_exists(CONTENT_FLAG):
		print("✅ Контент уже сгенерирован, пропускаем")
		queue_free()
		return
	
	print("🎨 Первая генерация контента...")
	
	# Ждём 1 кадр чтобы все системы загрузились
	await get_tree().process_frame
	
	_generate_all_content()
	
	# Ставим флаг что контент сгенерирован
	var file: FileAccess = FileAccess.open(CONTENT_FLAG, FileAccess.WRITE)
	if file:
		file.store_string("generated")
		file.close()
	
	print("✅ Контент сгенерирован! Перезапусти игру.")

func _generate_all_content() -> void:
	# Здесь вызываем методы генерации
	# Пока заглушка — добавим позже
	print("📦 Генерация контента...")
