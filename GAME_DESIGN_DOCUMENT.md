# Lanternfall: Echoes of the Sunken Crown. Game Design Document

Batch 9 source. The Android debug preset identifies the app as 0.2.0. See the [release handoff](RELEASE_HANDOFF.md) for test results.

## 1. Concept and pillars

You are the Wickbearer, carrier of a lantern-blade, walking through a land where the guardian lights have gone out.
Light is both weapon and key.

1. **Light is the verb.** Your lantern lights the world. Flare fights and opens routes. Hidden stones are solid only while lit.
2. **Fair fights.** Every dangerous move is telegraphed (a warning zone or a visible wind-up) and followed by a punish window.
3. **Thumb-first.** Short stretches between lantern posts, big touch buttons, a contextual USE button.
4. **Build your own hero.** Weapons change how you fight, armor changes how long you survive, charms bend the rules.
5. **Original identity.** See `STEAL_LIKE_AN_ARTIST.md`.

## 2. Story

Four guardian lanterns once held the dark back. The Sunken Crown fell, the Hollowing began and the lights went out.
The Wickbearer wakes in the old forest holding a blade whose pommel still burns. Four Sun Sigils, each held by a
guardian twisted by the dark, must be won back to relight the Crown.

| Region | Look | Guardian | Story beat |
|---|---|---|---|
| Emerald Wilds | moonlit forest, fireflies, green moss | The Rootmother | Orla gives you the lantern's purpose |
| Glimmerdeep Caverns | blue crystal, glass bats, motes | The Crystal Warden | Miner Tam's lost lamps |
| Ashen Keep | red brick, torches, embers | The Ash Regent | Smith Dorrin reopens his forge |
| Frostbound Mountains | snow, cloth trail markers and a frozen belfry | The Rime Matriarch | Kael tracks wolves along the Bell Pass |
| The Sunken Crown | violet marble, braziers, stars | The Hollow King | Sage Veyra points the way up |

Clearing the Crown opens the optional Ancient Sky Temple. Its three Flare lenses restore a wind shortcut and award the Dayglass Lens.

## 3. Core loop

Explore, fight or avoid, collect shards, light posts to save, use Flare to open routes and secrets, open chests,
talk to people for quests and shops, spend shards on gear, beat the guardian, clear the region, unlock the next.

## 4. Player

| Item | Value |
|---|---|
| Health / light | 100 (more with armor and charms) / 100 |
| Run, jump | 270 px/s, rise 98px, coyote time 0.10s, jump buffer 0.12s |
| Dash | 0.18s, 640 px/s, 0.30s invulnerable, 0.65s cooldown |
| Combo | 3 hits within 0.4s; the third does x1.5 damage and knockback |
| Flare | 25 light, 20 damage, reveals hidden stones for 8s |
| Hurt | 1.1s invulnerability, 0.25s stun; armor reduces damage by a percentage, never below 1 |

The spellbook holds four elements. Fire bursts around a target, Ice freezes ordinary enemies, Lightning chains between foes, and Arcane wards against one hit. Rank II costs 24 shards per spell and rank III costs 48. Flare has its own control throughout the campaign.

## 5. Gear (all in `item_db.gd`)

| Weapon | Damage | Swing | Reach | Notes |
|---|---|---|---|---|
| Wickblade | 12 | 0.30s | 50 | balanced starter |
| Dusk Daggers | 7 | 0.20s | 40 | very fast, refills light |
| Sunlance | 15 | 0.40s | 96 | long thrust |
| Cinder Maul | 28 | 0.62s | 72 | breaks guard shields, big knockback |
| Hollowbane | 22 | 0.44s | 78 | wide arcs |

Armor: Traveler's Cloak (0%), Leather Vest (10%, +15 health), Ironbark Mail (20%, +30), Cinder Plate (30%, +45), Sunforged (40%, +60).
Charms: Lantern (light regen +60%), Ember (Flare +50%), Vital (+30 health), Fortune (+50% shard drops), Dayglass Lens (extends light bridges from 8s to 14s).
Weapons upgrade three times at the smith: +20% damage each, 100/200/300 shards for cheap weapons, more for rare ones.

## 6. Enemies

| Enemy | Where | Behavior and tell |
|---|---|---|
| Gloomback Crawler | Wilds, Caverns | patrols, chases, shudders 0.55s, lunges, then is harmless while recovering |
| Cinder Wisp | Wilds, Keep, Sanctum | floats, keeps its distance, glows brighter before each fireball |
| Glimmer Bat | Caverns, Sanctum | hangs, shivers 0.45s, dives where you stood, flies back |
| Crystal Spitter | Caverns, Sanctum | rooted; charges its core, then fires a fan of three shards |
| Ashplate Guard | Keep, Sanctum | shield blocks sword hits from the front; Flare, back hits, or heavy weapons beat it; slam shows a red zone |
| Frostfang | Frostbound Mountains | howls before charging along the ground |
| Hollow Husk | Sanctum | two-swing combo, each swing shows a red zone first |

## 7. Bosses

| Boss | HP | Attacks | Phase 2 |
|---|---|---|---|
| The Rootmother | 300 | erupting roots under you, lobbed seeds, wide arm sweep | below 50%: more roots, more seeds, summons two crawlers |
| The Crystal Warden | 380 | shard fans, crystal rain, a full-arena dash | below 50%: bigger fans, more crystals |
| The Ash Regent | 460 | ground waves to jump, leaping slam, fireball volleys, sword combo | below 50%: double waves, fire pillars |
| The Rime Matriarch | 540 | icicles, frost wave, dash | below half health she gains ice wings and an avalanche attack |
| The Hollow King | 620 | teleport slam, columns of void, shard rings | below 66%: two husks; below 33%: wisps, denser attacks |

Fights start when you cross the arena trigger: the gate closes, the camera locks, the boss speaks, the music changes.
Dying resets the fight. Beating the boss opens the gate, unlocks the exit portal and showers shards.

## 8. Quests

Story: A Spark in the Hollow, Heart of the Hollow, Under Glass Hills, Ashes of the Keep, The Silent Bell, The Sunken Crown.
Side: Gloom Cleanup, Lost Lamps, Bat Hunt, Ember Cores, Shield Breaker, Tracks in the Snow, Treasure Hunter.
Quests catch up on goals you already reached, so skipping an NPC never blocks the story.

## 9. Economy

Shards pay for gear, smithing and spell upgrades. Advancing all four spells from rank I to III costs 288 shards. Optional rewards include 60 shards in Tam’s Cache and 120 for Kael’s wolf hunt.

## 10. Technical

Godot 4.4, GDScript, Compatibility renderer. Autoloads: `GameState` (state, gear, quests, saves, input), `SaveSystem`, `Sfx`.
Everything is data-driven: items, quests, story, biomes and regions are plain data. `LevelBuilder` turns a region's segment
list into geometry and validates it (gap at most 150px, step at most 80px, objects on ground), and the tests prove the limits
with real physics. Saves are JSON (version 2, old version 1 still loads).

## 11. Roadmap

| Step | Scope |
|---|---|
| Next | Play it on the phone; tune touch layout, boss damage and the shard economy from real play |
| Then | Review traversal and art priorities after device playtesting |
| Later | Store listing, icon, trailer, trademark check on the name |

Risks: balance has not been playtested by a person; real-device performance is unmeasured; scope grows faster than polish.
