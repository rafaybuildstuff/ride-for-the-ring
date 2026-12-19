extends CharacterBody2D

@export var speed: float = 120.0

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

var has_grocery: bool = false
var last_direction: String = "down"

var _act_left: String
var _act_right: String
var _act_up: String
var _act_down: String

func _ready() -> void:
	_act_left = _resolve_action("left")
	_act_right = _resolve_action("right")
	_act_up = _resolve_action("up")
	_act_down = _resolve_action("down")

func _resolve_action(base_name: String) -> String:
	if InputMap.has_action(base_name):
		return base_name
	var spaced := base_name + " "
	if InputMap.has_action(spaced):
		return spaced
	return base_name

func _physics_process(_delta: float) -> void:
	var input_dir := Input.get_vector(_act_left, _act_right, _act_up, _act_down)
	
	velocity = input_dir * speed
	move_and_slide()
	
	update_animations(input_dir)

func update_animations(input_dir: Vector2) -> void:
	var suffix := " grocery" if has_grocery else ""
	
	if input_dir != Vector2.ZERO:
		if abs(input_dir.x) > abs(input_dir.y):
			if input_dir.x > 0:
				animated_sprite.play("walking right" + suffix)
				last_direction = "right"
			else:
				animated_sprite.play("walking left" + suffix)
				last_direction = "left"
		else:
			if input_dir.y > 0:
				animated_sprite.play("walking down" + suffix)
				last_direction = "down"
			else:
				animated_sprite.play("walking up" + suffix)
				last_direction = "up"
	else:
		animated_sprite.play(last_direction + " idle" + suffix)
