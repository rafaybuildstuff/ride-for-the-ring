extends Area2D

const VEGGIE_SHEET := preload("res://assets/vegitables.png")

@export var shop_ui_scene: PackedScene = preload("res://scene/veggie_rack_ui.tscn")
@export var items: Array[Dictionary] = []
@export var interact_distance: float = 110.0

@onready var prompt_label: Label = get_node_or_null("PromptLabel")

var player_in_range: Node2D = null
var shop_ui: CanvasLayer = null
var is_open: bool = false

func _ready() -> void:
	if items.is_empty():
		items = _build_default_veggie_items()

	monitoring = true
	if prompt_label:
		prompt_label.text = "[E]"
		prompt_label.z_index = 100
		prompt_label.visible = false

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	if shop_ui_scene:
		shop_ui = shop_ui_scene.instantiate()
		get_tree().current_scene.call_deferred("add_child", shop_ui)
		shop_ui.call_deferred("connect", "closed", _on_shop_closed)

func _process(_delta: float) -> void:
	var candidate := _find_nearby_player()
	if candidate != null:
		if player_in_range != candidate:
			_set_player_in_range(candidate)
		elif prompt_label:
			prompt_label.visible = not is_open
	elif player_in_range != null and not _body_is_overlapping(player_in_range):
		_clear_player_in_range()

func _body_is_overlapping(body: Node2D) -> bool:
	return body in get_overlapping_bodies()

func _find_nearby_player() -> Node2D:
	for node in get_tree().get_nodes_in_group("player"):
		if node is Node2D and global_position.distance_to(node.global_position) <= interact_distance:
			return node

	var root := get_tree().current_scene
	if root:
		var found := _find_player_recursive(root)
		if found != null and global_position.distance_to(found.global_position) <= interact_distance:
			return found
	return null

func _find_player_recursive(node: Node) -> Node2D:
	if node is CharacterBody2D and node.name.to_lower().contains("player"):
		return node
	for child in node.get_children():
		var res := _find_player_recursive(child)
		if res != null:
			return res
	return null

func _set_player_in_range(body: Node2D) -> void:
	player_in_range = body
	if prompt_label:
		prompt_label.visible = not is_open

func _clear_player_in_range() -> void:
	player_in_range = null
	if prompt_label:
		prompt_label.visible = false
	_close_shop()

func _build_default_veggie_items() -> Array[Dictionary]:
	var tex_size := VEGGIE_SHEET.get_size()
	var half := tex_size * 0.5

	return [
		{"id": "tomato", "name": "Tomato", "price": 10, "icon": _make_atlas(Rect2(Vector2.ZERO, half))},
		{"id": "carrot", "name": "Carrot", "price": 12, "icon": _make_atlas(Rect2(Vector2(half.x, 0.0), half))},
		{"id": "lettuce", "name": "Lettuce", "price": 15, "icon": _make_atlas(Rect2(Vector2(0.0, half.y), half))},
		{"id": "potato", "name": "Potato", "price": 14, "icon": _make_atlas(Rect2(half, half))},
	]

func _make_atlas(region: Rect2) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = VEGGIE_SHEET
	atlas.region = region
	return atlas

func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D or body.is_in_group("player"):
		_set_player_in_range(body)

func _on_body_exited(body: Node2D) -> void:
	if body == player_in_range:
		_clear_player_in_range()

func _unhandled_input(event: InputEvent) -> void:
	if player_in_range == null:
		return

	var pressed_e := false
	if InputMap.has_action("interact") and event.is_action_pressed("interact"):
		pressed_e = true
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		pressed_e = true

	if pressed_e:
		get_viewport().set_input_as_handled()
		if is_open:
			_close_shop()
		else:
			_open_shop()

func _open_shop() -> void:
	if shop_ui == null:
		return
	is_open = true
	if prompt_label:
		prompt_label.visible = false
	shop_ui.open_shop(items, player_in_range)
	if player_in_range and "can_move" in player_in_range:
		player_in_range.can_move = false

func _close_shop() -> void:
	if not is_open:
		return
	if shop_ui:
		shop_ui.close_shop()

func _on_shop_closed() -> void:
	is_open = false
	if player_in_range != null and prompt_label:
		prompt_label.visible = true
	if player_in_range and "can_move" in player_in_range:
		player_in_range.can_move = true
