extends CharacterBody2D

signal weapon_slot_changed(index: int)

const WeaponDB = preload("res://weapon_db.gd")

const SPEED := 90.0  # ゲーム内ピクセル/秒
const SLOT_COUNT := 2
const BODY_CENTER := Vector2(0, -3)  # 攻撃の基点（体の中心）
const SWING_TIME := 0.15             # 振りのアニメ時間（秒）
const SWING_ARC := PI * 2.0 / 3.0    # 振りの角度（120度）

# --- スタミナ設定（素手の状態＝これ以上は良くならない基準値） ---
const STAMINA_MAX := 50.0
const STAMINA_REGEN_BASE := 2.0   # 回復速度（/秒）※最初は0.2だったが遅すぎたため仮に2.0
const STAMINA_WAIT_BASE := 5.0    # 回復開始までの待ち時間（秒）
const WEIGHT_PENALTY := 0.05      # 持ち物の重さ1あたりの悪化率（+5%）

# --- 連続攻撃ペナルティ ---
const CHAIN_COST_MULT := 1.25     # 連続1回ごとに、前回の消費量の何倍か
const CHAIN_RESET_TIME := 2.0     # 最後の攻撃からこの秒数あけると連続が途切れる

var facing := Vector2.DOWN
var weapon_slots: Array = []  # WeaponData か null（空きスロット）
var current_slot := 0

var max_stamina := STAMINA_MAX
var stamina := STAMINA_MAX

var _regen_wait_left := 0.0
var _chain_id: StringName = &""  # 連続中の武器
var _chain_count := 0              # 連続で攻撃した回数
var _chain_timer := 0.0
var _cooldown_left := 0.0
var _swing_t := -1.0  # 0以上なら振っている最中
var _swing_dir := Vector2.DOWN
var _swing_range := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	weapon_slots.resize(SLOT_COUNT)
	weapon_slots[0] = WeaponDB.wooden_club()  # スロット1: 木製棍棒 / スロット2: 空き


func get_current_weapon():
	return weapon_slots[current_slot]


func select_slot(index: int) -> void:
	if index < 0 or index >= SLOT_COUNT or index == current_slot:
		return
	current_slot = index
	weapon_slot_changed.emit(index)
	queue_redraw()


# ---------------- スタミナ ----------------

# 持ち物の合計重量（今は武器スロットの中身。インベントリができたらここに足す）
func get_carried_weight() -> float:
	var total := 0.0
	for w in weapon_slots:
		if w != null:
			total += w.weight
	return total


# 重さによる悪化倍率。1.0（素手）より小さくならない
func _weight_multiplier() -> float:
	return maxf(1.0, 1.0 + get_carried_weight() * WEIGHT_PENALTY)


# 回復速度（/秒）。素手の値より大きくならない
func get_regen_rate() -> float:
	return minf(STAMINA_REGEN_BASE / _weight_multiplier(), STAMINA_REGEN_BASE)


# 回復開始までの待ち時間（秒）。素手の値より短くならない
func get_regen_wait() -> float:
	return maxf(STAMINA_WAIT_BASE * _weight_multiplier(), STAMINA_WAIT_BASE)


func is_regen_waiting() -> bool:
	return _regen_wait_left > 0.0


func _update_stamina(delta: float) -> void:
	if _regen_wait_left > 0.0:
		_regen_wait_left = maxf(_regen_wait_left - delta, 0.0)
	elif stamina < max_stamina:
		stamina = minf(stamina + get_regen_rate() * delta, max_stamina)


# 次の攻撃のスタミナ消費量。同じ武器で連続するほど 1.25 倍ずつ増える
# （1回目=重さ、2回目=重さ×1.25、3回目=重さ×1.25²…）
func get_attack_cost(w) -> float:
	var n := _chain_count if (_chain_count > 0 and _chain_id == w.id) else 0
	return w.weight * pow(CHAIN_COST_MULT, n)


# HUD表示用：今の武器で次に攻撃したときの消費量（武器なしは0）
func get_next_attack_cost() -> float:
	var w = get_current_weapon()
	return 0.0 if w == null else get_attack_cost(w)


# スタミナを消費する。足りなければ false（消費しない）
func use_stamina(cost: float) -> bool:
	if stamina < cost:
		return false
	stamina -= cost
	_regen_wait_left = get_regen_wait()  # 消費するたびに待ち時間をリセット
	return true


# ---------------- 入力・移動・攻撃 ----------------

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_1:
				select_slot(0)
			KEY_2:
				select_slot(1)


func _physics_process(delta: float) -> void:
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	_update_stamina(delta)
	if _chain_count > 0:
		_chain_timer -= delta
		if _chain_timer <= 0.0:
			_chain_count = 0
	if _swing_t >= 0.0:
		_swing_t += delta
		if _swing_t >= SWING_TIME:
			_swing_t = -1.0

	var dir := Vector2(
		int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A)),
		int(Input.is_physical_key_pressed(KEY_S)) - int(Input.is_physical_key_pressed(KEY_W))
	)
	if dir != Vector2.ZERO:
		dir = dir.normalized()
		facing = dir
	velocity = dir * SPEED
	move_and_slide()

	# スペースキー：通常攻撃（押しっぱなしでもクールダウン明けに再攻撃）
	if Input.is_physical_key_pressed(KEY_SPACE):
		try_attack()

	queue_redraw()


func try_attack() -> void:
	var w = get_current_weapon()
	if w == null or _cooldown_left > 0.0:
		return
	# 武器の重さ（連続攻撃ならその倍率）分のスタミナを消費。足りなければ攻撃できない
	if not use_stamina(get_attack_cost(w)):
		return
	# 連続回数を更新（別の武器に持ち替えていたら1回目からやり直し）
	if _chain_count > 0 and _chain_id == w.id:
		_chain_count += 1
	else:
		_chain_id = w.id
		_chain_count = 1
	_chain_timer = CHAIN_RESET_TIME
	_cooldown_left = w.cooldown
	_swing_dir = facing
	_swing_range = w.get_range_px()
	_swing_t = 0.0

	# 扇形（向いている方向 ±60度、半径=攻撃範囲）にいる対象にダメージ
	var origin := global_position + BODY_CENTER
	for node in get_tree().get_nodes_in_group("damageable"):
		var to: Vector2 = node.global_position - origin
		var radius: float = node.hit_radius if "hit_radius" in node else 0.0
		if to.length() > _swing_range + radius:
			continue
		if absf(angle_difference(_swing_dir.angle(), to.angle())) > SWING_ARC / 2.0:
			continue
		node.take_damage(w.attack_power)


# 仮の騎士をコードで描画（足元が原点）
func _draw() -> void:
	# 影
	draw_rect(Rect2(-6, 4, 12, 3), Color(0, 0, 0, 0.3))
	# 胴体
	draw_rect(Rect2(-5, -6, 10, 11), Color("4a6fa5"))
	# 頭
	draw_rect(Rect2(-4, -12, 8, 6), Color("d9b38c"))
	# 兜
	draw_rect(Rect2(-4, -13, 8, 3), Color("8a8a99"))

	# 手に持っている武器
	var weapon = get_current_weapon()
	if weapon == null or weapon.icon == null:
		return
	var angle := facing.angle()
	if _swing_t >= 0.0:
		# 振っている間：扇形の端から端へ武器を回し、軌跡の弧を描く
		var start := _swing_dir.angle() - SWING_ARC / 2.0
		var p := _swing_t / SWING_TIME
		angle = start + SWING_ARC * p
		draw_arc(BODY_CENTER, _swing_range, start, angle, 16, Color(1, 1, 1, 0.8), 2.0)
	# アイコンは右上向きに描いてあるので、-45度分を補正して回転
	draw_set_transform(BODY_CENTER + Vector2.from_angle(angle) * 11.0, angle + PI / 4.0, Vector2.ONE)
	draw_texture(weapon.icon, Vector2(-8, -8))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
