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

## Result (1.2.0)

### Performance

`tools/perf.sh`, OpenGL 3 under xvfb, Graphics High. "Board" is the 3D SubViewport alone, shadow pass included; "screen" adds the 2D HUD, tray, lanes and buttons. Frame times under a software renderer mean nothing, so they are not listed.

| State | Screen draw calls | Screen primitives | Board draw calls | Board primitives | Budget |
|---|---|---|---|---|---|
| Small board (Heart, 8x7) | 84 | 18,454 | 11 | 9,150 | 90 calls, 60k primitives |
| Biggest board (Flower, 12x12) | 100 | 39,640 | 14 | 28,470 | 90 calls, 60k primitives |
| Busiest (4 rollers, 6 wipes, win burst) | 100 | 38,536 | 22 | 28,612 | 90 calls, 60k primitives |

Primitives are within budget. The 3D board takes 11 to 22 draw calls; the whole screen is 84 to 100 against a budget of 90, down from 165 to 463 in 1.1.0. Almost all of it is the 2D controls below the board.

Other budget items: 1 directional light, shadows on High only, shadow map 2048. At most 64 live particles. Effect pools are fixed and packed, and empty pools are hidden. With colour symbols on, the biggest board builds 26 mesh nodes (budget 60) and 8 materials (budget 8), both checked by `test_hue_stage.gd`.

### Ethical checks

| Never | In 1.2.0 |
|---|---|
| Guilt or loss copy | Streak lines are neutral; a missed day reads "Your streak was kept with a freeze" |
| Streak reset that erases history | Two freezes; best streak and days played always shown |
| Fake scarcity, countdowns, limited-time looks | The last 7 dailies stay playable as practice; every look stays earnable |
| Endless auto-advance | Results sheet with Next, Replay and Levels; nothing advances on its own |
| Rewards for logging in or time spent | Goals and achievements count play only |
| Random drops, mystery boxes | Every look shows its exact condition and progress |
| Rigged near-misses or adaptive odds | The daily seed comes from the date only; rules unchanged |
| New currencies, energy, timers | None |
| Notifications | None |

### Not done, and why

- The tray and lanes stay 2D buttons (now drawn as wood) so touch targets, keyboard keys and screen reader names stay exactly as in 1.1.0. The 3D board takes no input.
- No music exists, so there is nothing to duck.
- 1.1.0 has one theme and no text size setting, so screenshots are dark only.
- Real phone frame rate is untested; see the phone check in the pull request.
