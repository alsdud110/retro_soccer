## 경기 선수 상태 (sim 전용 데이터).
class_name SimPlayer
extends RefCounted

var id: int = 0
var team: int = 0
var number: int = 1
var is_gk: bool = false
var pos: Vector2 = Vector2.ZERO
var vel: Vector2 = Vector2.ZERO
var facing: Vector2 = Vector2.RIGHT
## 동작: "" | "kick" | "slide" | "shoulder" | "down" | "stumble" | "restart_hold" | "comet" | "ghost" | "sweep" | "wall"
var action: String = ""
var action_until: int = 0
var action_dir: Vector2 = Vector2.ZERO
var action_hit: bool = false
var no_touch_until: int = 0
var dashing: bool = false
var dash_dir: int = 0
var tired_until: int = 0
var yellow: int = 0
var sent_off: bool = false
var role: String = ""            ## carrier | support | chaser | cover | gk
# GK 상태기계(§4.3)
var gk_state: String = "IDLE"
var gk_until: int = 0
var gk_target: Vector2 = Vector2.ZERO
var gk_diving: bool = false
var gk_wall_until: int = 0
# AI
var ai_next: int = 0
var ai_move: Vector2 = Vector2.ZERO


func busy(t: int) -> bool:
	return action != "" and t < action_until


func can_touch(t: int) -> bool:
	return not sent_off and t >= no_touch_until and not (action in ["down", "stumble"] and t < action_until)
