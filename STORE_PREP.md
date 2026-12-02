# Little Words Adventure — Store & Compliance Prep

This is preparation only. It does **not** create signing keys, build a
release bundle, or publish anything. The owner completes the account,
identity, contact-email, hosting, and signing steps personally.

## Release documents

- [`PRIVACY_POLICY.md`](PRIVACY_POLICY.md) — parent-facing privacy policy
  draft. The owner must fill in the effective date and monitored contact
  email, then host it at a stable public HTTPS URL.
- [`DATA_SAFETY.md`](DATA_SAFETY.md) — suggested Play Data Safety answers,
  Families notes, and final re-audit checklist.
- [`RELEASE_AAB.md`](RELEASE_AAB.md) — owner-only upload-keystore,
  `key.properties`, Gradle/Codemagic signing, app-bundle, internal-test,
  and listing steps.

## Current compliance posture

- Child-directed learning app designed for ages 3–6. Prior Play
  preparation used target audience “Ages 5 and under”; the owner must
  confirm the exact Play Console selection.
- No ads, in-app purchases, accounts, analytics, tracking SDKs, social
  features, user-generated content, external child links, or personal-data
  collection in the inspected app.
- Stars, unlocked/announced sticker IDs, and parent settings are stored
  only on the device with `shared_preferences`. Resetting progress erases
  progress/sticker state; clearing app data or uninstalling removes local
  app storage.
- Grown-Ups Corner is behind a press-and-hold parent gate and contains no
  store, social, or web links.
- Pictures, learning content, sound effects, progress, and settings are
  bundled/local. Spoken words use the device operating system's
  text-to-speech engine and installed voice data; the app itself does not
  collect recordings or send personal data to a server. Speech may be
  unavailable if the device has no suitable installed voice.
- The main Android manifest declares no `uses-permission`. Debug/profile
  manifests contain development-only `INTERNET`. Re-audit the final merged
  release manifest and dependencies before submission.

## Privacy policy publishing checklist

- [ ] Owner sets the effective date in `PRIVACY_POLICY.md`.
- [ ] Owner adds a monitored parent contact email, replacing the
      bracketed placeholder.
- [ ] Host the final policy at a stable public HTTPS URL.
- [ ] Paste that exact URL into Play Console and verify it opens without
      sign-in.
- [ ] Re-check the policy against the final release build, merged
      manifest, dependencies, and any SDKs actually included.

## Data Safety and Families

Use [`DATA_SAFETY.md`](DATA_SAFETY.md) for the suggested answers:
data collected/shared = none, required data types = none, no account,
no ads, and no in-app purchases, subject to the final release audit.

- [ ] Select the correct target age group in Play Console.
- [ ] Complete the Families self-certification truthfully.
- [ ] Declare no ads and no in-app purchases if unchanged.
- [ ] Confirm no external links, social features, user-generated content,
      child-accessible purchase prompts, or personal-data collection.
- [ ] Complete the content-rating questionnaire for a gentle,
      non-violent educational app.
- [ ] Use screenshots and listing text that accurately show the app; do
      not imply features, awards, or endorsements that do not exist.
- [ ] Do not claim an independent security review unless one has actually
      been completed and is eligible to declare.

## App icon / launcher configuration plan

Current Android launcher PNGs are still the template set. Prepare a clean
Finn-led adaptive icon before release:

1. Create a square 1024×1024 master from Finn artwork on the app's
   cream/sky palette, keeping Finn's face inside the central safe zone.
2. Export a 512×512 Play Store icon following Play's current upload rules.
3. Create Android adaptive-icon foreground/background layers:
   - `android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml`
   - foreground: Finn centered with generous padding so circle,
     squircle, and rounded-square masks never crop ears or face;
   - background: solid cream `#FFF8E7` or a simple sky-to-cream drawable
     with no text.
4. Export legacy launcher PNGs at mdpi 48, hdpi 72, xhdpi 96, xxhdpi 144,
   and xxxhdpi 192 px if supporting pre-adaptive launchers.
5. Keep `android:icon="@mipmap/ic_launcher"` and optionally add a matching
   `android:roundIcon` after the adaptive assets exist.
6. Replace iOS AppIcon and web/PWA icons from the same master before those
   platform releases; verify every required size is a real PNG.

Do not add launcher XML that references foreground/background files until
those binary assets are present in the repository.

## Release signing and bundle

Follow [`RELEASE_AAB.md`](RELEASE_AAB.md). In particular:

- Muse must not create or hold the keystore/passwords.
- Never commit or share the keystore, encoded keystore, passwords, or
  `android/key.properties`.
- `.gitignore` already covers `android/key.properties`, `*.jks`, and
  `*.keystore`; verify before creating local signing files.
- Current Gradle release signing still uses the debug key with a TODO;
  replace it with the owner signing config before a Play build.
- Current Codemagic workflow builds only a debug APK; a release workflow
  and secure signing variables must be configured separately.
- Upload the release `.aab` to internal testing before production and
  test the Play-delivered build on real devices.

## Listing assets still needed

- [ ] 512×512 Play icon and 1024×500 feature graphic.
- [ ] Phone screenshots; tablet screenshots if targeting tablets.
- [ ] Short and full descriptions written for parents.
- [ ] Category, monitored contact email, privacy-policy URL, and content
      rating.
- [ ] Final QA notes and a rollback/internal-test plan.
