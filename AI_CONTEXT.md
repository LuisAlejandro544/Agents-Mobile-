# Contexto Técnico y Decisiones de Arquitectura (`AI_CONTEXT.md`)

Este documento resume las decisiones críticas de ingeniería tomadas en **Kinetik Agent** para evitar regresiones al modificar el proyecto.

## 1. Por qué `reqwest 0.13` usa `rustls-no-provider` + `ring` + `webpki-roots`
- En `reqwest 0.13`, el backend por defecto usa `rustls-platform-verifier` + `aws-lc-rs`.
- En librerías compartidas `.so` cargadas vía FFI en Android (`flutter_rust_bridge`), `rustls-platform-verifier` entra en pánico en tiempo de ejecución (`Expect rustls-platform-verifier to be initialized`) si no se inicializa un contexto JNI personalizado.
- Además, `aws-lc-rs` puede fallar al compilar cruzado con NDK en `armv7-linux-androideabi` (32 bits).
- **Solución aplicada (`mobile_app/rust/src/engine/http_client.rs`):** Se desactivan features por defecto de `reqwest`, se usa `rustls-no-provider` + `rustls` con `ring` + `webpki-roots` (`CDLA-Permissive-2.0`) mediante `use_preconfigured_tls(tls_config)`. Esto funciona igual en `armeabi-v7a` y `arm64-v8a` sin OpenSSL ni inicialización JNI.

## 2. Por qué `AgentEvent` en FFI es un `struct` plano y usa `u32`
- En `flutter_rust_bridge` v2, los enums Rust con campos nombrados generan clases selladas Freezed que requieren `freezed_annotation` y `build_runner`, y `u64` se mapea a `BigInt` en Dart.
- **Solución aplicada (`mobile_app/rust/src/api/agent_api.rs`):** Se usa un `enum AgentEventKind` simple + `struct AgentEvent` plano + métricas `u32` (`elapsed_ms`, `approx_tokens`, `latency_ms`). Así `flutter_rust_bridge_codegen generate` produce código Dart nativo sin pasos extra de `build_runner`.

## 3. Configuración Android, Gradle 9.9.4 y `minSdk 23`
- `flutter_secure_storage` v10.2.0 requiere `minSdk = 23` y `android:allowBackup="false"` + `android:fullBackupContent="false"` en `AndroidManifest.xml` para evitar `InvalidKeyException` tras restauraciones.
- Flutter 3.50 con AGP 9.3.1 requiere `android.builtInKotlin=false` y `android.newDsl=false` en `android/gradle.properties` cuando se mantiene compatibilidad con plugins de terceros (como `rust_builder` / Cargokit).
- El script `mobile_app/scripts/build_debug_apk.sh` compila mediante `--split-per-abi --target-platform android-arm,android-arm64` (sin `ndk.abiFilters` manuales en `android/app/build.gradle.kts` para evitar conflictos con `splits.abi`), generando únicamente APKs móviles de 32 bits (`armeabi-v7a`) y 64 bits (`arm64-v8a`) y descartando arquitecturas de PC (`x86`/`x86_64`).
- `android/gradle/wrapper/gradle-wrapper.properties` apunta a **Gradle 9.9.4** con su checksum SHA-256 oficial; como el entorno web de creación no tiene binario `gradle` para generar el binario `gradle-wrapper.jar`, `mobile_app/scripts/prepare_toolchain.sh` lo hidrata automáticamente en CI antes de ejecutar `./gradlew :wrapper`.

## 4. Entorno Web Mínimo en la Raíz
- La raíz contiene un proyecto Vite/React mínimo (`src/App.tsx` mostrando `Hello World`) únicamente para satisfacer la compilación del entorno preview web mientras todo el desarrollo real ocurre en `mobile_app/` y `.github/workflows/build_apk.yml`.
- **No eliminar** `src/App.tsx`, `index.html`, `package.json` ni `vite.config.ts`.
