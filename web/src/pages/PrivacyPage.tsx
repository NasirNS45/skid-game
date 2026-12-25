import { useEffect, type ReactElement } from "react";

export default function PrivacyPage(): ReactElement {
  useEffect(() => {
    document.title = "Skid Privacy Policy";
  }, []);

  return (
    <main className="legal">
      <h1>Skid Privacy Policy</h1>
      <p className="meta">
        App name: Skid
        <br />
        Android package: com.triplens.skid
        <br />
        Last updated: 24 December 2026
      </p>
      <p>
        This policy applies to the mobile game <strong>Skid</strong>. It is a
        single-player game. Progress (coins, cosmetics, settings, and mission
        state) is stored on this device.
      </p>

      <h2>Data stored on the device</h2>
      <ul>
        <li>Game progress and settings in local storage</li>
        <li>Optional haptic and audio preferences</li>
      </ul>

      <h2>Advertising</h2>
      <p>
        The Android build can show Google AdMob rewarded and interstitial ads.
        Where required (including the EEA and UK), a consent form is shown
        before personalized ads. AdMob may collect a device advertising ID and
        ad interaction data according to Google’s policies.
      </p>
      <p>
        Remove Ads is a one-time Google Play purchase. It skips forced
        interstitial ads. Optional rewarded ads remain available.
      </p>

      <h2>Purchases</h2>
      <p>
        Google Play processes the Remove Ads purchase. We do not receive your
        full payment card details. The game restores that purchase from Google
        Play on launch, from Settings → Restore Purchases, and after a local
        progress reset.
      </p>

      <h2>Children</h2>
      <p>
        Skid is not directed at children. Do not use the game if you are under
        the age required by AdMob and Google Play in your region.
      </p>

      <h2>Contact</h2>
      <p>
        Questions about this policy can be sent to the email listed on the Skid
        Google Play store listing.
      </p>
    </main>
  );
}
