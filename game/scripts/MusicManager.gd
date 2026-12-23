extends Node

## Глобальный музыкальный менеджер.
## Живёт между сценами и подбирает плейлист по текущему режиму.

signal music_enabled_changed(enabled: bool)
signal volume_changed(linear_volume: float)
signal track_changed(track_path: String)


# ============================================================
#  ПЛЕЙЛИСТЫ
# ============================================================

## Обычный режим и дождь.
## Чтобы добавить трек, добавьте его путь в этот массив.
const DEFAULT_MUSIC_TRACKS: Array[String] = [
	"res://audio/music/0.mp3",
	"res://audio/music/1.mp3",
	"res://audio/music/2.mp3",
	"res://audio/music/3.mp3",
]

## Зимний режим.
## Добавляйте зимние треки сюда.
## Пока массив пустой — используется обычный плейлист.
const WINTER_MUSIC_TRACKS: Array[String] = [
	"res://audio/music/6.mp3",
	"res://audio/music/7.mp3",
]

## Музыка магазина.
const SHOP_MUSIC_TRACKS: Array[String] = [
	"res://audio/music/4.mp3",
	"res://audio/music/5.mp3",
]


# ============================================================
#  НАСТРОЙКИ
# ============================================================

const SAVE_PATH: String = "user://audio_settings.cfg"
const SAVE_SECTION: String = "audio"
const ENABLED_KEY: String = "music_enabled"
const VOLUME_KEY: String = "music_volume"

const MUSIC_BUS: StringName = &"Music"


# ============================================================
#  СОСТОЯНИЕ
# ============================================================

var music_enabled: bool = false
var music_volume: float = 0.7

var _player: AudioStreamPlayer = null

## Основной музыкальный контекст: default или winter.
var _modifier_music_context: StringName = &"default"

## Магазин временно перекрывает музыку основного режима.
var _shop_music_active: bool = false

## Треки, используемые в текущем плейлисте.
var _active_track_paths: Array[String] = []

## Очередь перемешанных индексов.
## Каждый трек проигрывается один раз, прежде чем список перемешается заново.
var _shuffle_queue: Array[int] = []

var _last_track_index: int = -1
var _current_track_index: int = -1


# ============================================================
#  LIFECYCLE
# ============================================================

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	_create_audio_player()
	_load_settings()
	_apply_volume()
	_update_playlist(false)

	if music_enabled:
		play_next_track()


# ============================================================
#  СОЗДАНИЕ ПЛЕЕРА
# ============================================================

func _create_audio_player() -> void:
	_player = AudioStreamPlayer.new()
	_player.name = "GlobalMusicPlayer"
	_player.process_mode = Node.PROCESS_MODE_ALWAYS

	if AudioServer.get_bus_index(MUSIC_BUS) >= 0:
		_player.bus = MUSIC_BUS
	else:
		_player.bus = &"Master"
		push_warning(
			"MusicManager: аудиошина 'Music' не найдена. "
			+ "Используется шина 'Master'."
		)

	add_child(_player)

	if not _player.finished.is_connected(_on_track_finished):
		_player.finished.connect(_on_track_finished)


# ============================================================
#  ВЫБОР ПЛЕЙЛИСТА
# ============================================================

func _get_playlist_for_current_context() -> Array[String]:
	if _shop_music_active:
		return SHOP_MUSIC_TRACKS

	if _modifier_music_context == &"winter":
		# Пока отдельные зимние треки не добавлены,
		# используем стандартную музыку.
		if not WINTER_MUSIC_TRACKS.is_empty():
			return WINTER_MUSIC_TRACKS

	return DEFAULT_MUSIC_TRACKS


func _update_playlist(restart_if_playing: bool = true) -> void:
	var new_playlist: Array[String] = _get_playlist_for_current_context()

	if new_playlist == _active_track_paths:
		return

	_active_track_paths = new_playlist.duplicate()
	_shuffle_queue.clear()
	_last_track_index = -1
	_current_track_index = -1

	if is_instance_valid(_player):
		_player.stop()
		_player.stream = null

	if restart_if_playing and music_enabled:
		play_next_track()


## Устанавливает музыкальный режим модификатора.
## Допустимые значения: "default", "rain", "winter".
## "rain" использует обычный плейлист.
func set_modifier_music_context(context: StringName) -> void:
	var normalized_context: StringName = context

	if normalized_context == &"rain":
		normalized_context = &"default"

	if normalized_context != &"winter":
		normalized_context = &"default"

	if _modifier_music_context == normalized_context:
		return

	_modifier_music_context = normalized_context
	_update_playlist()


## Включает временную музыку магазина.
func enter_shop_music() -> void:
	if _shop_music_active:
		return

	_shop_music_active = true
	_update_playlist()


## Возвращает музыку активного режима после выхода из магазина.
func leave_shop_music() -> void:
	if not _shop_music_active:
		return

	_shop_music_active = false
	_update_playlist()


# ============================================================
#  ВОСПРОИЗВЕДЕНИЕ
# ============================================================

func play_next_track() -> void:
	if not music_enabled:
		return

	if not is_instance_valid(_player):
		return

	if _active_track_paths.is_empty():
		_active_track_paths = _get_playlist_for_current_context().duplicate()

	if _active_track_paths.is_empty():
		push_warning("MusicManager: текущий плейлист пуст.")
		return

	if _shuffle_queue.is_empty():
		_refill_shuffle_queue()

	if _shuffle_queue.is_empty():
		return

	var next_index: int = _shuffle_queue.pop_back()

	if next_index < 0 or next_index >= _active_track_paths.size():
		return

	var track_path: String = _active_track_paths[next_index]

	if not ResourceLoader.exists(track_path):
		push_warning(
			"MusicManager: музыкальный файл не найден: "
			+ track_path
		)
		play_next_track()
		return

	var loaded_resource: Resource = load(track_path)

	if not loaded_resource is AudioStream:
		push_warning(
			"MusicManager: ресурс не является AudioStream: "
			+ track_path
		)
		play_next_track()
		return

	_last_track_index = next_index
	_current_track_index = next_index

	_player.stream = loaded_resource as AudioStream
	_player.stream_paused = false
	_player.play()

	print("MusicManager: играет ", track_path)
	track_changed.emit(track_path)


func _refill_shuffle_queue() -> void:
	_shuffle_queue.clear()

	for index in range(_active_track_paths.size()):
		_shuffle_queue.append(index)

	_shuffle_queue.shuffle()

	# Не даём одному треку проиграться два раза подряд,
	# если в плейлисте больше одной композиции.
	if (
		_shuffle_queue.size() > 1
		and _shuffle_queue.back() == _last_track_index
	):
		var last_queue_index: int = _shuffle_queue.size() - 1
		var temporary: int = _shuffle_queue[0]
		_shuffle_queue[0] = _shuffle_queue[last_queue_index]
		_shuffle_queue[last_queue_index] = temporary


func _on_track_finished() -> void:
	if music_enabled:
		play_next_track()


## Полностью перезапускает текущую композицию.
func restart_current_track() -> void:
	if not music_enabled or not is_instance_valid(_player):
		return

	if _player.stream == null:
		play_next_track()
		return

	_player.stream_paused = false
	_player.play(0.0)


## Принудительно пропускает текущий трек.
func skip_track() -> void:
	if not is_instance_valid(_player):
		return

	_player.stop()
	play_next_track()


func get_current_track_path() -> String:
	if (
		_current_track_index < 0
		or _current_track_index >= _active_track_paths.size()
	):
		return ""

	return _active_track_paths[_current_track_index]


# ============================================================
#  ВКЛЮЧЕНИЕ / ВЫКЛЮЧЕНИЕ
# ============================================================

func set_music_enabled(enabled: bool) -> void:
	if music_enabled == enabled:
		return

	music_enabled = enabled

	if music_enabled:
		if _player.stream == null:
			play_next_track()
		else:
			_player.stream_paused = false
	else:
		_player.stream_paused = true

	_save_settings()
	music_enabled_changed.emit(music_enabled)


func toggle_music() -> void:
	set_music_enabled(not music_enabled)


func is_music_enabled() -> bool:
	return music_enabled


# ============================================================
#  ГРОМКОСТЬ
# ============================================================

## Значение от 0.0 до 1.0.
func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)

	_apply_volume()
	_save_settings()

	volume_changed.emit(music_volume)


func get_music_volume() -> float:
	return music_volume


func _apply_volume() -> void:
	if not is_instance_valid(_player):
		return

	if music_volume <= 0.0:
		_player.volume_db = -80.0
	else:
		_player.volume_db = linear_to_db(music_volume)


# ============================================================
#  СОХРАНЕНИЕ НАСТРОЕК
# ============================================================

func _load_settings() -> void:
	var config := ConfigFile.new()
	var error: Error = config.load(SAVE_PATH)

	if error != OK:
		music_enabled = true
		music_volume = 0.7
		return

	music_enabled = bool(
		config.get_value(
			SAVE_SECTION,
			ENABLED_KEY,
			true
		)
	)

	music_volume = clampf(
		float(
			config.get_value(
				SAVE_SECTION,
				VOLUME_KEY,
				0.7
			)
		),
		0.0,
		1.0
	)


func _save_settings() -> void:
	var config := ConfigFile.new()

	config.set_value(
		SAVE_SECTION,
		ENABLED_KEY,
		music_enabled
	)

	config.set_value(
		SAVE_SECTION,
		VOLUME_KEY,
		music_volume
	)

	var error: Error = config.save(SAVE_PATH)

	if error != OK:
		push_warning(
			"MusicManager: не удалось сохранить настройки: "
			+ str(error)
		)
