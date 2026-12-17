# Hue Loop UI redesign: implementation prompt

Dense spec for the Hue Loop UI and UX pass. Adapted from the Last Footstep redesign prompt (same method: audit, pillars, design system, phased plan, feel, accessibility, screenshots, tests), translated to this app's stack.
Repo state at time of writing: `apps/hue_loop` 1.0.0 (version code 1), 12 pictures, 20 GUT tests.

## 0. Hard constraints

- Stack fixed: Godot 4.6.3, GDScript with static typing, Compatibility renderer, portrait 1080x1920, `canvas_items` stretch, `expand` aspect. Android only.
- Do not change game rules (`rules/hue_board.gd`, `rules/hue_game.gd`), level data (`data/levels.tres`, `tools/make_levels.gd`) or balance. `test_hue_board.gd` and `test_hue_game.gd` stay green unchanged. Add tests, never weaken them.
- New rules-side helpers (hints, progress, launch reasons) live in new `RefCounted` classes with no Node dependencies, tested headless.
- Work only inside `apps/hue_loop/`. Change the app's own `kit/` copy, never `apps/_kit/`, `apps/tools/`, `addons/` or the shared release workflow.
- UI from Containers. Custom `_draw()` only for the board, rollers, icons and small diagrams. Placeholder-art rule still holds: shapes drawn in code, no imported art.
- Offline. No ads, analytics, network or plugins. Only bundled font is Fredoka (OFL, already in `kit/`).
- No glyph-dependent icons: every icon (back, restart, hint, help, lock, star) is drawn in code, so no font needs symbol glyphs.
- `apps/tools/test.sh hue_loop` passes with no errors or warnings before each commit. Bump `config/version` and `version/code` in the PR.

## 1. Current state audit

Files: `kit/shell.gd` (title, level grid, settings, results overlay), `kit/ui.gd` (theme, widgets), `view/hue_view.gd` (one 191-line Control that draws board, belt, tray and lanes and hit-tests taps by pixel rects).

| # | Where | Problem | Fix |
|---|---|---|---|
| A1 | hue_view `_gui_input` | Lanes and tray are drawn shapes hit-tested by rect; no focus, no keyboard, invisible to screen readers | Real `Button` controls per lane front and tray slot (section 6, 13) |
| A2 | hue_view `_layout` | Pixel layout of tray and lanes under the board; ignores Containers rule | Game screen as a VBox: HUD, board, tray row, lanes row, action bar (section 7.1) |
| A3 | hue_view `_draw` | HUD is one muted line "32 tiles left Belt 1/5 Tray"; easy to miss | Progress bar with count, belt load as dots, tray label with free slots (7.1) |
| A4 | hue_view `_launched` | A blocked launch only plays a low tone; player is not told why | Shake the roller and show the reason: belt full or entrance busy (7.2) |
| A5 | rollers | Plain circles; colour is the only cue; red, brown and orange are close for colour-blind players | Roller art with a per-colour symbol; optional symbols on tiles (4.3, 13) |
| A6 | belt rollers | Empty rollers ride as a "0" disc | Empty rollers drawn hollow, no number |
| A7 | board | Hit pop is a grey disc bigger than the tile that hides neighbours | Colour splat particles and tile shrink (section 11) |
| A8 | aim line | Line drawn to the first visible tile whatever its colour, so it lies about what will be wiped | Aim line only when the next tile matches; setting to hide (4.3) |
| A9 | tray | No warning as it fills; loss arrives with no build-up | Slots turn amber with one slot left, red when full; label "1 slot left" (7.1) |
| A10 | results | Centered overlay, same look for win and loss; "Out of luck"; no reason or star rules | Bottom sheet; stars fill one by one; loss says which roller had no room (7.3, 7.4) |
| A11 | game screen | No restart, no help, no hint | Action bar: Restart, Hint (3 per attempt), Help (7.1, 9) |
| A12 | onboarding | Only "Tap a roller to send it round" printed every level | One-time coach tips on levels 1 and 5, help sheet with 3 illustrated cards (9) |
| A13 | level grid | Numbers only; locked shown as "-"; no picture, no current marker | Picture thumbnails (silhouette until cleared), lock icon, current ring (8) |
| A14 | progression | Strict chain: stuck on one picture blocks everything | Anti-stall window: up to 2 open uncleared pictures after level 1 (8) |
| A15 | settings | Sound and vibration only | Reduce motion, colour symbols, aim lines, belt speed, replay tips, reset progress, credits (12) |
| A16 | sound | Same "good" tone for every wipe | Wipe tone climbs a pentatonic scale within a lap (11) |
| A17 | text buttons | "Back" text button 220 px wide eats the title bar | Drawn icon buttons, 132 px (about 50 dp) (4.1) |

## 2. Design pillars

1. Theme maps to rule: a paint studio. Rollers soak up the colour they match; the belt is a loop round the canvas; leftover paint dries on the rack (tray). Clearing the canvas is "clean canvas".
2. Every input answers within a frame (visual) and with sound or haptics; a refused input always says why.
3. Calm board: motion only where something happens (belt treads, wipes, win). No flashing, no screen shake.
4. Teach by doing: one short tip at the moment it matters, never a text wall.
5. Progress always visible and always saved.

## 3. Rollers (the "character" of this game)

- Roller = paint roller sleeve seen from above: rounded capsule in its colour, darker end caps, light highlight stripe, small symbol glyph for its colour, charge number in a pale badge.
- Empty roller (charge 0) is hollow (outline only) and fades as it finishes its lap.
- Lane fronts are large (170 px buttons); the next three rollers in a lane show as small chips under the front; "+N" for more.
- States: idle (front roller breathes 2 percent scale, off in reduce motion), launch (squash 0.85 then spring), refused (shake x 3, 180 ms, reason toast), riding (slides stop to stop, faces along the belt), wiping (aim line flashes, splat), to tray (slides into slot), overflow (the roller that had no room flashes red).

## 4. Visual design system

### 4.1 Tokens (`kit/ui.gd`)
- Spacing 8, 16, 24, 40. Radii 16 chip, 28 card, 40 sheet. Button height 132 px (about 50 dp at 1080 wide). Icon button 132 x 132.
- Type (Fredoka): huge 110, big 72, title 56, body 44, small 36, tiny 30 (never smaller).
- Motion: fast 0.12 s, base 0.22 s, slow 0.4 s. Spring-like `TRANS_BACK` for pops, `TRANS_CUBIC` ease-out for enter.
- Base colours: ink background #171a24, panel #262b3a, raised #343b50, text #f2f2f7, muted #a6adc2, accent #4f8ff0 (app colour), good #66d982, warn #ffb020, bad #f26666, gold #ffcc4d. Text contrast at least 4.5:1 on its background.

### 4.2 Colour symbols
Each paint colour has a fixed shape: red circle, orange triangle, yellow star, green diamond, blue square, purple cross, white ring, brown bar. Always on rollers; on tiles when the "Colour symbols" setting is on. Symbols differ by shape, so colour is never the only cue.

### 4.3 Board rendering
- Canvas: rounded panel slightly lighter than background, faint dots on empty cells so the picture area reads.
- Tiles: rounded squares, 6 percent gutter, lighter top edge. Pins: grey with a rivet; they pop when they melt.
- Belt: rounded track round the canvas, tread dashes moving clockwise with the rollers (static in reduce motion), entry arrow at stop 0.
- Aim line: from a riding roller to the tile it will wipe next, only when the colours match. Setting "Aim lines".

## 5. Content

Pictures, colours, charges, lanes and seeds are untouched. The level grid and gallery draw each picture from its `rows` as a thumbnail.

## 6. Input

- Tap a lane front or a tray slot (Buttons, emulate-mouse-from-touch on). Hit targets at least 150 px.
- Keyboard and controller: focus moves between buttons; Enter launches; keys 1-4 launch lanes; Q W E R T launch tray slots; H hint; Shift+R restart; Esc back.
- Logic stays instant in `HueGame`; the view animates from state diffs and never blocks input.

## 7. Feedback states and flows

### 7.1 Game screen (portrait, top to bottom)
1. Top bar: back icon, "3 · Fish" title, help icon.
2. HUD: progress bar "24 tiles left", belt load as 5 dots.
3. Board (fills remaining height).
4. Tray label ("Tray · 2 slots free", amber at 1, red at 0) and slot buttons.
5. Lanes: front roller buttons with queue chips.
6. Action bar: Restart, Hint (badge with hints left), Speed toggle.

### 7.2 Refused launch
Roller shakes, low tone, short vibration, toast above lanes: "Belt full: wait for a roller to finish" or "Wait for the last roller to move off the start".

### 7.3 Win flow (about 1.5 s, tap to skip)
Last wipe, splat burst in every colour of the picture, "Clean canvas!" stamp, then bottom sheet: title, stars fill one by one with rising tones, stats ("Tray peaked at 1 of 5"), star rules line, buttons Next (primary), Retry, Levels, Copy result.

### 7.4 Fail flow
The roller that had no room flashes red; sheet: "Tray overflowed", "A red roller with 3 paint had no free slot.", one tip, Retry (primary), Levels.

### 7.5 Stars (rules unchanged, now shown)
3 stars: tray never held more than one roller. 2 stars: tray never filled. 1 star: any clear. Shown on the win sheet and in help.

## 8. Level map

- Grid of picture cards (3 columns): thumbnail of the picture (silhouette until cleared, full colour after), number and name, stars. Locked cards show a drawn lock.
- Current card (first open uncleared) has an accent ring.
- Unlock: level 1 first; after that a level opens when the one before is cleared, or while fewer than 2 open pictures are uncleared (anti-stall window).
- Title: Continue (goes straight to the current picture; first launch goes into level 1), Levels, Gallery, Settings, total stars.

## 9. Onboarding, help, hints

- Level 1 first visit: pulsing ring on the lane fronts and tip "Tap a roller to send it round the canvas". After first wipe: "It wipes the first tile it sees, if the colour matches". First time a roller reaches the tray: "Leftover paint waits on the rack. Fill it and the picture is lost".
- Level 5 first visit (first pins): "Grey pins block the view. They melt when the tiles round them are gone".
- Tips are stored in the save, shown once, and "Replay tips" in settings resets them.
- Help sheet: 3 drawn cards (roller looks across the canvas, the tray, pins) plus star rules and controls.
- Hint: 3 per attempt. Highlights the lane or tray roller that wipes the most this lap without overflowing the tray (`HueHint`, simulated on a copy). Hints do not change stars (star rules are game rules).

## 10. Persistence

`kit/save.gd` JSON save (unchanged format, version 1, merged keys): existing `stars`, `sound`, `haptics`, plus `tips` (array), `reduce_motion`, `symbols`, `aim`, `fast`, `plays` (attempts per level), `clears` (clears per level). Unknown keys from older saves are kept.

## 11. Sound and haptics

- Synthesised tones only. Wipe tone pitch climbs a major pentatonic scale per wipe in the same lap (wraps after two octaves), so a good lap plays a run. Launch tap, refused low tone, tray warn chime, win chord, star ticks rising.
- Haptics: launch 15 ms, refused 40 ms, overflow 80 ms, win 60 ms, each star 20 ms. All behind the Vibration setting.

## 12. Settings

Sound, Vibration, Reduce motion, Colour symbols on tiles, Aim lines, Fast belt, Replay tips, Reset progress (two-step confirm), Credits (Fredoka OFL), version.

## 13. Accessibility

- Touch targets at least 48 dp (126 px); rollers 150 to 170 px.
- Colour never the only cue (symbols, labels, slot states use text too).
- Reduce motion: no treads, no particles, no breathing, no shake (toast only), star fill without scale pops.
- Screen readers (Godot AccessKit): lane and tray buttons have names ("Lane 2: red roller, 8 paint"); board has a summary name; a polite live label announces wipes and warnings ("Wiped 3 red, 29 left", "Tray: 1 slot left"). Verify with TalkBack on a phone.
- No timers; restart always available; hints never cost progress.

## 14. Engagement (no dark patterns)

- Gallery: every cleared picture framed with its name and best stars; uncleared ones as silhouettes.
- Copy result: "Hue Loop 3 · Fish ★★☆ · tray peak 2/5" to the clipboard.
- Deferred: daily picture (needs a solvability check so a seeded shuffle never deals an unwinnable picture), cosmetics.
- Never: energy, timers, ads, nags.

## 15. Copy

Short and warm. Status: "{n} tiles left". Win: "Clean canvas!". Loss: "Tray overflowed". Refused: "Belt full", "Start is busy".

## 16. File plan

```
apps/hue_loop/
  rules/   hue_hint.gd (best next launch), hue_coach.gd (launch reasons, tray pressure, summary text)
  kit/     ui.gd (tokens), icon_button.gd, shell.gd (title, map, gallery, help, settings, sheets), progress.gd (unlock window), save.gd, sfx.gd (pitch)
  view/    hue_view.gd (screen layout), hue_board_view.gd (canvas, belt, effects), hue_roller_button.gd, hue_art.gd (roller, symbols), hue_picture.gd (thumbnails), hue_help.gd (help cards)
  tests/unit/  test_hue_hint.gd, test_hue_coach.gd, test_progress.gd, test_hue_view.gd (smoke: buttons, names)
  docs/    ui-redesign-prompt.md (this file)
```

## 17. Phases

| Phase | Scope | Acceptance |
|---|---|---|
| P1 Foundation | tokens, icon buttons, level map with thumbnails and unlock window, Continue, settings, save keys | progress survives restart; locked cards not enterable; tests for unlock window |
| P2 Board | container game screen, roller art, symbols, belt treads, aim lines, tray states | screenshots of levels 1, 6, 9 read clearly at phone size |
| P3 Input | lane and tray buttons, refused reasons, keyboard keys | every launch possible by keyboard only; refusal always explained |
| P4 Feel | splats, pentatonic wipes, haptics map, win and fail sheets, star fill | reduce-motion path verified in screenshots |
| P5 Onboarding and a11y | coach tips, help sheet, hints, names and live label | tips show once; hint never picks an overflowing move when another exists (test) |
| P6 Retention | gallery, copy result | gallery reflects clears |

All six ship in one PR here (version 1.1.0, code 2), as the other games in this repository were redesigned the same way. Screenshots under xvfb (`apps/tools/shot.sh`) linked in the PR.

## 18. Open research

1. Check TalkBack with Godot 4.6 AccessKit on Android: names on custom-drawn buttons, live announcements, focus order.
2. Daily picture: a solver for the tray-overflow risk so a seeded shuffle is always winnable.
3. Belt speed: playtest whether "Fast belt" should be the default after level 3.
4. Colour-blind simulation pass on all 12 pictures with symbols off and on.
5. Haptic strength on low-end phones (Input.vibrate_handheld amplitude is device-dependent).
