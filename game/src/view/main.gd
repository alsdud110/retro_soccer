## M0 빈 장면: 엔진·렌더러·플랫폼 정보와 sim 틱 진행만 표시한다.
extends Node3D

@onready var _label: Label = $UI/Info
var _clock: SimClock
var _logged_drops: int = 0


func _ready() -> void:
	var tuning := Tuning.load_from()
	if not tuning.is_ok():
		push_error("[M0] tuning 로드 실패: %s" % tuning.error)
	_clock = SimClock.from_tuning(tuning)
	var info := Engine.get_version_info()
	print("[M0] boot ok | godot=%s | renderer=%s | os=%s | clock=%dms/%dticks" % [
		info.string,
		RenderingServer.get_current_rendering_method(),
		OS.get_name(),
		int(_clock.max_frame_delta_ms),
		_clock.max_ticks_per_frame])


func _process(delta: float) -> void:
	_clock.advance(delta)
	# sim이 남긴 폐기 기록을 View가 출력한다(sim은 출력하지 않는다)
	while _logged_drops < _clock.drop_log.size():
		print("[SimClock] drop %s" % str(_clock.drop_log[_logged_drops]))
		_logged_drops += 1
	_label.text = "Retro Soccer PoC — M0\nGodot %s · %s · %s\nsim tick %d · %d fps" % [
		Engine.get_version_info().string,
		RenderingServer.get_current_rendering_method(),
		OS.get_name(),
		_clock.tick,
		Engine.get_frames_per_second()]


## 증거용: `-- --m0-screenshot=<경로>` 인자가 있으면 120프레임 뒤 화면을 저장하고 종료한다.
var _shot_frames: int = 0
func _physics_process(_delta: float) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--m0-screenshot="):
			_shot_frames += 1
			if _shot_frames == 120:
				var path := a.trim_prefix("--m0-screenshot=")
				var err := get_viewport().get_texture().get_image().save_png(path)
				print("[M0] screenshot %s err=%d" % [path, err])
				get_tree().quit(err)
