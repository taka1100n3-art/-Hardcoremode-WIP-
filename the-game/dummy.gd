extends Node2D
## 試し打ち用のかかし。"damageable" グループの対象は take_damage() を持つこと。

const MAX_HP := 20

var hp := MAX_HP
var hit_radius := 6.0  # 当たりの大きさ
var _flash := 0.0


func _ready() -> void:
	add_to_group("damageable")


func take_damage(amount: int) -> void:
	hp -= amount
	_flash = 0.15
	print("かかしに %d ダメージ（残りHP %d）" % [amount, maxi(hp, 0)])
	if hp <= 0:
		hp = MAX_HP  # 倒れたら全回復
	queue_redraw()


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash -= delta
		queue_redraw()


func _draw() -> void:
	var body := Color.WHITE if _flash > 0.0 else Color("a0522d")
	draw_rect(Rect2(-5, -8, 10, 16), body)
	draw_rect(Rect2(-8, -14, 16, 3), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(-7, -13, 14.0 * hp / MAX_HP, 1), Color("e04040"))
