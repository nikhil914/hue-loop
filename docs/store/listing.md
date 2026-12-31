# Store listing text

Paste these into Play Console > Grow users > Store presence > Main store listing.

## App name (max 30)

Hue Loop: Color Sort Puzzle

(27 characters. The launcher label on the phone stays "Hue Loop".)

## Short description (max 80)

Send paint rollers round the belt and wipe the picture clean. Offline, no ads.

(78 characters)

## Full description (max 4000)

Send a roller round. Wipe the picture clean.

Hue Loop is a small color puzzle about picking the right order. A picture made of painted tiles sits in the middle of the board, with a conveyor belt around it. Tap a paint roller and it rides one lap. At every stop it looks straight across the board and wipes the first tile it sees, if the colors match.

HOW IT PLAYS
- Tap a roller at the front of a lane to send it round the belt.
- Each roller has a number: that is how many tiles it can still wipe.
- A roller that comes back with paint left goes to the tray. You can send it out again, but if the tray overflows, the round is over.
- Gray pinned tiles block the way until everything next to them is gone.

WHAT'S INSIDE
- 48 pictures to clean, from a simple heart to a crowded 12 by 12 board.
- A daily puzzle: one of the pictures, turned or mirrored and dealt new rollers, the same for everyone that day. The last 7 days stay open for practice.
- A forgiving streak: up to two freezes cover days you miss.
- Three small goals each day.
- 14 looks for the belt, rollers, tiles and backdrop. Four are yours from the start, ten are earned by playing.
- 12 achievements, a gallery and a stats page.
- Three stars to earn on every picture, and hints that never cost stars.

PLAY YOUR WAY
- No ads and no in-app purchases.
- Works offline. No account needed. No data collected.
- Symbols on the tiles if colors are hard to tell apart.
- Settings for sound, vibration, screen shake, reduced motion and graphics level.

Look at the edge, pick your color, and keep a slot free.

## What's new (max 500)

For the first release, in the release notes box of the test track and of production:

```
<en-US>
First release on Google Play.
- 48 pictures to wipe clean on a 3D board.
- A daily puzzle, a streak and three daily goals.
- Looks to earn, achievements and a gallery.
- Works offline, no ads.
</en-US>
```

## Category and tags

- App or game: Game
- Category: Puzzle
- Tags (up to 5): Puzzle, Logic puzzle, Brain teaser, Casual. Play has no "color sort", "brain games" or "offline" tag. The names come from a [published list of Play tags](https://www.apptweak.com/en/aso-blog/complete-list-of-available-google-play-store-tags), because the full list shows only in the console. Skip any you can't find there.

## Contact details

- Email: your developer contact email (required, shown publicly)
- Website: https://nikhil914.github.io/
- Privacy policy URL: https://nikhil914.github.io/hue-loop/privacy/

## Graphics (in graphics/)

| Asset | File | Play spec |
| --- | --- | --- |
| App icon | icon-512.png | 512 x 512, 32-bit PNG |
| Feature graphic | feature-graphic.png | 1024 x 500, no alpha |
| Phone screenshots | screenshot-1 to 6 | 1080 x 1920, 9:16 portrait, no alpha (2 to 8 needed) |

Keep screenshot 1 first: it shows the board mid-play. All of them come from real play of 1.2.0, so they show the look before 1.4.0. To redraw them:

```sh
tools/store.sh /tmp/store                              # screenshots; overwrites the local save
python3 tools/draw_feature.py /tmp/store/play-cat.png  # feature graphic, needs Pillow
python3 tools/draw_icon.py                             # store icon and themed icon layer
```
