# 转盘控制脚本
extends Control

# 转盘相关节点
@onready var wheel_canvas: Control = $WheelContainer/WheelBase/WheelCanvas
@onready var spin_button: Button = $SpinButton

# 转盘属性
var prizes: Array[Prize] = []
var wheel_radius: float = 180.0
var current_rotation: float = 0.0
var is_spinning: bool = false
var spin_duration: float = 3.0
var final_angle: float = 0.0
var cached_textures: Dictionary = {}  # 缓存加载的图片

# 颜色数组
var colors: Array[Color] = [
	Color.RED,
	Color.BLUE,
	Color.GREEN,
	Color.YELLOW,
	Color.PURPLE,
	Color.ORANGE,
	Color.CYAN,
	Color.MAGENTA,
	Color.LIME,
	Color.PINK
]

# 信号
signal prize_selected(prize: Prize)
signal request_draw_prize()  # 请求主程序进行抽奖

func _ready():
	# 设置转盘画布的最小尺寸
	wheel_canvas.custom_minimum_size = Vector2(400, 400)
	wheel_canvas.queue_redraw()

# 设置奖品数据
func set_prizes(prize_list: Array[Prize]):
	prizes = prize_list  # 不过滤，显示所有奖品
	_preload_textures()
	wheel_canvas.queue_redraw()

# 预加载图片纹理
func _preload_textures():
	cached_textures.clear()
	for prize in prizes:
		if not prize.image_path.is_empty():
			# 首先尝试作为资源路径加载
			if ResourceLoader.exists(prize.image_path):
				var texture = ResourceLoader.load(prize.image_path, "Texture2D")
				if texture:
					cached_textures[prize.image_path] = texture
					continue
			# 然后尝试作为文件路径加载
			if FileAccess.file_exists(prize.image_path):
				var image = Image.new()
				var error = image.load(prize.image_path)
				if error == OK:
					var texture = ImageTexture.new()
					texture.set_image(image)
					cached_textures[prize.image_path] = texture
				else:
					print("Failed to load image file: ", prize.image_path)
			else:
				print("Image file not found: ", prize.image_path)

# 绘制转盘内容
func draw_wheel_content(canvas: Control):
	var center = canvas.size * 0.5  # 使用控件中心
	
	# 绘制转盘外圈装饰
	canvas.draw_arc(center, wheel_radius + 10, 0, 2 * PI, 64, Color.GOLD, 8.0)
	canvas.draw_arc(center, wheel_radius + 5, 0, 2 * PI, 64, Color.WHITE, 3.0)
	
	if prizes.is_empty():
		# 绘制空转盘
		_draw_sector(canvas, center, wheel_radius, 0, 2 * PI, Color.GRAY)
		canvas.draw_string(ThemeDB.fallback_font, center - Vector2(50, 0), "暂无奖品", HORIZONTAL_ALIGNMENT_CENTER, -1, 16, Color.WHITE)
		# 绘制中心装饰
		canvas.draw_circle(center, 30, Color.GOLD)
		canvas.draw_circle(center, 25, Color.WHITE)
		return
	
	var angle_per_prize = 2 * PI / prizes.size()
	
	for i in range(prizes.size()):
		# 调整起始角度，让第一个奖品从12点方向开始，顺时针排列
		# 注意：Godot中角度是顺时针增加的，0度在3点方向
		var start_angle = i * angle_per_prize + current_rotation - PI/2
		var end_angle = (i + 1) * angle_per_prize + current_rotation - PI/2
		
		# 绘制扇形背景
		var color = colors[i % colors.size()]
		_draw_sector(canvas, center, wheel_radius, start_angle, end_angle, color)
		
		# 计算角度和位置
		var text_angle = start_angle + angle_per_prize * 0.5
		var img_pos = center + Vector2(cos(text_angle), sin(text_angle)) * (wheel_radius * 0.4)
		var text_pos = center + Vector2(cos(text_angle), sin(text_angle)) * (wheel_radius * 0.75)
		
		# 绘制图片覆盖整个扇形区域
		if not prizes[i].image_path.is_empty() and cached_textures.has(prizes[i].image_path):
			# 绘制带纹理的扇形
			var texture = cached_textures[prizes[i].image_path]
			_draw_textured_sector(canvas, center, wheel_radius, start_angle, end_angle, texture)
		else:
			# 绘制普通扇形（已在前面绘制过背景色）
			pass
		
		# 绘制奖品名称
		var font = ThemeDB.fallback_font
		var font_size = 14
		canvas.draw_string(font, text_pos, prizes[i].name, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size, Color.WHITE)
	
	# 绘制转盘中心装饰
	canvas.draw_circle(center, 35, Color.GOLD)
	canvas.draw_circle(center, 30, Color.WHITE)
	canvas.draw_circle(center, 25, Color.GOLD)
	
	# 绘制指针
	var pointer_points = PackedVector2Array()
	pointer_points.append(center + Vector2(0, -wheel_radius - 15))
	pointer_points.append(center + Vector2(-15, -wheel_radius + 5))
	pointer_points.append(center + Vector2(15, -wheel_radius + 5))
	canvas.draw_colored_polygon(pointer_points, Color.RED)
	# 创建闭合的指针轮廓
	var pointer_outline = PackedVector2Array()
	for point in pointer_points:
		pointer_outline.append(point)
	pointer_outline.append(pointer_points[0])  # 闭合多边形
	canvas.draw_polyline(pointer_outline, Color.DARK_RED, 2.0)

# 绘制扇形
func _draw_sector(canvas: Control, center: Vector2, radius: float, start_angle: float, end_angle: float, color: Color):
	var points = PackedVector2Array()
	points.append(center)
	
	var segments = 32
	for i in range(segments + 1):
		var angle = start_angle + (end_angle - start_angle) * i / segments
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	
	canvas.draw_colored_polygon(points, color)
	
	# 绘制边框
	for i in range(1, points.size()):
		canvas.draw_line(points[i-1], points[i], Color.WHITE, 2.0)

# 绘制带纹理的扇形
func _draw_textured_sector(canvas: Control, center: Vector2, radius: float, start_angle: float, end_angle: float, texture: Texture2D):
	# 创建扇形的顶点数组
	var points = PackedVector2Array()
	var uvs = PackedVector2Array()
	points.append(center)
	uvs.append(Vector2(0.5, 0.5))  # 中心点UV
	
	var segments = 32
	for i in range(segments + 1):
		var angle = start_angle + (end_angle - start_angle) * i / segments
		var point = center + Vector2(cos(angle), sin(angle)) * radius
		points.append(point)
		
		# 改进UV映射：更多显示图像中间部分
		# 缩小UV范围，让图像中心部分占据更多扇形区域
		var uv_scale = 0.3  # 缩放因子，越小显示的图像中心区域越多
		var uv_x = 0.5 + cos(angle) * uv_scale
		var uv_y = 0.5 + sin(angle) * uv_scale
		uvs.append(Vector2(uv_x, uv_y))
	
	# 绘制带纹理的多边形
	canvas.draw_polygon(points, PackedColorArray([Color.WHITE]), uvs, texture)
	
	# 绘制边框
	for i in range(1, points.size()):
		canvas.draw_line(points[i-1], points[i], Color.WHITE, 2.0)

# 开始转盘按钮点击
func _on_spin_button_pressed():
	if is_spinning or prizes.is_empty():
		return
	
	# 发送抽奖请求信号，让主程序先进行抽奖
	request_draw_prize.emit()

# 开始旋转（基于已确定的抽奖结果）
func start_spin_with_result(selected_prize: Prize):
	if is_spinning:
		return
		
	# 找到选中奖品的索引
	var selected_index = -1
	for i in range(prizes.size()):
		if prizes[i] == selected_prize:
			selected_index = i
			break
	
	if selected_index == -1:
		return
	
	is_spinning = true
	spin_button.disabled = true
	
	# 计算最终角度 - 确保指针指向正确的奖品中央
	var angle_per_prize = 2 * PI / prizes.size()
	
	print("=== 目标角度计算过程 ===")
	print("选中奖品索引: ", selected_index)
	print("选中奖品名称: ", prizes[selected_index].name)
	print("每个奖品角度: ", angle_per_prize, " 弧度 (", rad_to_deg(angle_per_prize), " 度)")
	
	# 最关键的修正：我发现问题在于我们需要让选中奖品的中心角度为-PI/2
	# 但是从调试看，选中奖品2的中心角度是43.57度，不是-90度
	# 这说明我们的计算还是有问题
	
	# 让我重新分析：
	# 绘制公式：奖品i的中心角度 = i * angle_per_prize + angle_per_prize/2 + current_rotation - PI/2
	# 我们希望：selected_index * angle_per_prize + angle_per_prize/2 + final_rotation - PI/2 = -PI/2
	# 解得：final_rotation = -selected_index * angle_per_prize - angle_per_prize/2
	
	# 但是！我发现了真正的问题：我们需要考虑绘制的起始位置
	# 当rotation=0时，奖品0的中心应该在12点方向（-PI/2）
	# 所以奖品i的中心应该在：-PI/2 + i * angle_per_prize + angle_per_prize/2
	
	# 重新设计：我们希望选中奖品的中心在-PI/2位置
	# 所以：-PI/2 + selected_index * angle_per_prize + angle_per_prize/2 + rotation_offset = -PI/2
	# 解得：rotation_offset = -selected_index * angle_per_prize - angle_per_prize/2
	
	# 但这还不对，让我直接从绘制公式反推：
	# 绘制时：center_angle = i * angle_per_prize + angle_per_prize/2 + current_rotation - PI/2
	# 我们希望选中奖品的center_angle = -PI/2
	# 所以：selected_index * angle_per_prize + angle_per_prize/2 + target_rotation - PI/2 = -PI/2
	# 解得：target_rotation = -selected_index * angle_per_prize - angle_per_prize/2
	
	# 彻底重新设计角度计算 - 使用简单直接的方法
	# 问题根源：Tween动画无法精确处理大角度值
	
	print("=== 新的角度计算方法 ===")
	
	# 1. 计算选中奖品应该停在的目标角度（标准化）
	var target_rotation = -selected_index * angle_per_prize - angle_per_prize/2
	while target_rotation < 0:
		target_rotation += 2 * PI
	while target_rotation >= 2 * PI:
		target_rotation -= 2 * PI
	
	print("目标标准化角度: ", rad_to_deg(target_rotation), " 度")
	
	# 2. 计算当前角度的标准化值
	var current_normalized = fmod(current_rotation, 2 * PI)
	if current_normalized < 0:
		current_normalized += 2 * PI
	
	print("当前标准化角度: ", rad_to_deg(current_normalized), " 度")
	
	# 3. 计算最小旋转距离
	var angle_diff = target_rotation - current_normalized
	if angle_diff < 0:
		angle_diff += 2 * PI
	
	print("最小旋转距离: ", rad_to_deg(angle_diff), " 度")
	
	# 4. 添加整数圈的旋转（3-6圈，增加视觉效果）
	var extra_turns = randi_range(3, 6)
	var extra_rotation = extra_turns * 2 * PI
	
	print("额外旋转圈数: ", extra_turns, " 圈 (", rad_to_deg(extra_rotation), " 度)")
	
	# 5. 计算最终角度 - 关键：使用标准化的基础
	# 不再累加到current_rotation，而是直接计算到目标位置
	final_angle = target_rotation + extra_rotation
	
	print("最终目标角度: ", rad_to_deg(final_angle), " 度")
	
	# 6. 验证计算
	var final_normalized = fmod(final_angle, 2 * PI)
	if final_normalized < 0:
		final_normalized += 2 * PI
	
	var expected_center = selected_index * angle_per_prize + angle_per_prize/2 + final_normalized - PI/2
	var normalized_center = fmod(expected_center, 2 * PI)
	if normalized_center > PI:
		normalized_center -= 2 * PI
	elif normalized_center < -PI:
		normalized_center += 2 * PI
	
	print("验证：最终标准化角度: ", rad_to_deg(final_normalized), " 度")
	print("验证：选中奖品中心角度: ", rad_to_deg(normalized_center), " 度 (期望-90度)")
	print("角度误差: ", rad_to_deg(abs(normalized_center - (-PI/2))), " 度")
	
	# 直接使用计算好的final_angle，确保动画到达正确位置
	print("开始旋转动画，从 ", rad_to_deg(current_rotation), " 度 到 ", rad_to_deg(final_angle), " 度")
	
	# 根据旋转距离动态调整旋转时间（4-8秒，让转盘转得更久）
	var total_rotation_distance = abs(final_angle - current_rotation)
	var dynamic_duration = lerp(4.0, 8.0, clamp((total_rotation_distance - 3.0 * 2 * PI) / (6.0 * 2 * PI), 0.0, 1.0))
	
	print("旋转距离: ", rad_to_deg(total_rotation_distance), " 度，动画时长: ", dynamic_duration, " 秒")
	
	# 创建华丽的旋转动画
	var tween = create_tween()
	tween.set_parallel(true)  # 允许并行动画
	
	# 主旋转动画 - 使用更慢的缓动让转盘转得更久
	var rotation_tween = tween.tween_method(_update_rotation, current_rotation, final_angle, dynamic_duration)
	rotation_tween.set_ease(Tween.EASE_OUT)
	rotation_tween.set_trans(Tween.TRANS_CUBIC)  # 使用更平缓的缓动
	
	# 添加转盘缩放效果
	var scale_tween = tween.tween_method(_update_scale, 1.0, 1.1, 0.3)
	scale_tween.set_ease(Tween.EASE_OUT)
	scale_tween.set_trans(Tween.TRANS_BACK)
	tween.tween_method(_update_scale, 1.1, 1.0, 0.3)
	
	# 旋转完成回调 - 确保使用正确的选中奖品
	tween.tween_callback(_on_spin_complete.bind(selected_prize))

# 根据概率选择奖品
func _select_prize_by_probability() -> int:
	var random_value = randf()
	var cumulative_probability = 0.0
	
	for i in range(prizes.size()):
		cumulative_probability += prizes[i].current_probability
		if random_value <= cumulative_probability:
			return i
	
	return prizes.size() - 1 if not prizes.is_empty() else -1

# 更新旋转角度
func _update_rotation(angle: float):
	current_rotation = angle
	# 移除频繁的调试输出，只在动画结束时输出
	wheel_canvas.queue_redraw()

# 更新缩放效果
func _update_scale(scale_value: float):
	wheel_canvas.scale = Vector2(scale_value, scale_value)
	wheel_canvas.queue_redraw()

# 旋转完成
func _on_spin_complete(selected_prize: Prize):
	is_spinning = false
	spin_button.disabled = false
	
	print("=== 动画完成，最终角度验证 ===")
	print("动画结束时的current_rotation: ", rad_to_deg(current_rotation), " 度")
	
	# 打印最终角度状态
	print("=== 旋转完成后的角度状态 ===")
	print("12点方向角度: ", -PI/2, " 弧度 (", rad_to_deg(-PI/2), " 度)")
	print("最终旋转角度: ", current_rotation, " 弧度 (", rad_to_deg(current_rotation), " 度)")
	
	var angle_per_prize = 2 * PI / prizes.size()
	print("每个奖品角度: ", angle_per_prize, " 弧度 (", rad_to_deg(angle_per_prize), " 度)")
	
	for i in range(prizes.size()):
		var start_angle = i * angle_per_prize + current_rotation - PI/2
		var end_angle = (i + 1) * angle_per_prize + current_rotation - PI/2
		var center_angle = start_angle + angle_per_prize * 0.5
		
		# 标准化角度到[-PI, PI]范围进行比较
		var normalized_center = center_angle
		while normalized_center > PI:
			normalized_center -= 2 * PI
		while normalized_center < -PI:
			normalized_center += 2 * PI
		
		print("奖品", i+1, " (", prizes[i].name, "):")
		print("  起始角度: ", start_angle, " 弧度 (", rad_to_deg(start_angle), " 度)")
		print("  结束角度: ", end_angle, " 弧度 (", rad_to_deg(end_angle), " 度)")
		print("  中心角度: ", center_angle, " 弧度 (", rad_to_deg(center_angle), " 度)")
		print("  标准化中心角度: ", normalized_center, " 弧度 (", rad_to_deg(normalized_center), " 度)")
		
		if prizes[i] == selected_prize:
			print("  *** 这是选中的奖品 ***")
			# 检查是否真的对准了12点方向
			var pointer_angle = -PI/2
			var angle_diff = abs(normalized_center - pointer_angle)
			if angle_diff > PI:
				angle_diff = 2 * PI - angle_diff
			print("  与12点方向的角度差: ", rad_to_deg(angle_diff), " 度")
			
			# 如果角度差太大，说明有问题
			if angle_diff > PI/18:  # 10度容差
				print("  警告：角度差过大，可能存在计算或动画问题！")
	
	# 发送选中奖品的信号
	prize_selected.emit(selected_prize)
