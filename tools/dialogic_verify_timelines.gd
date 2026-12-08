extends SceneTree

# 迁移后验证：加载 style 资源 + 解析全部 .dtl 时间线，报告错误。
# 注意：.dtl 的 ResourceFormatLoader 由 Dialogic 插件注册，headless --script 下不可用，
# 所以这里用 DialogicTimeline.from_text() 直接解析文本。

const TL_DIR := "res://screens/story/timelines/"
const STYLE := "res://screens/story/vn_style.tres"


func _init() -> void:
	var ok := true

	# 1. style 资源
	var style = load(STYLE)
	if style == null:
		print("[FAIL] 无法加载 style: %s" % STYLE)
		ok = false
	else:
		print("[OK] style: %s (name=%s, layers=%d)" % [STYLE, style.name, style.layer_list.size()])
		for id in style.layer_list:
			var info: Dictionary = style.get_layer_info(id)
			print("     layer %s -> %s | overrides=%d" % [id, info.path.get_file(), info.overrides.size()])

	# 2. 时间线解析 + 事件类型分布
	var dir := DirAccess.open(TL_DIR)
	if dir == null:
		print("[FAIL] 无法打开时间线目录")
		quit(1)
		return
	dir.list_dir_begin()
	var names := []
	var fn := dir.get_next()
	while fn != "":
		if not dir.current_is_dir() and fn.ends_with(".dtl"):
			names.append(fn)
		fn = dir.get_next()
	names.sort()

	var total_text := 0
	var total_other := 0
	var problems := []
	for name in names:
		var path: String = TL_DIR + name
		var f := FileAccess.open(path, FileAccess.READ)
		if f == null:
			problems.append("%s: 读取失败" % name)
			ok = false
			continue
		var content := f.get_as_text()
		f.close()

		var tl := DialogicTimeline.new()
		tl.from_text(content)
		tl.process()

		var n_text := 0
		var others := {}
		for ev in tl.events:
			if ev is DialogicTextEvent:
				n_text += 1
				if ev.text.strip_edges().is_empty():
					problems.append("%s: 空文本事件" % name)
			elif ev is DialogicEndBranchEvent:
				pass
			else:
				var en: String = ev.event_name
				others[en] = others.get(en, 0) + 1
		total_text += n_text
		var osum := 0
		for k in others:
			osum += others[k]
		total_other += osum
		print("[OK] %-32s 文本=%-3d 其他=%s" % [name, n_text, str(others)])

	print("\n================ 汇总 ================")
	print("文本事件总数: %d" % total_text)
	print("其他事件总数: %d" % total_other)
	if problems.is_empty():
		print("[OK] 无异常")
	else:
		print("[WARN] %d 个问题:" % problems.size())
		for p in problems:
			print("  - " + p)
	quit(0 if ok else 1)
