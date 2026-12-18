# Notes for Claude (from Rose)

These apply to every chat that works on this repository.

- **Rose updates her addons with GitHub Desktop** (Fetch origin, then Pull origin, then `/reload` or a game restart). There is no automatic updater, and she doesn't want one.
- **Never add anything that runs on its own or runs downloaded code**: no scheduled tasks, no background updaters, no hidden PowerShell, no `-ExecutionPolicy Bypass` installers. Windows Defender flagged one as a Trojan in 2026.
- **The repository IS the addon folder.** Rose clones it with GitHub Desktop straight into `_forever_\Interface\AddOns\HallOfLegends` (no links, no subfolder). Keep the `.toc` files and every addon file at the top of the repository; tests, tools and docs are `export-ignore`d so the release zip holds only the addon.
- **Other chats push here too.** Fetch before you push, rebase your commits on top, and never force-push over someone else's work. The release workflow may add "Version x.y.z [skip ci]" commits after a push.
- **No slash commands for Rose.** She dislikes typing commands: every feature must be reachable with buttons (the minimap button's menu, the Hall's buttons). She also didn't want a bar on screen during runs (removed in 1.0.5): keep the screen clear outside the show. Slash commands may exist, but never as the only way.
- **Art:** the painted PNGs in `art/` become `Textures/*.tga` through `python3 tools/process_art.py` (power-of-two sizes; light effects stay on black for ADD blending). Re-run it after changing a PNG.
- **Run `python3 tests/run.py` before pushing** (needs `pip install lupa`); every line must be `ok`.

## WoW: Forever facts this addon relies on

- Interface 16001; `_Forever.toc` files; the modern client's API (Midnight-style).
- **Secret values:** during fights (and some instance situations) many values come back hidden. Anything read from the game goes through `ns.Plain / ns.Num / ns.Str / ns.Call` (from `Hidden.lua`, a copy of a file shared with Rose's other addons: edit it in StealthCombatUI's `shared/kit` and copy it out with `shared/sync.py`); a hidden value is treated as "not yet" and read again after the fight.
- **The combat log is closed to addons.** Numbers come from Blizzard's damage meter (`C_DamageMeter`), one session per fight, read after combat. Types used: DamageDone, HealingDone, Absorbs, Interrupts, Dispels, DamageTaken, AvoidableDamageTaken, Deaths (with `deathTimeSeconds`).
- **No realms:** every character is "First Surname" (e.g. "Rose Laine"). Never cut names at a space or hyphen.
- **Energy works like modern WoW** (no 2-second ticks), and Forever's minimap was redesigned (place minimap buttons by the minimap's real size).
- Addon messages are throttled per prefix (about 10 at once, then 1 per second): this addon sends one per second at most.
- `SendChatMessage` to SAY/YELL/EMOTE needs a hardware event outside instances; this addon only posts to party, raid, instance or guild, and only after a fight.
