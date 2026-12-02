# Google Play Data Safety — Little Words Adventure

Draft answers for Play Console, based on the code, dependencies, and
manifests inspected on 2 December 2026. Re-check every answer against the
exact release build before submitting. If an SDK, permission, account
system, advertising feature, purchase feature, or network service is
added later, these answers must be revised.

## Suggested Data Safety answers

| Play Console topic | Suggested answer |
|---|---|
| Does the app collect or share any required user data types? | **No** |
| Data collected | **None** |
| Data shared | **None** |
| Data types collected | **None** |
| Data types shared | **None** |
| Is all user data encrypted in transit? | **Not applicable** — the app collects and transmits no user data |
| Can users request deletion of server data? | **Not applicable** — there is no account or server data |
| Account creation | **No account creation or sign-in** |
| Advertising | **No ads** |
| In-app purchases | **No in-app purchases** |
| Independent security review | **Owner must answer from actual status; do not claim a review unless one has actually been completed and is eligible to declare** |

If Play Console presents required follow-up choices that do not include a
“not applicable” option, follow the current form wording and choose the
answer that truthfully states that no user data is collected or shared.
Do not invent a data-deletion web form or security review.

## Why “none” is the current answer

The inspected app:

- has no account, sign-in, cloud sync, analytics, advertising,
  attribution, crash-reporting, or social SDK;
- has no in-app purchase or billing implementation;
- has no external child links, WebView, URL-launcher flow, or
  user-generated-content feature;
- does not request camera, microphone, location, contacts, photos, files,
  advertising ID, or other personal-data permissions in the main Android
  manifest;
- stores only stars, unlocked/announced sticker IDs, and parent settings
  locally on the device with `shared_preferences`;
- bundles its learning pictures and sound effects with the app;
- uses the device operating system's text-to-speech engine for spoken
  words. The app itself does not collect recordings or send personal data
  to a server.

Current direct dependencies are Flutter, `material_ui`,
`cupertino_icons`, `provider`, `audioplayers`, `flutter_tts`, and
`shared_preferences`. The debug/profile Android manifests contain the
development-only `INTERNET` permission; the main Android manifest does
not declare a `uses-permission`. Before submission, inspect the final
merged release manifest and dependency tree anyway, because plugin or
Flutter version changes can alter merged declarations.

## Local data and deletion wording

Local-only progress and settings are not uploaded by the app. Parents can:

- reset stars and stickers in the Grown-Ups Corner;
- clear the app's data through Android app-storage settings; or
- uninstall the app.

There is no server account or server copy for the owner to delete. If the
Data Safety form asks how deletion works, describe the local reset,
clear-data, and uninstall controls accurately and do not promise a web
deletion process that does not exist.

## Families / Designed for Families notes

- App design target: children aged 3–6.
- Play target-audience selection still needs owner confirmation in Play
  Console; prior preparation used “Ages 5 and under.”
- Declare no ads and no in-app purchases if the release remains unchanged.
- Confirm there are no external links, social features,
  user-generated content, child-accessible purchase prompts, or personal
  data collection.
- Complete the Families self-certification and content-rating
  questionnaire truthfully for the exact release.
- Listing text and screenshots must accurately show the app and must not
  imply awards, endorsements, or features that do not exist.

## Final re-audit checklist

- [ ] Re-check `pubspec.yaml`, lockfile, and transitive SDKs.
- [ ] Inspect the final merged Android release manifest for permissions,
      advertising ID, account, network, location, camera, microphone,
      contacts, storage, and package-visibility declarations.
- [ ] Confirm no analytics, ads, billing, crash-reporting, attribution,
      social, or cloud-sync code was added.
- [ ] Confirm the privacy policy URL is public, stable, HTTPS, and opens
      without sign-in.
- [ ] Confirm the contact email in the privacy policy is monitored.
- [ ] Confirm target age, Families declarations, ads/IAP declarations,
      content rating, and Data Safety answers all match each other.
- [ ] Repeat this audit whenever dependencies, permissions, speech
      providers, or store features change.
