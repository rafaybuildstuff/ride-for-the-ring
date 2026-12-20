extends Node2D

@export var pan_duration: float = 1.0
@export var text_speed: float = 0.03
@export var fade_duration: float = 0.7
@export_file("*.tscn") var city_scene_path: String = "res://scene/city_scene.tscn"
@export var restart_dialogue_audio_per_line: bool = true
@export var pitch_jitter: float = 0.0

@onready var camera: Camera2D = $Camera2D
@onready var wedding_marker: Marker2D = $WeddingMarker
@onready var dialogue_audio: AudioStreamPlayer = get_node_or_null("DialogueAudio")

var lines: Array[Dictionary] = [
	{"speaker": "Girlfriend", "text": "Babe... they really laid you off right before our wedding?"},
	{"speaker": "Me", "text": "Yeah. Worst timing of my life."},
	{"speaker": "Girlfriend", "text": "We're still $200 short... how are we supposed to achieve our grand wedding?", "move_to": "wedding"},
	{"speaker": "Me", "text": "Yeah, I will go and do delivery house to house. Fast bike, heavy bags, no excuses. Wait for me at the altar.", "move_to": "start"}
]

var line_index: int = 0
var is_typing: bool = false
var is_transitioning: bool = false
var start_cam_pos: Vector2
var original_limit_enabled: bool = true

var intro_ui: CanvasLayer
var speaker_label: Label
var dialogue_text: RichTextLabel
var fade_rect: ColorRect
var text_tween: Tween
var cam_tween: Tween

func _ready() -> void:
	start_cam_pos = camera.global_position
	original_limit_enabled = camera.limit_enabled
	camera.limit_enabled = false

	_build_dialogue_ui()
	_build_fade_overlay()
	_show_line(0)

func _build_dialogue_ui() -> void:
	intro_ui = CanvasLayer.new()
	intro_ui.layer = 10
	add_child(intro_ui)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 40
	panel.offset_right = -40
	panel.offset_top = -150
	panel.offset_bottom = -20
	intro_ui.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	margin.add_child(vbox)

	speaker_label = Label.new()
	speaker_label.add_theme_font_size_override("font_size", 20)
	speaker_label.modulate = Color(1.0, 0.85, 0.4)
	vbox.add_child(speaker_label)

	dialogue_text = RichTextLabel.new()
	dialogue_text.fit_content = true
	dialogue_text.scroll_active = false
	dialogue_text.add_theme_font_size_override("normal_font_size", 18)
	vbox.add_child(dialogue_text)

	var hint := Label.new()
	hint.text = "[Space / Enter / Click]"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.modulate = Color(1, 1, 1, 0.6)
	hint.add_theme_font_size_override("font_size", 12)
	vbox.add_child(hint)

func _build_fade_overlay() -> void:
	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 100
	add_child(fade_layer)

	fade_rect = ColorRect.new()
	fade_rect.color = Color(0, 0, 0, 0)
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_layer.add_child(fade_rect)

func _unhandled_input(event: InputEvent) -> void:
	if is_transitioning:
		return
	if event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		get_viewport().set_input_as_handled()
		_advance()

func _advance() -> void:
	if is_typing:
		if text_tween:
			text_tween.kill()
		dialogue_text.visible_ratio = 1.0
		is_typing = false
		return

	line_index += 1
	if line_index < lines.size():
		_show_line(line_index)
	else:
		_fade_to_city()

func _play_line_sfx() -> void:
	if dialogue_audio == null or dialogue_audio.stream == null:
		return
	if pitch_jitter > 0.0:
		dialogue_audio.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	else:
		dialogue_audio.pitch_scale = 1.0

	if restart_dialogue_audio_per_line or not dialogue_audio.playing:
		dialogue_audio.play()

func _show_line(idx: int) -> void:
	var entry: Dictionary = lines[idx]

	if entry.has("move_to"):
		if cam_tween:
			cam_tween.kill()
		cam_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		if entry["move_to"] == "wedding":
			cam_tween.tween_property(camera, "global_position", wedding_marker.global_position, pan_duration)
		elif entry["move_to"] == "start":
			cam_tween.tween_property(camera, "global_position", start_cam_pos, pan_duration)

	speaker_label.text = entry["speaker"]
	dialogue_text.text = entry["text"]
	dialogue_text.visible_ratio = 0.0
	is_typing = true
	_play_line_sfx()

	var duration: float = max(0.2, entry["text"].length() * text_speed)
	text_tween = create_tween()
	text_tween.tween_property(dialogue_text, "visible_ratio", 1.0, duration)
	text_tween.finished.connect(func() -> void:
		is_typing = false
	)

func _fade_to_city() -> void:
	is_transitioning = true
	if cam_tween:
		cam_tween.kill()
	if text_tween:
		text_tween.kill()
	if dialogue_audio and dialogue_audio.playing:
		dialogue_audio.stop()

	var fade_tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fade_tween.tween_property(fade_rect, "color:a", 1.0, fade_duration)
	fade_tween.finished.connect(func() -> void:
		if intro_ui:
			intro_ui.queue_free()
		camera.global_position = start_cam_pos
		camera.limit_enabled = original_limit_enabled
		get_tree().change_scene_to_file(city_scene_path)
	)
