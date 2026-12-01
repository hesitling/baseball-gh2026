# 无头测试

在项目根目录使用 Godot 4.7 运行全套用例。

```sh
godot --headless --path . --fixed-fps 60 --script res://tests/run.gd
```

如需只跑某个场景或保存日志，可在 `--` 后传入 `player`、`fragment` 或 `round`。

```sh
godot --headless --path . --fixed-fps 60 --log-file /tmp/fall-zone-tests.log --script res://tests/run.gd -- fragment
```

- `player` 独立实例化玩家，检查尺寸、按键映射、移动速度和生命值信号。
- `fragment` 实例化一个落点及玩家目标，检查预警时长、范围、落地碰撞和自动回收。
- `round` 加载主场景，检查刷落间隔、暂停、围墙、HUD、失败、重开和 40 秒通关。

测试通过固定时间步推进实际物理与计时器，并通过输入动作和节点信号驱动游戏。终端逐组输出 `[RUN]` 和 `[PASS]`，失败时输出 `[FAIL]` 及对应检查。全部通过返回 `0`，检查失败返回 `1`，参数无效返回 `2`。
