# Estructura del Repositorio

Árbol completo de archivos y responsabilidad de cada módulo en **Kinetik Agent**.

```text
/
├── .github/
│   └── workflows/
│       └── build_apk.yml                 # Workflow CI con caché para Rust, Flutter/Dart y Gradle 9.9.4 (genera APKs Debug)
├── README.md                             # Guía principal del proyecto
├── ROADMAP.md                            # Hoja de ruta evolutiva por fases
├── STRUCTURE.md                          # Este mapa de estructura del proyecto
├── AI_CONTEXT.md                         # Decisiones técnicas y contexto arquitectónico para IAs y desarrolladores
├── AGENTS.md                             # Reglas operativas para agentes de código sobre este repositorio
├── README_AI.md                          # Ficha técnica compacta optimizada para LLMs
├── index.html, package.json, src/App.tsx # Entorno web mínimo ("Hello World") requerido por el host preview
└── mobile_app/                           # Proyecto principal móvil (Flutter + Dart + Rust)
    ├── pubspec.yaml                      # Dependencias Dart/Flutter con licencias permisivas
    ├── flutter_rust_bridge.yaml          # Configuración de codegen FFI (crate::api -> lib/src/rust)
    ├── README.md                         # Documentación interna del módulo móvil
    ├── scripts/
    │   ├── prepare_toolchain.sh          # Genera local.properties, bootstrap de gradle-wrapper.jar (9.9.4) e integra Cargokit
    │   └── build_debug_apk.sh            # Descarga deps, corre tests Rust/Dart y compila APKs Debug (32 y 64 bits)
    ├── android/                          # Host Android nativo
    │   ├── gradlew / gradlew.bat         # Lanzadores del Gradle Wrapper
    │   ├── gradle.properties             # Flags JVM, caché Gradle y compatibilidad AGP 9 (builtInKotlin=false, newDsl=false)
    │   ├── settings.gradle.kts           # Declaración de AGP 9.3.1, KGP 2.4.20 y plugin de Flutter
    │   ├── build.gradle.kts              # Repositorios globales y carpeta de salida ../../build
    │   ├── gradle/wrapper/
    │   │   └── gradle-wrapper.properties # Fija Gradle 9.9.4 con checksum SHA-256 oficial
    │   └── app/
    │       ├── build.gradle.kts          # minSdk 23, targetSdk/compileSdk Flutter, split ABI móvil armeabi-v7a y arm64-v8a
    │       └── src/main/
    │           ├── AndroidManifest.xml   # Permisos INTERNET/ACCESS_NETWORK_STATE, allowBackup=false (Keystore)
    │           ├── kotlin/.../MainActivity.kt
    │           └── res/                  # LaunchTheme/NormalTheme (claro/oscuro) e ícono adaptativo vectorial
    ├── lib/                              # Capa UI y lógica en Flutter/Dart
    │   ├── main.dart                     # Inicialización de RustLib, GoRouter y MaterialApp Claro/Oscuro
    │   ├── theme/app_theme.dart          # Paletas (Cobalto, Esmeralda, Ámbar) y tipografía Google Fonts
    │   ├── models/agent_models.dart      # Modelos de perfiles API, personas del agente, mensajes, sesiones y ajustes
    │   ├── services/
    │   │   ├── vault_service.dart        # Persistencia cifrada (flutter_secure_storage) y SharedPreferencesAsync
    │   │   └── rust_agent_bridge.dart    # Wrapper de alto nivel hacia flutter_rust_bridge
    │   ├── providers/app_providers.dart  # Estado global con Riverpod 3 (NotifierProvider)
    │   ├── screens/
    │   │   ├── main_shell.dart           # Barra de navegación inferior para las 4 pantallas
    │   │   ├── agent_chat_screen.dart    # Chat en streaming, selector rápido de modelo y compositor
    │   │   ├── sessions_screen.dart      # Búsqueda, historial y borrado de conversaciones
    │   │   ├── api_vault_screen.dart     # Bóveda de API Keys y prueba de conexión TLS en Rust
    │   │   └── settings_screen.dart      # Temas, paletas, system prompt global y diagnóstico Rust
    │   └── widgets/
    │       ├── message_card.dart         # Renderizado Markdown, fases del agente y bloque colapsable de pensamiento
    │       ├── persona_picker_sheet.dart # Modal para cambiar la especialidad del agente
    │       └── provider_editor_sheet.dart# Modal para crear/editar perfiles y claves API
    ├── test/
    │   └── agent_models_test.dart        # Pruebas unitarias en Dart de modelos y enmascarado
    └── rust/                             # Crate nativo Rust (rust_lib_kinetik_agent)
        ├── rust-toolchain.toml           # Fija Rust 1.100.1 y targets Android 32/64 bits
        ├── Cargo.toml                    # Dependencias: tokio, reqwest 0.13, rustls+ring, webpki-roots, eventsource-stream
        ├── build.rs                      # Enlace de libc++_shared en Android NDK
        └── src/
            ├── lib.rs                    # Exporta api, engine y frb_generated
            ├── api/
            │   ├── mod.rs
            │   └── agent_api.rs          # Contrato FFI plano (AgentEvent, ApiFormat, StreamSink)
            └── engine/
                ├── mod.rs
                ├── models.rs             # Modelos internos del motor
                ├── http_client.rs        # Cliente reqwest con rustls + ring + webpki-roots (sin JNI ni OpenSSL)
                ├── cancellation.rs       # Registro watch para cancelar streams al instante
                ├── sse_parser.rs         # Parser puro de frames SSE + tests unitarios
                └── provider_adapter.rs   # Construcción de requests, ejecución SSE y probe HTTP + tests unitarios
```
