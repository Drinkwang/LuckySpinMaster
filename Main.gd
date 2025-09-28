# 主界面控制脚本
extends Control

# UI节点引用
@onready var prize_name_input: LineEdit = $VBoxContainer/HBoxContainer/LeftPanel/AddPrizeContainer/NameContainer/PrizeNameInput
@onready var prize_count_input: SpinBox = $VBoxContainer/HBoxContainer/LeftPanel/AddPrizeContainer/CountContainer/PrizeCountInput
@onready var image_path_input: LineEdit = $VBoxContainer/HBoxContainer/LeftPanel/AddPrizeContainer/ImageContainer/ImagePathInput
@onready var prize_list: ItemList = $VBoxContainer/HBoxContainer/LeftPanel/PrizeList
@onready var toggle_count_btn: Button = $VBoxContainer/HBoxContainer/LeftPanel/PrizeListHeader/ToggleCountBtn
@onready var wish_input: LineEdit = $VBoxContainer/HBoxContainer/RightPanel/WishContainer/WishInputContainer/WishInput
@onready var result_label: Label = $VBoxContainer/HBoxContainer/RightPanel/ResultLabel
@onready var wheel: Control = $VBoxContainer/HBoxContainer/RightPanel/WheelInstance

# 文件对话框
@onready var file_dialog: FileDialog = $FileDialog
@onready var save_dialog: FileDialog = $SaveDialog
@onready var load_dialog: FileDialog = $LoadDialog

# 奖品管理器
var prize_manager: PrizeManager

# 数量显示控制
var show_count: bool = true

func _ready():
	prize_manager = PrizeManager.new()
	# 连接转盘信号
	wheel.prize_selected.connect(_on_prize_selected)
	wheel.request_draw_prize.connect(_on_request_draw_prize)  # 连接抽奖请求信号
	# 连接奖品列表点击信号
	prize_list.item_selected.connect(_on_prize_list_item_selected)
	# 暂时不在初始化时更新显示，避免卡死
	# _update_display()
	print("Main界面初始化完成")

# # 添加奖品按钮点击
func _on_add_prize_btn_pressed():
	print("=== 添加奖品开始 ===")

	var prize_name = prize_name_input.text.strip_edges()
	var prize_count = int(prize_count_input.value)
	var image_path = image_path_input.text.strip_edges()
	
	print("奖品信息: ", prize_name, ", 数量: ", prize_count)
	
	if prize_name.is_empty():
		_show_message("请输入奖品名称！")
		return
	
	# 检查是否已存在同名奖品
	for prize in prize_manager.prizes:
		if prize.name == prize_name:
			_show_message("奖品名称已存在！")
			return
	
	print("开始添加奖品到管理器")
	prize_manager.add_prize(prize_name, prize_count, image_path)
	print("奖品添加完成")
	
	print("清空输入框")
	prize_name_input.text = ""
	prize_count_input.value = 1
	image_path_input.text = ""
	print("输入框清空完成")
	
	print("开始更新显示")
	_update_display_simple()
	print("显示更新完成")
	
	_show_message("奖品添加成功！")
	print("=== 添加奖品结束 ===")

# 选择图片按钮点击
func _on_select_image_btn_pressed():
	file_dialog.popup_centered()

# 图片文件选择完成
func _on_file_dialog_file_selected(path: String):
	image_path_input.text = path

# 删除选中奖品按钮点击
func _on_remove_prize_btn_pressed():
	var selected_items = prize_list.get_selected_items()
	if selected_items.is_empty():
		_show_message("请先选择要删除的奖品！")
		return
	
	var selected_index = selected_items[0]
	if selected_index < prize_manager.prizes.size():
		var prize_name = prize_manager.prizes[selected_index].name
		prize_manager.remove_prize(prize_name)
		_update_display()
		_show_message("奖品删除成功！")

# 重置所有按钮点击
func _on_reset_btn_pressed():
	prize_manager.reset_all()
	_update_display()
	_show_message("所有奖品已重置！")

# 保存数据按钮点击
func _on_save_btn_pressed():
	if prize_manager.prizes.is_empty():
		_show_message("没有数据可保存！")
		return
	save_dialog.popup_centered()

# 保存文件选择完成
func _on_save_dialog_file_selected(path: String):
	if prize_manager.save_to_file(path):
		_show_message("数据保存成功！")
	else:
		_show_message("数据保存失败！")

# 加载数据按钮点击
func _on_load_btn_pressed():
	load_dialog.popup_centered()

# 加载文件选择完成
func _on_load_dialog_file_selected(path: String):
	if prize_manager.load_from_file(path):
		_update_display()
		_show_message("数据加载成功！")
	else:
		_show_message("数据加载失败！")

# 奖品列表点击事件
func _on_prize_list_item_selected(index: int):
	if index < prize_manager.prizes.size():
		var selected_prize = prize_manager.prizes[index]
		wish_input.text = selected_prize.name
		print("自动填入许愿奖品: ", selected_prize.name)

# 许愿按钮点击
func _on_wish_btn_pressed():
	var wish_name = wish_input.text.strip_edges()
	if wish_name.is_empty():
		_show_message("请输入要许愿的奖品名称！")
		return
	
	if prize_manager.make_wish(wish_name):
		wish_input.text = ""
		_update_display()
		_show_message("许愿成功！{0} 的中奖概率增加了1%！".format([wish_name]))
		# 自动保存许愿数据
		_auto_save_data()
	else:
		_show_message("许愿失败！奖品 {0} 不存在！".format([wish_name]))

# 处理抽奖请求（转盘发出的信号）
func _on_request_draw_prize():
	var selected_prize = prize_manager.draw_prize()
	if selected_prize:
		# 通知转盘开始基于结果的动画
		wheel.start_spin_with_result(selected_prize)
	else:
		_show_message("没有可抽取的奖品！")

# 转盘选中奖品（动画完成后的回调）
func _on_prize_selected(prize: Prize):
	if prize:
		# 延迟显示结果，让用户看到转盘停止的位置
		await get_tree().create_timer(0.5).timeout
		
		# 奖品已在PrizeManager中被消耗，这里只需要更新显示和保存
		_show_result("🎉 恭喜！抽中了：{0}".format([prize.name]))
		_update_display()
		# 自动保存抽奖结果
		_auto_save_data()
	else:
		_show_message("抽奖失败，请重试！")

# 更新显示
func _update_display():
	_update_prize_list()
	_update_wheel()

# 更新奖品列表显示
func _update_prize_list():
	prize_list.clear()
	for prize in prize_manager.prizes:
		var display_text = prize.name
		if show_count:
			display_text += " (剩余:{0}/{1})".format([prize.remaining_count, prize.total_count])
		if prize.wish_count > 0:
			display_text += " [已许愿]"
		prize_list.add_item(display_text)

# 更新转盘显示（安全版本）
func _update_wheel():
	if wheel.has_method("set_prizes"):
		print("开始更新转盘")
		wheel.set_prizes(prize_manager.prizes)
		print("转盘更新完成")

func _update_wheel_safe():
	# 安全的转盘更新，避免卡死
	if wheel and wheel.has_method("set_prizes"):
		var available_prizes = prize_manager.prizes.filter(func(p): return p.has_remaining())
		print("安全更新转盘，可用奖品数量: ", available_prizes.size())
		wheel.set_prizes(available_prizes)
		print("转盘安全更新完成")

# 简化的更新显示函数（用于调试）
func _update_display_simple():
	print("开始更新奖品列表")
	_update_prize_list()
	print("奖品列表更新完成")
	# 使用安全的转盘更新
	_update_wheel_safe()

# 显示消息
func _show_message(message: String):
	result_label.text = message
	result_label.modulate = Color.WHITE
	# 创建一个简单的淡出效果
	var tween = create_tween()
	tween.tween_interval(2.0)
	tween.tween_property(result_label, "modulate:a", 0.5, 0.5)

# 显示抽奖结果
func _show_result(message: String):
	result_label.text = message
	result_label.modulate = Color.YELLOW
	# 创建一个简单的高亮效果
	var tween = create_tween()
	tween.tween_property(result_label, "modulate", Color.WHITE, 2.0)

# 切换数量显示按钮点击
func _on_toggle_count_btn_pressed():
	show_count = !show_count
	if show_count:
		toggle_count_btn.text = "隐藏数量"
	else:
		toggle_count_btn.text = "显示数量"
	_update_prize_list()

# 自动保存数据到默认文件
func _auto_save_data():
	var save_path = "user://lottery_data.txt"
	prize_manager.save_to_file(save_path)
