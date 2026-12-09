extends "res://addons/dialogic/Modules/DefaultLayoutParts/Layer_History/history_layer.gd"
## 剧情的历史面板：在 Dialogic 默认历史层上做视觉与交互适配。
##
## 视觉：全屏、半透明背景、角色名白色。
## 交互：打开时隐藏原生文本框与名字框，关闭时恢复，避免文字叠在历史内容上。

## 名字标签默认色是黑色（Dialogic 的 history_item_theme 不设 font_color），
## 在深色半透明背景上几乎看不见，统一改成白色。
const NAME_COLOR := Color(1, 1, 1, 1)

## 打开历史时被隐藏的剧情界面节点，关闭时逐一还原。
var _hidden_nodes: Array[Control] = []
## 名字框自身还有 self_modulate 与父级 name_label_root 的显隐，单独记录。
var _name_label_was_visible := false


func show_history() -> void:
	_hide_story_textbox()
	super.show_history()
	_apply_name_colors()


## 历史面板会让 Dialogic.paused=true，默认实现会同时暂停音频。
## 历史回看不应中断背景音乐，因此只恢复音频通道（保留一次性音效的暂停状态）。
func _on_show_history_pressed() -> void:
	super._on_show_history_pressed()
	var audio = DialogicUtil.autoload().get(&"Audio")
	if audio == null:
		return
	for player: Node in audio.audio_node.get_children():
		if player is AudioStreamPlayer:
			player.stream_paused = false

func _on_hide_history_pressed() -> void:
	super._on_hide_history_pressed()
	_restore_story_textbox()


## 隐藏剧情文本框、名字框。
## 不能只调 Dialogic.Text.hide_textbox()：它只收起 textbox_root，
## 而名字框在部分样式下仍有独立的可见性控制，会残留在历史内容之上。
func _hide_story_textbox() -> void:
	_hidden_nodes.clear()
	var layout: Node = DialogicUtil.autoload().get(&"Styles").call(&"get_layout_node")
	if layout != null:
		for node_name in ["DialogTextPanel", "NameLabelPanel"]:
			var node: Node = layout.find_child(node_name, true, false)
			if node is Control and (node as Control).visible:
				_hidden_nodes.append(node)
				(node as Control).hide()
	var name_label: Node = null
	if layout != null:
		name_label = layout.find_child("DialogicNode_NameLabel", true, false)
	if name_label is Control:
		_name_label_was_visible = (name_label as Control).visible


## 还原打开历史前的界面状态。
func _restore_story_textbox() -> void:
	for node in _hidden_nodes:
		if is_instance_valid(node):
			node.show()
	_hidden_nodes.clear()
	if _name_label_was_visible:
		var layout: Node = DialogicUtil.autoload().get(&"Styles").call(&"get_layout_node")
		if layout != null:
			var name_label: Node = layout.find_child("DialogicNode_NameLabel", true, false)
			if name_label is Control and not (name_label as Control).visible:
				(name_label as Control).show()
	_name_label_was_visible = false


## 把已有条目的角色名改成白色。
## 条目是按需实例化的，因此每次展示后统一重新着色。
func _apply_name_colors() -> void:
	for item: Node in get_history_log().get_children():
		if not item.has_method(&"get_name_label"):
			continue
		var name_label: Label = item.call(&"get_name_label")
		if name_label == null:
			continue
		# load_info() 用 add_theme_color_override 写入角色色（多为黑色），
		# 覆盖它即可。add_theme_color_override 的优先级高于 theme。
		name_label.add_theme_color_override(&"font_color", NAME_COLOR)
