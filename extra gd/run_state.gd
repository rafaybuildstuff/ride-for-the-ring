extends Node

var has_grocery: bool = false
var saved_anim: String = ""
var saved_frame: int = 0

var money: int = 0
var active_door_name: String = ""
var order_taken: bool = false
var order_list: Array[Dictionary] = [] # [{"name": "Watermelon", "price": 10, "qty": 2, "bought": 0}]

var current_door_index: int = 1
var max_doors: int = 4

const ORDER_BUDGET: int = 50
const DELIVERY_REWARD: int = 50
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
	{"name": "SM Bottle", "price": 5},
]

const DELIVERY_ANIM_CANDIDATES: PackedStringArray = [
	"deliver",
	"delivery",
	"celebrate",
	"happy",
	"idle",
	"down_idle",
	"idle_down",
]

var _hud_layer: CanvasLayer
var _money_label: Label
var _status_label: Label
var _rows_box: VBoxContainer
var _list_panel: PanelContainer
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_tween: Tween

func _ready() -> void:
	_build_persistent_hud()
	_refresh_hud()

func get_current_door_label() -> String:
	return "Door %d" % current_door_index

func is_door_unlocked(door_index: int) -> bool:
	return door_index == current_door_index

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

func deliver_order(preferred_anim: String = "") -> bool:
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
		current_door_index = 0 # All 4 doors completed

	_play_player_delivery_anim(preferred_anim)
	_refresh_hud()

	if current_door_index > 0:
		show_toast("Order delivered! +$%d" % DELIVERY_REWARD, Color(0.25, 1.0, 0.35))
	else:
		show_toast("All doors complete! +$%d" % DELIVERY_REWARD, Color(0.25, 1.0, 0.35))
	return true

func _play_player_delivery_anim(preferred_anim: String = "") -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var player := _find_player_node(scene)
	if player == null:
		return
	var sprite := _find_animated_sprite(player)
	if sprite == null or sprite.sprite_frames == null:
		return

	var frames := sprite.sprite_frames
	var chosen := ""

	if not preferred_anim.is_empty() and frames.has_animation(preferred_anim):
		chosen = preferred_anim
	else:
		for candidate in DELIVERY_ANIM_CANDIDATES:
			if frames.has_animation(candidate):
				chosen = candidate
				break
		if chosen.is_empty():
			for anim_name in frames.get_animation_names():
				var lower := String(anim_name).to_lower()
				if lower.contains("deliver") or lower.contains("celebrat") or lower.contains("happy"):
					chosen = String(anim_name)
					break

	if not chosen.is_empty():
		sprite.play(chosen)
		saved_anim = chosen
		saved_frame = 0

func _find_player_node(root: Node) -> Node:
	if root.is_in_group("player") or root.name.to_lower().contains("player"):
		return root
	for child in root.get_children():
		var found := _find_player_node(child)
		if found != null:
			return found
	return null

func _find_animated_sprite(node: Node) -> AnimatedSprite2D:
	if node is AnimatedSprite2D:
		return node as AnimatedSprite2D
	for child in node.get_children():
		var found := _find_animated_sprite(child)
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
