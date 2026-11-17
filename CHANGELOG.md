# Changelog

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
