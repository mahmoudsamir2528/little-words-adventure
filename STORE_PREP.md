# Little Words Adventure — Store & Compliance Prep

This is preparation only. It does **not** create signing keys, build a
release bundle, or publish anything. The owner completes the account,
identity, and signing steps personally.

## Current compliance posture

- Child-directed learning app for ages 3–6 / Play target audience
  "Ages 5 and under" (confirm the exact Play Console selection).
- No ads, no in-app purchases, no accounts, no analytics, no tracking
  SDKs, no external links for children, and no personal-data collection.
- Progress and parent settings are stored only on the device with
  `shared_preferences`; uninstalling or resetting progress removes them.
- Grown-Ups Corner is behind a press-and-hold parent gate and contains
  no store, social, or web links.
- Spoken words use the device operating system's text-to-speech engine;
  the app itself sends no words or recordings to a server.

## Privacy policy publishing checklist

- [ ] Owner adds a monitored parent contact email to
      `PRIVACY_POLICY.md` (replace the bracketed placeholder).
- [ ] Host the final policy at a stable public HTTPS URL.
- [ ] Paste that exact URL into Play Console and verify it opens
      without sign-in.
- [ ] Re-check the policy against the final release build and any SDKs
      actually included before submission.

## Google Play Data Safety form — draft answers

Use these only if the final release still matches the current code:

- **Does your app collect or share any of the required user data
  types?** No.
- **Data collected:** None.
- **Data shared:** None.
- **Is all user data encrypted in transit?** Not applicable — the app
  collects and transmits no user data.
- **Can users request deletion?** Not applicable to server data (none
  exists). Parents can erase on-device progress in Grown-Ups Corner or
  uninstall the app.
- **Security practices / independent review:** Answer according to the
  owner's actual Play Console status; do not claim a review that has
  not happened.

Before submitting, re-audit dependencies and the merged Android
manifest for analytics, advertising ID, network, account, location,
camera, microphone, contacts, or storage permissions. Current app code
does not request those capabilities.

## Families / Designed for Families checklist

- [ ] Select the correct target age group in Play Console.
- [ ] Complete the Families self-certification truthfully.
- [ ] Declare no ads and no in-app purchases.
- [ ] Confirm there are no external links, social features, user
      generated content, or child-accessible purchase prompts.
- [ ] Complete the content-rating questionnaire for a gentle,
      non-violent educational app.
- [ ] Use screenshots and listing text that accurately show the app;
      do not imply features, awards, or endorsements that do not exist.

## App icon / launcher configuration plan

Current Android launcher PNGs are still the template set. Prepare a
clean Finn-led adaptive icon before release:

1. Create a square 1024×1024 master from Finn artwork on the app's
   cream/sky palette, keeping Finn's face inside the central safe zone.
2. Export a 512×512 Play Store icon (PNG, no transparency requirement
   beyond Play's current upload rules).
3. Create Android adaptive-icon foreground/background layers:
   - `android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml`
   - foreground: Finn centered with generous padding so circle,
     squircle, and rounded-square masks never crop ears or face;
   - background: solid cream `#FFF8E7` or a simple sky-to-cream
     drawable with no text.
4. Export legacy launcher PNGs at mdpi 48, hdpi 72, xhdpi 96,
   xxhdpi 144, and xxxhdpi 192 px if supporting pre-adaptive launchers.
5. Set `android:icon="@mipmap/ic_launcher"` (already present) and
   optionally add a matching `android:roundIcon` after the adaptive
   assets exist.
6. Replace iOS AppIcon and web/PWA icons from the same master before
   those platform releases; verify every required size is a real PNG.

Do not add launcher XML that references foreground/background files
until those binary assets are present in the repository.

## Release signing — owner-only setup

The upload keystore is the owner's publishing identity. The owner must
create and guard it personally; never commit it, its passwords, or
`key.properties` to Git and never send them in chat.

### 1. Create the upload keystore (owner machine)

Example with JDK 17 `keytool` (choose the owner's own alias/passwords):

```sh
keytool -genkeypair -v \
  -keystore ~/little-words-upload.jks \
  -storetype JKS \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias upload
```

Back up the `.jks` file and passwords in at least two safe places. If
the upload key is lost, follow Google Play's upload-key reset process;
losing the app signing key itself can prevent updates.

### 2. Create local `android/key.properties` (never commit)

```properties
storePassword=<owner store password>
keyPassword=<owner key password>
keyAlias=upload
storeFile=/absolute/path/to/little-words-upload.jks
```

Add `android/key.properties` and `*.jks` / `*.keystore` to `.gitignore`
before creating them in a checkout.

### 3. Wire Gradle signing config

In `android/app/build.gradle.kts`, load `key.properties` when present
and apply it to the `release` signing config. Keep debug builds
unsigned by the release key. Verify the config does not print secrets
in logs.

### 4. Codemagic alternative

If building the release on Codemagic, upload the keystore through
Codemagic's code-signing identities / encrypted environment variables
(for example `CM_KEYSTORE`, `CM_KEYSTORE_PASSWORD`, `CM_KEY_ALIAS`,
`CM_KEY_PASSWORD`) rather than committing files. Follow Codemagic's
current Android signing documentation at setup time and restrict who
can access the project.

### 5. Build and test the release bundle

On Codemagic or the owner's machine (not this VM):

```sh
flutter pub get
flutter analyze --no-fatal-infos
flutter build appbundle --release
```

Upload the resulting `.aab` to an internal testing track first.
Install the Play-delivered build on a real phone and tablet and test
startup/splash, all four games, audio, Calm Mode, Sticker Book,
Grown-Ups gate/reset, offline use, and icon masking before production.

## Listing assets still needed

- [ ] 512×512 Play icon and 1024×500 feature graphic.
- [ ] Phone screenshots; 7-inch tablet screenshots if targeting tablets.
- [ ] Short and full descriptions written for parents.
- [ ] Category, contact email, privacy-policy URL, content rating.
- [ ] Final QA notes and a rollback/internal-test plan.
