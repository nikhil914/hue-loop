# Hue Loop 1.2.0: 3D board and daily play

Plan and audit for the 1.2.0 pass. Style: **soft toy diorama** (chunky bevelled shapes, matte clay-like surfaces, one warm sun from the upper left, soft blob shadows, a clean coloured backdrop), shared with Tide Wars.

## Audit of 1.1.0

| Where | Today (1.1.0) | Change in 1.2.0 |
|---|---|---|
| Play board (`view/hue_board_view.gd`) | Flat 2D `_draw()`: rounded tiles, ring of tread ticks, rollers as flat capsules, dot particles, stamp text | Becomes `HueStage2D` behind `HueStage`; new `HueStage3D` painter's workbench: chunky tiles in a `MultiMesh`, rubber belt with scrolling tread and corner drums, 3D paint rollers with charge rings, stone pins with iron pins, blob shadows |
| Tray and lanes (`hue_roller_button.gd`, `hue_queue.gd`) | Flat panels with drawn rollers | Stay 2D buttons for touch, screen readers and keys; drawn as a wooden tray and wooden chutes with shaded rollers. Last free tray slot glows amber; no red flashing |
| Game feel | Wipe fade, dot burst, rising pentatonic tone, single-length vibration | Effects clock (hit stop, trauma shake), tile pop with quarter spin and paint splash, sleeve squash per wipe, roller bob, semitone chain per lap, named haptic patterns, Shake setting |
| Title (`kit/shell.gd`, `kit/loop_logo.gd`) | Logo loop, Play/Continue, Levels, Gallery, Settings | 3D hero (roller riding a loop), Continue, Today's picture with streak, today's goals, Looks and Stats |
| First run | Opens on the title | Opens straight into picture 1; daily, goals, looks and stats appear after the first win |
| Results sheet | Stars, peak line, Next/Retry/Levels, Copy result | Adds fewest rollers (personal best, "New best"), progress to the next look, goals and achievements done, streak line; Next, Replay, Levels |
| Gallery | Flat thumbnails of cleaned pictures | Framed chunky tiles |
| Settings | Sound, vibration, reduce motion, colour symbols, aim lines, fast belt, tips, reset | Adds Graphics (Auto/High/Balanced/Saver/Simple board), Shake (Off/Low/Full); debug builds get a perf overlay (tap the version 5 times) |
| Retention | Stars and gallery only | Daily picture (date seed, one scored try, 7-day practice archive, copy result), forgiving streak with freezes, three daily goals, 8 looks unlocked by play, 12 achievements, stats |
| Stuck players | 3 hints per try | After 3 losses on a picture, a kind "Want a hint?" pointing at the existing hint button |

Rules, level data, stars, hint counts and seeds stay as they are.

## Plan

1. Stage split: `view/hue_stage.gd` (interface), `view/hue_stage_2d.gd` (1.1.0 drawing, no visual change).
2. 3D: `view/mesh_kit.gd`, `view/hue_stage_3d.gd`, `rules/hue_looks.gd` (look data), Graphics setting.
3. Feel: `kit/effects_clock.gd`, haptic patterns in `kit/sfx.gd`, Shake setting.
4. Engagement: `rules/hue_daily.gd`, `rules/hue_streak.gd`, `rules/hue_goals.gd`, `rules/hue_achievements.gd`, `rules/hue_journal.gd` (records a finished game into the save and reports what changed).
5. Performance: `kit/quality_watch.gd`, quality levels, `tools/perf.gd`, debug overlay, 30 fps cap off the play screen.
6. Finish: accessibility pass, screenshots in `docs/screens/3d/`, release notes, handoff, version 1.2.0.

## Baseline (1.1.0, 2D)

`tools/perf.sh`, OpenGL 3 under xvfb. Counts include the whole screen (HUD, tray, lanes, buttons).

| State | Draw calls | Primitives |
|---|---|---|
| Small board (Heart, 8x7) | 165 | 11,357 |
| Biggest board (Flower, 12x12) | 321 | 20,811 |
| Busiest (4 rollers, 6 wipes, win burst) | 463 | 29,421 |

Tests: 43, all green. Screenshots: `docs/screens/3d/before/`.
