# 剧情背景

剧情背景统一使用 Dialogic 原生的 `background` 事件。修改对应 `.dtl` 即可更换图片、调整切换时机和渐变时间：

```text
[background arg="res://screens/story/art/classroom.png"]
chenjie: 喂，{player_name}，喂！
[background arg="res://screens/story/art/cafeteria.jpg" fade="0.7" wait="true"]
```

- `arg` 为图片资源路径，也可以是颜色，例如 `#000000`。
- `fade` 为渐变秒数；`wait="true"` 表示渐变结束后再继续。
- 图片默认等比例铺满画面，超出部分居中裁切。
- 每条剧情时间线开头都设置自身背景，支持从章节单独启动。
- 从标签重试时，所需背景事件须放在标签之后。例如 `text_six_and_chapter_eight.dtl` 的 `chapter_eight` 标签后会重新显示楼道。

`dorm_entry.dtl` 编排宿舍门、黑屏、宿舍内景和等待时间。`dorm_door_approach` 信号只触发镜头推进，脚本不再指定背景图片。

`ending_genius.dtl` 和 `ending_ordinary.dtl` 编排结局背景、闪回和台词推进。`ending_line|N` 显示 `resources/endings.json` 对应结局中索引为 N 的台词（从 0 开始），`wait_input` 等待下一次点击；`ending_hide` 隐藏结局前景，`ending_complete` 显示 END 界面。调整结局台词数量或顺序时，需要同步这些索引。

`story_timeline_end.dtl` 是剧情专用的结束时间线，只清理前景、保留背景，供姓名输入、日记和选项阶段继续显示。布局随剧情场景释放；小游戏期间整体隐藏。
