# Nuvora

Nuvora targets Android and iOS. Desktop SQLite FFI remains available for local
development tests; Web and desktop are not supported product platforms.

## Language

New installations start in Spanish. Settings can switch between Spanish and
English and saves the selection with the existing preferences. Existing
language values are preserved: a stored `en` cannot be distinguished from an
earlier default. Unsupported stored values remain unchanged and can be
replaced in Settings; the app uses Spanish until then. Translation beyond the
language selector and basic Settings heading is still in progress.

Localization resources are in `lib/l10n`. After editing the ARB files, run
`flutter gen-l10n` to regenerate the Dart localization classes.

Local reminder notifications contain the title and description entered by the
user; changing the app language does not translate or reschedule them. Android's
reminder channel name and description follow the saved language when the app
loads settings or changes language. If Android removes that channel while the
app is closed, an already scheduled notification can recreate it with the
channel text stored when it was scheduled; opening the app refreshes the text.
System-owned permission dialogs follow the device's language settings.

## Visual system

The visual language is specified in `docs/design/NUVORA_VISUAL_LANGUAGE.md`.
Shared colors, semantic theme extensions, spacing, radii, dimensions, borders,
opacity and elevation are exposed through `lib/core/theme/app_design_system.dart`;
typography, motion and responsive helpers use the existing core tokens.
Semantic success, warning, information and error colors do not change with the
selected accent. Existing saved accents, including the default blue preference,
remain unchanged. The green brand primary is the theme fallback when no accent
is supplied.

`AppResponsive.windowSizeForWidth` classifies available width independently of
the existing screen-layout and navigation breakpoints, which remain unchanged.
Field height is a reusable token rather than a global constraint so existing
compact fields and scaled text are not clipped.

## Mobile builds

Run `flutter pub get`, `flutter analyze`, and `flutter test` before building.
Android debug builds use `flutter build apk --debug`. iOS builds and device
validation require macOS, Xcode, and CocoaPods for plugins without Swift Package
Manager support. The iOS deployment target is 13.0.

Android and iOS currently use `com.example.nuvora` as a placeholder. Choose and
confirm the final application ID and bundle identifier before distribution; a
change after release affects app identity and updates.

### Android release signing

Release builds are **unsigned** when `android/key.properties` is absent; they
are not distributable and cannot be installed as signed release builds. Debug
signing is never used as a fallback for release. To sign locally or in a secure
CI environment, provide an untracked `android/key.properties` with these four
Java properties. Alternatively, set `NUVORA_ANDROID_KEY_PROPERTIES` to the
absolute path of a properties file stored outside the repository:

```properties
storeFile=<absolute path to keystore>
storePassword=<keystore password>
keyAlias=<signing key alias>
keyPassword=<signing key password>
```

Keep the keystore and properties outside version control and use appropriate
secret management. Escape backslashes in Windows paths as required by Java
properties. See the [Flutter Android deployment guide](https://docs.flutter.dev/deployment/android)
for keystore creation and store publishing requirements. Verify the signature
and confirmed application ID before distributing any release.
