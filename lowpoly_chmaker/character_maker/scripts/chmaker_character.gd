extends Node3D

#export var npc_type: int

func _ready():
	hide_all()
	pass


func hide_all():
	for i in $Armature_female/Skeleton3D.get_children():
		i.hide()
	$Armature_female/Skeleton3D/female_type_1.show()
