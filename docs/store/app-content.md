# App content answers

Answers for the App content page in Play Console, checked against the code of 1.2.0. The order in the console may differ. Check them again before shipping ads, analytics, accounts, purchases or anything online.

## Privacy policy

https://nikhil914.github.io/hue-loop/privacy/

The page is served from the public repo `nikhil914/nikhil914.github.io`. The game links to it from Settings > Privacy policy.

## Ads

**No**, the app does not contain ads. There is no ad SDK or other third-party SDK in the project.

## Sign-in details (app access)

**All functionality is available without special access.** There is no login. Later pictures and looks open by playing.

## Content rating (IARC questionnaire)

- Email for the certificate: your contact email
- Category: Game

Answer **No** to violence, fear, sexual content, bad language, alcohol, tobacco, drugs, gambling (real or simulated), buying digital goods, users interacting or sharing content, and sharing location.

Basis: the game is colored tiles and paint rollers. Looks and achievements are earned by playing, never by chance or for money. "Copy result" puts one line of text on the phone's clipboard; the game sends nothing.

The questionnaire works out the rating. The lowest one, such as PEGI 3 or ESRB Everyone, is likely, but that is a guess.

## Target audience and content

Suggested age groups: **13-15, 16-17 and 18 and over**.

This one is your call, because the art could be read either way.

- Could look aimed at children: bright toy-like tiles and simple pictures such as a cat face, a fish, a rocket, a mushroom and a sun (`data/levels.tres`). The cat is on screenshot 1 and on the feature graphic.
- Points to teens and adults: the game is about planning an order, with a limited tray and blocked lines of sight. The screens are dark, there are no characters, voices or story, and neither the game nor the store text speaks to children.

Google can reject a 13+ app when its listing has marketing that appeals to children, and names youthful animation and young characters as examples ([source](https://support.google.com/googleplay/android-developer/answer/9867159)). If that happens, first take the cat off the listing: redraw the feature graphic from another picture with `python3 tools/draw_feature.py docs/store/graphics/screenshot-3-play-cup.png`, and move screenshot 1 to the end.

If the form asks whether the listing could unintentionally appeal to children, "Yes" is the cautious answer because of the pictures. "No" can be argued from the second point.

Adding any group under 13 brings in the Families policy. The game has no ads, tracking or data collection, but the extra review isn't worth taking on for a first release.

## Data safety

- Does your app collect or share any of the required user data types? **No**

Basis:

- `export_presets.cfg` asks for one permission, `VIBRATE`. There is no internet permission.
- Progress and settings are written only to `user://save.json` in the app's own storage (`kit/save.gd`). Android backup is off.
- The daily picture and the streak read the phone's date on the device and send nothing.
- Settings > Privacy policy opens the page in the phone's browser. The game passes no data along.

The form must be filled in even though nothing is collected.

## Advertising ID

**No.** There is no ad or analytics SDK and no `AD_ID` permission. `tools/check_aab.sh` fails if the bundle asks for anything but vibration.

## Government apps

**No.** An independent game.

## Financial features

**My app doesn't provide any financial features.** Every app has to [fill this in](https://support.google.com/googleplay/android-developer/answer/13849271). Stars and look points are scores with no cash value.

## Health

**My app doesn't provide any health features.** Every app has to [fill this in](https://support.google.com/googleplay/android-developer/answer/14738291) too.

## News

**No**, this is not a news app.
