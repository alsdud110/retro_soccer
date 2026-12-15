## M0 빈 장면: 엔진·렌더러·플랫폼 정보와 sim 틱 진행만 표시한다.
extends Node3D

@onready var _label: Label = $UI/Info
var _clock := SimClock.new()


func _ready() -> void:
	var info := Engine.get_version_info()
	print("[M0] boot ok | godot=%s | renderer=%s | os=%s" % [
		info.string,
		RenderingServer.get_current_rendering_method(),
		OS.get_name()])


func _process(delta: float) -> void:
	_clock.advance(delta)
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
