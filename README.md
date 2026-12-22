# Nuvora

Nuvora targets Android and iOS. Desktop SQLite FFI remains available for local
development tests; Web and desktop are not supported product platforms.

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
