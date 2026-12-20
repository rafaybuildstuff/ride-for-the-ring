extends CanvasLayer

signal item_purchased(item: Dictionary)
signal closed

@onready var veggie_1_btn: TextureButton = get_node_or_null("TextureRect/Veggie1Button")
@onready var veggie_2_btn: TextureButton = get_node_or_null("TextureRect/Veggie2Button")
@onready var veggie_3_btn: TextureButton = get_node_or_null("TextureRect/Veggie3Button")
@onready var veggie_4_btn: TextureButton = get_node_or_null("TextureRect/Veggie4Button")
@onready var names_group: Node = get_node_or_null("NAMES")

var _current_buyer: Node = null
var _items_by_id: Dictionary = {}
var _buttons_by_id: Dictionary = {}
var _flash_tweens: Dictionary = {}

const DISPLAY_NAMES: Dictionary = {
	"tomato": "Tomato",
	"carrot": "Carrot",
	"lettuce": "Cucumber",
	"potato": "Potato",
}

func _ready() -> void:
	_buttons_by_id = {
		"tomato": veggie_1_btn,
		"carrot": veggie_2_btn,
		"lettuce": veggie_3_btn,
		"potato": veggie_4_btn,
	}
	for id in _buttons_by_id.keys():
		var btn: TextureButton = _buttons_by_id[id]
		if btn:
			btn.modulate = Color(1.0, 1.0, 1.0, 1.0)
			btn.pressed.connect(func() -> void: _buy(id))

	_set_shop_visible(false)

func open_shop(items: Array[Dictionary], buyer: Node = null) -> void:
	_current_buyer = buyer
	_items_by_id.clear()
	for item in items:
		_items_by_id[item["id"]] = item

	for id in _buttons_by_id.keys():
		var btn: TextureButton = _buttons_by_id[id]
		if btn:
			btn.modulate = Color(1.0, 1.0, 1.0, 1.0)

	_set_shop_visible(true)

func close_shop() -> void:
	if not _is_shop_visible():
		return
	_set_shop_visible(false)
	_current_buyer = null
	closed.emit()

func _is_shop_visible() -> bool:
	return visible

func _set_shop_visible(is_shown: bool) -> void:
	visible = is_shown
	for child in get_children():
		var item := child as CanvasItem
		if item:
			item.visible = is_shown
	if names_group:
		var names_item := names_group as CanvasItem
		if names_item:
			names_item.visible = is_shown
		else:
			for child in names_group.get_children():
				var child_item := child as CanvasItem
				if child_item:
					child_item.visible = is_shown

func _unhandled_input(event: InputEvent) -> void:
	if not _is_shop_visible():
		return
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		close_shop()

func _flash_button(item_id: String) -> void:
	var btn: TextureButton = _buttons_by_id.get(item_id)
	if not btn:
		return
	if _flash_tweens.has(item_id) and _flash_tweens[item_id] is Tween:
		(_flash_tweens[item_id] as Tween).kill()

	btn.modulate = Color(0.08, 0.08, 0.08, 1.0)
	var tween := create_tween()
	_flash_tweens[item_id] = tween
	tween.tween_interval(0.1)
	tween.tween_property(btn, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.05)

func _buy(item_id: String) -> void:
	var item: Dictionary = _items_by_id.get(item_id, {"id": item_id, "name": DISPLAY_NAMES.get(item_id, item_id.capitalize()), "price": 5})
	var price: int = int(item.get("price", 5))
	var item_name: String = str(item.get("name", DISPLAY_NAMES.get(item_id, item_id.capitalize())))

	var rs := get_node_or_null("/root/RunState")
	if rs != null and rs.has_method("buy_item"):
		if not rs.buy_item(item_name, price, 1):
			return
		if _current_buyer and "money" in _current_buyer:
			_current_buyer.money = rs.money
		if _current_buyer and "has_grocery" in _current_buyer:
			_current_buyer.has_grocery = true
	else:
		if _current_buyer and "money" in _current_buyer:
			if _current_buyer.money < price:
				return
			_current_buyer.money -= price
		if _current_buyer and "has_grocery" in _current_buyer:
			_current_buyer.has_grocery = true

	_flash_button(item_id)
	item_purchased.emit(item)
