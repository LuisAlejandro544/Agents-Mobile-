# Kinetik Agent (Flutter + Dart + Rust)

Aplicación móvil Android (`.apk`) de AI agéntica con streaming SSE en tiempo real, gestión segura de API Keys del usuario y motor de red nativo en Rust.

## Estructura del Proyecto

- `lib/main.dart`: Inicialización de `RustLib`, enrutador `GoRouter` y temas Claro/Oscuro.
- `lib/models/agent_models.dart`: Modelos de sesiones, mensajes, perfiles de proveedor y modos de agente.
- `lib/providers/app_providers.dart`: Gestión reactiva de estado con Riverpod 3 (`NotifierProvider`).
- `lib/services/vault_service.dart`: Almacenamiento cifrado de API Keys (`flutter_secure_storage` / Android Keystore) y persistencia local.
- `lib/services/rust_agent_bridge.dart`: Puente hacia las funciones FFI generadas por `flutter_rust_bridge`.
- `lib/screens/`: 4 pantallas dedicadas (`AgentChatScreen`, `SessionsScreen`, `ApiVaultScreen`, `SettingsScreen`) y shell de navegación móvil.
- `lib/widgets/`: Tarjetas de mensajes Markdown con razonamiento colapsable y hojas modales.
- `rust/src/engine/`: Motor HTTP/TLS (`reqwest` + `rustls` + `ring` + `webpki-roots`), parser SSE y registro de cancelación.
- `rust/src/api/agent_api.rs`: API pública expuesta por `flutter_rust_bridge`.
- `rust/rust-toolchain.toml`: Fija Rust `1.100.1` y los targets Android de 32 y 64 bits.
- `android/`: Configuración completa de Gradle `9.9.4` (`gradlew`, `gradle.properties`, `gradle-wrapper.properties`, `settings.gradle.kts`, `app/build.gradle.kts`).
- `scripts/prepare_toolchain.sh` y `scripts/build_debug_apk.sh`: Scripts de preparación, descarga de dependencias, pruebas y compilación del `.apk` Debug.
- `.github/workflows/build_apk.yml`: Compilación automática con caché de dependencias Rust, Flutter/Dart y Gradle.

## Cómo obtener el APK Debug desde GitHub Actions

1. Sube este repositorio a GitHub (`main` o `master`).
2. Abre la pestaña **Actions** en GitHub desde tu teléfono o navegador.
3. Ejecuta o espera a que finalice el workflow **Build Kinetik Agent Debug APK**.
4. Descarga el artefacto correspondiente a tu teléfono: `kinetik-agent-debug-arm64-v8a-64bit` (64 bits, mayoría de teléfonos modernos) o `kinetik-agent-debug-armeabi-v7a-32bit` (32 bits).
