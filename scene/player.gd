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

	var run_state := get_node_or_null("/root/RunState")
	if run_state != null:
		if "has_grocery" in run_state:
			has_grocery = run_state.has_grocery
		if "saved_anim" in run_state and run_state.saved_anim != "":
			var anim_name: String = run_state.saved_anim
			if anim_name.ends_with(" right"):
				last_direction = "right"
			elif anim_name.ends_with(" left"):
				last_direction = "left"
			elif anim_name.ends_with(" up"):
				last_direction = "up"
			elif anim_name.ends_with(" down"):
				last_direction = "down"

			if animated_sprite != null and animated_sprite.sprite_frames != null:
				var frames := animated_sprite.sprite_frames
				if frames.has_animation(anim_name):
					animated_sprite.play(anim_name)
					if "saved_frame" in run_state:
						animated_sprite.frame = run_state.saved_frame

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
	if input_dir != Vector2.ZERO:
		if abs(input_dir.x) > abs(input_dir.y):
			if input_dir.x > 0:
				last_direction = "right"
				if has_grocery:
					_play_anim("walking right with grocery", "walking right")
				else:
					_play_anim("walking right")
			else:
				last_direction = "left"
				if has_grocery:
					_play_anim("walking left with grocery", "walking left")
				else:
					_play_anim("walking left")
		else:
			if input_dir.y > 0:
				last_direction = "down"
				if has_grocery:
					_play_anim("walking down with grocery", "walking down")
				else:
					_play_anim("walking down")
			else:
				last_direction = "up"
				_play_anim("walking up")
	else:
		match last_direction:
			"right":
				if has_grocery:
					_play_anim("right idle grocery", "right idle")
				else:
					_play_anim("right idle")
			"left":
				if has_grocery:
					_play_anim("left idle grocery", "left idle")
				else:
					_play_anim("left idle")
			"up":
				_play_anim("up idle")
			_:
				if has_grocery:
					_play_anim("down idle grocery", "down idle")
				else:
					_play_anim("down idle")
