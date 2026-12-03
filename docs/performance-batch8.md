# Lanternfall Batch 8 performance record

## Renderer measurements

Godot 4.4.1 rendered the game at 1280 × 720 on Intel desktop graphics with the Compatibility renderer and touch controls visible. Each run visited all six entrances, all five boss arenas, and the temple lens. Each scene was sampled in both graphics modes. The probe paused simulation, let the camera settle, and recorded the median of 12 rendered frames per view.

| Mode | Median draw calls per view, Batch 7 → 8 | Highest sampled texture memory, Batch 7 → 8 |
|---|---:|---:|
| High | 183.5 → 180.5 | 15.66 → 15.66 MiB |
| Low | 130.5 → 127 | 15.77 → 13.13 MiB |

Memory is the renderer’s texture counter. Scene construction on the desktop varied between runs, so these measurements do not establish a loading-time improvement. The fixed-step snapshots measure rendering work. Sustained frame rate, input latency and device temperature require a phone run.

| Location | High draw calls, Batch 7 → 8 | Low draw calls, Batch 7 → 8 |
|---|---:|---:|
| Emerald Wilds, entry | 211 → 207 | 145 → 141 |
| Emerald Wilds, boss | 185 → 183 | 132 → 129 |
| Glimmerdeep Caverns, entry | 210 → 205 | 143 → 139 |
| Glimmerdeep Caverns, boss | 169 → 167 | 121 → 118 |
| Ashen Keep, entry | 198 → 193 | 138 → 134 |
| Ashen Keep, boss | 178 → 176 | 127 → 125 |
| Frostbound Mountains, entry | 186 → 181 | 129 → 125 |
| Frostbound Mountains, boss | 134 → 132 | 103 → 100 |
| Sunken Crown, entry | 191 → 186 | 134 → 130 |
| Sunken Crown, boss | 162 → 160 | 118 → 115 |
| Ancient Sky Temple, entry | 182 → 180 | 137 → 135 |
| Ancient Sky Temple, lens | 121 → 117 | 97 → 92 |

## Memory, feedback and controls

- Low graphics loads a half-width, half-height painting in each region. At the mountain entrance the backdrop goes from 1280 × 720 to 640 × 360. The High screenshot captured there was pixel-identical to Batch 7.
- After touring all regions, the maximum observed count of resident music tracks fell from 7 to 1. The audio player retains the current track and releases the previous recording after the mixer finishes with it.
- Low weather uses 12 particles. Large burst effects use at most six. Spell impact rings remain visible. The graphics setting updates the active region, and six continuous seconds below 38 FPS activate Low.
- The touch tests cover movement and casting, pause-menu input, focus loss, backgrounding, stale drags, and the first fresh touch after returning.

## Build and device coverage

The Godot project passed the compile check and 636 automated checks. All 265 gameplay checks also passed in Low mode. The Android Debug content export grew from 5,849,855 to 5,968,313 bytes with six compact backdrop assets. The source includes the Android build workflow and both ARM export targets.

The local installation lacks Android build tools, and no phone was connected. APK size, installed storage, handset compatibility, sustained 30 FPS, thermals and crash-free device play are unverified. Godot printed its existing resource-in-use warning at process shutdown in both desktop profiling runs.

To repeat the region measurements, use a display. The probe gives its checkpoint saves a temporary path and removes that file when it exits.

```sh
godot --path . --rendering-method gl_compatibility --resolution 1280x720 --fixed-fps 60 res://tests/perf_probe.tscn -- --regions
```
