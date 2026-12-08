# 课堂补作业

从 PR [#1](https://github.com/hesitling/baseball-gh2026/pull/1)（`c616569`）引入，按现有小游戏目录组织：

- `art/`：课堂、老师、书桌、手部和笔迹图集。
- `scenes/`：小游戏入口 `homework.tscn`、老师和 HUD 子场景。
- `scripts/`：主控、独立表现组件和 `HomeworkConfig` Resource 定义。
- `resources/game_config.tres`：默认数值配置。
- `tests/`：无头回归测试。

## 运行与接入

在项目根目录运行（不修改当前默认的 Fallzone 入口）：

```sh
godot --path . res://minigames/homework/scenes/homework.tscn
```

按住 **W** 抬头观察老师，按住 **Enter** 抄写，两种动作互斥。老师巡视时抄写会立即切到黑屏，白字「老师发现了你在抄作业」在 1 秒内淡入，失败满 4 秒自动重开。累计抄写达到目标时获胜并发出 `completed` 信号，看到重开提示后可松开再按 Enter 重玩。失去窗口焦点会暂停计时并清除按键状态。

主游戏可实例化入口场景并连接 `completed` 信号，不依赖 Autoload，也不会切换全局场景。

## 调整数值

在 Godot Inspector 中打开 `resources/game_config.tres`，或复制为其他 `.tres` 并赋给入口节点的 `config`：

| 分组 | 参数 |
| --- | --- |
| Round | 目标抄写时长、重开等待时长 |
| Teacher | 板书/巡视随机时长上下限（秒） |
| Camera | 抬头偏移、过渡速度 |
| Writing | 手部摆动幅度/速度、笔迹行数 |
| HUD | 成功结算出现延迟 |

默认保留 PR 的 30 秒目标、板书 3–10 秒、巡视 3–7 秒、1.2 秒重开等待等手感。老师时长会修正倒置、非正数和非有限值，避免零步长循环。

入口在 `_enter_tree()` 中将同一配置传给各组件，确保子节点 `_ready()` 即使用所选规则。配置视为只读，所有倒计时、进度和结果保存在场景实例中；代码侧创建变体时先 `duplicate(true)`，在加入场景树前赋值。笔迹材质按实例隔离。

场景布局、图集裁切、字体和静态配色保留在 `.tscn` 中，方便直接在编辑器中替换美术；它们不属于玩法数值配置。

测试方法见 [tests/README.md](tests/README.md)。
