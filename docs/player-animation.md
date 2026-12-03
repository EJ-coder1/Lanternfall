# Wickbearer · Batch 1

The player’s hood and torso use an original illustrated atlas. Weapons, limbs, armor accessories, lantern and cape are drawn in code. The front shoulder, neck and rear shoulder move with the upper body. The knees move relative to the hips. The lower cape follows the upper cape with a delay. Equipment swaps replace artwork on these joints and preserve their pose.

## Pose and asset conventions

- The player origin is the center of the collision capsule, +X faces the target, and +Y points down. The rig mirrors at the root for left-facing actions. Shoulder and knee positions are in local game pixels. A facing change takes effect on the same tick as input.
- The rig creates the cape and hem first, then the legs, upper body, rear arm, chest, hood, and weapon arm with its grip. The existing hitboxes stay on the player. Low quality retains all core animation, with the existing light, glow and outline switches.
- Idle breath, distance-driven run, rising jump, falling jump, landing compression, dash, recoil, three combo strikes, collapse and respawn use the physics clock. Dash and hurt interrupt a swing. The weapon arm advances at up to 24 radians per second. Locomotion joints blend toward targets with exponential smoothing and the same upper limit.
- Each weapon supplies its duration and the opening and closing times of its damage window. The animation compresses its wind-up to approach a forward contact pose as the window opens. Sword cuts alternate down/up, the third reaches farther in its follow-through, and a spear extends from the shoulder. Gameplay tests sample the weapon’s direction on the tick a real enemy first loses HP.
- The atlas is 640 × 256 pixels, with five 128-pixel columns for cloak, leather, ironbark, cinder and sunforged. The top row is the hood and the bottom row is the torso. Cells include transparent gutters. Lossless color import, mipmaps and linear filtering support scaling. One uncompressed RGBA8 copy with mipmaps uses about 0.84 MiB. Runtime device memory usage is unmeasured.
- To replace the art, illustrate a right-facing hood in three-quarter profile with warm skin and an amber eye. Draw a separate sleeveless torso with a brass belt, readable shoulder and waist. Keep the lantern, arms, headgear, cape and weapon independent. Size each part to fit a 120 × 120 area inside its cell. Verify silhouette, equipment colors and neck and shoulder alignment in the actual level.
- The rig checks for the atlas at runtime. When unavailable it draws the hood, face, tunic and belt with polygons. The default Android package and save schema are inherited from the supplied project.

## Verification on this batch

Godot 4.4.1 stable, headless import and compile check. The final suite reports 122 systems, 188 gameplay and 89 scene-flow assertions. The 43 additional gameplay checks cover all five weapons and all three combo hits, bounded local-joint changes, movement, interrupts, equipment, fallback and death/respawn. The existing runner still reports resource and object cleanup messages at process exit. The corrupt-save check intentionally logs a warning.

From the extracted project root, with GODOT pointing at the Godot 4.4.1 executable:

```sh
"$GODOT" --headless --import
"$GODOT" --headless --fixed-fps 60 res://tests/test_gameplay.tscn
GODOT="$GODOT" sh tests/run_tests.sh
```

The comparison video captures scripted inputs on the original and updated player scenes in a desktop Godot renderer. It uses a zoomed camera and a staged Wilds floor so the character can be read clearly. The final combo is replayed at half speed.

## Redmi 9 test

1. Install the separate **Lanternfall B1 Test** APK and choose New Game. The test app uses its own package and save. Your main Lanternfall app can stay installed.
2. In Emerald Wilds, run both ways, jump, land and dash. Watch the feet, the shoulder and how the cape settles.
3. Tap Slash three times, timing the next tap after each swing finishes. Try dashing during a swing, then attack again. Take a hit and watch the recoil and respawn when health runs out.
4. If another weapon is available in this test save, compare its timing with the Wickblade. Switch to Low quality and repeat a short run.

The supplied source ZIP retains the original Android package and workflow. GitHub’s existing debug workflow uses a new signing key on each run. The separately labeled APK is a testing convenience and starts with a fresh save. Device installation, touch comfort, phone FPS, thermals and GitHub Actions remain open for phone or CI verification.
