# 无头测试

在项目根目录使用 Godot 4.7 运行全套用例。

```sh
godot --headless --path . --fixed-fps 60 --script res://minigames/fallzone/tests/run.gd
```

如需只跑某个场景或保存日志，可在 `--` 后传入 `player`、`fragment`、`round`、`escape` 或 `config`。

```sh
godot --headless --path . --fixed-fps 60 --log-file /tmp/fall-zone-tests.log --script res://minigames/fallzone/tests/run.gd -- fragment
```

- `player` 独立实例化玩家，检查尺寸、按键映射、移动速度和生命值信号。
- `fragment` 实例化一个落点及玩家目标，检查预警时长、范围、落地碰撞和自动回收。
- `round` 加载主场景，检查自动开局、全视口场地与 HUD 对齐、刷落间隔、暂停、围墙、HUD、扣血特效、失败、重开，以及生存 40 秒后进入撤离、20 秒超时失败。
- `escape` 检查安全区位置和 15% 尺寸、撤离阶段持续生成碎片及扣血、暂停恢复、抵达通关、生命耗尽和重开。
- `config` 将 `minigames/fallzone/resources/game_config.tres` 复制为独立测试配置，验证场地几何、碰撞、玩家属性、HUD、碎片规则、阶段时长和实例隔离，确保参数来自 Resource 而非场景硬编码。

测试通过固定时间步推进实际物理与计时器，并通过输入动作和节点信号驱动游戏。终端逐组输出 `[RUN]` 和 `[PASS]`，失败时输出 `[FAIL]` 及对应检查。全部通过返回 `0`，检查失败返回 `1`，参数无效返回 `2`。
