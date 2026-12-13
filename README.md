<img src="images/icon.png" width="128" align="right" alt="RespawnTimer icon">

# RespawnTimer (Emberveil / WoW 1.12)

*World of Warcraft 1.12 addon, made for the Emberveil server (UE5 client).*  
[中文说明](#中文说明) below.

Countdown bars until the mobs you killed respawn. Several timers can run at once.

Kill a mob and a bar starts counting down until it respawns. The respawn times of about 6,600 creatures are built in (from pfQuest's database); your own `/rpt add` times always win. When a bar reaches zero you get a chat message, a raid warning text and a sound.

- **Herbs, mining veins and chests:** when you gather or open one, a bar shows when it is back, with the coordinates where you were (e.g. `Copper Vein (45,62)`). Respawn times of ~60 herbs, veins and chests are built in. `/rpt nodes` turns this off.
- **+ target** button (or `/rpt start`) in a fight: the countdown starts when your target dies. Mobs with no known time get the default (5:00, `/rpt default`).
- Own time for a mob: `/rpt add 5:00 Hogger` (or target it and type `/rpt add 5:00`).

| Command | |
|---|---|
| `/rpt add <time> [name]` | set a respawn time (no name = your target). Times: `300`, `5:00`, `1:30:00`, `5m`, `1h30m` |
| `/rpt del [name]` | forget a mob |
| `/rpt start [name]` | start its timer (your living target: when it dies) - or the **+ target** button |
| `/rpt list` | mobs you set up |
| `/rpt time [name]` | the respawn time the addon knows |
| `/rpt auto` | timer for every killed mob (on by default) |
| `/rpt nodes` | timers for gathered herbs, veins and chests (on by default) |
| `/rpt default <time>` | time for mobs with no known respawn |
| `/rpt clear` | stop all timers |
| `/rpt show` / `hide` / `autohide` / `lock` / `reset` / `sound` | window options |
| `/rpt lang zh` / `lang en` | language (a Chinese client starts in Chinese) |

Drag the header to move the window. Right-click a bar to stop that timer.
Running timers are lost on /reload or logout.

## Installation

Download the latest zip from [Releases](../../releases/latest) and extract it into `Interface\AddOns` (or copy the `RespawnTimer` folder there), then restart the game.

## 中文说明

RespawnTimer 是一个魔兽世界 1.12 插件 (为 Emberveil 服务器制作)。击杀怪物后, 会出现一个倒计时条, 显示它多久后重生。可以同时运行多个计时。

- 插件内置约 6600 种生物的重生时间 (来自 pfQuest 数据库)。你用 `/rpt add` 设置的时间始终优先。
- **草药、矿脉和宝箱:** 采集或打开后, 计时条显示它何时重生, 并附带你所在的坐标 (例如 `铜矿脉 (45,62)`)。内置约 60 种草药、矿脉和宝箱的重生时间。可用 `/rpt nodes` 关闭。
- 战斗中点击 **+ 目标** 按钮 (或 `/rpt start`): 倒计时在目标死亡时开始。没有已知时间的怪物使用默认时间 (5:00, 可用 `/rpt default` 修改)。
- 倒计时结束时: 聊天提示、屏幕中央文字和声音提醒。
- 拖动标题栏移动窗口, 右键点击计时条可停止该计时。
- 中文客户端自动使用中文; 也可以用 `/rpt lang zh` 切换 (`/rpt lang en` 切回英文)。

| 命令 | 说明 |
|---|---|
| `/rpt add <时间> [名称]` | 设置自己的重生时间 (不填名称 = 当前目标)。时间格式: `300`, `5:00`, `1:30:00`, `5m`, `1h30m` |
| `/rpt del [名称]` | 删除一个怪物 |
| `/rpt start [名称]` | 开始计时 (目标存活时: 在它死亡时开始) |
| `/rpt list` | 你设置过的怪物 |
| `/rpt time [名称]` | 插件已知的重生时间 |
| `/rpt auto` | 每个被击杀的怪物都计时 (默认开启) |
| `/rpt nodes` | 采集草药、矿脉和打开宝箱后计时 (默认开启) |
| `/rpt default <时间>` | 未知怪物使用的时间 |
| `/rpt clear` | 停止所有计时 |
| `/rpt show` / `hide` / `autohide` / `lock` / `reset` / `sound` | 窗口选项 |
| `/rpt lang zh` / `lang en` | 语言 |

**安装:** 从 [Releases](../../releases/latest) 下载 zip, 解压到 `Interface\AddOns`, 然后重启游戏。

注意: 重新加载界面 (/reload) 或退出后, 正在运行的计时会丢失; 你设置的怪物列表会保留。

## License

MIT - see [LICENSE](LICENSE).

## Releases

Releases are made automatically: every push to `main` that changes the `RespawnTimer` folder publishes the next 1.3.x version (1.3.1, 1.3.2, ...) and writes it into `RespawnTimer.toc`. To start a new line, set a version that has no release yet (e.g. `1.4.0`) in the TOC.

## Credits

Respawn times: [pfQuest](https://github.com/shagu/pfQuest) database (MIT, (c) Shagu).
