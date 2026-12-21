# Releasing the Android and iOS apps

FieldOps ships to phones from the same Flutter code as the web app. App id on both
platforms: `com.fieldops.app`. The version comes from `version:` in `pubspec.yaml`
(`0.4.0+4` means version name 0.4.0, build number 4). Raise the build number for every
upload to the stores.

## Try it on a device

```
flutter pub get
flutter devices                 # find your phone or simulator
flutter run -d <device-id>      # debug build with hot reload
flutter run --release -d <id>   # how it will feel for real users
```

The first iOS run creates `ios/Podfile` and installs the camera and link plugins with
CocoaPods. If it asks, install CocoaPods with `brew install cocoapods`.

## Android

### 1. Create an upload key (once)

```
keytool -genkey -v -keystore ~/fieldops-upload.jks -keyalg RSA -keysize 2048 \
  -validity 10000 -alias upload
```

Keep the `.jks` file and its passwords safe and out of the repository.

### 2. Point the build at it

Create `android/key.properties` (git-ignored):

```
storePassword=<the keystore password>
keyPassword=<the key password>
keyAlias=upload
storeFile=/Users/<you>/fieldops-upload.jks
```

Without this file, release builds are signed with the debug key. They run fine on your
own phone, but Google Play rejects them.

### 3. Build

```
flutter build appbundle     # build/app/outputs/bundle/release/app-release.aab  (Google Play)
flutter build apk           # build/app/outputs/flutter-apk/app-release.apk     (install directly)
```

## iOS

1. `open ios/Runner.xcworkspace` in Xcode.
2. Runner target → Signing & Capabilities: choose your Team and keep
   "Automatically manage signing" on. The bundle id is `com.fieldops.app`; if Apple says it
   is taken, change it here and in `android/app/build.gradle.kts` to something like
   `com.<yourname>.fieldops`.
3. Build the archive:

```
flutter build ipa           # build/ios/ipa/*.ipa, ready for Transporter or Xcode Organizer
```

The app needs iOS 15 or later. It asks for camera and photo library access the first
time an engineer or customer adds a photo; the wording is in `ios/Runner/Info.plist`.

## What the app asks the phone for

| Feature | Android | iOS |
| --- | --- | --- |
| Take or choose photos | System camera and photo picker (no permission prompt) | Camera and Photos prompts |
| Call the engineer | Opens the dialer | Opens the Phone app |
| Navigate to the site | Your chosen maps app | Apple Maps |
