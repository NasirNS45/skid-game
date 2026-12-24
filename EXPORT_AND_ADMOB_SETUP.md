# Export Skid and connect AdMob

Poing AdMob (`addons/admob`, v5.1.0) and Godot Google Play Billing (`addons/GodotGooglePlayBilling`, 3.3.0) are in the project. Enable both plugins in Project Settings if the editor did not pick up `project.godot`.

`AdManager` still uses Google **test** ad unit IDs. Keep those for internal testing. Swap `REWARDED_UNIT_ANDROID` and `INTERSTITIAL_UNIT_ANDROID` in `autoload/ad_manager.gd` only for the production AAB.

## 1. Android Gradle template

1. Install Godot 4.7 export templates.
2. Project > Install Android Build Template (creates `android/build`).
3. Export presets already have **Use Gradle Build** on. Debug APK uses preset `Android Debug`. Play upload uses `Android Release` (AAB).
4. Confirm the exported AAB `targetSdkVersion` is 36.

Optional: Poing also ships `android-template-v4.7.x.zip` matching your editor patch version if the default template is missing AdMob Gradle pieces.

## 2. Consent and ads

`AdManager` requests UMP consent, then `MobileAds.initialize()`, then preloads rewarded and interstitial ads. Rewards grant only on `on_user_earned_reward`. Settings > Privacy Options reopens the form when the platform provides it.

Create the AdMob app for `com.triplens.skid` and a Privacy / Funding Choices message for EEA/UK.

## 3. Remove Ads (Play Billing)

Play Console in-app product id: `remove_ads` (non-consumable). The game queries price, purchases, acknowledges, and restores on launch, from Settings, and after Reset Game. UI copy is **REMOVE FORCED ADS**. Rewarded ads stay optional.

## 4. Release AAB

Create an upload keystore **outside** this repo. Do not commit `.keystore` files.

```
export RELEASE_KEYSTORE=/path/to/upload.keystore
export RELEASE_KEYSTORE_USER=upload
export RELEASE_KEYSTORE_PASSWORD=...
./build_release_aab.sh
```

Upload `build/skid-release.aab` to an internal testing track first. Privacy policy is `https://skid.triplens.dev/privacy` (`LegalLinks.PRIVACY_POLICY_URL`); paste the same URL in Play Console. Follow `docs/PLAY_STORE_CHECKLIST.md`.
