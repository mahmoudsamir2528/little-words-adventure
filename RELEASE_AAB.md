# Release Keystore and Android App Bundle — Owner Steps

This document is a checklist for the app owner. It does **not** create a
keystore, store a password, build a release bundle, or publish the app.

> **Owner-only rule:** Muse must not create, receive, hold, or commit the
> upload keystore or its passwords. The owner creates and guards them
> personally. Never paste a keystore password into chat, an issue, a
> commit, a build log, or this repository.

## 1. Confirm release prerequisites

Before signing anything:

- [ ] The exact release commit has passed analyze, tests, and device QA.
- [ ] The app version in `pubspec.yaml` is correct. The current draft
      version is `1.0.0+1`: `1.0.0` is the user-visible version name and
      `1` is the Android version code.
- [ ] Every later Play upload uses a higher version code, for example
      `1.0.0+2`, then `1.0.1+3`. Do not reuse a version code already
      uploaded to Play.
- [ ] `PRIVACY_POLICY.md` has a real effective date and monitored parent
      contact email and is hosted at a stable public HTTPS URL.
- [ ] `DATA_SAFETY.md` has been re-checked against the final merged
      release manifest and dependency tree.
- [ ] Families target age, ads/IAP declarations, and content rating are
      ready to complete truthfully in Play Console.
- [ ] Play icon, feature graphic, screenshots, short description, and
      full description are ready.

## 2. Create the upload keystore on the owner's machine

Install a JDK supported by the Flutter/Android toolchain, then run a
command like this locally. Replace the path and alias with the owner's
chosen values; `keytool` will prompt for passwords and certificate
details.

```sh
keytool -genkeypair -v \
  -keystore "$HOME/little-words-upload.jks" \
  -storetype JKS \
  -keyalg RSA \
  -keysize 2048 \
  -validity 10000 \
  -alias upload
```

Use strong, unique passwords. Back up the `.jks` file and passwords in at
least two safe places controlled by the owner, such as an encrypted
password manager plus an offline backup. Test that the backup can be
found before relying on it.

With Play App Signing, Google holds the app signing key and the owner uses
an upload key to sign bundles sent to Play. If the upload key is lost,
follow Google Play's upload-key reset process. Do not assume a lost key
can be recovered from this repository; it must never be stored here.

## 3. Keep secrets out of Git

The repository `.gitignore` already covers:

```gitignore
android/key.properties
*.jks
*.keystore
```

Before creating any local signing file, verify those rules are still
present and run `git status` after creating it. The keystore,
`key.properties`, passwords, and encoded copies of the keystore must not
appear as files to commit.

## 4. Create local `android/key.properties`

On the owner's machine only, create `android/key.properties` with
placeholders replaced by the owner's real values:

```properties
storePassword=<OWNER STORE PASSWORD>
keyPassword=<OWNER KEY PASSWORD>
keyAlias=upload
storeFile=/absolute/path/to/little-words-upload.jks
```

Do not copy this file into the repository history, screenshots, chat, or
support tickets. Prefer an absolute `storeFile` path outside the checkout.

## 5. Expected Gradle signing configuration

The current `android/app/build.gradle.kts` still signs release builds with
the debug key and contains a TODO. That is not a Play release
configuration. Before a release build, the owner-approved change should
load `android/key.properties` when present and apply a dedicated release
signing config. The expected shape is:

```kotlin
import java.io.FileInputStream
import java.util.Properties

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    FileInputStream(keystorePropertiesFile).use { input ->
        keystoreProperties.load(input)
    }
}

android {
    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties.getProperty("keyAlias")
            keyPassword = keystoreProperties.getProperty("keyPassword")
            storeFile = keystoreProperties.getProperty("storeFile")?.let(::file)
            storePassword = keystoreProperties.getProperty("storePassword")
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
        }
    }
}
```

Merge this into the existing Gradle file rather than replacing unrelated
configuration. Make sure a missing `key.properties` fails the release
build clearly instead of silently falling back to debug signing, and make
sure Gradle or CI logs never print property values.

## 6. Codemagic signing alternative

The current `codemagic.yaml` builds only a debug APK. A release workflow
must be added separately by the owner when ready.

If Codemagic builds the release bundle:

- store the keystore through Codemagic's code-signing identities or
  encrypted environment-variable/file mechanism, following Codemagic's
  current Android signing documentation at setup time;
- use secret variable names such as `CM_KEYSTORE`,
  `CM_KEYSTORE_PASSWORD`, `CM_KEY_ALIAS`, and `CM_KEY_PASSWORD` only if
  they match the mechanism actually configured;
- decode or materialise the keystore only in the CI workspace, outside
  Git, and generate `android/key.properties` from secrets during the
  build;
- never echo secret values, print `key.properties`, or publish the
  keystore as a build artifact;
- restrict Codemagic project access and rotate secrets if access changes;
- verify the workflow builds the intended commit and uploads only the
  `.aab` and normal build logs/artifacts.

Do not put a real keystore, base64-encoded keystore, or password in
`codemagic.yaml`.

## 7. Build the release app bundle

On the owner's machine or the configured Codemagic release workflow:

```sh
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter build appbundle --release
```

The bundle is normally written to:

```text
build/app/outputs/bundle/release/app-release.aab
```

Do not upload a debug APK or a debug-signed bundle to Play. Confirm the
bundle was built from the intended commit, has the intended
versionName/versionCode, and is signed with the upload key.

## 8. Play Console and internal testing

1. Create or open the Play Console app with package name
   `com.littlewords.adventure`.
2. Enrol in Play App Signing and follow Google's instructions for the
   upload key/certificate.
3. Add the public HTTPS privacy-policy URL.
4. Complete Data Safety using `DATA_SAFETY.md` after the final audit.
5. Complete target audience/Families declarations, ads and in-app
   purchase declarations, and the content-rating questionnaire.
6. Upload the `.aab` to an **internal testing** track first.
7. Install the Play-delivered build on a real phone and, if tablets are
   targeted, a real tablet.
8. Test first launch/splash, all four games, speech, sound effects, Calm
   Mode, Sticker Book unlocks, Grown-Ups gate/reset, offline behaviour,
   icon masking, rotation/layout, and upgrade behaviour.
9. Fix issues with a new version code and repeat internal testing before
   any production rollout.

## 9. Listing and asset checklist

- [ ] 512×512 Play Store icon.
- [ ] 1024×500 feature graphic.
- [ ] Phone screenshots that accurately show current gameplay.
- [ ] Tablet screenshots if the listing targets tablets.
- [ ] Short and full descriptions written for parents.
- [ ] Category, monitored contact email, and privacy-policy URL.
- [ ] Content rating and Families declarations.
- [ ] Release notes that describe only features actually included.
- [ ] Final QA notes and a rollback/internal-test plan.

## 10. Stop conditions

Stop and re-check before uploading if:

- the release build is debug-signed;
- `git status` shows a keystore, `key.properties`, or secret file;
- the merged release manifest gained unexpected permissions or SDKs;
- the privacy policy still contains placeholders;
- Data Safety, Families, ads/IAP, or content-rating answers no longer
  match the build;
- the version code was already used;
- internal-test installation or core gameplay fails on a real device.
