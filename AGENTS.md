# Guía para Agentes de Código (`AGENTS.md`)

Reglas obligatorias para cualquier agente o colaborador que modifique este repositorio.

## 1. Reglas de Arquitectura y Modularidad
- Mantener la separación estricta entre capas:
  - **Rust (`mobile_app/rust/src/engine/`):** Todo el networking HTTPS, streaming SSE, cancelación y pruebas de conectividad viven en Rust. No reimplementar clientes HTTP de IA en Dart como fallback.
  - **FFI (`mobile_app/rust/src/api/agent_api.rs`):** Mantener tipos planos compatibles con `flutter_rust_bridge` 2.13.0 sin requerir `build_runner`/`freezed`.
  - **Flutter (`mobile_app/lib/`):** Usar Riverpod 3 (`Notifier` / `NotifierProvider`, nunca `StateProvider` legacy) y `GoRouter` con pantallas independientes (no apilar todo en una sola vista).
- Mantener comentarios explicativos al inicio de cada archivo de código indicando su propósito y lógica principal.

## 2. Reglas de Dependencias, Licencias y Marcas
- **Licencias:** Usar únicamente dependencias con licencias permisivas (`MIT`, `Apache-2.0`, `BSD-3-Clause`, `ISC`, `CDLA-Permissive-2.0`). Prohibido agregar librerías copyleft (`GPL`, `AGPL`, `LGPL`).
- **Propiedad intelectual:** Evitar nombrar archivos, paquetes o identificadores con marcas registradas de terceros.
- **No omitir dependencias funcionales:** No reemplazar dependencias reales (como `flutter_secure_storage`, `flutter_markdown_plus`, `reqwest`, `eventsource-stream`) por implementaciones caseras incompletas.

## 3. Reglas de Diseño Visual
- Conservar la identidad visual, iconos (`lucide_icons_flutter`), paletas Claro/Oscuro y estructura multipantalla salvo que el usuario pida explícitamente cambiar el diseño.
- Evitar el minimalismo extremo vacío: mantener tarjetas informativas, indicadores de estado claros, modales/bottom sheets para acciones contextuales y navegación inferior cómoda para una sola mano.

## 4. Validación Obligatoria Antes de Entregar
- **Entorno web (`/`):** Verificar `compile_applet` y `lint_applet` (o `npm run build` y `tsc --noEmit`) si se toca cualquier archivo web.
- **Scripts y CI:** Validar sintaxis con `bash -n mobile_app/scripts/*.sh` y revisar que `.github/workflows/build_apk.yml` use acciones válidas (`dtolnay/rust-toolchain@master`, `subosito/flutter-action@v2`, `Swatinem/rust-cache@v2`, `gradle/actions/setup-gradle@v6`).
- **Rust y Flutter:** Si el entorno local no dispone de `cargo` o `flutter`, no inventar resultados de pruebas locales; asegurar que `mobile_app/scripts/build_debug_apk.sh` ejecute `cargo check`, `cargo test`, `flutter analyze` y `flutter test` en CI.
- **Arquitecturas Android:** Verificar siempre que los targets ARM móviles de 32 bits (`armeabi-v7a` / `android-arm`) y 64 bits (`arm64-v8a` / `android-arm64`) sigan activos en `build_debug_apk.sh` y `rust-toolchain.toml`, descartando arquitecturas de PC (`x86`/`x86_64`) y el APK universal monolítico.
