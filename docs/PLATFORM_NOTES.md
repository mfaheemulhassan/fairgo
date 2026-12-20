# FairGo — Android & iOS Platform Readiness Notes

## Android Status (Verified Locally)

- **App Name**: `FairGo` (`android/app/src/main/AndroidManifest.xml`)
- **Application ID**: `com.fairgo.fairgo` (kept in sync with `android/app/google-services.json` and `lib/firebase_options.dart`)
- **Permissions Added**:
  - `INTERNET`, `ACCESS_NETWORK_STATE`
  - `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`
  - `CAMERA`, `READ_MEDIA_IMAGES`, `READ_EXTERNAL_STORAGE` (maxSdk 32)
  - `POST_NOTIFICATIONS` (Android 13+)
- **Launcher Icon & Splash Screen**: Generated via `flutter_launcher_icons` and `flutter_native_splash` from `assets/icon/fairgo_icon.png`.
- **Debug APK Build**: Verified with `flutter build apk --debug`.

## iOS Status (Static Check Only — Xcode Not Installed)

- **Display Name**: `FairGo` (`ios/Runner/Info.plist`)
- **Usage Descriptions Added**:
  - `NSLocationWhenInUseUsageDescription`
  - `NSLocationAlwaysAndWhenInUseUsageDescription`
  - `NSCameraUsageDescription`
  - `NSPhotoLibraryUsageDescription`
- **Launcher Icon & Splash Screen**: Assets generated inside `ios/Runner/Assets.xcassets/`.

### Steps Needed on a Mac with Xcode

1. Install Xcode from the Mac App Store and run `sudo xcode-select --switch /Applications/Xcode.app`.
2. Install CocoaPods (`sudo gem install cocoapods` or `brew install cocoapods`).
3. Run `cd ios && pod install && cd ..`.
4. Open `ios/Runner.xcworkspace` in Xcode:
   - Verify **Bundle Identifier** matches your Firebase iOS app (`com.fairgo.fairgo`).
   - Confirm `ios/Runner/GoogleService-Info.plist` is included in the Runner target.
   - Select your **Signing Team** under *Signing & Capabilities*.
   - Enable **Push Notifications** and **Background Modes → Remote notifications** for FCM.
5. Run `flutter build ios --release` or run on an iOS simulator/device.

> **Web/Mobile Safety Note**: Platform-specific APIs (`GoogleSignIn` popup vs native credential flow in `auth_repository.dart`, `PhoneFrameWrapper` breakpoint check) are guarded with `kIsWeb` and `LayoutBuilder`.
