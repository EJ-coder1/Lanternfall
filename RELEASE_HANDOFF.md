# Lanternfall · Batch 9 release handoff

**Build identity.** The Credits screen shows Batch 9. The Android Debug preset uses package `com.example.lanternfall`, version 0.2.0, code 2, and supports ARMv7 and ARM64. The batch number distinguishes this source package from earlier debug builds that use the same Android version.

## Open and build

**Godot desktop.** Extract the source archive, import `lanternfall/project.godot` in Godot 4.4.1, then press F5. Choose New Game for the opening story or Continue for an existing save.

**Android from GitHub.** Place the contents of the extracted `lanternfall/` folder at the repository root, including `.github/workflows/android-build.yml`. Push to `main` or run **Actions → Build and test** manually. Read the test log for `ALL SUITES PASSED`. The Android job can produce an artifact even when a test fails.

Download the run’s `lanternfall-debug-apk` artifact, extract `lanternfall-debug.apk`, and install it on a test device. Each CI run uses a fresh debug signing key. Use a spare device or fresh Android user profile if you want to keep an earlier installation and its save. Removing an installed copy deletes its local progress.

## Milestones in this package

| Milestone | What to look for |
|---|---|
| Player animation | Articulated movement, weapon-specific swings, recoil and recovery. The hood and armor use an illustrated atlas. |
| Enemies and bosses | Seven ordinary enemy types and five guardians. Casting poses and phase changes signal boss attacks. |
| Environment art | Six illustrated landscapes with moving foreground silhouettes, regional music and compact Low-mode paintings. |
| Combat feel | Three-hit combos, dash invulnerability and a contextual finishing strike on a staggered foe. |
| Exploration | Five campaign regions, Tam’s hidden cache, the Bell Pass and an optional postgame temple with three Flare lenses. |
| Spells | Fire, Ice, Lightning and Arcane each have three ranks. Flare retains its own button for navigation. |
| Performance | Desktop profiling covers twelve views across six regions in each graphics mode. Low peak texture memory fell from 15.77 to 13.13 MiB. Physical-phone measurements are pending. |
| Release handoff | Setup, tests, build identity and credits are documented. Credits → Licenses displays the original font notices and the engine license offline. |

## Verification record

| Check | Result |
|---|---|
| Godot 4.4.1 compile check | All project scripts and scenes loaded. |
| Systems and interface | 187 checks passed, including opening Licenses, scrolling the text and returning to Credits. |
| Gameplay | 265 checks passed, covering traversal, spell effects, combat and bosses. The same suite passed with Low selected. |
| End-to-end flows | 190 checks passed, including saves, region progression, the temple and quality switching. |
| Android game content | The Android Debug content export includes both original font notices. |
| Installable APK and device play | No hosted CI run or physical-phone result is recorded for Batch 9. APK size, installed storage, sustained FPS, heat, touch comfort and device stability remain open. |

Godot has reported resources still in use at process shutdown in desktop tests. The Batch 8 performance record in `docs/performance-batch8.md` gives the measurements and sampling method. Project and third-party credits are in `ASSET_LICENSES.md`.

## First phone playthrough

1. Record the GitHub run or commit, device model, Android version and APK size. Launch the game and confirm **Batch 9** in Credits. Open Licenses, scroll to the Godot notice and return twice to the main menu.
2. Start the Wilds. Hold movement while jumping, dashing and attacking. Cast Fire, then switch to Arcane in Pause → Spells. Confirm that Flare still lights a bridge.
3. Reach a lantern post. Save, close the game, reopen it and use Continue. Check the checkpoint and equipped spell. During play, switch away while holding movement, then return and release your thumb. Movement should wait for fresh input.
4. Try the same busy fight in High and Low. Record the session length, observed frame rate if available, temperature or thermal warning if available, and any interruption. For a failure, record the region, action and what appeared on screen.
