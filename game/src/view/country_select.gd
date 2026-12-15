## 경기 전 화면: 국가 선택(32개국 카드)과 VS 화면.
## 단판: 고르면 상대 무작위 → VS → finished. 토너먼트: 고르면 picked만 보낸다.
## 좌표는 ui_layout.json(1920x1080 캔버스, 카드 512x192) 기준.
class_name CountrySelect
extends Control

signal finished(mine: Dictionary, opp: Dictionary)
signal picked(entry: Dictionary)
signal cancelled

const DIR := UiKit.DIR
const TEX_BG := preload(DIR + "backgrounds/country_select_background.png")
const TEX_VS := preload(DIR + "matchup/vs_matchup.png")
const TEX_CARD := preload(DIR + "cards/country_card_normal.png")
const TEX_CARD_SEL := preload(DIR + "cards/country_card_selected.png")
const CARD_K := 0.5   # 512x192 → 256x96
const VS_SECS := 2.8

var tournament_mode: bool = false
var _entries: Array[Dictionary] = []
var _cards: Array[TextureRect] = []
var _sel: int = -1
var _press_i: int = -1   # 누른 카드에서 손을 뗐을 때만 선택
var _start: Button
var _title: Label
var _pick: Control
var _vs: Control
var _vs_t: float = 0.0
var _mine: Dictionary
var _opp: Dictionary


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_entries = TeamData.load_all()
	_build_pick()
	_vs = Control.new()
	_vs.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vs.visible = false
	add_child(_vs)


func open(for_tournament: bool = false) -> void:
	tournament_mode = for_tournament
	_title.text = "CHOOSE YOUR NATION" if for_tournament else "SELECT YOUR COUNTRY"
	visible = true
	_pick.visible = true
	_vs.visible = false
	_select(-1)


# ---------------- 국가 선택 ----------------

func _build_pick() -> void:
	_pick = Control.new()
	_pick.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_pick)
	var bg := TextureRect.new()
	bg.texture = TEX_BG
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP   # 뒤 경기 화면 입력 막기
	_pick.add_child(bg)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 24
	v.offset_right = -24
	v.offset_top = 14
	v.offset_bottom = -14
	v.add_theme_constant_override("separation", 10)
	_pick.add_child(v)
	_title = UiKit.label(Hud.BOLD, 40, Hud.GOLD, 10)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	center.add_child(grid)
	for i in _entries.size():
		grid.add_child(_card(i))
	var bar := HBoxContainer.new()
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 20)
	v.add_child(bar)
	var back := UiKit.button("BACK", false)
	back.custom_minimum_size = Vector2(240, 60)
	back.pressed.connect(func() -> void:
		visible = false
		cancelled.emit())
	bar.add_child(back)
	_start = UiKit.button("START", true)
	_start.custom_minimum_size = Vector2(300, 75)
	_start.pressed.connect(_confirm)
	bar.add_child(_start)


func _card(i: int) -> Control:
	var e: Dictionary = _entries[i]
	var card := TextureRect.new()
	card.texture = TEX_CARD
	card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	card.stretch_mode = TextureRect.STRETCH_SCALE
	card.custom_minimum_size = Vector2(512, 192) * CARD_K
	card.mouse_filter = Control.MOUSE_FILTER_PASS   # 스크롤 드래그는 ScrollContainer로
	card.add_child(UiKit.rect(TeamData.flag(e), Vector2(34, 40) * CARD_K, Vector2(134, 112) * CARD_K))
	card.add_child(UiKit.text_at(Hud.PIXEL, 18, Hud.CREAM, str(e["code"]), Vector2(205, 30) * CARD_K, Vector2(265, 72) * CARD_K))
	var name := UiKit.text_at(Hud.BOLD, 13, Color(Hud.CREAM, 0.8), str(e["country"]), Vector2(205, 103) * CARD_K, Vector2(265, 55) * CARD_K)
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	card.add_child(name)
	card.gui_input.connect(func(ev: InputEvent) -> void:
		if not (ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT):
			return
		if ev.pressed:
			_press_i = i
		elif _press_i == i:
			_press_i = -1
			if _sel == i:
				_confirm()
			else:
				_select(i))
	_cards.append(card)
	return card


func _select(i: int) -> void:
	_sel = i
	for k in _cards.size():
		_cards[k].texture = TEX_CARD_SEL if k == i else TEX_CARD
	_start.disabled = i < 0


## 개발·시험용: 코드로 고르기
func pick_code(code: String) -> void:
	for i in _entries.size():
		if str(_entries[i]["code"]) == code:
			_select(i)
			_confirm()


func _confirm() -> void:
	if _sel < 0:
		return
	var mine: Dictionary = _entries[_sel]
	if tournament_mode:
		visible = false
		picked.emit(mine)
		return
	var o := randi() % (_entries.size() - 1)
	if o >= _sel:
		o += 1
	show_vs(mine, _entries[o])


# ---------------- VS 화면 ----------------

## 경기 직전 VS 화면. 끝나면 finished(내 팀, 상대 팀) — 상대는 색이 겹치면 원정 유니폼.
func show_vs(mine: Dictionary, opp: Dictionary, caption: String = "") -> void:
	var away := TeamData.needs_away(mine, opp)
	_mine = TeamData.make(mine, 0, false)
	_opp = TeamData.make(opp, 1, away)
	visible = true
	_pick.visible = false
	for c in _vs.get_children():
		c.queue_free()
	var st := UiKit.stage(_vs, TEX_VS)
	(st.get_parent() as Control).gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed:
			_vs_t = 0.0)   # 탭하면 건너뛰기
	if caption != "":
		st.add_child(UiKit.text_at(Hud.BOLD, 44, Hud.GOLD, caption, Vector2(0, 60), Vector2(1920, 80), HORIZONTAL_ALIGNMENT_CENTER))
	for s: Array in [[mine, false, 130.0, 170.0], [opp, away, 1225.0, 1265.0]]:
		var e: Dictionary = s[0]
		var nx: float = s[2]
		st.add_child(UiKit.rect(TeamData.flag(e), Vector2(nx, 230), Vector2(144, 90)))
		st.add_child(UiKit.text_at(Hud.BOLD, 64, Hud.CREAM, str(e["code"]), Vector2(nx + 160, 230), Vector2(405, 90)))
		st.add_child(UiKit.rect(TeamData.kit_preview(e, bool(s[1])), Vector2(float(s[3]), 365), Vector2(485, 485)))
		var sp := TeamData.specials(str(e["code"]))
		if str(sp["name"]) != "":
			st.add_child(UiKit.text_at(Hud.PIXEL, 20, Hud.GOLD, str(sp["name"]), Vector2(nx, 860), Vector2(565, 40), HORIZONTAL_ALIGNMENT_CENTER))
	_vs.visible = true
	_vs_t = VS_SECS


func _process(delta: float) -> void:
	if not _vs.visible:
		return
	_vs_t -= delta
	if _vs_t <= 0.0:
		_vs.visible = false
		visible = false
		finished.emit(_mine, _opp)
