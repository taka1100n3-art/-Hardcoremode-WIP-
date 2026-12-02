extends Node2D

const TILE := 16
const MAP_HALF := 40  # 地面の広さ（タイル数の半分）


func _ready() -> void:
	$Hud.setup($Player)


# 移動が分かるように市松模様の地面を描画
# （プレイヤーは子ノードなので、この上に描かれる）
func _draw() -> void:
	for x in range(-MAP_HALF, MAP_HALF):
		for y in range(-MAP_HALF, MAP_HALF):
			var c := Color("2f4f2f") if (x + y) % 2 == 0 else Color("385c38")
			draw_rect(Rect2(x * TILE, y * TILE, TILE, TILE), c)
