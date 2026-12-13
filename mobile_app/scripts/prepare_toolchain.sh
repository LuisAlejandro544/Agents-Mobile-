#!/usr/bin/env bash
# Script de preparación del entorno Flutter + Android + Rust (Cargokit).
# 1. Genera android/local.properties con las rutas del SDK de Android y Flutter.
# 2. Restaura android/gradle/wrapper/gradle-wrapper.jar y mipmaps base si faltan,
#    y actualiza el wrapper exactamente a Gradle 9.9.4.
# 3. Integra Cargokit (rust_builder) conservando el crate Rust y genera los bindings FFI.

set -euo pipefail

APP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$APP_DIR"

GRADLE_VERSION="9.9.4"
GRADLE_SHA256="b2e9488498a2495d12f499d55c9a16fc48b1961ef051d384e13276e333de9f9b"

FLUTTER_BIN="$(command -v flutter)"
FLUTTER_SDK_DIR="${FLUTTER_ROOT:-$(cd "$(dirname "$FLUTTER_BIN")/.." && pwd)}"
ANDROID_SDK_DIR="${ANDROID_HOME:-/usr/local/lib/android/sdk}"

echo "==> Escribiendo android/local.properties"
cat > "$APP_DIR/android/local.properties" <<EOF
sdk.dir=$ANDROID_SDK_DIR
flutter.sdk=$FLUTTER_SDK_DIR
EOF

chmod +x "$APP_DIR/android/gradlew"

if [ ! -f "$APP_DIR/android/gradle/wrapper/gradle-wrapper.jar" ] || [ ! -d "$APP_DIR/android/app/src/main/res/mipmap-hdpi" ]; then
  echo "==> Inicializando gradle-wrapper.jar y recursos mipmap base para minSdk 23"
  rm -rf /tmp/gw_bootstrap
  flutter create --platforms=android --org com.kinetikagent.mobile --project-name kinetik_agent /tmp/gw_bootstrap >/dev/null

  if [ ! -f "$APP_DIR/android/gradle/wrapper/gradle-wrapper.jar" ]; then
    mkdir -p "$APP_DIR/android/gradle/wrapper"
    cp /tmp/gw_bootstrap/android/gradle/wrapper/gradle-wrapper.jar "$APP_DIR/android/gradle/wrapper/gradle-wrapper.jar"
  fi

  for density in mdpi hdpi xhdpi xxhdpi xxxhdpi; do
    if [ ! -d "$APP_DIR/android/app/src/main/res/mipmap-$density" ] && [ -d "/tmp/gw_bootstrap/android/app/src/main/res/mipmap-$density" ]; then
      cp -r "/tmp/gw_bootstrap/android/app/src/main/res/mipmap-$density" "$APP_DIR/android/app/src/main/res/mipmap-$density"
    fi
  done
  rm -rf /tmp/gw_bootstrap
fi

echo "==> Sincronizando gradlew hacia Gradle $GRADLE_VERSION"
(
  cd "$APP_DIR/android"
  ./gradlew :wrapper \
    --gradle-version="$GRADLE_VERSION" \
    --gradle-distribution-sha256-sum="$GRADLE_SHA256"
)

echo "==> Integrando puente Rust (flutter_rust_bridge + Cargokit) sin sobrescribir src/"
rm -rf /tmp/rust_backup && mkdir -p /tmp/rust_backup
cp -r "$APP_DIR/rust" /tmp/rust_backup/rust
cp "$APP_DIR/flutter_rust_bridge.yaml" /tmp/rust_backup/flutter_rust_bridge.yaml

if [ ! -d "$APP_DIR/rust_builder" ]; then
  flutter_rust_bridge_codegen integrate \
    --rust-crate-dir rust \
    --rust-crate-name rust_lib_kinetik_agent \
    --no-write-lib \
    --no-dart-fix \
    --no-dart-format
fi

rm -rf "$APP_DIR/rust"
cp -r /tmp/rust_backup/rust "$APP_DIR/rust"
cp /tmp/rust_backup/flutter_rust_bridge.yaml "$APP_DIR/flutter_rust_bridge.yaml"
rm -rf /tmp/rust_backup
rm -rf "$APP_DIR/integration_test"

echo "==> Generando bindings FFI Dart/Rust"
flutter_rust_bridge_codegen generate
