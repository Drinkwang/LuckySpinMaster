# 转盘绘制画布
extends Control

# 引用父转盘节点
var wheel_parent: Control

func _ready():
	# 获取父转盘节点
	wheel_parent = get_parent().get_parent().get_parent()

func _draw():
	if wheel_parent and wheel_parent.has_method("draw_wheel_content"):
		wheel_parent.draw_wheel_content(self)