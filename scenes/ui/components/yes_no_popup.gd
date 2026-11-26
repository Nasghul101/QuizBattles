extends PopUp

signal yes_pressed
signal no_pressed

@export var pop_up_message: String:
    set(value):
        pop_up_message = value
        if is_node_ready():
            pop_up_message_label.text = pop_up_message

@onready var pop_up_message_label: AutoSizeLabel = %PopUpMessageLabel


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
    pop_up_message_label.text = pop_up_message

func _gui_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
        if not pop_up_background.get_global_rect().has_point(event.global_position):
            self.visible = false
            accept_event()
    elif event is InputEventScreenTouch and event.pressed:
        if not pop_up_background.get_global_rect().has_point(event.position):
            self.visible = false
            accept_event()
            
func _on_yes_button_pressed() -> void:
    emit_signal("yes_pressed")


func _on_no_button_pressed() -> void:
    emit_signal("no_pressed")
