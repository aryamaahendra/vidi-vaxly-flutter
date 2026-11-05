# Android Development, Networking & Release Signing

Guide for developing, testing, and building the Vidi-Vaxly Android application.

## Application Identity

- **Application ID / Namespace:** `com.vidivaxly.app`
- **Application Label:** `Vidi-Vaxly`
- **Dart Package:** `my_app` (preserved across imports and tests)
- **Min SDK:** 24 (Flutter default, compatible with `mobile_scanner` and `flutter_secure_storage`)

## Development & Testing on Android

### 1. Android Emulator
The Android emulator runs inside its own virtual network. `localhost` inside the emulator refers to the emulator itself, not the host machine.

To connect to a local backend running on `http://localhost:3099` on your computer:

```bash
# Launch the local emulator (if not already running)
flutter emulators --launch Medium_Phone_API_37.0

# Option A: Pass 10.0.2.2 emulator host loopback (Recommended)
flutter run -d Medium_Phone_API_37.0 --dart-define=API_BASE_URL=http://10.0.2.2:3099

# Option B: Reverse port 3099 over ADB to preserve localhost
adb reverse tcp:3099 tcp:3099
flutter run -d Medium_Phone_API_37.0
```

### 2. Physical Device
To test on a physical Android phone:
1. Ensure your computer and Android phone are connected to the same Wi-Fi network.
2. Find your computer's local LAN IP (e.g., `192.168.1.50`).
3. Run:
   ```bash
   flutter run -d <device-id> --dart-define=API_BASE_URL=http://192.168.1.50:3099
   ```

### 3. Demo Mode (Mock Auth)
To test the full UI without a running backend:
```bash
flutter run -d <device-or-emulator> --dart-define=USE_MOCK_AUTH=true
```

## Cleartext HTTP Traffic
Android 9+ (API level 28+) disables unencrypted HTTP by default.
- **Debug Builds:** `android/app/src/debug/AndroidManifest.xml` declares `android:usesCleartextTraffic="true"` to permit plain HTTP development against `10.0.2.2` or local LAN IPs.
- **Release Builds:** Unencrypted HTTP is blocked. Release builds require HTTPS backend endpoints.

## Camera & Hardware Permissions
- `android.permission.CAMERA` is declared in `android/app/src/main/AndroidManifest.xml`.
- `android.hardware.camera` is declared with `android:required="false"` by `mobile_scanner`, allowing installation on camera-less devices via the manual Medical Record ID lookup fallback.
- `android:allowBackup="false"` is set on `<application>` to prevent Google Auto Backup from restoring SharedPreferences without matching Android KeyStore keys.

## Release Signing Configuration
`android/app/build.gradle.kts` dynamically reads signing credentials from `android/key.properties`:

- When `android/key.properties` is absent, release builds fall back to debug signing so that local release test builds succeed (`flutter run --release`).
- For production signing, create `android/key.properties` (strictly gitignored):

```properties
storePassword=<keystore-password>
keyPassword=<key-password>
keyAlias=<key-alias>
storeFile=<path-to-keystore-file>
```
