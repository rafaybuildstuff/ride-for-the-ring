extends Area2D

@export var shop_ui_scene: PackedScene = preload("res://scene/fruits_rack.tscn")
@export var interact_action: String = "interact"
@export var prompt_text: String = "[E]"
@export var prompt_offset: Vector2 = Vector2(0, -45)
@export var items: Array[Dictionary] = [
	{"id": "watermelon", "name": "Watermelon", "price": 10},
	{"id": "banana", "name": "Banana", "price": 5},
	{"id": "orange", "name": "Orange", "price": 5},
	{"id": "strawberry", "name": "Strawberry", "price": 5},
]

@onready var rack_sprite: Node2D = get_node_or_null("Sprite2D") as Node2D
@onready var prompt_label: Label = get_node_or_null("PromptLabel") as Label

var _player_in_range: Node = null
var _shop_ui: CanvasLayer = null
var _shop_open: bool = false

func _ready() -> void:
	monitoring = true
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_setup_prompt()
	_setup_shop_ui()
	_set_prompt(false)
	call_deferred("_sync_overlap")

func _setup_prompt() -> void:
	if prompt_label == null:
		prompt_label = Label.new()
		prompt_label.name = "PromptLabel"
		add_child(prompt_label)
	prompt_label.top_level = true
	prompt_label.text = prompt_text
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prompt_label.z_index = 200
	prompt_label.add_theme_font_size_override("font_size", 18)
	prompt_label.add_theme_color_override("font_color", Color.WHITE)
	prompt_label.add_theme_color_override("font_outline_color", Color.BLACK)
	prompt_label.add_theme_constant_override("outline_size", 4)
	prompt_label.reset_size()
	_update_prompt_position()

func _update_prompt_position() -> void:
	if prompt_label == null:
		return
	var anchor_pos: Vector2 = rack_sprite.global_position if rack_sprite != null else global_position
	prompt_label.global_position = anchor_pos + prompt_offset - (prompt_label.size * 0.5)

func _setup_shop_ui() -> void:
	for child in get_children():
		if child is CanvasLayer and child.has_method("open_shop"):
			_shop_ui = child as CanvasLayer
			break
	if _shop_ui == null and shop_ui_scene != null:
		var inst := shop_ui_scene.instantiate()
		if inst is CanvasLayer:
			_shop_ui = inst as CanvasLayer
			add_child(_shop_ui)
	if _shop_ui:
		_shop_ui.visible = false
		_hide_names_recursive(_shop_ui)
		if _shop_ui.has_method("close_shop"):
			_shop_ui.close_shop()
		if _shop_ui.has_signal("closed") and not _shop_ui.closed.is_connected(_on_shop_closed):
			_shop_ui.closed.connect(_on_shop_closed)
		if _shop_ui.has_signal("item_purchased") and not _shop_ui.item_purchased.is_connected(_on_item_purchased):
			_shop_ui.item_purchased.connect(_on_item_purchased)

func _hide_names_recursive(root: Node) -> void:
	if root == null:
		return
	for child in root.get_children():
		if child.name.to_lower() == "names" and child is CanvasItem:
			(child as CanvasItem).visible = false
		_hide_names_recursive(child)

func _set_prompt(show_it: bool) -> void:
	if prompt_label == null:
		return
	var visible_now: bool = show_it and not _shop_open and _player_in_range != null
	if visible_now:
		_update_prompt_position()
	prompt_label.visible = visible_now

func _is_player(node: Node) -> bool:
	if node == null:
		return false
	if node.is_in_group("player") or node.name.to_lower().contains("player"):
		return true
	var p := node.get_parent()
	return p != null and (p.is_in_group("player") or p.name.to_lower().contains("player"))

func _sync_overlap() -> void:
	for body in get_overlapping_bodies():
		if _is_player(body):
			_player_in_range = body
			_set_prompt(true)
			return
	_player_in_range = null
	_set_prompt(false)

func _on_body_entered(body: Node) -> void:
	if _is_player(body):
		_player_in_range = body
		_set_prompt(true)

func _on_body_exited(body: Node) -> void:
	if body == _player_in_range or _is_player(body):
		_player_in_range = null
		_set_prompt(false)

func _unhandled_input(event: InputEvent) -> void:
	if _shop_open or _player_in_range == null:
		return
	var pressed: bool = (
		(InputMap.has_action(interact_action) and event.is_action_pressed(interact_action))
		or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E)
	)
	if pressed:
		get_viewport().set_input_as_handled()
		_shop_open = true
		_set_prompt(false)
		if "can_move" in _player_in_range:
			_player_in_range.can_move = false
		if _shop_ui and _shop_ui.has_method("open_shop"):
			_shop_ui.open_shop(items, _player_in_range)

func _on_shop_closed() -> void:
	_shop_open = false
	if _player_in_range and "can_move" in _player_in_range:
		_player_in_range.can_move = true
	_sync_overlap()

func _on_item_purchased(_item: Dictionary) -> void:
	if _player_in_range and "has_grocery" in _player_in_range:
		_player_in_range.has_grocery = true
