extends CanvasLayer

signal item_purchased(item: Dictionary)
signal closed

@onready var milk_btn: TextureButton = get_node_or_null("TextureRect/MilkButton")
@onready var ice_pop_btn: TextureButton = get_node_or_null("TextureRect/IcePopButton")
@onready var eggs_btn: TextureButton = get_node_or_null("TextureRect/EggsButton")
@onready var sm_bottle_btn: TextureButton = get_node_or_null("TextureRect/SMBottleButton")
@onready var status_label: Label = get_node_or_null("StatusLabel")

var _current_buyer: Node = null
var _items_by_id: Dictionary = {}
var _buttons_by_id: Dictionary = {}
var _flash_tweens: Dictionary = {}

func _ready() -> void:
	visible = false
	_buttons_by_id = {
		"milk": milk_btn,
		"ice_pop": ice_pop_btn,
		"eggs": eggs_btn,
		"sm_bottle": sm_bottle_btn,
	}
	for id in _buttons_by_id.keys():
		var btn: TextureButton = _buttons_by_id[id]
		if btn:
			btn.modulate = Color(1.0, 1.0, 1.0, 1.0)
			btn.pressed.connect(func() -> void: _buy(id))

func open_shop(items: Array[Dictionary], buyer: Node = null) -> void:
	_current_buyer = buyer
	_items_by_id.clear()
	for item in items:
		_items_by_id[item["id"]] = item

	for id in _buttons_by_id.keys():
		var btn: TextureButton = _buttons_by_id[id]
		if btn:
			btn.modulate = Color(1.0, 1.0, 1.0, 1.0)

	_refresh_status("Click an item to buy")
	visible = true

func close_shop() -> void:
	if not visible:
		return
	visible = false
	_current_buyer = null
	closed.emit()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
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
	_flash_button(item_id)

	if not _items_by_id.has(item_id):
		return
	var item: Dictionary = _items_by_id[item_id]
	var price: int = item["price"]

	if _current_buyer and "money" in _current_buyer:
		if _current_buyer.money < price:
			_refresh_status("Not enough money for %s ($%d)!" % [item["name"], price])
			return
		_current_buyer.money -= price

	if _current_buyer and "has_grocery" in _current_buyer:
		_current_buyer.has_grocery = true

	_refresh_status("Bought %s! (-$%d)" % [item["name"], price])
	item_purchased.emit(item)

func _refresh_status(msg: String) -> void:
	if not status_label:
		return
	if _current_buyer and "money" in _current_buyer:
		status_label.text = "%s  |  Money: $%d" % [msg, _current_buyer.money]
	else:
		status_label.text = msg
