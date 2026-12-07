#!/usr/bin/env bash
set -euo pipefail
flutter doctor
if [[ ! -f android/gradlew ]]; then
  temp_dir="$(mktemp -d)"
  flutter create --platforms=android --project-name wrapper_seed --org com.example "$temp_dir/wrapper_seed"
  cp "$temp_dir/wrapper_seed/android/gradlew" android/gradlew
  cp "$temp_dir/wrapper_seed/android/gradlew.bat" android/gradlew.bat
  mkdir -p android/gradle
  cp -R "$temp_dir/wrapper_seed/android/gradle/wrapper" android/gradle/
  chmod +x android/gradlew
  rm -rf "$temp_dir"
fi
flutter pub get
dart run flutter_launcher_icons
flutter test
flutter build apk --release
echo "APK: build/app/outputs/flutter-apk/app-release.apk"
