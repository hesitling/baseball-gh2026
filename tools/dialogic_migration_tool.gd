extends SceneTree

# ============================================================================
# Dialogic 原生迁移工具 (Godot 4 / Dialogic 2.0-Alpha-21)
# ============================================================================
# 用法:
#   godot --headless --script res://tools/dialogic_migration_tool.gd -- [--dry-run]
#
# 功能:
#   1. 探测当前 .dtl 格式，自动识别 [signal arg="line|speaker|text"] 结构
#   2. 转换为 Dialogic 原生文本事件格式 (speaker: text)
#   3. 删除紧随文本事件的 [wait_input]（原生 text event 自带等待）
#   4. --dry-run 只输出 diff，不写回文件
#   5. 写入前自动备份为 .dtl.bak
# ============================================================================

const TL_DIR := "res://screens/story/timelines/"

var re_signal := RegEx.new()
var re_wait_input := RegEx.new()


func _init() -> void:
	re_signal.compile('^\\[signal arg="line\\|([^|]*)\\|(.*)"\\]$')
	re_wait_input.compile('^\\[wait_input\\]$')

	var args := OS.get_cmdline_user_args()
	var dry_run := "--dry-run" in args

	var tl_dir_abs := ProjectSettings.globalize_path(TL_DIR)

	var count_files := 0
	var count_converted := 0
	var count_signal := 0
	var count_skipped := 0
	var count_wait_removed := 0
	var all_diffs := []

	var files := list_dtl_files(tl_dir_abs)
	for path in files:
		count_files += 1
		var res := convert_file(path, dry_run, all_diffs)
		count_converted += res.converted
		count_signal += res.signals
		count_skipped += res.skipped
		count_wait_removed += res.wait_removed

	print("\n================ 迁移统计 ===============")
	print("扫描 .dtl 文件数:    %d" % count_files)
	print("可转换 signal 行数:  %d" % count_signal)
	print("删除 wait_input 数:  %d" % count_wait_removed)
	print("跳过行数:            %d" % count_skipped)
	print("转换文件数:          %d" % count_converted)
	if dry_run:
		print("\n[DRY RUN] 未写入任何文件。以下是 diff:\n")
		for d in all_diffs:
			if d.is_empty():
				continue
			print(d)
	else:
		print("\n已写入所有文件，原文件备份为 .dtl.bak")
	quit()


func list_dtl_files(dir_abs: String) -> Array:
	var out := []
	var dir := DirAccess.open(dir_abs)
	if dir == null:
		push_error("无法打开目录: %s" % dir_abs)
		return out
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and file_name.ends_with(".dtl"):
			out.append(dir_abs.path_join(file_name))
		file_name = dir.get_next()
	out.sort()
	return out


func convert_file(path_abs: String, dry_run: bool, all_diffs: Array) -> Dictionary:
	var f := FileAccess.open(path_abs, FileAccess.READ)
	if f == null:
		push_error("无法读取: %s" % path_abs)
		return {"converted": 0, "signals": 0, "skipped": 0, "wait_removed": 0}
	var content := f.get_as_text()
	f.close()

	var lines := content.split("\n")
	var output := []
	var signals := 0
	var skipped := 0
	var wait_removed := 0
	var changed := false
	var diff_lines := []
	var file_name := path_abs.get_file()
	var last_was_text := false

	for i in range(lines.size()):
		var line: String = lines[i]
		var stripped := line.strip_edges()

		if stripped.is_empty():
			output.append(line)
			last_was_text = false
			continue

		# 删除紧随原生文本事件的 [wait_input]
		if last_was_text and re_wait_input.search(stripped) != null:
			wait_removed += 1
			changed = true
			last_was_text = false
			diff_lines.append("  - %s" % stripped)
			continue

		var m := re_signal.search(stripped)
		if m != null:
			var speaker: String = m.get_string(1).strip_edges()
			var text: String = m.get_string(2)

			if text.strip_edges().is_empty():
				skipped += 1
				output.append(line)
				last_was_text = false
				continue

			var new_line: String
			if speaker.is_empty():
				new_line = text
			else:
				new_line = "%s: %s" % [speaker, text]

			diff_lines.append("  - %s" % stripped)
			diff_lines.append("  + %s" % new_line)
			output.append(new_line)
			signals += 1
			changed = true
			last_was_text = true
			continue

		output.append(line)
		last_was_text = false

	if dry_run:
		if changed:
			all_diffs.append("--- %s ---\n%s" % [file_name, "\n".join(diff_lines)])
	else:
		if changed:
			var backup := path_abs + ".bak"
			var fb := FileAccess.open(backup, FileAccess.WRITE)
			if fb != null:
				fb.store_string(content)
				fb.close()
			var fw := FileAccess.open(path_abs, FileAccess.WRITE)
			if fw != null:
				fw.store_string("\n".join(output))
				fw.close()

	return {"converted": 1 if changed else 0, "signals": signals, "skipped": skipped, "wait_removed": wait_removed}
