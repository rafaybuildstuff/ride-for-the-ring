extends CanvasLayer

signal closed
signal item_purchased(item: Dictionary)

@export var default_price: int = 5

@onready var names_overlay: Node = get_node_or_null("names")
@onready var item_nodes: Dictionary = {
	"watermelon": get_node_or_null("TextureRect/WATERMELON") as CanvasItem,
	"banana": get_node_or_null("TextureRect/BANANA") as CanvasItem,
	"orange": get_node_or_null("TextureRect/ORANGE") as CanvasItem,
	"strawberry": get_node_or_null("TextureRect/STRAWBERRY") as CanvasItem,
}

var _items: Array[Dictionary] = []
var _player: Node = null
var _is_open: bool = false
var _flash_tween: Tween = null

func _ready() -> void:
	visible = false
	_set_names_visible(false)
	for id in item_nodes.keys():
		var node := item_nodes[id] as CanvasItem
		if node and node is Control:
			(node as Control).mouse_filter = Control.MOUSE_FILTER_STOP
			if not (node as Control).gui_input.is_connected(_on_item_gui_input):
				(node as Control).gui_input.connect(_on_item_gui_input.bind(id))

func open_shop(items: Array[Dictionary], player: Node = null) -> void:
	_items = items
	_player = player
	_is_open = true
	visible = true
	_set_names_visible(true)

func close_shop() -> void:
	if not _is_open:
		return
	_is_open = false
	visible = false
	_set_names_visible(false)
	closed.emit()

func _set_names_visible(show_names: bool) -> void:
	if names_overlay == null:
		names_overlay = _find_node_by_name_ci(self, "names")
	if names_overlay == null:
		return
	_set_subtree_visible(names_overlay, show_names)

func _set_subtree_visible(node: Node, show_it: bool) -> void:
	if node is CanvasItem:
		(node as CanvasItem).visible = show_it
	if node is CanvasLayer:
		(node as CanvasLayer).visible = show_it
	for child in node.get_children():
		_set_subtree_visible(child, show_it)

func _find_node_by_name_ci(root: Node, target_name: String) -> Node:
	var lower := target_name.to_lower()
	for child in root.get_children():
		if child.name.to_lower() == lower:
			return child
		var found := _find_node_by_name_ci(child, target_name)
		if found != null:
			return found
	return null

func _unhandled_input(event: InputEvent) -> void:
	if not _is_open:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close_shop()

func _on_item_gui_input(event: InputEvent, item_id: String) -> void:
	if not _is_open:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		_buy_item(item_id)

func _buy_item(item_id: String) -> void:
	var item_data: Dictionary = _find_item(item_id)
	var price: int = int(item_data.get("price", default_price))
	var item_name: String = str(item_data.get("name", item_id.capitalize()))

	var rs := get_node_or_null("/root/RunState")
	if rs != null and rs.has_method("buy_item"):
		if not rs.buy_item(item_name, price, 1):
			return
		if _player != null:
			if "money" in _player:
				_player.money = rs.money
			if "has_grocery" in _player:
				_player.has_grocery = true
	elif _player != null:
		if _player.has_method("spend_money"):
			if not _player.spend_money(price):
				return
		elif "money" in _player:
			if _player.money < price:
				return
			_player.money -= price
		if "has_grocery" in _player:
			_player.has_grocery = true

	var node := item_nodes.get(item_id) as CanvasItem
	if node:
		if _flash_tween and _flash_tween.is_valid():
			_flash_tween.kill()
		node.modulate = Color(0.25, 0.25, 0.25, 1.0)
		_flash_tween = create_tween()
		_flash_tween.tween_property(node, "modulate", Color.WHITE, 0.1)

	_set_names_visible(true)
	item_purchased.emit(item_data)

func _find_item(item_id: String) -> Dictionary:
	for entry in _items:
		if str(entry.get("id", "")) == item_id:
			return entry
	return {"id": item_id, "name": item_id.capitalize(), "price": default_price}
