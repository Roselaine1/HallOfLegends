# Hall of Legends

An awards show after every dungeon, raid and battleground in **World of Warcraft: Forever** (interface 16001).

When the last boss dies, the screen goes dark for the **Play of the Dungeon** (the **Play of the Raid** in raids, the **Play of the Battle** in battlegrounds): the best moment of the run, replayed with the player's model and the spells that made it. Then velvet curtains part on the **stage**: the MVP on the tallest marble pedestal in the middle and four more award winners around them, each under a spotlight and doing their award's emote. After that come the **highlight cards**, where everyone in the group who has the addon votes for their favorite. Everything goes into your **Hall of Fame**.

## What it does

- **About 60 awards.** Glory ("Boss Slayer", "The Wall", "The Librarian"), roasts ("Floor Inspector", "Fire Enthusiast", "Need Everything") and just-for-fun ones ("Chatterbox", "Strong Silent Type", "One-Trick Pony"). Every award has an English and a Spanish name. The full list is below.
- **A fair MVP.** Each role is judged on its own job: damage for damage dealers, healing for healers, hits taken for tanks. Kicks, dispels and shields add a little, and deaths and standing in fire take a little off.
- **Play of the Dungeon, Raid or Battle.** Every fight is searched for a standout moment: carrying a pull, a damage burst far above the group's usual, one huge spell, keeping everyone up through the hardest-hitting fight, tanking it without falling, a string of interrupts, or finishing a boss with allies down. Boss fights count more, the last boss most of all. About ten seconds long; click to skip.
- **Highlight cards and voting.** Four players' best moments side by side. Everyone with Hall of Legends gets one vote, and the card with the most votes is the **Crowd Favorite**.
- **Kind to strangers.** Roasts only go to your guild, your friends and you, unless you choose "Roast everyone" (or "No roasts"). Strangers only ever get glory.
- **Chat posts in English, Spanish or both.** Compact (2 or 3 lines), full (a line per award) or just the MVP and the star play. Raid marks make it easy to read: ★ MVP, ● Play of the Dungeon, ◆ glory, ■ fun, ☠ roasts. It only posts when you press **Post to chat**, unless you turn on posting by itself. The window language and the chat language are set separately.
- **Hall of Fame.** Leaderboards across all your runs: MVPs, Plays of the Game, crowd votes, awards, glory, roasts and runs together. You can show everyone or just your guild and friends. Your own **trophy case** shows every award you've won.
- **History.** Your last 60 runs, each with every award (not only the five on stage). From there you can bring back the stage, the Play of the Dungeon or the cards, or post a run to chat.
- **Battlegrounds.** Awards come from the scoreboard: killing blows, honorable kills, damage, healing, deaths and objectives such as flag captures. Only your own team is on stage.
- **Duos too.** Two players get a two-person stage. You can turn this off.
- **Raids.** The five on stage are the most remarkable winners, and five **honorable mentions** run along the bottom.
- **Your own sounds.** Put `my_fanfare.ogg`, `my_award.ogg`, `my_roast.ogg`, `my_potg.ogg`, `my_vote.ogg` or `my_open.ogg` (or `.mp3`) in the addon's `Sounds` folder. Files starting with `my_` are never uploaded.
- **Players with the addon** get a little gold star next to their name.

Nothing runs alongside the game: it's the addon alone.

## When the stage appears

- **Right after the last boss.** The addon reads the game's own Dungeon Journal, so Forever's new dungeons work too. It also knows the classic final bosses by name. Ragefire Chasm and The Stockade end when every boss is dead.
- **When the group leader clicks End this run** (in the menu or in the Hall). Everyone in the group with the addon gets the stage. Use it for skipped bosses and wing runs.
- **When you leave the instance after a boss kill.** This covers anything without a clear last boss. Dying and running back as a ghost doesn't count as leaving.
- **When a battleground's scoreboard is final.**

The run in progress is saved with your character, so a crash or `/reload` loses nothing. A run left hanging for hours is saved to your history without a stage.

## Where the numbers come from

Forever closes the combat log to addons, so Hall of Legends reads **Blizzard's built-in damage meter**, one fight at a time, after each fight ends. During a fight the meter's numbers are hidden from addons, and they're read once the fight is over. Chat, emotes, loot rolls, time spent dead, AFK and disconnects are counted alongside.

If the damage meter is turned off in the game's options, dungeons and raids get no stage. Turn it back on to get awards. The minimap button's tooltip tells you whether it's working.

## Buttons (no typing)

- **Minimap button:** click it to open the Hall (your runs, the Hall of Fame and settings). Right-click it for the **menu**. Its tooltip shows what's being counted right now. Drag it to move it around the minimap.
- **The menu** has everything: open the Hall, show the last stage, replay the Play of the Dungeon, the highlight cards and voting, post to chat, **End this run**, demos (a dungeon, a raid, a battleground), the Hall of Fame and settings. The game's AddOns menu entry opens it too (right-click).
- **The Hall** has the same buttons along the bottom: what's being counted, **End this run** during a run, and **Menu**.
- Every window can be dragged, and **Window size** in the settings makes them bigger or smaller. They're sized to your screen, not your UI scale: they read well on a 4K TV at a tiny UI scale, fit small and 4:3 screens, and never grow past the edge of the screen (even at 300%). If you change resolution or UI scale with a window open, it refits, and a window you'd moved somewhere that's off a smaller screen comes back to the middle.

(Typing `/legends` also works, if you ever want it.)

## Install and update (GitHub Desktop)

The repository is the addon folder itself, so it goes straight into the game's AddOns folder:

1. In GitHub Desktop: **File > Clone repository**, pick `Roselaine1/HallOfLegends`, and set **Local path** to your AddOns folder plus `HallOfLegends`, for example
   `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\HallOfLegends`
2. Start the game (restart it completely if it was running). **Hall of Legends** should be ticked in the AddOns list, and a crown button sits on your minimap.
3. **To update:** GitHub Desktop > **Fetch origin** > **Pull origin**, then `/reload` in game. Restart the game completely if the update adds new files (sounds or textures).

Your settings and history live in the `WTF` folder, so none of this touches them. Nothing runs on a schedule: you update when you choose to.

Without GitHub Desktop, download `HallOfLegends-v….zip` from the [latest release](https://github.com/Roselaine1/HallOfLegends/releases/latest). Unzip it so the `HallOfLegends` folder lands in `World of Warcraft\_forever_\Interface\AddOns\`. (The zip holds just the addon, without the tests and tools.)

## Every award

**Dungeons and raids**

| Award | Spanish | Kind | What wins it |
|---|---|---|---|
| MVP | MVP | Glory | The best at their role's job |
| Boss Slayer | Matajefes | Glory | Most damage to bosses |
| Trash Compactor | Trituradora de Basura | Glory | Most damage on trash |
| Big Bang | Big Bang | Glory | Highest DPS in a single fight |
| Heavy Hitter | Golpe Pesado | Glory | Biggest single spell total in one fight |
| Lifeline | Salvavidas | Glory | Most healing |
| Bubble Wrap | Plástico de Burbujas | Glory | Most absorbed |
| The Wall | La Muralla | Glory | Most damage taken, dying at most once |
| The Librarian | ¡Silencio! | Glory | Most interrupts |
| Cleanse Machine | Máquina de Limpieza | Glory | Most dispels |
| Unkillable | Inmortal | Glory | Never died, took the most hits (not the tank) |
| Overkill | Exceso de Fuerza | Glory | Most damage past dead |
| Field Medic | Primeros Auxilios | Glory | Most healing by someone who isn't the healer (bandages count) |
| Moonlighter | Doble Turno | Glory | A healer who also did real damage |
| Workhorse | Incansable | Glory | In on the most fights |
| Metronome | Metrónomo | Glory | The steadiest damage, fight after fight |
| Clutch | Al Rescate | Glory | Carried boss kills with allies down |
| Last One Standing | Último Aliento | Glory | Last one up in wipes |
| Light on Their Feet | Pies Ligeros | Glory | Least avoidable damage taken |
| Beast Master | Domabestias | Glory | Most pet damage |
| Lucky Charm | Amuleto de la Suerte | Glory | Most blue and purple items |
| Big Heart | Gran Corazón | Glory | Passed on the most items |
| Swiss Army Knife | Navaja Suiza | Glory | Kicks, dispels and shields: a bit of everything |
| Lionheart | Corazón de León | Glory | Lowest level in the group, above-average damage |
| Late Bloomer | Calentando Motores | Glory | Damage up the most in the second half |
| Floor Inspector | Alfombra Humana | Roast | Most time spent dead |
| Magnet | Imán | Roast | Most damage taken without being the tank |
| Fire Enthusiast | Amante del Fuego | Roast | Most avoidable damage taken |
| Pacifist | Pacifista | Roast | The gentlest damage dealer |
| Graveyard Speedrun | Rumbo al Cementerio | Roast | First to die the most often |
| Wipe Lord | Coleccionista de Wipes | Roast | Most deaths in wipes |
| Punching Bag | Saco de Boxeo | Roast | Most deaths |
| Coffee Break | Pausa para el Café | Roast | Most time AFK |
| Lag Monster | Monstruo del Lag | Roast | Most time disconnected |
| Need Everything | ¡Lo Necesito Todo! | Roast | Most Need rolls |
| Tourist | Turista | Roast | The least impact on the run |
| Glass Cannon | Cañón de Cristal | Roast | Top damage, and the most deaths of the top two |
| Peaked Early | Se Desinfló | Roast | Damage down the most in the second half |
| Chatterbox | Cotorra | Fun | Most chat messages |
| Strong Silent Type | Modo Silencio | Fun | Fewest chat messages |
| Novelist | Novelista | Fun | Most characters typed |
| Drama Club | Club de Teatro | Fun | Most emotes |
| Loot Goblin | Goblin del Botín | Fun | Most items looted |
| One-Trick Pony | Poni de un Solo Truco | Fun | Most of their damage from one spell |
| Button Masher | Aporreabotones | Fun | Most different damage spells |

**Battlegrounds**

| Award | Spanish | Kind | What wins it |
|---|---|---|---|
| MVP | MVP | Glory | Killing blows, kills, damage, healing and objectives together |
| Executioner | Golpe de Gracia | Glory | Most killing blows |
| Bloodthirsty | Sed de Sangre | Glory | Most honorable kills |
| Warmonger | Belicista | Glory | Most damage |
| Field Surgeon | Cirugía de Campo | Glory | Most healing |
| Untouchable | Intocable | Glory | Fewest deaths among those in the thick of it |
| Objective Legend | Leyenda del Objetivo | Glory | Best at the objectives (flags, bases...) |
| Honor Roll | Cuadro de Honor | Glory | Most honor |
| Honor Donor | Donante de Honor | Roast | Most deaths |
| Sightseer | Turista | Roast | The least impact on the match |

**For whoever won nothing else** (small groups, so everyone gets on stage): Team Player (Espíritu de Equipo), Reliable (De Fiar), Good Vibes (Buena Vibra) and, for those who can be roasted, Along for the Ride (De Paseo). Each shows what that player did best.

Awards need a clear winner: ties and tiny margins are skipped.

## For the developer

**Tests.** `python3 tests/run.py` (needs `pip install lupa`). It runs the addon in Lua 5.1 against a fake game (`tests/mocks.lua`) through dungeon runs, wipes, hidden numbers, ghosts, reloads, duos, battlegrounds, voting, chat and every window. GitHub runs it after every push.

**Releasing.** Just push to `main`. Any push that changes the addon publishes a new release by itself and bumps the last number of `## Version:` (for example 1.0.0 to 1.0.1). Change the version yourself for bigger jumps. Pushes that only touch the README, tests or tools release nothing, and `[skip release]` in a commit message holds that push back.

**Art.** The painted pictures (the hall, the velvet curtains, the spotlight beam, both marbles, the laurel medallion, the card frame and the Play of the Dungeon backdrop) are in `art/` as PNGs. `python3 tools/process_art.py` turns them into the game's textures in `Textures/`: power-of-two TGA files, with the medallion's and card frame's backgrounds cut out. To change a picture, replace its PNG in `art/` (same name) and run it again. `python3 tools/make_textures.py Textures` draws the small effects (glow, ring, smoke, vignette, sparkle, light streak, confetti).

| Path | What it is |
|---|---|
| `HallOfLegends.toc`, `*.lua`, `Textures/`, `Sounds/` | The addon itself: the repository is the AddOns folder |
| `Tracker.lua` | Follows a run: fights, bosses, chat, loot, deaths, when it ends |
| `Meter.lua` | Reads Blizzard's damage meter |
| `Awards.lua` | Every award and the MVP |
| `PotG.lua` | Play of the Dungeon and the highlight cards |
| `UI_Menu.lua` | The menu |
| `UI_*.lua` | The stage, the cinematic, the cards and the Hall |
| `Textures/` | The textures the game loads |
| `art/` | The painted source pictures (not in the release zip) |
| `tests/` | Offline tests against a fake game |

By Rose Laine. Licensed under the GNU GPL v3 (see `LICENSE.md`).

## Code checks

Every push runs `.github/workflows/checks.yml`: `python3 tests/checks/lua51_check.py .` (nothing newer than the game's Lua 5.1), `luacheck .` (unused variables and functions; settings in `.luacheckrc`) and `python3 tests/checks/dead_exports.py . tests` (functions shared between files that nothing calls). These files are copies: the one copy lives in StealthCombatUI's `shared/` folder, and `shared/sync.py` updates them here.
