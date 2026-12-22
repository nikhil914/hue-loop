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

This one is your call. The game suits all ages, but adding any group under 13 brings in the Families policy and its extra review. The pictures (a heart, a cat, a rocket) and bright colors could be read as aimed at children. There are no characters, and the store text never speaks to children.

If the form asks whether the listing could unintentionally appeal to children, "Yes" is the cautious answer.

## Data safety

- Does your app collect or share any of the required user data types? **No**

Basis:

- The export presets ask for one permission, `VIBRATE`. There is no internet permission.
- Progress and settings are written only to `user://save.json` in the app's own storage (`kit/save.gd`). Android backup is off.
- The daily picture and the streak read the phone's date on the device and send nothing.
- Settings > Privacy policy opens the page in the phone's browser. The game passes no data along.

The form must be filled in even though nothing is collected.

## Advertising ID

**No.** There is no ad or analytics SDK and no `AD_ID` permission.

## Government apps, financial features, health, news

**No** to all of them.
