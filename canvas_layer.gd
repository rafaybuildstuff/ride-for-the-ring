extends CanvasLayer

var _money_label: Label
var _status_label: Label
var _list_box: PanelContainer
var _list_label: Label

func _ready() -> void:
	layer = 50
	_build_ui()
	_refresh()

func _process(_delta: float) -> void:
	_refresh()

func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_TOP_LEFT)
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 12)
	add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	margin.add_child(vbox)

	# Money badge
	var money_panel := _make_panel(Color(0.08, 0.08, 0.08, 0.85))
	vbox.add_child(money_panel)
	_money_label = _make_label("Money: $0", 18, Color(0.4, 1.0, 0.4))
	money_panel.add_child(_money_label)

	# Active order indicator
	var status_panel := _make_panel(Color(0.08, 0.08, 0.08, 0.85))
	vbox.add_child(status_panel)
	_status_label = _make_label("Order at: door 1", 15, Color(1.0, 0.9, 0.35))
	status_panel.add_child(_status_label)

	# Order list panel
	_list_box = _make_panel(Color(0.1, 0.1, 0.12, 0.9))
	vbox.add_child(_list_box)
	_list_label = _make_label("", 14, Color.WHITE)
	_list_box.add_child(_list_label)

func _make_panel(bg: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.set_corner_radius_all(6)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", style)
	return p

func _make_label(text: String, font_size: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	return lbl

func _refresh() -> void:
	var rs := get_node_or_null("/root/RunState")
	if rs == null:
		return

	_money_label.text = "Money: $%d" % rs.money

	if not rs.order_taken:
		_status_label.text = "Order available: Door 1"
		_list_box.visible = false
	else:
		_status_label.text = "Active Order (%s)" % rs.active_door_name
		_list_box.visible = true
		var lines: PackedStringArray = ["Shopping List (Budget: $50):"]
		for item in rs.order_list:
			lines.append("• %s  x%d" % [item["name"], item["qty"]])
		_list_label.text = "\n".join(lines)
