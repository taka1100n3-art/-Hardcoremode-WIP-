extends Resource
## 武器1種類分のデータ

const TILE_SIZE := 16  # 1タイルのピクセル数

@export var id: StringName
@export var display_name: String
@export var attack_power: int = 1
@export var cooldown: float = 1.0        # 攻撃クールダウン（秒）
@export var attack_range_tiles: float = 1.0  # 攻撃範囲（タイル数）
@export var weight: float = 1.0          # 重さ（スタミナ消費・アイテム重量に使用）
@export var icon: Texture2D


func get_range_px() -> float:
	return attack_range_tiles * TILE_SIZE
