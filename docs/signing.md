# Signing and store credentials

This is the setup for issue #66. The Release workflow signs the Android build
and uploads to both stores when the secrets below exist. Without them it warns,
skips the store jobs and still publishes the GitHub Release.

Two rules:

- Back up the upload keystore and its passwords somewhere outside the
  repository. Losing them is recoverable, but it blocks automated releases
  until Google approves an upload-key reset.
- Never commit a keystore, `key.properties`, a service-account JSON file or an
  Apple private key. All of them are ignored by git.

## Store identifiers

The public site is <https://paluma.wanderstories.space/>. Store IDs follow that
domain (reverse DNS under `space.wanderstories`):

| Platform | Identifier | Notes |
| --- | --- | --- |
| Android application id / Play package name | `space.wanderstories.paluma` | Create the Play Console app with this name. |
| iOS bundle ID | `space.wanderstories.paluma` | Same string in App Store Connect. |

Both ids are set in `app/` (`applicationId` in
`android/app/build.gradle.kts`, `PRODUCT_BUNDLE_IDENTIFIER` in the Xcode
project). Do **not** register the old placeholders
`space.wanderstories.paluma_trails` or `space.wanderstories.palumaTrails` in
Play or App Store Connect. The Dart package name stays `paluma_trails`; it is
not a store identifier.

## What has to exist

| Credential | Where it comes from | Used by |
| --- | --- | --- |
| Android upload keystore | `app/tool/create_upload_keystore.sh` | every Android release |
| Play Console app + Play App Signing | Play Console | first and later AAB uploads |
| Google service account JSON | Google Cloud + Play Console | Play upload |
| Apple Developer Program + App Store Connect app | Apple | iOS builds and TestFlight |
| App Store Connect API key | App Store Connect | iOS signing, upload and review submission |

## Android upload key

### 1. Generate the keystore

You need a JDK with `keytool` (Android Studio bundles one) and an authenticated
`gh` CLI.

```sh
cd app
tool/create_upload_keystore.sh
```

The script creates `android/app/upload-keystore.jks` and
`android/key.properties`, refuses to overwrite either file, and prompts for a
password twice. The key alias defaults to `paluma-upload`; the certificate
validity is 10,000 days.

To run it non-interactively (for example from a password manager), set the
passwords in the environment instead:

```sh
STORE_PASSWORD='…' KEY_PASSWORD='…' tool/create_upload_keystore.sh
```

Move the keystore and a copy of the passwords into your password manager or an
encrypted backup. The `key.properties` file is only a local convenience; the
keystore and the two passwords are the things you cannot regenerate.

### 2. Set the GitHub secrets

From the repository root:

```sh
base64 < app/android/app/upload-keystore.jks | tr -d '\n' \
  | gh secret set ANDROID_KEYSTORE_BASE64
gh secret set ANDROID_KEYSTORE_PASSWORD
gh secret set ANDROID_KEY_ALIAS --body paluma-upload
gh secret set ANDROID_KEY_PASSWORD
```

`gh secret set` prompts for the value without echoing it. Set all four secrets
together: the workflow checks only for `ANDROID_KEYSTORE_BASE64`, so a partial
set makes the build fail instead of falling back to debug signing.

Check them with:

```sh
gh secret list | grep ANDROID_
```

### 3. Verify a signed build

Build locally:

```sh
cd app
flutter build appbundle --release
```

The Gradle build only uses the upload key when `android/key.properties` exists.
To confirm the APK signature, use `apksigner` from the Android SDK build-tools
(add the build-tools directory to `PATH` first):

```sh
apksigner verify --print-certs build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
```

Alternatively, run the Release workflow and check that the **Configure
signing** step says `Using the upload keystore`, and that the GitHub Release
notes do not contain the debug-signed warning.

## Play Console

1. Create the app in [Play Console](https://play.google.com/console) with the
   package name `space.wanderstories.paluma`, then complete the app content
   declarations (privacy policy, data safety, content rating, target audience,
   ads). Use the site URL <https://paluma.wanderstories.space/> where a
   privacy-policy or support link is required.
2. Keep **Play App Signing** enabled. New apps use it by default: Google holds
   the app signing key, and the keystore from the previous section is only the
   upload key. Do not upload the app signing key, and do not reuse the upload
   key for another app.
3. Create an **Internal testing** track. Upload the first AAB manually from the
   **Assets** section of a `v*` GitHub Release. The first upload registers the
   upload certificate; later uploads can be automated.
4. Add yourself as an internal tester and install from the testing link. This
   verifies the upload key, the AAB and the Play signing chain before the first
   production rollout.

The first upload has to be manual. Play does not create an app record through
the API, and automated uploads need the service account below.

### Service account for uploads

Use a service account made for Paluma Trails, not one shared with another app.

1. In Google Cloud, create (or choose) a project and enable the **Google Play
   Android Developer API**.
2. Create a service account and a JSON key. The file is shown once; back it up
   with the keystore.
3. In Play Console, go to **Users and permissions**, invite the service
   account's email address, and grant it access to this app only: **View app
   information**, **Release apps to testing tracks** and **Release to
   production**.
4. Set the secret:

   ```sh
   cd app && tool/set_store_secrets.sh play <service-account.json>
   ```

## iOS and App Store Connect

The app record exists with bundle ID `space.wanderstories.paluma`. Xcode creates
and holds the distribution certificate and profile in Apple's cloud, so there is
no certificate to back up.

1. Create an **App Store Connect API key** for Paluma Trails under **Users and
   Access → Integrations → App Store Connect API**. Cloud signing needs the
   **Admin** role. Download the `.p8` file (offered once), back it up, and note
   the issuer ID.
2. Set the secrets. The key ID comes from the file name:

   ```sh
   cd app && tool/set_store_secrets.sh apple <AuthKey_ID.p8> <issuer-id> <team-id>
   ```

The `ios` job uses the `xcode-27` runner because Apple requires iOS 27 SDK
builds from April 2027.

## How far a release goes

Each `vX.Y.Z` release uploads to both stores; prereleases do not. There is no
approval step after the Release Please PR is merged. These repository
variables control what happens to the upload:

| Variable | Default | For public releases |
| --- | --- | --- |
| `PLAY_TRACK` | `internal` | `production`, once Google grants production access |
| `PLAY_RELEASE_STATUS` | `draft` | `completed`, once the app has passed its first review |
| `APP_STORE_SUBMIT` | off | `true`, once version one has been submitted by hand |

A new personal Play account must run a closed test (12 testers for 14 days)
and apply for production access before it can publish. While the Play app is
unpublished, Google accepts only `draft` releases.

To try an upload without a release, run **Release → Run workflow** with
**Also upload this build** ticked. It never submits to App Store review.

## Recovery

- **Upload key lost:** in Play Console, open **App integrity → App signing** and
  request an upload key reset. After Google approves it, run the helper script
  again, update the four secrets and upload a new AAB. The app signing key is
  unaffected.
- **Upload key leaked:** request a reset immediately, then rotate the GitHub
  secrets. Do not reuse the old keystore.
- **Service account key leaked:** delete the key in Google Cloud, create a new
  one, update `PLAY_SERVICE_ACCOUNT_JSON`, and review the Play Console
  permissions.
- **App Store Connect key lost or leaked:** revoke it under **Users and Access →
  Integrations**, create a new one and run `tool/set_store_secrets.sh apple`
  again. Certificates stay with Apple and are unaffected.

## Checklist

- [x] Upload keystore generated and backed up off-machine.
- [x] All four `ANDROID_*` GitHub secrets set.
- [ ] Play app created, app content completed, Play App Signing enabled.
- [ ] First AAB uploaded manually to internal testing and installed by a tester.
- [ ] Google service account created, granted app access and set as a secret.
- [x] Apple Developer Program membership and App Store Connect app record.
- [ ] App Store Connect API key created and set as secrets.
- [ ] TestFlight upload verified.
- [ ] Play production access granted; `PLAY_TRACK` and `PLAY_RELEASE_STATUS` set.
- [ ] First App Store version approved; `APP_STORE_SUBMIT` set.

## Related

- [Releases](release.md) — cutting a release and sideloading.
- [ADR 0007](decisions/0007-release-tooling.md) — plain Actions plus in-repo
  fastlane for store delivery.
