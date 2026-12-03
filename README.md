# Lanternfall: Echoes of the Sunken Crown

An original fantasy action platformer for Android, built in Godot 4. You are the Wickbearer, carrying a lantern-blade
through five regions to relight the Sunken Crown.

Not affiliated with any other game. Read `STEAL_LIKE_AN_ARTIST.md` before you publish anything.

## Batch 9 release handoff

Open **Credits → Licenses** to read the font and engine notices offline. The [release handoff](RELEASE_HANDOFF.md) includes the build identity, milestone status, test results and a first phone playthrough.

## Game features

- **Low graphics** uses lighter regional paintings and fewer particles. Switching in Settings takes effect during play. The game also selects Low after six continuous seconds below 38 FPS.
- **Long sessions** keep only the current music track. Touch controls release held actions when the app goes into the background.

- **Spellbook** opens from Pause > Spells or the Spells tab in Gear. All four elements start at rank I on new and existing saves. Rank II costs 24 shards per spell and rank III costs 48. Lantern posts and Save Game record your ranks and equipped spell.
- **Fire** blasts clustered enemies. **Ice** freezes one ordinary foe. **Lightning** chains between nearby enemies and reaches additional targets at higher ranks. **Arcane** wards against one hit before it expires. The spellbook shows each spell’s light cost, cooldown, and next upgrade.

- **5 campaign regions**, each with its own look, music, enemies and boss: Emerald Wilds, Glimmerdeep Caverns, Ashen Keep, Frostbound Mountains, The Sunken Crown.
- **Ancient Sky Temple** opens on the world map after clearing the Crown. Cast Flare at its three lenses to restore the wind arches and earn the Dayglass Lens charm. Existing completed saves unlock the temple on load.
- **5 bosses**: the Rootmother, the Crystal Warden, the Ash Regent, the Rime Matriarch, the Hollow King. Each has several telegraphed attacks and phases.
- **7 enemy types**: Gloomback Crawler, Cinder Wisp, Glimmer Bat, Crystal Spitter, Ashplate Guard (blocks from the front), Frostfang, Hollow Husk.
- **Gear**: 5 weapons (sword, daggers, spear, maul, greatsword), 5 armors, 5 charms, weapon upgrades. Each weapon swings differently.
- **Quests**: 6 story quests and 7 side quests, a quest log, and a tracker on screen.
- **Story**: intro and ending, NPCs with dialogue and shops, boss dialogue.
- **Light mechanic**: Flare reveals hidden stones and secret ledges.
- **World map** to pick unlocked regions, **saves** at lantern posts, **settings** (volume, controls, graphics, screen shake).
- Premium look: dynamic lighting from your lantern, torches and crystals, parallax scenery, textured ground, particles, screen shake.

![menu](docs/screenshots/01_menu.png)
![world map](docs/screenshots/02_world_map.png)
![Elemental spellbook](docs/screenshots/27_spellbook.png)
![Ancient Sky Temple](docs/screenshots/26_ancient_sky_temple.png)
![wilds](docs/screenshots/03_emerald_wilds.png)
![boss](docs/screenshots/08_boss_hollow_king.png)

## Controls

| Action | Keyboard | Gamepad | Touch |
|---|---|---|---|
| Move | A/D or arrows | D-pad, left stick | left and right buttons |
| Jump (hold for higher) | Space, W, Up | A | JUMP |
| Slash (tap 3 times for a combo) | J or X | X | SLASH |
| Cast equipped spell | F | Left bumper | named spell button |
| Flare (costs light) | K or C | B | FLARE |
| Dash (brief invulnerability) | Shift or L | Y | DASH |
| Use / talk / open | E or Enter | Right bumper | USE (appears when something is near) |
| Pause | Esc or P | Start | pause button |

## Install on a phone with no PC

1. Extract the source ZIP. Put the **contents** of `lanternfall/` at the repository root, including the hidden `.github/` folder. The workflow expects `project.godot` and `tests/` at that same level.
2. Push to `main`, or open **Actions → Build and test → Run workflow**. Open the run for that commit. Check the gameplay test log for `ALL SUITES PASSED` and the Android job for a successful APK export.
3. Download the `lanternfall-debug-apk` artifact from that run. Extract it in Files, then open `lanternfall-debug.apk` on an ARM Android test phone. Open **Credits** and check for **Batch 9**.
4. Each workflow run generates a fresh debug signing key. Android rejects an update signed by a different key. A spare device or a fresh Android user profile lets you test without removing a previous installation. Uninstalling the old game deletes its local progress.

## Run on a PC

Extract the ZIP, import `lanternfall/project.godot` into Godot 4.4.1, wait for the assets to import, then press F5.

## Tests

```
GODOT=/path/to/godot sh tests/run_tests.sh
```

Batch 9 runs the compile check and 642 automated checks.

| Suite | Checks | Covers |
|---|---|---|
| `compile_check` | all scripts and scenes | every file loads |
| `test_systems` | 187 | item, quest, NPC and region data integrity; every jump and placement in all six regions; gear, shop, upgrades, charms; quests incl. catch-up; saves incl. old v1 and tampered files; settings; every UI screen; touch buttons; safe-area maths |
| `test_gameplay` | 265 | jump height, coyote time, buffer, dash; the 150px gap and 80px step limits with real physics; a **bot that runs and jumps through all six regions**; combos and all five weapons; guards and shields; every enemy's states; every boss attack individually; phases; deaths |
| `test_flow` | 190 | New Game > intro > region; every region loads; NPC talk and shop with the real USE input; chests; checkpoints; a full boss fight; clearing a region; death during a boss; resuming a save; graphics quality; the ending; temple lens order, wind travel, the Dayglass effect and the summit exit |

The CI test job reports problems but does not block the APK build, so a phone-only build is never stuck.

Screenshots (needs a display, for example `xvfb-run`): `res://tests/screenshot_scene.tscn`.
Draw-call probe: `res://tests/perf_probe.tscn`.

## Performance

- Compatibility renderer with layered illustrations, small textures, and code-drawn characters.
- The [Batch 8 performance record](docs/performance-batch8.md) covers all six regions, the five boss arenas, and the temple lens. It includes measurements from the desktop renderer and the Android content export.
- **Settings > Graphics > Low** turns off lights, outlines and glows. The game switches to it by itself if it runs under 38 fps for 6 seconds.
- HUD and buttons respect the phone's camera cutout (safe area).

## What is verified, and what is not

| Item | Status |
|---|---|
| Game logic, combat, quests, saves, UI, six regions and five bosses | Covered by the Batch 9 automated suites |
| Every region can be traversed | Verified by the bot with real physics, plus jump-limit tests |
| How it looks | Verified from rendered screenshots, including a High and Low comparison on Intel desktop graphics |
| Draw calls and node counts | Measured |
| Old v1 save still loads | Verified (keeps shards, starts the new adventure) |
| Speed and feel on a real phone | **Not verified.** Never run on a device from here |
| Touch layout comfort | **Not verified** on a real screen |
| Sound quality | **Not verified.** No audio device here; the audio is generated by script |
| Boss and economy balance | **Not playtested by a human.** Numbers are estimates (see GDD) |
| Android build of this version | **Not run here.** Your GitHub Actions build is the test |

## Known limits

Characters are vector rigs, not hand-painted sprites. Armor changes colors and shapes, not full models. No ladders,
wall jumps or moving platforms. Gamepad is mapped but untested. Balance needs real play.

## Layout

```
scenes/    thin scene shells
scripts/   data (items, quests, story, levels, biomes), player, enemies, bosses, combat, world, ui, levels, managers
assets/    fonts, generated icons, textures, audio (see tools/)
tests/     the four suites plus screenshot and perf tools
tools/     generators for procedural art, audio and Low graphics backdrops
```

Add an item: one entry in `scripts/data/item_db.gd`. Add a quest: one entry in `quest_db.gd`.
Reshape a region: edit its segment list in `level_db.gd`, then run the tests (they check the jumps).
