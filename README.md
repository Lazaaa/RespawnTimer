# RespawnTimer (Emberveil / WoW 1.12)

*World of Warcraft 1.12 addon, made for the Emberveil server (UE5 client).*

Countdown bars until the mobs you killed respawn. Several timers can run at once.

Kill a mob and a bar starts counting down until it respawns. The respawn times of about 6,600 creatures are built in (from pfQuest's database); your own `/rpt add` times always win. When a bar reaches zero you get a chat message, a raid warning text and a sound.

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
| `/rpt default <time>` | time for mobs with no known respawn |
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

## Credits

Respawn times: [pfQuest](https://github.com/shagu/pfQuest) database (MIT, (c) Shagu).
