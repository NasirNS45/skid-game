# Play Store listing and QA checklist

Package: `com.triplens.skid`  
Version: `1.0` / versionCode `1`

## Console (you)

- [ ] Play developer account and Play App Signing
- [x] Hosted privacy policy URL: `https://skid.triplens.dev/privacy` (`LegalLinks.PRIVACY_POLICY_URL`; paste the same URL in Play Console)
- [ ] AdMob Android app + production rewarded/interstitial unit IDs (keep test IDs for internal track)
- [ ] Play Billing product `remove_ads` as a **non-consumable**
- [ ] Store listing: short/full description, 512×512 icon, 1024×500 feature graphic, phone screenshots
- [ ] Content rating questionnaire
- [ ] Target audience: **not** Families / designed for children
- [ ] Ads declaration: contains ads; IAP removes forced interstitials only
- [ ] Data safety: local game progress, AdMob advertising ID/ad data, purchase history
- [ ] Production AAB uses real ad unit IDs; internal track uses Google test IDs

## Device QA (internal track, test ads)

- [ ] First launch, tutorial complete, tutorial skip
- [ ] Crash → revive ad, 2× coins ad, retry interstitial every 3rd run
- [ ] Lobby + garage +100 coins cap (3/day)
- [ ] Mission 2× ad, daily streak + bonus ad
- [ ] Apex skin / Phantom trail ad unlocks
- [ ] Remove Ads purchase, restore, reinstall, Settings reset then restore
- [ ] EEA account: UMP consent form, Privacy Options in Settings
- [ ] Android back: overlays, pause resume countdown, game over → home, lobby quit
- [ ] Pause on Home/overview, audio mute, haptics
- [ ] Safe area / notches, portrait lock
- [ ] Low-end device: long run then force-close; progress still present

## Export

- [ ] Project → Install Android Build Template (creates `android/build`)
- [ ] Upload keystore **outside** the repo
- [ ] `./build_release_aab.sh` then confirm `targetSdkVersion` 36
- [ ] Do not upload the debug APK to production
