#!/usr/bin/env bash
# Script de descarga de dependencias, pruebas unitarias y compilación del APK Debug.
# Descarga los crates de Rust (versión fijada en rust-toolchain.toml) y paquetes Dart/Flutter,
# valida código en Rust y Dart, verifica gradlew y compila los APK Debug (32 y 64 bits).

set -euo pipefail

APP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "==> Descargando dependencias de Rust ($(rustc --version --manifest-path "$APP_DIR/rust/Cargo.toml" 2>/dev/null || rustc --version))"
(
  cd "$APP_DIR/rust"
  cargo fetch
  cargo check
  cargo test
)

echo "==> Descargando dependencias de Flutter y Dart"
(
  cd "$APP_DIR"
  flutter pub get
  flutter analyze --no-fatal-infos
  flutter test
)

echo "==> Verificando versión de Gradle Wrapper"
(
  cd "$APP_DIR/android"
  ./gradlew --version
)

echo "==> Compilando APKs Debug móviles por arquitectura (32 bits armeabi-v7a y 64 bits arm64-v8a; sin PC x86/x86_64 ni universal)"
(
  cd "$APP_DIR"
  rm -f \
    "$APP_DIR/build/app/outputs/flutter-apk/app-debug.apk" \
    "$APP_DIR/build/app/outputs/flutter-apk/app-x86-debug.apk" \
    "$APP_DIR/build/app/outputs/flutter-apk/app-x86_64-debug.apk"
  flutter build apk --debug --split-per-abi --target-platform android-arm,android-arm64
)

echo "==> APKs Debug móviles generados en $APP_DIR/build/app/outputs/flutter-apk/"
ls -lh "$APP_DIR/build/app/outputs/flutter-apk/"app-arm*-debug.apk
