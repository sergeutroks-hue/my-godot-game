extends RefCounted
class_name ErrorLogger

var log_file_path: String = "user://game_error_log.txt"
var stats: Dictionary = {
	"info": 0,
	"warning": 0,
	"error": 0,
	"praroditel_actions": 0
}

func log_info(context: String, message: String) -> void:
	stats["info"] += 1
	_write_to_file("INFO", context, message)

func log_warning(context: String, message: String) -> void:
	stats["warning"] += 1
	_write_to_file("WARNING", context, message)
	push_warning("%s: %s" % [context, message])

func log_error(context: String, message: String) -> void:
	stats["error"] += 1
	_write_to_file("ERROR", context, message)
	push_error("%s: %s" % [context, message])

func log_praroditel_action(action: String, details: String) -> void:
	stats["praroditel_actions"] += 1
	_write_to_file("PRARODITEL", action, details)

func _write_to_file(level: String, context: String, message: String) -> void:
	var timestamp = Time.get_datetime_string_from_system()
	var log_entry = "[%s] [%s] %s: %s\n" % [timestamp, level, context, message]

	# ИСПРАВЛЕНО для Godot 4: используем READ_WRITE и seek_end()
	var file = FileAccess.open(log_file_path, FileAccess.READ_WRITE)
	if not file:
		# Если файла ещё нет, создаём его с правами WRITE
		file = FileAccess.open(log_file_path, FileAccess.WRITE)

	if file:
		file.seek_end() # Перемещаем курсор в конец файла для дописывания
		file.store_string(log_entry)
		file.close()

func get_stats() -> Dictionary:
	return stats

func clear_log() -> void:
	var file = FileAccess.open(log_file_path, FileAccess.WRITE)
	if file:
		file.store_string("")
		file.close()
	stats = {"info": 0, "warning": 0, "error": 0, "praroditel_actions": 0}
