# RespawnTimer (Emberveil / WoW 1.12)

*World of Warcraft 1.12 addon, made for the Emberveil server (UE5 client).*

Countdown bars until the mobs you killed respawn. Several timers can run at once.

1. Set the respawn time of a mob once: `/rpt add 5:00 Hogger` (or target it and type `/rpt add 5:00`).
2. Kill it: a bar starts counting down. When it reaches zero you get a chat message, a raid warning text and a sound.

| Command | |
|---|---|
| `/rpt add <time> [name]` | set a respawn time (no name = your target). Times: `300`, `5:00`, `1:30:00`, `5m`, `1h30m` |
| `/rpt del [name]` | forget a mob |
| `/rpt start [name]` | start its timer now (someone else killed it) - or the **+ target** button |
| `/rpt list` | mobs you set up |
| `/rpt clear` | stop all timers |
| `/rpt show` / `hide` / `autohide` / `lock` / `reset` / `sound` | window options |

Drag the header to move the window. Right-click a bar to stop that timer.
Running timers are lost on /reload or logout.

## Installation

Download the latest zip from [Releases](../../releases/latest) and extract it into `Interface\AddOns` (or copy the `RespawnTimer` folder there), then restart the game.

## License

MIT - see [LICENSE](LICENSE).

## Releases

Releases are made automatically: raise `## Version:` in `RespawnTimer/RespawnTimer.toc` and push to `main`.
