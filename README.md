# Kinetik Agent

Aplicación móvil Android (`.apk`) de inteligencia artificial agéntica con streaming en tiempo real, gestión local cifrada de API Keys del usuario y motor de red nativo escrito en Rust.

## Stack Tecnológico

| Capa | Tecnología | Versión objetivo |
| :--- | :--- | :--- |
| UI Móvil | Flutter + Dart | Flutter `3.50.x` / Dart `3.14.x` |
| Estado y Navegación | `flutter_riverpod` + `go_router` | `3.5.0` / `18.2.0` |
| Almacenamiento Seguro | `flutter_secure_storage` (Android Keystore) | `10.2.0` (`minSdk 23`) |
| Puente FFI | `flutter_rust_bridge` + Cargokit | `2.13.0` |
| Motor Nativo | Rust + Tokio + Reqwest + Rustls (`ring` + `webpki-roots`) | Rust `1.100.1` |
| Build Android | Gradle Wrapper + AGP + Kotlin | Gradle `9.9.4` / AGP `9.3.1` / Kotlin `2.4.20` |

## Características Principales

- **Chat en Streaming Real (SSE):** Procesamiento nativo en Rust con soporte para formatos *OpenAI-compatible*, *Gemini* y *Mensajes v1*, con cancelación instantánea desde la UI.
- **Bóveda de API Keys Cifrada:** El usuario ingresa y administra sus propias claves dentro de Android Keystore (`RSA OAEP + AES-GCM`) y puede probar la conexión TLS directamente desde Rust antes de chatear.
- **Interfaz Móvil Multipantalla:** Navegación inferior ergonómica con 4 pantallas dedicadas (`Agente`, `Sesiones`, `Bóveda API`, `Ajustes`), tarjetas Markdown y paneles colapsables de razonamiento.
- **Modo Claro, Oscuro y Paletas:** Cambio instantáneo entre tema claro, oscuro o del sistema y 3 paletas de acento configurables.
- **Soporte Multi-Arquitectura:** Compila binarios nativos `.so` para 32 bits (`armeabi-v7a`) y 64 bits (`arm64-v8a`, `x86_64`).

## Cómo Compilar el `.apk` Debug (GitHub Actions)

1. Sube los cambios a la rama `main` o `master` de GitHub (o dispara manualmente `workflow_dispatch`).
2. Abre la pestaña **Actions** en GitHub y selecciona **Build Kinetik Agent Debug APK**.
3. Al finalizar, descarga el artefacto `kinetik-agent-debug-apks`:
   - `app-debug.apk`: APK universal (32 y 64 bits).
   - `app-arm64-v8a-debug.apk`: APK ligero para teléfonos ARM de 64 bits.
   - `app-armeabi-v7a-debug.apk`: APK para teléfonos ARM de 32 bits.

## Nota sobre la Raíz Web

Los archivos `index.html`, `package.json` y `src/App.tsx` en la raíz existen únicamente como entorno mínimo `Hello World` requerido para que el contenedor web compile sin bloquear el desarrollo móvil. El proyecto principal de la aplicación móvil vive en `mobile_app/`.
