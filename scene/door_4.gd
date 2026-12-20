extends Area2D

@export var door_index: int = 1
@export var door_label: String = "Door 1"
@export var delivery_anim_name: String = ""
@export var prompt_offset: Vector2 = Vector2(0, -36)

var _player_in_range: bool = false
var _prompt: Label

func _ready() -> void:
	monitoring = true
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	_prompt = get_node_or_null("Label") as Label
	if _prompt == null:
		_prompt = Label.new()
		_prompt.position = prompt_offset
		add_child(_prompt)

	_prompt.visible = false
	_prompt.z_index = 200
	_prompt.add_theme_font_size_override("font_size", 12)
	_prompt.add_theme_color_override("font_color", Color.WHITE)
	_prompt.add_theme_color_override("font_outline_color", Color.BLACK)
	_prompt.add_theme_constant_override("outline_size", 4)

func _is_player(node: Node) -> bool:
	return node != null and (node.is_in_group("player") or node.name.to_lower().contains("player"))

func _update_prompt() -> void:
	if not _player_in_range or _prompt == null:
		return
	var rs := get_node_or_null("/root/RunState")
	if rs == null:
		_prompt.visible = false
		return

	if not rs.order_taken:
		if rs.is_door_unlocked(door_index):
			_prompt.text = "[E] Take Order"
			_prompt.visible = true
		else:
			_prompt.visible = false
	elif rs.is_order_complete() and rs.active_door_name == door_label:
		_prompt.text = "[E] Deliver Order"
		_prompt.visible = true
	else:
		_prompt.visible = false

func _on_body_entered(body: Node) -> void:
	if _is_player(body):
		_player_in_range = true
		_update_prompt()

func _on_body_exited(body: Node) -> void:
	if _is_player(body):
		_player_in_range = false
		if _prompt != null:
			_prompt.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if not _player_in_range:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		var rs := get_node_or_null("/root/RunState")
		if rs == null:
			return

		if not rs.order_taken and rs.is_door_unlocked(door_index):
			get_viewport().set_input_as_handled()
			rs.generate_order_for_door(door_label, door_index)
			_update_prompt()
		elif rs.is_order_complete() and rs.active_door_name == door_label:
			get_viewport().set_input_as_handled()
			rs.deliver_order(delivery_anim_name)
			_update_prompt()
