Scan feature setup and testing

Steps to run and test the new scan screen:

1. Install packages:

```bash
flutter pub get
```

2. Android permissions: open `android/app/src/main/AndroidManifest.xml` and ensure you have:

```xml
<uses-permission android:name="android.permission.CAMERA" />
```

Also add `android:requestLegacyExternalStorage="true"` if needed for older SDKs.

3. iOS permissions: in `ios/Runner/Info.plist` add keys:

```xml
<key>NSCameraUsageDescription</key>
<string>Se requiere la cámara para escanear el documento o rostro</string>
```

4. ML Kit setup: the `google_mlkit_*` packages should work without additional Firebase setup for on-device APIs, but follow package docs if issues appear.

5. Run the app on a physical device (camera is required):

```bash
flutter run
```

Notes:
- The current implementation uses `image_picker` to open the system camera, processes the image in memory, and attempts to delete the temp file after processing.
- Update `ApiService._endpoint` with your API URL.
- For production, improve OCR parsing rules, error handling and secure the API calls.
