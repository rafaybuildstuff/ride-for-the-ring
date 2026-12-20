extends Area2D

@export_file("*.tscn") var target_scene: String = "res://scene/city_scene.tscn"
@export var fade_duration: float = 0.35
@export var prompt_font_size: int = 12

@onready var label: Label = $Label

var _player: Node = null
var _changing: bool = false
var _fade_rect: ColorRect

func _ready() -> void:
	label.text = "E"
	label.visible = false
	label.add_theme_font_size_override("font_size", prompt_font_size)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)

	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0, 0, 0, 0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_fade_rect)

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player") or body.name.to_lower().contains("player"):
		_player = body
		if not _changing:
			label.visible = true

func _on_body_exited(body: Node) -> void:
	if body == _player:
		_player = null
		label.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if _changing or _player == null:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		_changing = true
		label.visible = false
		_save_player_state(_player)
		if "can_move" in _player:
			_player.can_move = false

		var tween := create_tween()
		tween.tween_property(_fade_rect, "color:a", 1.0, fade_duration)
		tween.finished.connect(func(): get_tree().change_scene_to_file(target_scene))

func _save_player_state(player_node: Node) -> void:
	var run_state := get_node_or_null("/root/RunState")
	if run_state == null:
		return
	if "has_grocery" in player_node:
		run_state.has_grocery = player_node.has_grocery
	var anim := _find_animated_sprite(player_node)
	if anim != null:
		run_state.saved_anim = String(anim.animation)
		run_state.saved_frame = anim.frame

func _find_animated_sprite(node: Node) -> AnimatedSprite2D:
	if node is AnimatedSprite2D:
		return node as AnimatedSprite2D
	for child in node.get_children():
		var found := _find_animated_sprite(child)
		if found != null:
			return found
	return null
