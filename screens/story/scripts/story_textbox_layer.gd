@tool
extends "res://addons/dialogic/Modules/DefaultLayoutParts/Layer_VN_Textbox/vn_textbox_layer.gd"
## 剧情文本框：在 Dialogic 默认 VN 文本框层上改成“宽度与整个游戏界面对齐”。
##
## 默认的 box_size 是固定像素尺寸，居中贴在底部，界面变宽也不会跟着变。
## 这里改为按 layer 自身（铺满整个视口）的宽度重新计算：
##   - 宽度 = 界面宽度 - 左右各 box_side_margin；
##   - 高度仍取 box_size.y；
##   - 顺便重算名字框位置，它跟着文本框左边缘走。
## 界面尺寸变化时重新贴合。

## 文本框与界面左右边缘的间距。
const BOX_SIDE_MARGIN := 24.0

@export_group("Story")
## 文本框与界面左右边缘的间距（像素）。
@export var box_side_margin: float = BOX_SIDE_MARGIN

## 本层根节点在场景里是 Control，而基类声明为 Node。
## 脚本自身继承 Node，无法 `self as Control`，因此通过父节点取同一个实例。
var _root_control: Control:
	get:
		if not is_instance_valid(_root_control_cache) and is_inside_tree():
			_root_control_cache = get_parent().get_node_or_null(NodePath(name)) as Control
		return _root_control_cache

var _root_control_cache: Control


func _ready() -> void:
	super()
	if disabled:
		return
	var control := _root_control
	if control != null and not control.resized.is_connected(_refit_to_screen):
		control.resized.connect(_refit_to_screen)
	_refit_to_screen()


## 父类的 box 设置是固定尺寸，这里在它之后按界面宽度覆盖一次。
## 父类在节点还没进树时会 `await ready`，所以这里也必须等它跑完再改。
func _apply_box_settings() -> void:
	await super()
	_refit_to_screen()


## 按当前界面宽度重新计算文本框尺寸与名字框位置。
func _refit_to_screen() -> void:
	if disabled or not is_inside_tree() or _root_control == null:
		return
	var layer_width: float = _root_control.size.x
	if layer_width <= 0.0:
		return

	var textbox_width := maxf(box_size.x, layer_width - box_side_margin * 2.0)
	var box_height: float = box_size.y

	var sizer: Control = %Sizer
	# 以节点上的实际尺寸判断，避免父类稍后写入固定尺寸时被去重逻辑挡住。
	if sizer.size.is_equal_approx(Vector2(textbox_width, box_height)):
		return
	sizer.size = Vector2(textbox_width, box_height)
	sizer.position = Vector2(-textbox_width * 0.5, -box_height - box_margin_bottom)

	# 名字框位置依赖文本框内容边距，宽度一变就得重算，否则会和面板左边对不齐。
	_apply_name_label_settings()
