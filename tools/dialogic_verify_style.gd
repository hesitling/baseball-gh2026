extends SceneTree

# 静态校验 vn_style.tres：layer 场景是否存在、overrides 是否可 str_to_var、字体/StyleBox 是否存在。

const STYLE := "res://screens/story/vn_style.tres"


func _init() -> void:
	var ok := true
	var style = load(STYLE)
	if style == null:
		print("[FAIL] 无法加载 %s" % STYLE)
		quit(1)
		return

	print("style name = %s, layers = %d" % [style.name, style.layer_list.size()])

	var ids := [""] + Array(style.layer_list)
	for id in ids:
		var info: Dictionary = style.get_layer_info(id)
		var label: String = "base" if id == "" else str(id)
		var path: String = info.get("path", "")
		if path.is_empty():
			print("[FAIL] layer %s 无 scene 路径" % label)
			ok = false
			continue
		if not ResourceLoader.exists(path):
			print("[FAIL] layer %s 场景不存在: %s" % [label, path])
			ok = false
			continue
		var overrides: Dictionary = info.get("overrides", {})
		var bad := []
		for key in overrides:
			var v = str_to_var(str(overrides[key]))
			if v == null and typeof(overrides[key]) != TYPE_STRING and not str(overrides[key]).is_empty():
				bad.append(key)
			# 资源路径类 override 需要存在
			var sv := str(overrides[key])
			if sv.begins_with("res://") and not ResourceLoader.exists(sv):
				bad.append(key + "(路径不存在)")
		print("[OK] layer %-4s %-28s overrides=%d %s" % [label, path.get_file(), overrides.size(), "" if bad.is_empty() else "BAD=" + str(bad)])
		if not bad.is_empty():
			ok = false

	print("[%s] 校验结束" % ("OK" if ok else "FAIL"))
	quit(0 if ok else 1)
