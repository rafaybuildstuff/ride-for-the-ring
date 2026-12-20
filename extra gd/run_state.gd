extends Node

var has_grocery: bool = false
var saved_anim: String = ""
var saved_frame: int = 0

var money: int = 0
var active_door_name: String = ""
var order_taken: bool = false
var order_list: Array[Dictionary] = []

var current_door_index: int = 1
var max_doors: int = 4

const ORDER_BUDGET: int = 50
const DELIVERY_REWARD: int = 50
const ENDING_GOAL: int = 200
const MAIN_SCENE_CANDIDATES: PackedStringArray = [
	"res://main_scene.tscn",
	"res://MainScene.tscn",
	"res://scenes/main_scene.tscn",
	"res://scenes/MainScene.tscn",
]
const PRODUCTS: Array[Dictionary] = [
	{"name": "Watermelon", "price": 10},
	{"name": "Banana", "price": 5},
	{"name": "Orange", "price": 5},
	{"name": "Strawberry", "price": 5},
	{"name": "Tomato", "price": 5},
	{"name": "Carrot", "price": 5},
	{"name": "Cucumber", "price": 5},
	{"name": "Potato", "price": 5},
	{"name": "Chips", "price": 5},
	{"name": "Chocolate", "price": 5},
	{"name": "Cereal", "price": 5},
	{"name": "Cookies", "price": 5},
	{"name": "Milk", "price": 5},
	{"name": "Ice Pop", "price": 5},
	{"name": "Eggs", "price": 5},
	{"name": "SM Drink", "price": 5},
]

var _hud_layer: CanvasLayer
var _money_label: Label
var _status_label: Label
var _rows_box: VBoxContainer
var _list_panel: PanelContainer
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_tween: Tween

var _end_layer: CanvasLayer
var _fade_rect: ColorRect
var _end_panel: PanelContainer
var _end_story_label: Label
var _ending_shown: bool = false
var _ending_playing: bool = false

func _ready() -> void:
	_build_persistent_hud()
	_build_end_overlay()
	_refresh_hud()

func is_door_unlocked(door_index: int) -> bool:
	return current_door_index > 0 and door_index == current_door_index

func generate_order_for_door(door_name: String, door_index: int = -1) -> Array[Dictionary]:
	if door_index > 0:
		current_door_index = door_index

	randomize()
	var pool: Array[Dictionary] = PRODUCTS.duplicate()
	pool.shuffle()

	var picked: Dictionary = {}
	var spent: int = 0

	for item in pool:
		var p: int = int(item["price"])
		if spent + p <= ORDER_BUDGET:
			var max_qty: int = mini(3, int((ORDER_BUDGET - spent) / p))
			var qty: int = randi_range(1, max_qty)
			picked[item["name"]] = {
				"name": item["name"],
				"price": p,
				"qty": qty,
				"bought": 0,
			}
			spent += p * qty
		if spent >= ORDER_BUDGET - 5 or picked.size() >= 4:
			break

	var result: Array[Dictionary] = []
	for key in picked.keys():
		result.append(picked[key])

	active_door_name = door_name
	order_list = result
	order_taken = true
	money += ORDER_BUDGET
	_refresh_hud()
	show_toast("Order taken! +$%d budget" % ORDER_BUDGET, Color(1.0, 0.9, 0.35))
	return result

func get_remaining_qty(item_name: String) -> int:
	if not order_taken:
		return 0
	var target := item_name.strip_edges().to_lower()
	for entry in order_list:
		if String(entry["name"]).to_lower() == target:
			var needed: int = int(entry["qty"])
			var bought: int = int(entry.get("bought", 0))
			return maxi(0, needed - bought)
	return 0

func is_order_complete() -> bool:
	if not order_taken or order_list.is_empty():
		return false
	for entry in order_list:
		if int(entry.get("bought", 0)) < int(entry["qty"]):
			return false
	return true

func deliver_order() -> bool:
	if not is_order_complete():
		return false

	money += DELIVERY_REWARD
	order_taken = false
	order_list.clear()
	active_door_name = ""
	has_grocery = false

	if current_door_index < max_doors:
		current_door_index += 1
	else:
		current_door_index = 0

	_apply_player_delivery_state()
	_refresh_hud()

	if current_door_index > 0:
		show_toast("Order delivered! +$%d" % DELIVERY_REWARD, Color(0.25, 1.0, 0.35))
	else:
		show_toast("All doors complete! +$%d" % DELIVERY_REWARD, Color(0.25, 1.0, 0.35))

	call_deferred("_check_wedding_ending")
	return true

func _check_wedding_ending() -> void:
	if _ending_shown or _ending_playing:
		return
	if money >= ENDING_GOAL:
		_start_wedding_fade_and_end_screen()

func _start_wedding_fade_and_end_screen() -> void:
	_ending_playing = true
	if _end_layer == null:
		_build_end_overlay()

	_end_layer.visible = true
	_fade_rect.visible = true
	_fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_end_panel.visible = false
	_end_panel.modulate.a = 0.0

	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(_fade_rect, "color:a", 1.0, 0.85)
	tween.tween_callback(func() -> void:
		_ending_playing = false
		_ending_shown = true
		_end_story_label.text = "He paid off the $200 debt and enjoyed the grand wedding they had always imagined."
		_end_panel.visible = true
		get_tree().paused = true
		var panel_tween := create_tween()
		panel_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		panel_tween.tween_property(_end_panel, "modulate:a", 1.0, 0.35)
	)

func _resolve_main_scene_path() -> String:
	for path in MAIN_SCENE_CANDIDATES:
		if ResourceLoader.exists(path):
			return path
	return ""

func reset_run() -> void:
	get_tree().paused = false
	has_grocery = false
	saved_anim = ""
	saved_frame = 0
	money = 0
	active_door_name = ""
	order_taken = false
	order_list.clear()
	current_door_index = 1
	_ending_shown = false
	_ending_playing = false

	if _end_panel != null:
		_end_panel.visible = false
		_end_panel.modulate.a = 0.0
	if _fade_rect != null:
		_fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
		_fade_rect.visible = false
	if _end_layer != null:
		_end_layer.visible = false

	_refresh_hud()
	var main_path := _resolve_main_scene_path()
	if main_path != "":
		get_tree().change_scene_to_file(main_path)
	else:
		push_warning("RunState: Could not find main scene in MAIN_SCENE_CANDIDATES; reloading current scene.")
		get_tree().reload_current_scene()

func _build_end_overlay() -> void:
	if _end_layer != null:
		return

	_end_layer = CanvasLayer.new()
	_end_layer.layer = 100
	_end_layer.visible = false
	_end_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_end_layer)

	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	_end_layer.add_child(_fade_rect)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_STOP
	_end_layer.add_child(center)

	_end_panel = PanelContainer.new()
	_end_panel.visible = false
	_end_panel.custom_minimum_size = Vector2(460, 200)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.11, 0.09, 0.14, 0.98)
	style.border_color = Color(0.95, 0.78, 0.35, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 28
	style.content_margin_right = 28
	style.content_margin_top = 24
	style.content_margin_bottom = 24
	_end_panel.add_theme_stylebox_override("panel", style)
	center.add_child(_end_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_end_panel.add_child(vbox)

	_end_story_label = Label.new()
	_end_story_label.text = "He paid off the $200 debt and enjoyed the grand wedding they had always imagined."
	_end_story_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_story_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_end_story_label.add_theme_font_size_override("font_size", 19)
	vbox.add_child(_end_story_label)

	var play_again_btn := Button.new()
	play_again_btn.text = "Play Again"
	play_again_btn.custom_minimum_size = Vector2(180, 46)
	play_again_btn.add_theme_font_size_override("font_size", 18)
	play_again_btn.pressed.connect(reset_run)
	vbox.add_child(play_again_btn)

func _apply_player_delivery_state() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var player := _find_player(scene)
	if player == null:
		return

	if "has_grocery" in player:
		player.has_grocery = false

	var sprite := player.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if sprite == null or sprite.sprite_frames == null:
		return

	var dir := "down"
	if "last_direction" in player and String(player.last_direction) != "":
		dir = String(player.last_direction)

	var anim := "down idle"
	match dir:
		"right":
			anim = "right idle"
		"left":
			anim = "left idle"
		"up":
			anim = "up idle"
		_:
			anim = "down idle"

	if sprite.sprite_frames.has_animation(anim):
		sprite.play(anim)
		saved_anim = anim
		saved_frame = 0

func _find_player(root: Node) -> Node:
	if root.is_in_group("player") or root.name.to_lower().contains("player"):
		return root
	for child in root.get_children():
		var found := _find_player(child)
		if found != null:
			return found
	return null

func buy_item(item_name: String, unit_price: int, qty: int = 1) -> bool:
	if not order_taken:
		show_toast("Not required", Color(1.0, 0.35, 0.35))
		return false

	var target := item_name.strip_edges().to_lower()
	var matched_entry: Dictionary = {}
	for entry in order_list:
		if String(entry["name"]).to_lower() == target:
			matched_entry = entry
			break

	if matched_entry.is_empty():
		show_toast("Not required", Color(1.0, 0.35, 0.35))
		return false

	var needed: int = int(matched_entry["qty"])
	var bought: int = int(matched_entry.get("bought", 0))
	var remaining: int = needed - bought
	if remaining <= 0 or qty > remaining:
		show_toast("Not required", Color(1.0, 0.35, 0.35))
		return false

	var total_cost := unit_price * qty
	if money < total_cost:
		show_toast("Not enough money", Color(1.0, 0.45, 0.2))
		return false

	money -= total_cost
	matched_entry["bought"] = bought + qty
	has_grocery = true
	_refresh_hud()
	return true

func show_toast(message: String, color: Color = Color(1.0, 0.35, 0.35)) -> void:
	if _toast_panel == null or _toast_label == null:
		return
	_toast_label.text = message
	_toast_label.add_theme_color_override("font_color", color)
	_toast_panel.visible = true
	_toast_panel.modulate.a = 1.0

	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.2)
	_toast_tween.tween_property(_toast_panel, "modulate:a", 0.0, 0.35)
	_toast_tween.finished.connect(func() -> void:
		if _toast_panel != null:
			_toast_panel.visible = false
	)

func _build_persistent_hud() -> void:
	if _hud_layer != null:
		return

	_hud_layer = CanvasLayer.new()
	_hud_layer.layer = 60
	add_child(_hud_layer)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_TOP_LEFT)
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(vbox)

	_money_label = _make_panel_label(vbox, "Money: $0", 18, Color(0.4, 1.0, 0.4), Color(0.08, 0.08, 0.08, 0.88))
	_status_label = _make_panel_label(vbox, "Order available: Door 1", 14, Color(1.0, 0.9, 0.35), Color(0.08, 0.08, 0.08, 0.88))

	_list_panel = PanelContainer.new()
	_list_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.12, 0.92)
	style.set_corner_radius_all(6)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	_list_panel.add_theme_stylebox_override("panel", style)
	vbox.add_child(_list_panel)

	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 3)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list_panel.add_child(inner)

	var title := Label.new()
	title.text = "Order List:"
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85))
	inner.add_child(title)

	_rows_box = VBoxContainer.new()
	_rows_box.add_theme_constant_override("separation", 2)
	_rows_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(_rows_box)

	_toast_panel = PanelContainer.new()
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var toast_style := StyleBoxFlat.new()
	toast_style.bg_color = Color(0.14, 0.06, 0.06, 0.95)
	toast_style.set_corner_radius_all(6)
	toast_style.content_margin_left = 10
	toast_style.content_margin_right = 10
	toast_style.content_margin_top = 5
	toast_style.content_margin_bottom = 5
	_toast_panel.add_theme_stylebox_override("panel", toast_style)
	vbox.add_child(_toast_panel)

	_toast_label = Label.new()
	_toast_label.text = "Not required"
	_toast_label.add_theme_font_size_override("font_size", 15)
	_toast_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.35))
	_toast_panel.add_child(_toast_label)

func _make_panel_label(parent: Node, text: String, size: int, color: Color, bg: Color) -> Label:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.set_corner_radius_all(6)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)

	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
	panel.add_child(lbl)
	return lbl

func _refresh_hud() -> void:
	if _money_label == null:
		return

	_money_label.text = "Money: $%d" % money

	if not order_taken:
		if current_door_index > 0:
			_status_label.text = "Order available: Door %d" % current_door_index
		else:
			_status_label.text = "All orders delivered"
		_list_panel.visible = false
		return

	if is_order_complete():
		_status_label.text = "Ready to Deliver (%s)" % active_door_name
	else:
		_status_label.text = "Active Order (%s)" % active_door_name
	_list_panel.visible = true

	for child in _rows_box.get_children():
		child.queue_free()

	for entry in order_list:
		var item_name: String = String(entry["name"])
		var needed: int = int(entry["qty"])
		var bought: int = int(entry.get("bought", 0))
		var row := Label.new()
		row.text = "%s.. %d/%d" % [item_name, bought, needed]
		row.add_theme_font_size_override("font_size", 14)
		if bought >= needed:
			row.add_theme_color_override("font_color", Color(0.25, 1.0, 0.35))
		else:
			row.add_theme_color_override("font_color", Color.WHITE)
		_rows_box.add_child(row)
