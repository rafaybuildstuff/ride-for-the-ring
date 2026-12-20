extends Area2D

@export var door_index: int = 1
@export var door_label: String = "Door 1"
@export var prompt_offset: Vector2 = Vector2(-200, -29)
@export var cooldown_sec: float = 0.25

var _player: Node2D = null
var _prompt: Label = null
var _e_was_down: bool = false
var _cooldown: float = 0.0

func _ready() -> void:
	monitoring = true
	monitorable = true

	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)

	_setup_prompt()

func _setup_prompt() -> void:
	var existing := get_node_or_null("Label") as Label
	if existing != null:
		_prompt = existing
	else:
		_prompt = Label.new()
		_prompt.name = "PromptLabel"
		add_child(_prompt)

	_prompt.top_level = false
	_prompt.anchors_preset = Control.PRESET_TOP_LEFT
	_prompt.offset_left = 0.0
	_prompt.offset_top = 0.0
	_prompt.offset_right = 0.0
	_prompt.offset_bottom = 0.0
	_prompt.pivot_offset = Vector2.ZERO
	_prompt.scale = Vector2.ONE
	_prompt.rotation = 0.0
	_prompt.position = prompt_offset

	_prompt.visible = true
	_prompt.z_index = 300
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt.add_theme_font_size_override("font_size", 12)
	_prompt.add_theme_color_override("font_color", Color.WHITE)
	_prompt.add_theme_color_override("font_outline_color", Color.BLACK)
	_prompt.add_theme_constant_override("outline_size", 3)

func _is_player(node: Node) -> bool:
	if node == null or not (node is Node2D):
		return false
	if node.is_in_group("player"):
		return true
	var n := node.name.to_lower()
	return n.contains("player") or n.contains("rider")

func _find_player() -> Node2D:
	if _player != null and is_instance_valid(_player):
		return _player
	for body in get_overlapping_bodies():
		if _is_player(body):
			_player = body as Node2D
			return _player
	for n in get_tree().get_nodes_in_group("player"):
		if n is Node2D and is_instance_valid(n):
			_player = n as Node2D
			return _player
	return null

func _get_run_state() -> Node:
	return get_node_or_null("/root/RunState")

func _get_room_number(rs: Node) -> int:
	if rs != null and ("current_door_index" in rs):
		var idx := int(rs.get("current_door_index"))
		if idx > 0:
			return idx
	return maxi(1, door_index)

func _update_label_text(rs: Node) -> void:
	if _prompt == null:
		return
	_prompt.visible = true
	_prompt.position = prompt_offset

	if rs == null:
		_prompt.text = "[E] Room %d Order" % door_index
		return

	if "current_door_index" in rs and "max_doors" in rs:
		if int(rs.get("current_door_index")) > int(rs.get("max_doors")):
			_prompt.text = "All Orders Done"
			return

	var taken := bool(rs.get("order_taken")) if ("order_taken" in rs) else false
	var complete := bool(rs.call("is_order_complete")) if rs.has_method("is_order_complete") else false
	var room_num := _get_room_number(rs)

	if taken and complete:
		_prompt.text = "[E] Deliver Room %d" % room_num
	elif taken:
		_prompt.text = "Room %d Order Active" % room_num
	else:
		_prompt.text = "[E] Order Room %d" % room_num

func _take_order(rs: Node) -> void:
	if rs == null or not rs.has_method("generate_order_for_door"):
		return
	var room_num := _get_room_number(rs)
	var room_name := "Room %d" % room_num
	var arg_count := 0
	for method_info in rs.get_method_list():
		if String(method_info.get("name", "")) == "generate_order_for_door":
			arg_count = int(method_info.get("args", []).size())
			break
	if arg_count >= 2:
		rs.call("generate_order_for_door", room_name, room_num)
	else:
		rs.call("generate_order_for_door", room_name)

func _deliver_order(rs: Node) -> void:
	if rs == null or not rs.has_method("deliver_order"):
		return
	if bool(rs.call("deliver_order")):
		var p := _find_player()
		if p != null and ("has_grocery" in p):
			p.set("has_grocery", false)

func _process(delta: float) -> void:
	if _cooldown > 0.0:
		_cooldown = maxf(0.0, _cooldown - delta)

	var rs := _get_run_state()
	_update_label_text(rs)

	var e_down := Input.is_key_pressed(KEY_E)
	var p := _find_player()
	if p != null and rs != null and e_down and not _e_was_down and _cooldown <= 0.0:
		var taken := bool(rs.get("order_taken")) if ("order_taken" in rs) else false
		var complete := bool(rs.call("is_order_complete")) if rs.has_method("is_order_complete") else false
		if not taken:
			_cooldown = cooldown_sec
			_take_order(rs)
		elif complete:
			_cooldown = cooldown_sec
			_deliver_order(rs)

	_e_was_down = e_down

func _on_body_entered(body: Node) -> void:
	if _is_player(body):
		_player = body as Node2D

func _on_body_exited(body: Node) -> void:
	if body == _player:
		_player = null
