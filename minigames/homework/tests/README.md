# 无头测试

在项目根目录使用 Godot 4.7 运行。首次拉取后先导入资源：

```sh
godot --headless --path . --editor --import

godot --headless --path . --script res://minigames/homework/tests/homework_timing_test.gd
godot --headless --path . --script res://minigames/homework/tests/homework_config_test.gd
```

- `homework_timing_test.gd`：老师零/负/倒置/非有限时长、无效剩余计时恢复、默认随机范围、低帧率跨越老师转身时的失败判定。
- `homework_config_test.gd`：自定义 Resource 在子节点 ready 前注入，目标时长与成功信号、重开延迟、相机/手部/笔迹参数、成功结算、失败提示淡入与 4 秒自动重开、输入互斥、失焦暂停，以及默认资源与多实例隔离。

测试直接推进时间，无需真实等待或窗口。输出检查数量和失败数量，成功返回 `0`，失败返回 `1`。
