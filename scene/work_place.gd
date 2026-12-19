extends Node2D

@export var goal_amount: float = 200.0
@export var delivery_payout: float = 25.0
@export var camera_zoom: Vector2 = Vector2(2.0, 2.0)

# Set these to your real road/building edges (adjust if you see void)
@export var limit_left: int = -276
@export var limit_top: int = -162
@export var limit_right: int = 362
@export var limit_bottom: int = 247

@onready var player: CharacterBody2D = $player
@onready var camera: Camera2D = $player/Camera2D

var money: float = 0.0
var money_label: Label
var status_label: Label

func _ready() -> void:
	if camera:
		camera.enabled = true
		camera.make_current()
		camera.zoom = camera_zoom
		camera.position_smoothing_enabled = false
		camera.rotation_smoothing_enabled = false
		camera.drag_horizontal_enabled = false
		camera.drag_vertical_enabled = false

		camera.limit_enabled = true
		camera.limit_left = limit_left
		camera.limit_top = limit_top
		camera.limit_right = limit_right
		camera.limit_bottom = limit_bottom

	_build_hud()
	_update_hud()

func _build_hud() -> void:
	var hud := CanvasLayer.new()
	add_child(hud)

	var box := PanelContainer.new()
	box.position = Vector2(16, 16)
	hud.add_child(box)

	var list := VBoxContainer.new()
	box.add_child(list)

	money_label = Label.new()
	status_label = Label.new()
	list.add_child(money_label)
	list.add_child(status_label)

func pick_up_grocery() -> void:
	if player:
		player.has_grocery = true
	_update_hud()

func complete_delivery(payout: float = -1.0) -> void:
	if not player or not player.has_grocery:
		return
	money += delivery_payout if payout < 0.0 else payout
	player.has_grocery = false
	_update_hud()

func _update_hud() -> void:
	var left: float = max(0.0, goal_amount - money)
	money_label.text = "Wedding Fund: $%.0f / $%.0f" % [money, goal_amount]
	if player and player.has_grocery:
		status_label.text = "Deliver groceries to a house"
	elif left <= 0.0:
		status_label.text = "Goal reached!"
	else:
		status_label.text = "Grab groceries ($%.0f left)" % left
