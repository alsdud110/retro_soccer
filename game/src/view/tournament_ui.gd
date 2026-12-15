## 토너먼트·결과 화면: 이어하기 메뉴, 조별리그 표, 대진표, 경기 결과·통계, 우승 세리머니.
## 진행 규칙과 저장은 Tournament(src/meta)가 맡고, 여기서는 그리기와 버튼만 한다.
class_name TournamentUI
extends Control

signal play_pressed(opp_code: String, caption: String)
signal result_closed(action: String)   # "continue"(토너먼트) / "again" / "title"
signal new_tournament
signal to_title

const DIR := UiKit.DIR
const TEX_GROUPS := preload(DIR + "tournament/group_stage_template.png")
const TEX_KO := preload(DIR + "tournament/knockout_template.png")
const TEX_ROW_SEL := preload(DIR + "tournament/group_row_selected.png")
const TEX_SLOT_SEL := preload(DIR + "tournament/match_slot_selected.png")
const TEX_RESULT := preload(DIR + "results/match_result_template.png")
const TEX_CHAMP_BG := preload(DIR + "backgrounds/champion_background.png")
const TEX_TROPHY := preload(DIR + "trophy/champion_trophy.png")
const EV := "res://assets/ui/events/"
const RESULT_TEX := {"victory": preload(EV + "victory.png"), "defeat": preload(EV + "defeat.png"), "draw": preload(EV + "draw.png"), "pk": preload(EV + "penalty_kick.png")}
## ui_layout.json 좌표(1920x1080)
const GROUP_PANELS: Array[Rect2] = [Rect2(120, 130, 790, 400), Rect2(1000, 130, 790, 400), Rect2(120, 580, 790, 400), Rect2(1000, 580, 790, 400)]
const ROW_Y: Array[float] = [112.0, 173.0, 234.0, 295.0]
const ROW_X := 41.0
const ROW_W := 708.0
const ROW_H := 50.0
const KO_SLOTS: Array = [
	[Rect2(95, 249, 280, 84), Rect2(95, 431, 280, 84), Rect2(95, 614, 280, 84), Rect2(95, 796, 280, 84),
		Rect2(1545, 249, 280, 84), Rect2(1545, 431, 280, 84), Rect2(1545, 614, 280, 84), Rect2(1545, 796, 280, 84)],
	[Rect2(355, 340, 280, 84), Rect2(355, 705, 280, 84), Rect2(1285, 340, 280, 84), Rect2(1285, 705, 280, 84)],
	[Rect2(615, 523, 280, 84), Rect2(1025, 523, 280, 84)],
	[Rect2(815, 104, 290, 98)],
]
const STAT_ROWS: Array[float] = [439.0, 530.0, 621.0, 712.0, 803.0]

var tour: Tournament
var _page: int = 0   # 조별 표 0 = A~D, 1 = E~H
var _trophy: TextureRect
var _champ_t: float = -1.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false


func _clear() -> Control:
	for c in get_children():
		c.queue_free()
	visible = true
	return self


func close() -> void:
	for c in get_children():
		c.queue_free()
	visible = false


# ---------------- 이어하기 메뉴 ----------------

## 저장된 대회가 있을 때: 이어하기 / 새로 시작 / 뒤로
func show_menu(saved: Tournament) -> void:
	var st := UiKit.stage(_clear(), TEX_GROUPS)
	st.add_child(UiKit.text_at(Hud.BOLD, 64, Hud.GOLD, "TOURNAMENT", Vector2(0, 230), Vector2(1920, 110), HORIZONTAL_ALIGNMENT_CENTER))
	st.add_child(UiKit.rect(UiKit.flag_of(saved.user_code), Vector2(760, 380), Vector2(144, 90)))
	st.add_child(UiKit.text_at(Hud.PIXEL, 30, Hud.CREAM, "%s  ·  %s" % [saved.user_code, saved.stage_label()], Vector2(920, 380), Vector2(900, 90)))
	var col := VBoxContainer.new()
	col.position = Vector2(660, 540)
	col.size = Vector2(600, 400)
	col.add_theme_constant_override("separation", 26)
	st.add_child(col)
	var cont := UiKit.button("CONTINUE", true, 30)
	cont.custom_minimum_size = Vector2(600, 110)
	cont.pressed.connect(func() -> void: show_hub(saved))
	col.add_child(cont)
	var fresh := UiKit.button("NEW TOURNAMENT", false, 24)
	fresh.custom_minimum_size = Vector2(600, 90)
	fresh.pressed.connect(func() -> void:
		close()
		new_tournament.emit())
	col.add_child(fresh)
	var back := UiKit.button("BACK", false, 24)
	back.custom_minimum_size = Vector2(600, 90)
	back.pressed.connect(_go_title)
	col.add_child(back)


func _go_title() -> void:
	close()
	to_title.emit()


# ---------------- 대회 현황(조별 표 / 대진표) ----------------

func show_hub(t: Tournament) -> void:
	tour = t
	if t.stage() == "GROUP":
		_page = 0 if "ABCD".contains(t.group_of(t.user_code)) else 1
		_draw_groups()
	else:
		_draw_bracket()


func _hub_bar(st: Control) -> void:
	st.add_child(UiKit.text_at(Hud.BOLD, 46, Hud.GOLD, tour.stage_label(), Vector2(0, 52), Vector2(1920, 70), HORIZONTAL_ALIGNMENT_CENTER))
	var bar := HBoxContainer.new()
	bar.position = Vector2(0, 975)
	bar.size = Vector2(1920, 90)
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 28)
	st.add_child(bar)
	var menu := UiKit.button("SAVE & EXIT", false, 22)
	menu.custom_minimum_size = Vector2(320, 84)
	menu.pressed.connect(_go_title)
	bar.add_child(menu)
	if tour.stage() == "GROUP":
		var flip := UiKit.button("GROUPS E-H" if _page == 0 else "GROUPS A-D", false, 22)
		flip.custom_minimum_size = Vector2(320, 84)
		flip.pressed.connect(func() -> void:
			_page = 1 - _page
			_draw_groups())
		bar.add_child(flip)
	var next := tour.next_user_match()
	if next.is_empty():
		var champ := tour.champion()
		var done := UiKit.button("CHAMPION: %s" % champ if champ != "" else "FINISH", true, 24)
		done.custom_minimum_size = Vector2(520, 84)
		done.pressed.connect(func() -> void:
			Tournament.delete_save()
			_go_title())
		bar.add_child(done)
		return
	var opp := str(next["opp"])
	var play := UiKit.button("PLAY  vs %s" % opp, true, 26)
	play.custom_minimum_size = Vector2(520, 84)
	play.pressed.connect(func() -> void:
		close()
		play_pressed.emit(opp, tour.stage_label()))
	bar.add_child(play)


func _draw_groups() -> void:
	var st := UiKit.stage(_clear(), TEX_GROUPS)
	var gs := tour.groups()
	for k in 4:
		var g: String = gs[_page * 4 + k]
		var panel := GROUP_PANELS[k]
		st.add_child(UiKit.text_at(Hud.BOLD, 40, Hud.GOLD, "GROUP " + g, panel.position + Vector2(60, 18), Vector2(330, 60)))
		st.add_child(UiKit.text_at(Hud.PIXEL, 16, Color(Hud.CREAM, 0.7), "P   W  D  L   GD  PTS", panel.position + Vector2(390, 28), Vector2(380, 50), HORIZONTAL_ALIGNMENT_RIGHT))
		var rows := tour.standings(g)
		for r in rows.size():
			var row: Dictionary = rows[r]
			var code := str(row["code"])
			var at := panel.position + Vector2(ROW_X, ROW_Y[r])
			if code == tour.user_code:
				st.add_child(UiKit.rect(TEX_ROW_SEL, at, Vector2(ROW_W, ROW_H), TextureRect.STRETCH_SCALE))
			var col := Hud.GOLD if r < 2 else Hud.CREAM   # 상위 2팀 진출권
			st.add_child(UiKit.text_at(Hud.PIXEL, 18, col, str(r + 1), at + Vector2(10, 0), Vector2(30, ROW_H)))
			st.add_child(UiKit.rect(UiKit.flag_of(code), at + Vector2(46, 6), Vector2(60, 38)))
			st.add_child(UiKit.text_at(Hud.PIXEL, 20, col, code, at + Vector2(116, 0), Vector2(120, ROW_H)))
			var gd := int(row["gd"])
			var nums := "%d  %d  %d  %d  %+3d  %3d" % [int(row["p"]), int(row["w"]), int(row["d"]), int(row["l"]), gd, int(row["pts"])]
			st.add_child(UiKit.text_at(Hud.PIXEL, 18, Hud.CREAM, nums, at + Vector2(250, 0), Vector2(440, ROW_H), HORIZONTAL_ALIGNMENT_RIGHT))
	_hub_bar(st)


func _draw_bracket() -> void:
	var st := UiKit.stage(_clear(), TEX_KO)
	var br := tour.bracket()
	for rnd in br.size():
		var ms: Array = br[rnd]
		for i in ms.size():
			var m: Dictionary = ms[i]
			var r: Rect2 = KO_SLOTS[rnd][i]
			var a := str(m["a"])
			var b := str(m["b"])
			if (a == tour.user_code or b == tour.user_code) and str(m["winner"]) == "":
				st.add_child(UiKit.rect(TEX_SLOT_SEL, r.position - Vector2(8, 6), r.size + Vector2(16, 12), TextureRect.STRETCH_SCALE))
			_slot_side(st, r, a, int(m["ga"]), str(m["winner"]), 0)
			_slot_side(st, r, b, int(m["gb"]), str(m["winner"]), 1)
			var pk: Array = m["pk"]
			if pk.size() == 2:
				st.add_child(UiKit.text_at(Hud.PIXEL, 12, Hud.GOLD, "PK %d-%d" % [int(pk[0]), int(pk[1])], r.position + Vector2(r.size.x - 96, r.size.y - 4), Vector2(96, 22), HORIZONTAL_ALIGNMENT_RIGHT))
	_hub_bar(st)


## 대진 칸 한 줄(위 = a, 아래 = b): 국기·코드·점수. 진 팀은 흐리게.
func _slot_side(st: Control, r: Rect2, code: String, goals: int, winner: String, side: int) -> void:
	var y := r.position.y + 6.0 + side * (r.size.y - 12.0) * 0.5
	var h := (r.size.y - 12.0) * 0.5
	if code == "":
		st.add_child(UiKit.text_at(Hud.PIXEL, 16, Color(Hud.CREAM, 0.35), "---", Vector2(r.position.x + 60, y), Vector2(120, h)))
		return
	var dim := winner != "" and winner != code
	var col := Color(Hud.CREAM, 0.4) if dim else (Hud.GOLD if code == tour.user_code else Hud.CREAM)
	st.add_child(UiKit.rect(UiKit.flag_of(code), Vector2(r.position.x + 52, y + 4), Vector2(48, h - 8)))
	st.add_child(UiKit.text_at(Hud.PIXEL, 18, col, code, Vector2(r.position.x + 108, y), Vector2(100, h)))
	if goals >= 0:
		st.add_child(UiKit.text_at(Hud.PIXEL, 18, col, str(goals), Vector2(r.position.x + r.size.x - 70, y), Vector2(40, h), HORIZONTAL_ALIGNMENT_RIGHT))


# ---------------- 경기 결과·통계 ----------------

## info: {"codes": [a, b], "score": [ga, gb], "pk": [] 또는 [pa, pb], "stats": {"POSSESSION": ["55%","45%"], ...},
##        "result": "victory"/"defeat"/"draw", "tournament": bool, "reason": String}
func show_result(info: Dictionary) -> void:
	var st := UiKit.stage(_clear(), TEX_RESULT)
	var pk: Array = info["pk"]
	var key := "pk" if pk.size() == 2 else str(info["result"])
	st.add_child(UiKit.rect(RESULT_TEX[key], Vector2(660, -10), Vector2(600, 200)))
	var codes: Array = info["codes"]
	var score: Array = info["score"]
	# 점수 상자(395,174 1130x228)
	for i in 2:
		var x := 430.0 if i == 0 else 1300.0
		st.add_child(UiKit.rect(UiKit.flag_of(str(codes[i])), Vector2(x, 200), Vector2(190, 120)))
		st.add_child(UiKit.text_at(Hud.PIXEL, 30, Hud.CREAM, str(codes[i]), Vector2(x - 20, 325), Vector2(230, 60), HORIZONTAL_ALIGNMENT_CENTER))
	st.add_child(UiKit.text_at(Hud.PIXEL, 96, Hud.GOLD, "%d - %d" % [int(score[0]), int(score[1])], Vector2(640, 200), Vector2(640, 130), HORIZONTAL_ALIGNMENT_CENTER))
	var sub := "FULL TIME"
	if pk.size() == 2:
		sub = "PENALTIES %d - %d" % [int(pk[0]), int(pk[1])]
	elif str(info.get("reason", "")) != "REGULATION":
		sub = "AFTER EXTRA TIME"
	st.add_child(UiKit.text_at(Hud.PIXEL, 22, Hud.CREAM, sub, Vector2(640, 330), Vector2(640, 50), HORIZONTAL_ALIGNMENT_CENTER))
	var stats: Dictionary = info["stats"]
	var keys := stats.keys()
	for i in mini(keys.size(), STAT_ROWS.size()):
		var y := STAT_ROWS[i]
		var vals: Array = stats[keys[i]]
		st.add_child(UiKit.text_at(Hud.PIXEL, 26, Hud.CREAM, str(vals[0]), Vector2(440, y), Vector2(200, 75), HORIZONTAL_ALIGNMENT_CENTER))
		st.add_child(UiKit.text_at(Hud.PIXEL, 22, Color(Hud.CREAM, 0.75), str(keys[i]), Vector2(700, y), Vector2(520, 75), HORIZONTAL_ALIGNMENT_CENTER))
		st.add_child(UiKit.text_at(Hud.PIXEL, 26, Hud.CREAM, str(vals[1]), Vector2(1280, y), Vector2(200, 75), HORIZONTAL_ALIGNMENT_CENTER))
	var bar := HBoxContainer.new()
	bar.position = Vector2(0, 975)
	bar.size = Vector2(1920, 90)
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 28)
	st.add_child(bar)
	var acts: Array = [["CONTINUE", "continue", true]] if bool(info["tournament"]) else [["MENU", "title", false], ["PLAY AGAIN", "again", true]]
	for a: Array in acts:
		var b := UiKit.button(str(a[0]), bool(a[2]), 26)
		b.custom_minimum_size = Vector2(400, 84)
		var act := str(a[1])
		b.pressed.connect(func() -> void:
			close()
			result_closed.emit(act))
		bar.add_child(b)


# ---------------- 우승 세리머니 ----------------

func show_champion(code: String) -> void:
	var st := UiKit.stage(_clear(), TEX_CHAMP_BG)
	_trophy = UiKit.rect(TEX_TROPHY, Vector2(660, 150), Vector2(600, 600))
	_trophy.pivot_offset = _trophy.size * 0.5
	st.add_child(_trophy)
	st.add_child(UiKit.rect(RESULT_TEX["victory"], Vector2(560, -20), Vector2(800, 260)))
	st.add_child(UiKit.rect(UiKit.flag_of(code), Vector2(700, 770), Vector2(160, 100)))
	st.add_child(UiKit.text_at(Hud.BOLD, 72, Hud.GOLD, code + "  CHAMPIONS", Vector2(880, 770), Vector2(900, 100)))
	var b := UiKit.button("BACK TO TITLE", true, 26)
	b.position = Vector2(760, 920)
	b.custom_minimum_size = Vector2(400, 84)
	b.pressed.connect(func() -> void:
		Tournament.delete_save()
		_go_title())
	st.add_child(b)
	_champ_t = 0.0


func _process(delta: float) -> void:
	if _champ_t < 0.0 or not is_instance_valid(_trophy):
		return
	_champ_t += delta
	# 트로피: 튀어나오며 커진 뒤 천천히 흔들림
	var s := minf(_champ_t / 0.5, 1.0)
	var pop := 1.0 + sin(minf(_champ_t, 0.8) * PI / 0.8) * 0.15
	_trophy.scale = Vector2.ONE * ease(s, 0.4) * pop
	_trophy.rotation = sin(_champ_t * 2.0) * 0.04
