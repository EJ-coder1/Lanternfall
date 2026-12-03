# Changelog

## Unreleased · Batch 9

- Credits identifies the build and opens an offline, scrollable Licenses screen. Both original font notices travel with the Android game content.
- The release handoff records all eight milestones, the source and phone build paths, desktop verification, and open device checks. The design notes now cover the mountain, temple, fifth boss and spell upgrades.

## Unreleased · Batch 8

- Low graphics loads compact versions of all six regional paintings. Weather density updates when the graphics setting changes. Large impact bursts use fewer particles and spell rings stay visible.
- Platform edges share a single mesh per solid. Glows share an additive material. Music loops across the entire imported recording and previous tracks can leave memory.
- A return to a healthy frame rate clears the automatic Low countdown. Continuous slow frames still save the Low setting.
- The touch controls clear held fingers on focus loss and backgrounding. A drag left over from the previous session cannot restart movement. Touch visibility settings apply in the active region.
- See [the desktop and Android content measurements](docs/performance-batch8.md).

## Unreleased · Batch 7

- Fire bursts around the first foe, Ice freezes lesser enemies, Lightning chains across visible targets, and Arcane wards against one hit. Solid walls block targeting, and bosses resist freezing.
- Open Spells from Pause or Gear. All four elements are available immediately. Each can gain two ranks using shards. Existing saves keep their progress and start with rank-one spells.
- Cast with F, the left bumper, or the named touch button. Each spell has its own cooldown and uses the lantern’s light. Flare stays on its existing control for bridges and lenses.

## Unreleased · Batch 6

- The Ancient Sky Temple is a sixth, optional region above the clouds. Clearing the Sunken Crown opens it on the world map. Older saves with the Crown cleared gain access on load.
- Cast Flare through Dawn, Zenith, then Dusk. Zenith opens a two-way wind shortcut between the summit court and the Dusk balcony. Lit lenses and the shortcut persist across visits.
- Completing the observatory awards the Dayglass Lens and opens the summit exit. Equip the charm to extend light bridges from eight seconds to fourteen.
- The six-card map includes the temple landscape, its unlock condition, and current lens count.

## Unreleased · Batch 5

- Frostbound Mountains opens after Ashen Keep. Follow Kael’s snow markers over the Bell Pass, light three checkpoints, and use Flare to reach a hidden reward.
- Frostfangs howl before charging. Hunter Kael pays 120 shards for four wolves, including wolves defeated before speaking to him.
- The Rime Matriarch guards the road to the Crown with icicles, a low frost wave, and a blizzard dash. Ice wings and an avalanche attack appear at half health.
- All five map cards now show their regional landscape. Tapping a locked road shows which region opens it.
- A save that already has the Crown unlocked also gains the pass. Its existing King quest and ending progress carry forward.

## Unreleased · Batch 4

- Tam’s Cache is an optional detour at the first gap in Glimmerdeep Caverns. Follow the three shards down to a 60-shard chest, then jump up the timber shelves on the far wall. A running jump still clears the gap.
- The cache has its own save IDs. Existing Caverns rewards and checkpoints keep their positions and IDs.

## Unreleased · Batch 3

- A sword hit that drops an ordinary enemy to one-third health opens a 1.15-second stagger. A gold diamond and shrinking bar mark the opening. Land another Slash to finish one marked enemy. Bosses keep their own phase rules.
- Weapon trails follow the blade during active swings on High. Confirmed impacts briefly hold the weapon pose while movement and input continue. Blocked and invulnerable hits no longer award light or play the successful-hit effects.
- Low mode omits the trail and uses fewer impact particles. Screen shake still follows its existing setting.

## Unreleased · Batch 2

- The six standard enemies have revised attack poses. The guard raises the hammer and lowers its shield during recovery. The husk cuts in opposite directions on consecutive swings.
- All four bosses have illustrated masks, casting poses and fading phase reveals. Projectile-only opening volleys telegraph for 0.28 seconds before release, with the same time removed from recovery.
- Each region has a distinct illustrated skyline behind its existing moving silhouettes. The source includes fresh in-engine screenshots.

## Unreleased · Batch 1

- The Wickbearer now uses articulated hips, knees, shoulders, neck and two cape panels for locomotion, recoil, collapse and recovery.
- Three-hit combos follow each weapon’s existing damage window. The spear thrusts forward and the dagger uses a compact wind-up. Changing equipment preserves the current pose.
- The hood and torso have new illustrated parts in five armor palettes with a vector fallback. See [player animation notes](docs/player-animation.md) for assets, checks and phone testing.

## 0.2.0

- Four regions with their own biome, lighting, parallax, music and boss. World map to choose a region.
- Four bosses with phases and telegraphed attacks. Six enemy types, including a front-shielded guard.
- Gear: 5 weapons (different swing speed, reach, damage and look), 5 armors, 4 charms, upgrades, shops, gear screen.
- Quests (5 story, 6 side), quest log, HUD tracker, dialogue, NPCs, chests, secrets, story intro and ending.
- Combat: 3-hit combo, dash with invulnerability, contextual USE button, damage numbers, hit sparks, screen shake.
- Premium visuals: lighting, textured ground, outlined and shaded characters, ornate UI frames, Cinzel and Nunito fonts, 25 generated icons.
- Performance: backgrounds baked into single meshes (867 to 262 draw calls), Low graphics mode, automatic fallback, 60 fps cap.
- Phone: camera-cutout safe area, 4-button touch layout with multi-touch.
- Saves: version 2 with gear, quests and progress. Version 1 saves still load.
- Tests: 316 automated checks, including a bot that plays through every region.
- Fixes found by the tests: physics objects added during physics callbacks, quests ignoring goals reached early, boss re-trigger after a respawn, light-bridge stones too narrow for a full jump.

## 0.1.0 (vertical slice)

One region, one enemy, one spell. Placeholder shapes. Verified on a phone through GitHub Actions.
