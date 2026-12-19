extends CharacterBody2D

@export var speed: float = 120.0

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

var has_grocery: bool = false
var can_move: bool = true
var last_direction: String = "down"

var _act_left: String
var _act_right: String
var _act_up: String
var _act_down: String

func _ready() -> void:
	if not is_in_group("player"):
		add_to_group("player")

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

func _play_anim(anim_name: String, fallback: String = "") -> void:
	if animated_sprite == null or animated_sprite.sprite_frames == null:
		return
	var frames := animated_sprite.sprite_frames

	if frames.has_animation(anim_name):
		if animated_sprite.animation != anim_name or not animated_sprite.is_playing():
			animated_sprite.play(anim_name)
	elif fallback != "" and frames.has_animation(fallback):
		if animated_sprite.animation != fallback or not animated_sprite.is_playing():
			animated_sprite.play(fallback)

func _physics_process(_delta: float) -> void:
	if not can_move:
		velocity = Vector2.ZERO
		move_and_slide()
		update_animations(Vector2.ZERO)
		return

	var input_dir := Input.get_vector(_act_left, _act_right, _act_up, _act_down)

	velocity = input_dir * speed
	move_and_slide()

	update_animations(input_dir)

func update_animations(input_dir: Vector2) -> void:
	var suffix := " grocery" if has_grocery else ""

	if input_dir != Vector2.ZERO:
		if abs(input_dir.x) > abs(input_dir.y):
			if input_dir.x > 0:
				last_direction = "right"
				_play_anim("walking right" + suffix, "walking right")
			else:
				last_direction = "left"
				_play_anim("walking left" + suffix, "walking left")
		else:
			if input_dir.y > 0:
				last_direction = "down"
				_play_anim("walking down" + suffix, "walking down")
			else:
				last_direction = "up"
				# Use normal "walking up" when carrying groceries if no up-grocery anim exists
				if has_grocery:
					_play_anim("walking up grocery", "walking up")
				else:
					_play_anim("walking up")
	else:
		if has_grocery and last_direction == "up":
			_play_anim("up idle grocery", "up idle")
		else:
			_play_anim(last_direction + " idle" + suffix, last_direction + " idle")
