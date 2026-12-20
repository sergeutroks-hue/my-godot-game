extends Node
# ============================================================
# OLLAMA CLIENT — СВЯЗЬ GODOT С ЛОКАЛЬНЫМ МАСТЕРОМ
# ============================================================

signal response_received(response: String)
signal error_occurred(error: String)

const OLLAMA_URL: String = "http://localhost:11434/api/generate"
const DEFAULT_MODEL: String = "qwen3.5:4b"

var _http_request: HTTPRequest
var _is_busy: bool = false
var _current_callback: Callable = Callable()

func _ready() -> void:
	_http_request = HTTPRequest.new()
	_http_request.name = "OllamaHTTP"
	_http_request.timeout = 60.0
	add_child(_http_request)
	_http_request.request_completed.connect(_on_request_completed)

func ask(prompt: String, model: String = DEFAULT_MODEL, on_complete: Callable = Callable()) -> void:
	if _is_busy:
		push_warning("OllamaClient: Уже обрабатываю запрос")
		return
	
	_is_busy = true
	_current_callback = on_complete
	
	var payload := {
		"model": model,
		"prompt": prompt,
		"stream": false,
		"options": {
			"temperature": 0.7,
			"num_predict": 500
		}
	}
	
	var headers := ["Content-Type: application/json"]
	var json_body := JSON.stringify(payload)
	
	var error := _http_request.request(OLLAMA_URL, headers, HTTPClient.METHOD_POST, json_body)
	if error != OK:
		push_error("OllamaClient: Ошибка запроса: %s" % error)
		_is_busy = false

func _on_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_is_busy = false
	
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		emit_signal("error_occurred", "HTTP ошибка")
		if _current_callback.is_valid():
			_current_callback.call("")
		return
	
	var json := JSON.new()
	var parse_error := json.parse(body.get_string_from_utf8())
	if parse_error != OK:
		if _current_callback.is_valid():
			_current_callback.call("")
		return
	
	var data: Dictionary = json.data
	var response_text: String = data.get("response", "")
	
	emit_signal("response_received", response_text)
	if _current_callback.is_valid():
		_current_callback.call(response_text)

func is_busy() -> bool:
	return _is_busy
