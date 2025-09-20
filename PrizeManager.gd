# 奖品管理器 - 管理所有奖品和抽奖逻辑
class_name PrizeManager
extends RefCounted

# 奖品列表
var prizes: Array[Prize] = []
var wish_boost_rate: float = 0.10  # 许愿加成比例（10%绝对值）
var total_wishes: int = 0  # 总许愿次数

# 添加奖品
func add_prize(name: String, count: int, img_path: String = "") -> Prize:
	var prize = Prize.new(name, count, img_path)
	prizes.append(prize)
	_recalculate_probabilities()
	return prize

# 移除奖品
func remove_prize(prize_name: String) -> bool:
	for i in range(prizes.size()):
		if prizes[i].name == prize_name:
			prizes.remove_at(i)
			_recalculate_probabilities()
			return true
	return false

# 重新计算所有奖品的概率
func _recalculate_probabilities():
	var total_remaining = 0
	# 计算总剩余数量
	for prize in prizes:
		if prize.has_remaining():
			total_remaining += prize.remaining_count
	
	if total_remaining == 0:
		return
	
	# 计算基础概率
	for prize in prizes:
		if prize.has_remaining():
			prize.base_probability = float(prize.remaining_count) / float(total_remaining)
		else:
			prize.base_probability = 0.0
	
	# 应用许愿加成
	_apply_wish_boost()

# 应用许愿加成（绝对值增加）
func _apply_wish_boost():
	var total_wish_boost = 0.0
	var non_wish_total = 0.0
	
	# 计算许愿奖品的总加成和非许愿奖品的基础概率总和
	for prize in prizes:
		if prize.has_remaining():
			if prize.wish_count > 0:
				total_wish_boost += wish_boost_rate
			else:
				non_wish_total += prize.base_probability
	
	# 计算调整因子，确保总概率为1
	var remaining_probability = 1.0 - total_wish_boost
	var adjustment_factor = 1.0
	if non_wish_total > 0.0 and remaining_probability > 0.0:
		adjustment_factor = remaining_probability / non_wish_total
	
	# 应用概率调整
	for prize in prizes:
		if prize.has_remaining():
			if prize.wish_count > 0:
				# 有许愿的奖品在基础概率上增加绝对值10%
				prize.current_probability = prize.base_probability + wish_boost_rate
			else:
				# 没有许愿的奖品概率按比例调整以保持总概率为1
				prize.current_probability = prize.base_probability * adjustment_factor
		else:
			prize.current_probability = 0.0

# 许愿功能（可重复许愿）
func make_wish(prize_name: String) -> bool:
	for prize in prizes:
		if prize.name == prize_name:
			prize.add_wish()
			total_wishes += 1
			_recalculate_probabilities()
			return true
	return false

# 抽奖功能
func draw_prize() -> Prize:
	var available_prizes = prizes.filter(func(p): return p.has_remaining())
	
	if available_prizes.is_empty():
		return null
	
	# 生成随机数
	var random_value = randf()
	var cumulative_probability = 0.0
	
	# 根据概率选择奖品
	for prize in available_prizes:
		cumulative_probability += prize.current_probability
		if random_value <= cumulative_probability:
			prize.consume()
			# 清除许愿状态（许愿单次生效）
			prize.wish_count = 0
			_recalculate_probabilities()
			return prize
	
	# 如果由于浮点精度问题没有选中，返回最后一个可用奖品
	if not available_prizes.is_empty():
		var last_prize = available_prizes[-1]
		last_prize.consume()
		# 清除许愿状态（许愿单次生效）
		last_prize.wish_count = 0
		_recalculate_probabilities()
		return last_prize
	
	return null

# 获取所有奖品信息
func get_all_prizes_info() -> Array[String]:
	var info_list: Array[String] = []
	for prize in prizes:
		info_list.append(prize.get_info())
	return info_list

# 获取统计信息
func get_statistics() -> Dictionary:
	var total_remaining = 0
	var total_prizes = 0
	
	for prize in prizes:
		total_remaining += prize.remaining_count
		total_prizes += prize.total_count
	
	return {
		"total_wishes": total_wishes,
		"total_remaining": total_remaining,
		"total_prizes": total_prizes,
		"drawn_count": total_prizes - total_remaining
	}

# 重置所有奖品
func reset_all():
	for prize in prizes:
		prize.reset()
	total_wishes = 0
	_recalculate_probabilities()

# 清空所有奖品
func clear_all():
	prizes.clear()
	total_wishes = 0

# 保存数据到txt文件
func save_to_file(file_path: String) -> bool:
	var file = FileAccess.open(file_path, FileAccess.WRITE)
	if file == null:
		return false
	
	file.store_line("=== 抽奖程序数据 ===")
	file.store_line("保存时间: " + Time.get_datetime_string_from_system())
	file.store_line("")
	
	# 保存统计信息
	var stats = get_statistics()
	file.store_line("=== 统计信息 ===")
	file.store_line("总许愿次数: " + str(stats.total_wishes))
	file.store_line("剩余奖品数: " + str(stats.total_remaining))
	file.store_line("总奖品数: " + str(stats.total_prizes))
	file.store_line("已抽取数: " + str(stats.drawn_count))
	file.store_line("")
	
	# 保存奖品详细信息
	file.store_line("=== 奖品详情 ===")
	for i in range(prizes.size()):
		var prize = prizes[i]
		file.store_line("奖品 " + str(i + 1) + ":")
		file.store_line("  名称: " + prize.name)
		file.store_line("  总数量: " + str(prize.total_count))
		file.store_line("  剩余数量: " + str(prize.remaining_count))
		var wish_status = "是" if prize.wish_count > 0 else "否"
		file.store_line("  已许愿: " + wish_status)
		file.store_line("  当前概率: " + str(prize.current_probability * 100) + "%")
		file.store_line("  图片路径: " + prize.image_path)
		file.store_line("")
	
	file.close()
	return true

# 从txt文件加载数据
func load_from_file(file_path: String) -> bool:
	var file = FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		return false
	
	clear_all()
	
	# 简单的数据解析（这里可以根据需要扩展）
	var content = file.get_as_text()
	file.close()
	
	# 这里可以添加更复杂的解析逻辑
	# 目前只是基础实现
	return true