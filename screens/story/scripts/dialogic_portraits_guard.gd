extends RefCounted
## Dialogic 立绘子系统的上游缺陷规避。
##
## 背景（addons/dialogic/Modules/Character/subsystem_portraits.gd）：
##
## 1. `_animate_node()`（约 219 行）在创建新动画前，会先把上一个动画节点
##    `queue_free()`，但**不会**清掉角色节点上的 `animation_node` 元数据。
##    动画播完后元数据仍指向那个已释放的节点。
##
## 2. `_pause()`（67 行）与 `_resume()`（73 行）只判断 `has_meta`，不判断
##    `is_instance_valid`：
##        if node.has_meta('animation_node'):
##            node.get_meta('animation_node').pause()   # ← 对已释放节点调用
##    `Dialogic.paused = true` 会遍历所有子系统的 `_pause()`，于是打开历史面板
##    （`history_layer.gd::_on_show_history_pressed` 里 `paused = true`）必然崩：
##        Attempt to call function 'pause' in base 'previously freed'
##
## 这里在进入这些路径之前把失效的元数据摘掉，让上游的 `has_meta` 判断自然落空。
## 不改插件源码，升级 Dialogic 时不会冲突。

const META_ANIMATION := "animation_node"


## 清掉所有角色节点上指向已释放对象的 `animation_node` 元数据。
## 返回被清理的条目数，便于调用方按需打日志。
static func sanitize_animation_meta(dialogic_autoload: Node) -> int:
	if dialogic_autoload == null or not dialogic_autoload.has_subsystem("Portraits"):
		return 0
	# 不能用 `var portraits: Node = ...`：若该子系统已被释放，
	# 带类型标注的赋值会先做类型校验并报 "Trying to assign invalid
	# previously freed instance."。
	var portraits = dialogic_autoload.Portraits
	if not is_instance_valid(portraits):
		return 0
	var cleaned := 0
	for identifier: String in portraits.character_nodes.keys():
		var node = portraits.character_nodes[identifier]
		if not is_instance_valid(node):
			continue
		if node.has_meta(META_ANIMATION):
			var anim = node.get_meta(META_ANIMATION)
			if not is_instance_valid(anim):
				node.remove_meta(META_ANIMATION)
				cleaned += 1
	return cleaned


## 清掉 character_nodes 里指向已释放对象（整个 layout 被释放后）的条目。
## 返回是否发生了清理。
static func drop_stale_entries(dialogic_autoload: Node) -> bool:
	if dialogic_autoload == null or not dialogic_autoload.has_subsystem("Portraits"):
		return false
	var portraits = dialogic_autoload.Portraits
	if not is_instance_valid(portraits):
		return false
	for identifier: String in portraits.character_nodes.keys():
		if not is_instance_valid(portraits.character_nodes[identifier]):
			portraits.character_nodes.clear()
			portraits.portraits.clear()
			return true
	return false
