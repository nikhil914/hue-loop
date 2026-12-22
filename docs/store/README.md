# Google Play release

The checklist for putting Hue Loop on Google Play. Everything to paste or upload is in this folder.

- [listing.md](listing.md): store text, category, tags, contact details, "What's new"
- [app-content.md](app-content.md): answers for every declaration, with the reason for each
- [graphics/](graphics): icon, feature graphic, phone screenshots

| | |
| --- | --- |
| Package | `com.redbrickdev.hueloop` (fixed for good by the first upload) |
| First Play version | 1.2.0, version code 10200 |
| File to upload | `hue-loop-1.2.0.aab` from the v1.2.0 release, made in step 1 |

## 1. Build the bundle

- [ ] Make the repository public under [Settings](https://github.com/nikhil914/hue-loop/settings) > Danger Zone, so GitHub Actions is free. While it was private, the run on 19 December 2026 was refused: "recent account payments have failed or your spending limit needs to be increased".
- [ ] Add the repository secrets `RELEASE_KEYSTORE_BASE64`, `RELEASE_KEYSTORE_PASSWORD`, `RELEASE_KEY_ALIAS` and `RELEASE_KEY_PASSWORD` ([Actions secrets](https://github.com/nikhil914/hue-loop/settings/secrets/actions)). The key must use the same password as its keystore, because the bundle build takes only one.
- [ ] Back up the keystore file and its password somewhere outside GitHub. Secrets can't be read back.
- [ ] Merge the Play release branch into `main`. Merging alone publishes nothing.
- [ ] Actions > **Release** > **Run workflow** on `main`, tag `v1.2.0`, build **release** (the default is debug). The release then holds a signed `.apk` and the `.aab`. If there is only a `-debug.apk`, the secrets are missing. The run fails if the tag and `config/version` differ, or if `tools/check_aab.sh` finds a wrong signature, package, version, SDK, permission or library alignment.
- [ ] Install the `.apk` on a phone and play one picture, the daily picture, Settings > Privacy policy and the back button.

## 2. Set up the app in Play Console

- [ ] **Create app.** Name from [listing.md](listing.md), English (United States), Game, Free.
- [ ] **App content.** Go through [app-content.md](app-content.md) from top to bottom.
- [ ] **Store settings.** Category, tags, contact email and website from [listing.md](listing.md).
- [ ] **Main store listing.** Text from [listing.md](listing.md). From [graphics/](graphics): `icon-512.png`, `feature-graphic.png`, then `screenshot-1` to `screenshot-6` in order.
- [ ] **Countries.** Pick where the test and the release are available.

## 3. Closed test

Needed only for a personal developer account created after 13 November 2023. With any other account, skip to step 4.

- [ ] Testing > Closed testing > create a track and upload the `.aab`. Accept Play App Signing.
- [ ] Paste "What's new" from [listing.md](listing.md) and roll out.
- [ ] Add testers and send them the opt-in link. Ask at least 15 people, so that 12 stay.
- [ ] Keep at least 12 testers opted in for 14 days in a row. Internal testing does not count.
- [ ] Ask testers to play and write down what they say. The application asks how they used the game and what you changed.
- [ ] Dashboard > **Apply for production access**. Google usually answers within 7 days.

## 4. Production

- [ ] Production > Create new release, with the latest `.aab` and "What's new", then send it for review.

If Google creates the app signing key, which is the default, the Play version can't install over the APK from GitHub. People with that APK have to uninstall it first, which deletes their progress.

## Every later upload

1. Raise `config/version` in `project.godot` and set `version/code` in both presets of `export_presets.cfg`. The code comes from the name: 1.2.0 is 10200. A unit test fails if they don't match, and Play refuses a code it has already seen.
2. Add `docs/release-notes/v<version>.md`, merge, and run Release with the new tag.
3. If the update adds network access, ads, analytics or purchases, first update [app-content.md](app-content.md), the Data safety form and the privacy policy.

## Building on your own PC

```sh
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=/path/to/upload.jks
export GODOT_ANDROID_KEYSTORE_RELEASE_USER=<key alias>
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=<keystore password>
GODOT=~/godot/godot tools/build_release.sh      # tests, then build/hue-loop.aab
```

`tools/check_aab.sh build/hue-loop.aab` checks the finished bundle.

`PLAY_BUILD=check tools/build_release.sh` tests the export with a throwaway key and deletes the result.

## Play rules, checked 22 December 2026

| Rule | Hue Loop | Source |
| --- | --- | --- |
| New apps target Android 16 (API 36) since 31 August 2026 | the Play preset targets 36 | [Target API level](https://support.google.com/googleplay/android-developer/answer/11926878) |
| Native code supports 16 KB memory pages | the 64-bit libraries in the Godot 4.6.3 release template are aligned to 16 KB | [Page sizes](https://developer.android.com/guide/practices/page-sizes) |
| Name up to 30 characters, with no ranking, price or promotion claims | 27 characters | [Metadata policy](https://support.google.com/googleplay/android-developer/answer/9898842) |
| Privacy policy in Play Console and inside the app | Settings > Privacy policy | [User data policy](https://support.google.com/googleplay/android-developer/answer/10144311) |
| Data safety form, even when nothing is collected | answers ready | [Data safety](https://support.google.com/googleplay/android-developer/answer/10787469) |
| Financial features and health forms, for every app | answers ready | [Financial](https://support.google.com/googleplay/android-developer/answer/13849271), [health](https://support.google.com/googleplay/android-developer/answer/14738291) |
| Icon 512 x 512, 32-bit PNG, full square, no shadow | done | [Icon design](https://developer.android.com/google-play/resources/icon-design-specifications) |
| Feature graphic 1024 x 500 and 2 to 8 screenshots, no alpha | done | [Preview assets](https://support.google.com/googleplay/android-developer/answer/9866151) |
| 12 testers for 14 days on newer personal accounts | step 3 | [Testing requirements](https://support.google.com/googleplay/android-developer/answer/14151465) |
