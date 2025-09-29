# 奖品类 - 管理单个奖品的信息
class_name Prize
extends RefCounted

# 奖品属性
var name: String  # 奖品名称
var total_count: int  # 总数量
var remaining_count: int  # 剩余数量
var base_probability: float  # 基础概率
var current_probability: float  # 当前概率（包含许愿加成）
var wish_count: int = 0  # 被许愿的次数（当前许愿状态，0或1）
var total_wish_count: int = 0  # 总许愿次数（累计记录）
var image_path: String = ""  # 奖品图片路径

# 构造函数
func _init(prize_name: String, count: int, img_path: String = ""):
	name = prize_name
	total_count = count
	remaining_count = count
	base_probability = 0.0
	current_probability = 0.0
	image_path = img_path

# 检查是否还有剩余
func has_remaining() -> bool:
	return remaining_count > 0

# 消耗一个奖品
func consume() -> bool:
	if remaining_count > 0:
		remaining_count -= 1
		return true
	return false

# 设置许愿状态（单次生效）
func add_wish():
	wish_count = 1

# 获取奖品信息字符串
func get_info() -> String:
	var wish_status = "是" if wish_count > 0 else "否"
	return "奖品: {0} | 剩余: {1}/{2} | 概率: {3:.2f}% | 许愿次数: {4}".format([name, remaining_count, total_count, current_probability * 100, total_wish_count])

# 重置奖品（恢复到初始状态）
func reset():
	remaining_count = total_count
	wish_count = 0
	total_wish_count = 0
	current_probability = base_probability