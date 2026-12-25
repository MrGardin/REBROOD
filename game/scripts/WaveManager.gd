class_name WaveManager
extends Node

signal wave_started(wave_number: int, duration: float)
signal wave_time_changed(time_left: float)
signal wave_finished(wave_number: int)

const FIRST_WAVE_DURATION: float = 37.0
const LAST_WAVE_DURATION: float = 102.0
const TOTAL_WAVES: int = RunSession.TOTAL_WAVES

@export var auto_start: bool = false

var is_wave_running: bool = false
var _wave_number: int = 1
var _time_left: float = 0.0
var _finished: bool = false

func resume_final() -> void:
	if _finished or is_wave_running or RunSession.shop_pending: return
	is_wave_running = true
	set_process(true)
	wave_time_changed.emit(_time_left)


func _ready() -> void:
	add_to_group(&"wave_manager")
	_wave_number = RunSession.current_wave
	if auto_start and not RunSession.shop_pending:
		start_wave.call_deferred()


func _process(delta: float) -> void:
	if not is_wave_running:
		return

	_time_left = maxf(_time_left - delta, 0.0)
	wave_time_changed.emit(_time_left)
	if _time_left <= 0.0 and _wave_number<TOTAL_WAVES:
		_finish_wave()


func start_wave() -> void:
	if is_wave_running or RunSession.run_completed or RunSession.shop_pending:
		return
	if not RunSession.run_initialized:
		RunSession.start_new_run()

	_wave_number = clampi(RunSession.current_wave, 1, TOTAL_WAVES)
	_finished = false
	_time_left = duration_for_wave(_wave_number)
	is_wave_running = true
	set_process(true)
	wave_started.emit(_wave_number, _time_left)
	wave_time_changed.emit(_time_left)


func duration_for_wave(wave_number: int) -> float:
	var wave: int = clampi(wave_number, 1, TOTAL_WAVES)
	var progress: float = float(wave - 1) / float(TOTAL_WAVES - 1)
	return roundf(lerpf(FIRST_WAVE_DURATION, LAST_WAVE_DURATION, progress))


func get_current_wave_number() -> int:
	return _wave_number


func get_wave_time_left() -> float:
	return _time_left


func _finish_wave() -> void:
	if _finished or _wave_number==TOTAL_WAVES:
		return

	_finished = true
	is_wave_running = false
	_time_left = 0.0
	set_process(false)
	wave_time_changed.emit(_time_left)
	wave_finished.emit(_wave_number)

	var game: Node = get_tree().current_scene
	if game == null or not game.has_method("run_wave_end_cleanup"):
		push_error("WaveManager: текущая сцена не реализует run_wave_end_cleanup().")
		return

	game.call("run_wave_end_cleanup", _wave_number)
