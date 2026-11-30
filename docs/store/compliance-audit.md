# Store compliance audit

Pre-submission review against the
[app-store-compliance](https://github.com/mjmirza/app-store-compliance)
playbook (#156). Run on 2026-11-30 against `dev` with rule pack v2.5.4
(“117 dated sources … verified between 2026-07-13 and 2026-11-26”). The rule
pack is a dated snapshot of third-party guidance, not the live store rules:
check any blocker against the store's own page before acting on it.

## Verdict

**Not yet clear to submit.** One code-level blocker is fixed in this PR. Two
blockers need the owner: publishing the drafted privacy policy and entering
its URL in both consoles, and the store-console declarations. Neither store has been submitted to yet (see
[signing](../signing.md)).

## Scanner findings

`app-store-compliance-guard.sh app/` reported critical=1, high=6, medium=2
before this PR. Each finding was checked against the code:

| Pattern | Store | Scanner severity | Real? | Action |
| --- | --- | --- | --- | --- |
| `FLUTTER-PRIVACY-MANIFEST-MISSING` | Apple | Critical | Partly | A `flutter build ios --no-codesign` bundle already held manifests from Flutter, MapLibre, `shared_preferences_foundation`, `geolocator_apple`, `url_launcher_ios` and `package_info_plus`; `path_provider_foundation` 2.6 has no native pod. **Fixed anyway:** an app-level `app/ios/Runner/PrivacyInfo.xcprivacy` (no tracking, no collected data, UserDefaults `CA92.1`) is now a Runner resource, and the build places it at the root of `Runner.app`. |
| `APPLE-EXPORT-COMPLIANCE-MISSING` | Apple | High | Yes | **Fixed:** `ITSAppUsesNonExemptEncryption = false` in `Info.plist`. The app's only network use is HTTPS through the OS (map tiles on web, links opened in the browser), which is exempt. The owner confirms this when answering the export questions in App Store Connect. |
| `APPLE-5.1.1-MISSING-PRIVACY-POLICY` / `GOOGLE-MISSING-PRIVACY-POLICY` | Both | High | Yes | **Drafted; owner to publish.** Both stores require a privacy-policy URL, and Apple wants it reachable in the app. `app/web/privacy.html` now ships with the web build and About links to it (`https://paluma.wanderstories.space/privacy.html` from the native apps). The owner still needs to confirm its wording (server logging, contact route), deploy it, and enter the URL in App Store Connect and the Play Console. Policy scope for reports remains #36. |
| `APPLE-PRIVACY-NUTRITION-LABELS` (`lib/previews.dart:10`) | Apple | High | No | False positive on an import line. The labels themselves are filled in App Store Connect from the data inventory below. |
| `ANDROID-R8-OPTIMIZATION-MISSING` | Google | High | No | False positive. Flutter's Gradle plugin sets `isMinifyEnabled = true` and `isShrinkResources = true` on the release build type unless built with `--no-shrink` (`flutter_tools/gradle/.../FlutterPlugin.kt`). Do not add it by hand: MapLibre would need keep rules. |
| `WEB-LOCAL-STORAGE` (`waypoint_storage.dart`) | Web | High | No | Saved waypoints are the walker's own pins, stored on their device through `shared_preferences` (localStorage on web). No tokens, credentials or account data exist. |
| `APPLE-2.3-AGE-RATING-2026` | Apple | Medium | Manual | Answer the 2026 age-rating questionnaire. Expected 4+: no user content, purchases, ads or web browsing in the app. The app shows the walker's own position but does not share it, so the “Shared Location” descriptor does not apply. |
| `GOOGLE-12-TESTER-RULE` | Google | Medium | Manual | Applies only if the Play account is a new personal account: run a closed test with 12 testers for 14 consecutive days before production. |
| `APPLE-2.1-STAGING-BACKEND` (`docker-compose.yml:13`) | Apple | Critical | No | Only when scanning the repository root. The match is the web container's own healthcheck (`wget http://127.0.0.1/` inside the container), which no app build compiles. Scan `app/` instead. |

## Data inventory (for privacy labels and the Data safety form)

From the code on `dev`, not from memory. Re-check whenever a dependency or
feature that touches the network or storage changes.

| Data | Where it goes | Leaves the device? |
| --- | --- | --- |
| Precise location (while in use) | Blue dot and junction distances (`geolocator`) | No |
| Saved waypoints | `shared_preferences` key `waypoints.v1` | No |
| External links (About, POI sources) | Opened in the system browser via `url_launcher` | The browser makes the request, not the app |

No accounts, analytics, crash reporting, ads, tracking, purchases or backend.
On both stores this is “no data collected” and “no data shared”. Google's form
treats data processed only on the device as not collected.

## Checklist items that apply

From the playbook's pre-submission checklist, the items this app has to meet.
Items about accounts, purchases, subscriptions, AI, UGC and children do not
apply.

- **Demo account / live backend:** not applicable. There is no login, and the
  app runs from the bundled offline content. Say so in the review notes.
- **Permission strings:** iOS `NSLocationWhenInUseUsageDescription` names the
  feature. Android requests foreground location only, with no background
  location. Keep it that way: background location triggers a Play declaration.
- **Screenshots:** the [store set](README.md) is phone-only. The iOS target
  supports iPad (`TARGETED_DEVICE_FAMILY = "1,2"`), so App Store Connect needs
  iPad 13-inch screenshots, or the iPad family has to be dropped. Recent
  iPhone requirements (Dynamic Island size, the iPhone Duo screenshots accepted
  since October 2026) are checked against App Store Connect at upload time.
- **Listing copy:** keep “estimated” and avoid “official”, as the
  [store README](README.md#listing-copy) already says. Name ≤ 30 characters
  (“Paluma Trails” is 13).
- **Minimum functionality (Apple 4.2):** the app is a native offline map with
  junction distances, a planner and a safety screen, not a website wrapper.
  Mention the offline use case in the review notes.
- **Accessibility (European Accessibility Act, if listed in the EU):** the
  48 dp controls, large-text tests and AA contrast from
  [branding](../branding.md) cover the core. Publishing an accessibility
  statement is still open.

## Dated deadlines worth checking

The scanner prints its whole regulatory calendar. These are the entries that
plausibly touch this app. They come from the playbook, so verify each at its
source before acting:

- **Android developer verification:** global rollout from 2027-01-01. The
  developer account has to be verified before Android will install sideloaded
  builds (including the GitHub Release APK).
- **Play Console trader status (EEA/UK):** from 2027-02-01. Declare
  non-trader status if the app stays free with no business activity.
- **Apple DSA trader status:** required for EU distribution.
- **Google Play location policy changes for Android 17 / API 37:** from
  2027-01-27. Recheck when `targetSdk` moves to 37.
- **Australian Privacy Act transparency changes (APP 1.7–1.9):** from
  2026-12-10. They concern automated decisions using personal information. The
  app makes none, but the privacy policy should be written with the amended
  APP 1 in mind.

## Adopting the playbook

Recommendation: **use it as a manual pre-submission step, not a CI gate.**

- It is a third-party script installed outside the repository (an agent skill
  plus a hook), so CI would have to download and run code we do not pin or
  review. That conflicts with the supply-chain care elsewhere in our workflows.
- Most of its value is the manual half (privacy labels matching runtime,
  console declarations, screenshots), which no CI run can attest.
- Its scanner gave five false positives out of ten findings on this project. Treat
  output as prompts to check, not as verdicts.

What this PR adopts:

1. This report, to re-run and update before each store submission.
2. `app/.app-review-readiness.json`, the playbook's manual-check record. The
   guard reads it. Items the code settles are `n/a` with a reason; everything
   the owner has to confirm stays `todo`.
3. A pre-submission step in [release](../release.md).

To re-run, with the skill installed:

```sh
bash ~/.claude/hooks/app-store-compliance-guard.sh app
```

If the guard is installed as a Bash hook, it runs before store build and
upload commands (`flutter build apk|appbundle|ios|ipa`, `fastlane`,
`gradlew assembleRelease` and similar). It scans the project root unless the
command starts with a single `cd <dir> &&`, and the root scan blocks on the
`docker-compose.yml` healthcheck false positive above. Run those commands as
`cd app && flutter build …` so the guard scans the app itself. Every check
still runs, and a real critical in `app/` still blocks. Do not set
`APP_STORE_GUARD_OK=1` to get past the root false positive.
