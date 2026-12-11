# Flutter setup

Start with [clone-to-run setup](SETUP.md) for installation, app registration and .env values.

Dart mobile UI with platform secure storage and an npm SDK backend.

```sh
# Flutter stable with Dart 3.10+, plus Node.js 22+
flutter create --project-name smartbook_flutter_sample --org com.smartbook.samples --platforms ios,android .
python3 tool/configure_platforms.py
flutter pub get
# Start the configured HTTPS Node backend in another terminal:
npm start
flutter analyze
flutter run --dart-define=BACKEND_URL=https://your-sample-backend.example
```

lib/main.dart uses the system browser through url_launcher and consumes callbacks with app_links. Random.secure creates a 32-byte device verifier; package:crypto computes S256. flutter_secure_storage protects session and pending-flow data. The Dart application calls the backend's /mobile and /api routes; it does not contain npm secrets or exchange Smartbook codes directly.

The platform shell is deliberately generated with your installed Flutter SDK rather than copying stale iOS/Android build artifacts. flutter create without --overwrite preserves the checked-in Dart code and pubspec. tool/configure_platforms.py adds INTERNET permission, the custom callback scheme, disables Flutter's competing default deep-link handler and disallows Android cleartext traffic/backups. Inspect generated platform files before committing. MOBILE_RETURN_URI must be smartbook-flutter-sample://auth/complete. Replace it with owned HTTPS app links for release and configure association files. Flutter tooling is required for analyze/build; source inspection alone is not a device test.
