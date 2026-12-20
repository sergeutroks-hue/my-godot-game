extends Node
# ============================================================
# GAMECHAT — ОБЁРТКА ДЛЯ DEVLOG
# Все вызовы GameChat.post_system() теперь идут в DevLog
# ============================================================

func post_system(text: String) -> void:
	var dev_log: Node = get_node_or_null("/root/DevLog")
	if is_instance_valid(dev_log) and dev_log.has_method("system"):
		dev_log.call("system", text)
	else:
		print("⚙️ [GameChat] %s" % text)

func post_master(sender: String, text: String, color: String = "#c77dff") -> void:
	var dev_log: Node = get_node_or_null("/root/DevLog")
	if is_instance_valid(dev_log) and dev_log.has_method("system"):
		dev_log.call("system", "[%s] %s" % [sender, text])
	else:
		print("👁️ [%s] %s" % [sender, text])

func post_player(player_name: String, text: String) -> void:
	var dev_log: Node = get_node_or_null("/root/DevLog")
	if is_instance_valid(dev_log) and dev_log.has_method("player"):
		dev_log.call("player", "[%s] %s" % [player_name, text])
	else:
		print("👤 [%s] %s" % [player_name, text])
