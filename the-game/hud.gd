extends CanvasLayer
## 画面左下：武器スロット＋スタミナゲージ

const SLOT_SIZE := 96
const MARGIN := 24
const GAP := 12
const ICON_PAD := 12
const BAR_W := SLOT_SIZE * 2 + GAP  # スロット2つ分の幅
const BAR_H := 20

var _player
var _canvas: Control
var _last_state: Array = []


func _ready() -> void:
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.draw.connect(_on_canvas_draw)
	add_child(_canvas)
	get_viewport().size_changed.connect(_canvas.queue_redraw)


func setup(player) -> void:
	_player = player
	_player.weapon_slot_changed.connect(func(_i: int): _canvas.queue_redraw())
	_canvas.queue_redraw()


# スタミナは常に変化するので、値が変わったときだけ再描画する
func _process(_delta: float) -> void:
	if _player == null:
		return
	var state := [snappedf(_player.stamina, 0.01), _player.is_regen_waiting(), snappedf(_player.get_next_attack_cost(), 0.01)]
	if state != _last_state:
		_last_state = state
		_canvas.queue_redraw()


func _on_canvas_draw() -> void:
	if _player == null:
		return
	var view_h := get_viewport().get_visible_rect().size.y
	var font := ThemeDB.fallback_font

	# --- 武器スロット ---
	for i in _player.weapon_slots.size():
		var pos := Vector2(MARGIN + i * (SLOT_SIZE + GAP), view_h - MARGIN - SLOT_SIZE)
		var rect := Rect2(pos, Vector2(SLOT_SIZE, SLOT_SIZE))
		var selected: bool = (i == _player.current_slot)
		_canvas.draw_rect(rect, Color(0, 0, 0, 0.55))
		var border := Color("f2c94c") if selected else Color(1, 1, 1, 0.35)
		_canvas.draw_rect(rect, border, false, 4.0 if selected else 2.0)
		var w = _player.weapon_slots[i]
		if w != null and w.icon != null:
			_canvas.draw_texture_rect(w.icon, rect.grow(-ICON_PAD), false)
		_canvas.draw_string(font, pos + Vector2(8, 24), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 20)

	# --- スタミナゲージ（スロットの上） ---
	var bar_pos := Vector2(MARGIN, view_h - MARGIN - SLOT_SIZE - GAP - BAR_H)
	var bar := Rect2(bar_pos, Vector2(BAR_W, BAR_H))
	var ratio := clampf(_player.stamina / _player.max_stamina, 0.0, 1.0)
	# 回復待ち中はオレンジ、回復中・満タンは緑
	var fill := Color("e0932f") if _player.is_regen_waiting() else Color("5fbf5f")
	_canvas.draw_rect(bar, Color(0, 0, 0, 0.55))
	_canvas.draw_rect(Rect2(bar_pos, Vector2(BAR_W * ratio, BAR_H)), fill)
	_canvas.draw_rect(bar, Color(1, 1, 1, 0.5), false, 2.0)
	var label := "STAMINA  %d / %d    NEXT -%.1f" % [
		floori(_player.stamina), roundi(_player.max_stamina), _player.get_next_attack_cost()
	]
	_canvas.draw_string(font, bar_pos + Vector2(8, 15), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
