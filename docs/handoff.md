# Hue Loop: handoff

Everything needed to pick up Hue Loop as its own project, without reading the rest of the repository first.

## At a glance

| | |
|---|---|
| Game | Hue Loop |
| Type | Standalone Android app, portrait |
| Package | `com.redbrickdev.hueloop` |
| Version | 1.3.0 (version code 10300): 3D polish, tactile feedback and safe-area play screen |
| Engine | Godot 4.6.3 stable, GDScript, Compatibility renderer |
| Tests | GUT 9.6.1, kept in `addons/gut` |
| Code | [nikhil914/hue-loop](https://github.com/nikhil914/hue-loop), split out of [`apps/hue_loop/`](https://github.com/nikhil914/rolling-towers/tree/main/apps/hue_loop) in [nikhil914/rolling-towers](https://github.com/nikhil914/rolling-towers) with its history |
| Latest release | [apps-v1.0.0](https://github.com/nikhil914/rolling-towers/releases/tag/apps-v1.0.0), APK: [hue-loop-1.0.0.apk](https://github.com/nikhil914/rolling-towers/releases/download/apps-v1.0.0/hue-loop-1.0.0.apk) |
| All releases | New releases: https://github.com/nikhil914/hue-loop/releases. Version 1.0.0 stays on https://github.com/nikhil914/rolling-towers/releases |
| Status | Released 2026-12-12 as a signed sideload APK. Not on Play yet; the checklist and everything to upload is in [docs/store](store/README.md) |

## What the game is

Conveyor colour-sort puzzle. A picture of coloured tiles sits in the middle of the screen with a conveyor loop around it. Tap a paint roller from the lanes below: it rides the loop, looks straight across the board at each stop, and wipes the first tile in its line when the colours match. Clear the picture to win.

### Rules as built

- Board W x H of colour ids (`-1` empty). Levels are ASCII pictures, one letter per colour, `.` empty, `#` pinned.
- The loop has `2W + 2H` stops. Bottom side faces up, right faces left, top faces down, left faces right. A roller enters at stop 0 and moves one stop per tick.
- At each stop the roller scans inward to the first non-empty tile. A colour match with charge left clears it and spends one charge.
- After one full lap a roller with charge left goes to the holding tray; an empty roller is gone. Tray rollers can be tapped to relaunch.
- Rollers wait in 2 to 4 lanes; only the front of each lane is tappable. At most `belt_capacity` rollers ride at once.
- Lose when a roller must go to a full tray. Win when the board is empty.
- Rollers are cut from the picture by colour in `charge`-sized pieces and shuffled into lanes with the level seed.
- Stars: 3 if the tray never held more than one roller, 2 if it never filled, 1 for any win.
- Twist: pinned tiles (`#`, grey) block line of sight until every neighbour is cleared, then vanish.

### Content

48 original pictures in four packs of 12 by index. Saves store stars by index, so only ever append.

- 1 to 12: heart, leaf, fish, mushroom, rocket, cup, sun, house, cat face, boat, flower, key. Boards grow from 8x8 to 12x12, tray shrinks from 5 to 4, lanes grow from 2 to 4. Pinned tiles from level 5.
- 13 to 24: apple, pear, duck, tulip, umbrella, balloon, cherry, cactus, gift, whale, ice cream, butterfly. Tray of 5.
- 25 to 36: bee, crab, pineapple, fox, watermelon, car, teapot, snail, dinosaur, donut, penguin, owl. Tray of 4.
- 37 to 48: planet, peacock, clown, parrot, lighthouse, turtle, castle, robot, train, night sky, quilt, rainbow. Tray of 4, or 3 on castle, night sky and quilt.

Lanes, tray, charge and seed of 13 to 48 were picked by simulated play: a player who picks at random 35% of the time wins all or nearly all rounds on 13 to 41 and 75 to 87% on 42 to 48. Every one can be won by following the hints, and three stars are reachable on each. The daily picture deals its rollers again when the hint picker cannot win a shuffle.

Full design brief: [docs/new-games/build-prompt.md](https://github.com/nikhil914/rolling-towers/blob/main/docs/new-games/build-prompt.md) (section "Game 1"). Market reasoning: [docs/new-games/trend-research.md](https://github.com/nikhil914/rolling-towers/blob/main/docs/new-games/trend-research.md).

## Where everything is

All paths are relative to the repository root.

| Path | What |
|---|---|
| `project.godot` | Project settings: 1080x1920 portrait, `canvas_items` stretch, `expand` aspect, autoloads `Save` and `Sfx` |
| `export_presets.cfg` | Two presets: `Android` (APK, no Gradle build) and `Android Play` (Gradle, `.aab`, target SDK 36). Package `com.redbrickdev.hueloop`, arm64-v8a and armeabi-v7a, app data backup off. Exports exclude `tests/*`, `tools/*`, `addons/*` |
| `main.tscn`, `main.gd` | Entry scene. `main.gd` extends `Shell` (`kit/shell.gd`) and plugs in the title, levels and game view |
| `rules/` | Game rules, no Node dependencies: `hue_board.gd` (HueBoard), `hue_game.gd` (HueGame), `hue_level.gd` (HueLevel), `hue_level_set.gd` (HueLevelSet), `hue_coach.gd` (plain-language status for the HUD, toasts and screen readers), `hue_hint.gd` (hint picker). Play around the rules (1.2.0): `hue_daily.gd` (daily picture from the date seed), `hue_streak.gd` (forgiving streak), `hue_goals.gd` (three daily goals), `hue_looks.gd` (earned looks and their colours), `hue_achievements.gd`, `hue_journal.gd` (records days and finished games into the save) |
| `view/` | Thin views that draw rules state and forward input: `hue_view.gd` (game screen, owns the game and its clock), `hue_stage.gd` (board drawer interface), `hue_stage_3d.gd` (3D workbench in a SubViewport), `hue_stage_2d.gd` (flat board, the Simple board setting), `mesh_kit.gd` (meshes built in code), `hue_hero.gd` (3D title art), `hue_queue.gd`, `hue_roller_button.gd`, `hue_picture.gd`, `hue_art.gd`, `hue_help.gd`, `hue_help_diagram.gd` |
| `data/` | Balance: `levels.tres` (HueLevelSet, written by `tools/make_levels.gd`) |
| `tools/` | `make_levels.gd` regenerates the balance data. Run with `godot --headless --path . -s res://tools/make_levels.gd`. The tuning tables live at the top of that script. `test.sh`, `build_apk.sh` and `shot.sh` (+ `shot.gd`) run the tests, export the APK and take screenshots. `matrix.sh` saves the visual check set: looks, Graphics levels, symbols, wipe, tray, win and both phone shapes. `perf.sh` counts draw calls and primitives on each Graphics level |
| `tests/unit/` | GUT tests (116): `test_back_gate.gd` (5), `test_release_setup.gd` (4, version codes, permissions, privacy link, licences), `test_hue_board.gd` (9), `test_hue_game.gd` (14), `test_hue_coach.gd` (7), `test_hue_hint.gd` (5), `test_hue_view.gd` (8), `test_progress.gd` (6), `test_hue_stage.gd` (12), `test_safe_area.gd` (5), `test_result_sheet.gd` (1), `test_hue_looks.gd` (6), `test_effects_clock.gd` (3), `test_quality_watch.gd` (6), `test_hue_daily.gd` (6, includes 400 days of dailies won by the hint picker), `test_hue_streak.gd` (7), `test_hue_goals.gd` (4), `test_hue_journal.gd` (8, includes loading a 1.1.0 save) |
| `kit/` | Shell shared with the other small games, first copied from [`apps/_kit/`](https://github.com/nikhil914/rolling-towers/tree/main/apps/_kit) in rolling-towers and now kept here: `save.gd` (JSON save in `user://save.json`), `sfx.gd` (synthesised tones and haptics), `shell.gd` (title, level grid, settings, results, daily host, Android back), `back_gate.gd` (one step per Back press on Android), `effects_clock.gd` (hit stop and shake), `quality_watch.gd` (Auto graphics level), `ui.gd`, `star_row.gd`, `icon_button.gd`, `loop_logo.gd`, `progress.gd`, Fredoka font and its OFL licence |
| `icon/` | `icon_192.png`, adaptive `foreground.png` and `background.png` (432x432) |

Also in this repository:

| Path | What |
|---|---|
| `addons/gut/` | GUT 9.6.1 test framework (MIT, see `addons/gut/LICENSE.md`). Exports skip it |
| `.github/workflows/release.yml` | Builds, signs and publishes the APK and the Play bundle for a `v*` release tag |
| `docs/release-notes/` | Notes for each release tag, used as the release body |
| `docs/ui-redesign-prompt.md`, `docs/screenshots/` | The 1.1.0 UI redesign brief and before and after screenshots |
| `docs/3d-engagement.md`, `docs/screens/3d/` | The 1.2.0 3D and daily play pass: audit, plan, results, before and after screenshots |

## Build, test, release

From the repository root, with `godot` 4.6.3 on `PATH` (or `GODOT=/path/to/godot`):

```sh
tools/test.sh                # GUT suite + 600-frame headless boot, fails on any ERROR or WARNING
tools/build_apk.sh           # unsigned release APK at build/hue_loop-unsigned.apk
tools/build_apk.sh debug     # debug export (needs GODOT_ANDROID_KEYSTORE_DEBUG_* set)
tools/shot.sh out.png 1      # screenshot of level 1 under xvfb; taps are window coords (540x960)
```

`build_apk.sh` needs the Godot 4.6.3 Android export templates and `ANDROID_HOME` pointing at an SDK with build-tools (only `zipalign` and `apksigner` are used, for signing afterwards).

Release (signed APK on GitHub):

1. Bump `config/version` in `project.godot` and `version/code` in both presets of `export_presets.cfg` (1.2.0 is 10200).
2. Add notes at `docs/release-notes/vX.Y.Z.md`.
3. Publish a GitHub release with tag `vX.Y.Z`, or run the **Release** workflow by hand with that tag ([Actions](https://github.com/nikhil914/hue-loop/actions/workflows/release.yml)). `build: release` signs with the repository secrets `RELEASE_KEYSTORE_BASE64`, `RELEASE_KEYSTORE_PASSWORD`, `RELEASE_KEY_ALIAS`, `RELEASE_KEY_PASSWORD`; `build: debug` makes `com.redbrickdev.hueloop.debug` that installs next to the release app.
4. Without the four secrets in this repository, a `release` build falls back to a debug APK.

Keep the package name and the signing key. Android only installs an update over an app signed with the same key, and Play never allows a package name change.

## Project rules carried over

- Rules in `RefCounted` or `Resource` classes, no Nodes, testable headless. Views stay thin.
- All tuning numbers in `.tres`; regenerate with the `tools/` script rather than hand-editing.
- Seeded `RandomNumberGenerator` and fixed steps, so a level or run replays from its seed.
- Touch first: hit targets at least 48 dp (about 120 px at 1080 wide); mouse emulation on for desktop.
- All art made in code: `_draw()` shapes in 2D, meshes from `MeshKit` and materials in GDScript in 3D. No downloaded assets. UI from Containers.
- 3D is presentation only: the rules decide every wipe; the board animates towards it.
- Offline. No ads, analytics, network or plugins without asking the owner.
- Never use names, art, levels or audio of existing games.
- Git author `Nik <nikhilranjan914@gmail.com>`, Conventional Commit messages, no tool or assistant attribution anywhere.
- Never create, read or commit keystores or passwords.

## 1.2.0: 3D board and daily play

- Board: `HueView` builds `HueStage3D` unless Graphics is Simple board, then `HueStage2D` (the 1.1.0 drawing). Orthographic camera at 62 degrees, one sun, shadows on High only, blob shadows under rollers, MultiMesh for tiles, pins, marks and every effect pool.
- Graphics levels: High (shadows, MSAA 2x, full scale), Balanced (no sun shadows, 0.85 scale), Saver (no MSAA, 0.7 scale, no idle motion), Simple board. Auto starts on High and steps down when the 90th percentile frame time stays over 20 ms for 3 s; on Saver it offers the Simple board once.
- Feel: `EffectsClock` runs hit stop and trauma shake for the board only; the game step clock and `Engine.time_scale` are never touched. Haptics are named patterns in `kit/sfx.gd`, never over 30 ms a pulse.
- Debug builds: tap the version in Settings five times for an fps, draw call and primitive overlay.
- Menus run at 60 fps while touched and rest at 30, the play screen runs at 60.
- First launch opens straight into picture 1. Daily, goals, looks and stats appear after the first win.
- New settings keys: `graphics` (auto, high, balanced, saver, simple), `auto_level`, `simple_offered`, `shake` (full, low, off), `perf_overlay`.
- New save keys, all with defaults so 1.1 saves load unchanged: `daily_results` (by date, 60 days), `streak`, `goals`, `looks`, `stats`, `best_rollers`, `fails`, `hint_offered`, `last_open`.
- `tools/perf.sh` prints draw calls and primitives for three states; `tools/screens.sh` writes the screenshot set.

## Modern UI and runs

Research and the brief this follows: `docs/modern-ui-prompt.md`. Pictures: `docs/screens/modern/`.

- Look: tokens and widgets in `kit/ui.gd`, raised buttons in `kit/candy_box.gd`, page gradient in `kit/page_back.gd`. The equipped backdrop look tints the whole play page. The 3D board renders on a transparent viewport over it.
- Pages: `Shell._show_page` puts content in a `TouchScroll`, which lets a drag start on any button or card. Use it for every new page; a plain `ScrollContainer` goes dead under buttons. After adding rows to an open page, call `TouchScroll.pass_touches`.
- Tabs: `kit/nav_bar.gd` on home, levels, gallery, looks and awards, once the first star is earned. Settings opens from the gear on home.
- Level map: `kit/level_map.gd`. Packs of 12 by index and the Tricky and Hard tags come from `rules/hue_packs.gd`. Any level count works.
- Winning run: `rules/hue_run.gd`, save key `run` (`current`, `best`). Practice rounds do not count, restarts cost nothing, a loss steps back to the mark below. 3, 5 and 10 wins give extra hints; best run unlocks Ember and Sunset.
- Final rush: `HueHint.will_finish` runs the riding rollers ahead on a copy. If they clean the picture, the belt doubles its speed.
- Praise words at 4, 6, 8 and 10 tiles in one lap: `view/hue_praise.gd`.
- Tests: `test_touch_scroll.gd` (7), `test_hue_run.gd` (11).

## Open ideas

- More pictures after 48.
- A level editor that writes the ASCII picture format.
- Art pass for rollers and the belt (currently `_draw()` shapes).

## Starter brief for a new project

Paste this as the first message or the project instructions of a new project for this game:

> You are working on **Hue Loop**, a small offline Android game in Godot 4.6.3 (GDScript, static typing, Compatibility renderer, portrait 1080x1920), package `com.redbrickdev.hueloop`, current version 1.3.0. The code is at https://github.com/nikhil914/hue-loop. Read `docs/handoff.md` first. Rules live in `rules/` with no Node dependencies, views in `view/`, balance in `data/*.tres`, GUT tests in `tests/unit/`. Run `tools/test.sh` before every commit; it must pass with no errors or warnings. Follow the project rules in that file.
