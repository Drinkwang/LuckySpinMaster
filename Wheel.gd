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
	print("转盘初始化")
	# 设置转盘画布的最小尺寸
	wheel_canvas.custom_minimum_size = Vector2(400, 400)
	wheel_canvas.queue_redraw()

# 设置奖品数据
func set_prizes(prize_list: Array[Prize]):
	prizes = prize_list.filter(func(p): return p.has_remaining())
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
	print("转盘绘制开始，中心点: ", center, ", 奖品数量: ", prizes.size())
	
	# 绘制转盘外圈装饰
	canvas.draw_arc(center, wheel_radius + 10, 0, 2 * PI, 64, Color.GOLD, 8.0)
	canvas.draw_arc(center, wheel_radius + 5, 0, 2 * PI, 64, Color.WHITE, 3.0)
	
	if prizes.is_empty():
		print("绘制空转盘")
		# 绘制空转盘
		_draw_sector(canvas, center, wheel_radius, 0, 2 * PI, Color.GRAY)
		canvas.draw_string(ThemeDB.fallback_font, center - Vector2(50, 0), "暂无奖品", HORIZONTAL_ALIGNMENT_CENTER, -1, 16, Color.WHITE)
		# 绘制中心装饰
		canvas.draw_circle(center, 30, Color.GOLD)
		canvas.draw_circle(center, 25, Color.WHITE)
		print("空转盘绘制完成")
		return
	
	var angle_per_prize = 2 * PI / prizes.size()
	
	for i in range(prizes.size()):
		var start_angle = i * angle_per_prize + current_rotation
		var end_angle = (i + 1) * angle_per_prize + current_rotation
		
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
		# 计算UV坐标，将扇形映射到纹理
		var uv_x = 0.5 + cos(angle) * 0.5
		var uv_y = 0.5 + sin(angle) * 0.5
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
		print("错误：未找到选中的奖品")
		return
	
	is_spinning = true
	spin_button.disabled = true
	
	# 计算最终角度 - 基于实际抽奖结果
	var angle_per_prize = 2 * PI / prizes.size()
	var target_angle = selected_index * angle_per_prize + angle_per_prize * 0.5
	
	# 添加多圈旋转（更多圈数更华丽）
	var extra_rotations = randf_range(5.0, 8.0) * 2 * PI
	final_angle = current_rotation + extra_rotations + (target_angle - current_rotation)
	
	# 创建华丽的旋转动画
	var tween = create_tween()
	tween.set_parallel(true)  # 允许并行动画
	
	# 主旋转动画 - 使用更复杂的缓动
	var rotation_tween = tween.tween_method(_update_rotation, current_rotation, final_angle, spin_duration)
	rotation_tween.set_ease(Tween.EASE_OUT)
	rotation_tween.set_trans(Tween.TRANS_QUART)
	
	# 添加转盘缩放效果
	var scale_tween = tween.tween_method(_update_scale, 1.0, 1.1, 0.3)
	scale_tween.set_ease(Tween.EASE_OUT)
	scale_tween.set_trans(Tween.TRANS_BACK)
	tween.tween_method(_update_scale, 1.1, 1.0, 0.3)
	
	# 旋转完成回调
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
	wheel_canvas.queue_redraw()

# 更新缩放效果
func _update_scale(scale_value: float):
	wheel_canvas.scale = Vector2(scale_value, scale_value)
	wheel_canvas.queue_redraw()

# 旋转完成
func _on_spin_complete(selected_prize: Prize):
	is_spinning = false
	spin_button.disabled = false
	
	# 发送选中奖品的信号
	prize_selected.emit(selected_prize)
