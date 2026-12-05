extends Button

@export var item_type: String
@export var my_color: Color

func _ready():
	self.connect("pressed", Callable(self, "change_color"))
	var normal_sb := StyleBoxFlat.new()
	normal_sb.bg_color = my_color
	normal_sb.border_color = Color(0.18, 0.22, 0.28, 0.9)
	normal_sb.set_border_width_all(1)
	normal_sb.set_corner_radius_all(3)
	var hover_sb := normal_sb.duplicate() as StyleBoxFlat
	hover_sb.border_color = Color(0.95, 0.97, 1.0, 1.0)
	hover_sb.set_border_width_all(2)
	add_theme_stylebox_override("normal", normal_sb)
	add_theme_stylebox_override("hover", hover_sb)
	add_theme_stylebox_override("pressed", hover_sb)
	add_theme_stylebox_override("focus", hover_sb)


func change_color():
	NpcMaker.emit_signal("set_color", item_type, my_color)
