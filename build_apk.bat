@echo off
setlocal
where flutter >nul 2>nul
if errorlevel 1 (
  echo Flutter nao encontrado. Instale o Flutter e adicione flutter\bin ao PATH.
  exit /b 1
)
flutter doctor
if errorlevel 1 exit /b 1
if not exist android\gradlew call :create_wrapper
if errorlevel 1 exit /b 1
flutter pub get
if errorlevel 1 exit /b 1
dart run flutter_launcher_icons
if errorlevel 1 exit /b 1
flutter test
if errorlevel 1 exit /b 1
flutter build apk --release
if errorlevel 1 exit /b 1
echo APK gerado em build\app\outputs\flutter-apk\app-release.apk
exit /b 0

:create_wrapper
set WRAPPER_SEED=%TEMP%\flightmiles_wrapper_seed_%RANDOM%
flutter create --platforms=android --project-name wrapper_seed --org com.example "%WRAPPER_SEED%"
if errorlevel 1 exit /b 1
copy "%WRAPPER_SEED%\android\gradlew" android\gradlew >nul
copy "%WRAPPER_SEED%\android\gradlew.bat" android\gradlew.bat >nul
if not exist android\gradle mkdir android\gradle
xcopy "%WRAPPER_SEED%\android\gradle\wrapper" android\gradle\wrapper\ /E /I /Y >nul
rmdir /S /Q "%WRAPPER_SEED%"
exit /b 0
