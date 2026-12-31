# Hue Loop modern UI and engagement: research and build prompt

Written 2026-12-31 against main at 1.3.0. Part 1 is what the research found. Part 2 is the prompt that this change carries out.

## Part 1. Research

Method: articles, teardowns, market reports and review summaries on current puzzle games. The nearest game to Hue Loop is Pixel Flow!, a colour-matching conveyor puzzle, so it carries the most weight. Store screenshots could not be opened from the build machine, so visual points come from written teardowns and general knowledge of the genre, not from measuring screenshots.

| Finding | Source | What it means here |
|---|---|---|
| Sort puzzles are the fastest growing casual group (IAP revenue up 229% in H1 2026) and conveyor games are a trend inside it | [AppMagic H1 2026](https://gamedevreports.substack.com/p/appmagic-mobile-casual-games-in-h1) | The core idea is current. Presentation is what looks old |
| The tray works as active planning, and pictures you can read at a glance are the draw | [Deconstructor of Fun](https://www.deconstructoroffun.com/blog/pixel-flow-and-the-rise-of-sort-puzzles) | Put the picture first on home, map and results; make the tray state obvious |
| Instant response, strong haptics and fast chained launches are the skill hook. Fixed boards make a loss feel like the player's own mistake | [Deconstructor of Fun](https://www.deconstructoroffun.com/blog/2026/2/13/pixel-flow-the-publishers-dream) | Reward chains on screen; keep boards fixed and say why a try failed |
| Hard levels are marked on the map, new pieces arrive one at a time, and the belt speeds up once a win is certain | [Friendly GameDev](https://friendlygamedev.com/game-reviews/pixel-flow/) | Difficulty tags, and a final rush |
| Players praise the satisfying loop (58% of positive reviews). They complain about crashes, ads, and levels that feel rigged | [Glotier review summary](https://glotier.com/games/pixel-flow) | Spend effort on feel. No ads, paywalls or rigged boards |
| Win streaks work best with small automatic rewards at 3 and 5 wins and a visible next step | [Win streak teardown](https://www.deconstructoroffun.com/blog/2024/8/5/win-streak-the-gift-that-keeps-on-giving) | A winning run that gives extra hints, then looks |
| Royal Match: simple strong colours, never wait for an animation, haptics on every touch, generous rewards | [UX lessons](https://thisweekinliveops.substack.com/p/5-simple-ux-lessons-from-royal-match) | High contrast candy palette, input always live, results can be skipped |
| Hits get into play with no extra taps and swing between hard and easy levels | [Hybridcasual puzzles](https://www.deconstructoroffun.com/blog/2025/2/3/hybridcasual-puzzles-expanding-the-puzzle-market) | One big Play button on home, one big Next on results |
| Learners who reach a 7-day streak are 2.4 times as likely to return the next day; a lower daily bar raised 7-day streaks by over 40% | [Duolingo](https://blog.duolingo.com/improving-the-streak) | Week row on home; one daily picture is enough |
| Holding two freezes instead of one brought more people back. One missed day does not break a habit, but a harsh reset makes people quit | [Study of 859 streak designs](https://mobbin.com/blog/streaks-are-about-losing-a-study-of-859-streak-designs) | Keep the two freezes; a lost game steps a run back, never to zero from high up |
| Main actions belong low and centre, and feedback should start within about 100 ms (the article gives no study for its figures) | [Mobile game UX 2026](https://ejaw.net/how-mobile-game-ux-interface-design-drives-player-retention-in-2026) | Bottom tab bar; press states change on touch down |

### Where 1.3.0 falls short

1. Flat grey-blue page and panels, thin type, no depth on menu buttons. It reads as a settings form.
2. Play is one of eight equal buttons. The next picture is not shown.
3. Levels is a plain grid with no sense of travel.
4. Results are eight lines of small text with the same weight.
5. Chains, the best moment in play, only get a rising tone.
6. Dragging on any row does not scroll. Buttons and panels keep the touch, so Settings, Looks, Stats, Levels, Gallery and Home only scroll from the gaps. The licences sheet does not follow a finger at all. Menus also run at 30 fps, so scrolling looks rough.

## Part 2. The prompt

> Rebuild the look, menus and reward moments of Hue Loop (Godot 4.6.3, GDScript, Compatibility renderer, portrait 1080x1920 canvas with expand) so that it stands beside current hit puzzle games, and give players more reasons to play one more picture. Keep the rules, level data, save progress, package, version and signing as they are.

### 1. Limits

- Do not change `rules/hue_board.gd`, `rules/hue_game.gd`, `data/levels.tres` or `tools/make_levels.gd`. More levels are being added separately, so every screen must work with any level count.
- Everything is drawn in code. No downloaded or generated art, no new fonts (Fredoka only, at heavier weights).
- Offline. No ads, purchases, currencies, energy, countdowns, random rewards, guilt messages or notifications.
- Old saves load with all progress. New keys have defaults.
- Keep screen reader names, keyboard keys, 48 dp targets, Reduce motion, the Simple board and Back one step at a time.

### 2. Look: candy workshop

- Page: indigo gradient with a slow drift of soft paint tiles. The equipped backdrop look tints the whole play screen, not only a patch behind the board.
- Palette: page `#4a35b5` to `#1c1450`, cards `#3a2d8a`, raised `#5543b8`, text white, quiet text `#c9c1f5`. Green is only for the main action. Gold is stars and rewards. Orange is retry and runs. Red is only for loss and erase.
- Buttons: thick darker lip, lit top half, bold white text with a dark outline. On touch down the face sinks into the lip at once.
- Type: weight 500 for text, 700 for titles and buttons. Nothing under 30 px on the 1080 canvas.
- Cards: 36 px corners, a light top edge and a soft shadow. One idea per card.
- Icons drawn in code for every tab, stat and award.

### 3. Screens

1. **Home**: stars, winning run and day streak as pills on top with a settings gear. Wordmark, live 3D title art, next picture with its number, name and difficulty tag, then one large green Play. Below: today's picture with a week row, today's goals with bars, and the next look with a bar. Five tabs stay at the bottom: Looks, Levels, Home, Gallery, Awards.
2. **Levels**: a winding path that climbs from picture 1. Cleared stops show the picture and stars, the current stop pulses, locked stops show a lock, tricky ones wear a tag. A banner per pack of 12 shows its progress. Opens at the current picture.
3. **Play**: bold title with difficulty tag, a thick bar with tiles left, belt load as pips, tray and lanes in the new style. The board stays the hero.
4. **Win**: turning light rays, the finished picture in its frame, three stars that land one by one with sound and haptics, confetti, then three number tiles (rollers, best lap, run), the next look bar filling from its old value, earned items as chips, and one large Next. Buttons work from the first frame.
5. **Loss**: the true share of the picture cleaned, the reason, one tip and a large Try again. "So close" appears only at 80% or more.
6. **Gallery**: framed pictures grouped by pack. **Looks**: a two-column shop-style grid with bars on locked looks. **Awards**: medals with bars, numbers as tiles.
7. **Settings**: grouped cards (Sound and touch, Board, Graphics, Help and data) with real switches and value pills.

### 4. Settings scroll

- A drag that starts on any row, button or card scrolls the page, on every page.
- A drag never presses the row it started on. A tap still works with a little finger wobble (24 px).
- The licences text follows the finger too.
- Equipping a look or swapping a goal keeps the scroll position.
- Menus run at 60 fps while touched and for 2.5 s after, then rest at 30 to save battery.

### 5. Reasons to play one more

| Pattern | Rule | Limit that keeps it fair |
|---|---|---|
| Winning run | Pictures won in a row. 3, 5 and 10 wins give 1, 2 and 3 extra hints on every try. Best run unlocks two new looks | A loss steps back to the mark below, never straight to zero from a high run. Leaving or restarting costs nothing |
| Chain praise | 4, 6, 8 and 10 tiles by one roller in one lap show Nice, Great, Superb and Perfect roll | Real chains only |
| Final rush | When the rollers already riding will finish the picture, the belt doubles its speed | Same steps, same result |
| Next reward in sight | The nearest locked look and its bar on home and results | Exact condition always shown |
| Week row | The last seven days with the daily picture done | A missed day is an empty ring with no message |
| Pack progress | Cleaned count on each pack banner | Nothing expires |
| One tap on | Next is the largest button, with the next picture's name on it | Nothing starts by itself |

### 6. Feel

- Screens fade and rise in 0.2 s. The Play button breathes 2%. The current stop pulses. All of it stops with Reduce motion.
- Tones become short plucks with overtones in place of the plain beep. Same names, so nothing else changes.

### 7. Done when

- GUT suite and boot check pass with no errors or warnings, with new tests for scrolling, tap wobble, runs, packs, tags, the rush check and old saves.
- Every screen is captured at 1080x1920 and at 1080x2400 with a cutout, read by eye, with no clipped or overlapping text.
- Draw calls on the play screen are measured before and after.
